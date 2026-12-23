extends "res://tests/test.gd"
## Corrida, martelo e rodo de perto, em varios momentos do ciclo: as maos alcancam o cabo e nao entram no corpo.
## gestos/correr, gestos/martelo e gestos/rodo fazem so um deles.

const AT := Vector3(0, 0, 27)
const PEOPLE := {"martelar": ["Ross Barlow", "Otto Brandt"], "rodo": ["Father Ignatius", "Jake Fenwick", "Bea Salter"]}
var spot := Vector3.ZERO


func run() -> void:
	spot = Vector3(AT.x, world.height(AT.x, AT.z) + 0.02, AT.z)
	await put(spot + Vector3(-6, 0, 0))
	world.player.set_physics_process(false)
	if args.is_empty() or args.has("correr"):
		await _run_cycle()
	if args.is_empty() or args.has("martelo"):
		await _work("martelar", 1.0, 6)
		await _ben()
		await _ben_walks()
		await _ben_listens()
		await _on_the_job("Ross Barlow", "consertar_a_ponte")
		await _on_the_job("Otto Brandt", "forja")
	if args.is_empty() or args.has("rodo"):
		await _work("rodo", TAU / 2.1, 4)


func _shoot(name: String, views := ["f", "l"], at := spot, yaw := 0.0) -> void:
	for v: String in views:
		var from: Vector3 = {"f": Vector3(0.9, 1.0, 3.2), "l": Vector3(-3.3, 1.0, 0.5), "c": Vector3(1.6, 1.3, -2.8), "r": Vector3(0, 0.9, 3.4)}[v]
		await photo(name + "_" + v, at + from.rotated(Vector3.UP, yaw), at + Vector3(0, 0.72, 0), 30.0)


func _run_cycle() -> void:
	var look := ModularCharacter.new()
	world.add_child(look)
	look.position = spot
	look.apply_config(Residents.ALL["Rook"])
	look.play("correr", 1.0, 0.0)
	for i in 6:
		look.anim.play("correr_m", 0.0)
		look.anim.seek(look.anim.current_animation_length * i / 6.0, true)
		look.anim.pause()
		await wait(0.05)
		await _shoot("correr%d" % i, ["r", "l"])
	var trunk := _torso(look)
	var sk := look.skeleton
	var chest := sk.find_bone("chest")
	var inside := 0.0
	for i in 30:
		look.anim.seek(look.anim.current_animation_length * i / 30.0, true)
		var to_rest := sk.get_bone_global_rest(chest) * sk.get_bone_global_pose(chest).affine_inverse()
		for side in ["L", "R"]:
			var hand := sk.find_bone("hand." + side) if sk.find_bone("hand." + side) >= 0 else sk.find_bone("hand_" + side)
			var pose := sk.get_bone_global_pose(hand)
			inside = maxf(inside, _depth(to_rest * (pose.origin + pose.basis.y.normalized() * RowGrip.PALM), trunk))
	check(inside <= 0.0, "correndo, as maos nao entram no corpo (%.3f)" % inside)
	look.queue_free()


func _work(act: String, cycle: float, shots: int) -> void:
	for n: String in PEOPLE[act]:
		var v := Villager.new()
		v.crowd = world.villagers
		v.id = n
		world.add_child(v)
		v.settle({"key": "", "pos": spot, "yaw": 0.0, "act": act, "hidden": false, "work": null, "inside": false, "home": "", "door": ""})
		await wait(0.3)
		var short := n.get_slice(" ", 0) if n != "Father Ignatius" else "Ignatius"
		var far := 0.0
		var inside := 0.0
		var trunk := _torso(v.look)
		for i in 60:
			v._t = cycle * i / 60.0
			await get_tree().process_frame
			far = maxf(far, v._grip.reach_error)
			for side: String in v._grip.fists:
				inside = maxf(inside, _depth(v._grip.fists[side], trunk))
		check(far < 0.02, "%s: as maos alcancam o cabo (%s, faltou %.3f)" % [short, act, far])
		check(inside <= 0.0, "%s: as maos nao entram no corpo (%s, %.3f)" % [short, act, inside])
		for i in shots:
			v.set_process(true)
			v._t = cycle * i / shots
			await get_tree().process_frame
			v.set_process(false)
			await _shoot("%s_%s%d" % [act, short, i])
		v.queue_free()


func _ben() -> void:
	var c: Carpenter = world.shipyard.carpenter
	world.villagers.plans["Ben Hale"] = "estaleiro"
	c.set_working(true)
	c.set_process(false)
	c._raised = 1.0
	var wrist := 0.0
	for i in 10:
		c._pose_hammer([0.0, 0.25, 0.56, 0.72, 0.78, 0.82, 0.12, 0.18, 0.32, 0.62][i], true)
		await wait(0.05)
		await _shoot("ben%d" % i, ["f", "l"], c.look.global_position, c.look.global_rotation.y)
		wrist = maxf(wrist, c._grip.wrist_bend.R)
		var t := Transform3D(c.look.global_basis.orthonormalized(), c.look.global_position)
		await photo("ben%d_alto" % i, t * Vector3(-1.9, 2.2, 0.7), t * Vector3(0, 0.8, 0.1), 42.0)
	check(wrist < 1.0, "batendo, o pulso do Ben nao quebra (%.2f)" % wrist)


## O Ben indo de um ponto ao outro, com o martelo pendurado na mao.
func _ben_walks() -> void:
	var c: Carpenter = world.shipyard.carpenter
	var trunk := _torso(c.look)
	c.set_process(true)
	c._go(1)
	await wait(1.2)
	var inside := 0.0
	for i in 4:
		for j in 9:
			await get_tree().process_frame
			inside = maxf(inside, _depth(c._grip.fists.R, trunk))
		await _shoot("anda%d" % i, ["f", "l"], c.look.global_position, c.look.global_rotation.y)
	check(c._walking and inside <= 0.0, "andando, a mao com o martelo balanca livre (%.3f)" % inside)


## A mao direita de perto, de quatro lados.
func _near(name: String, c: Carpenter) -> void:
	var t := Transform3D(c.look.global_basis.orthonormalized(), c.look.global_position)
	var at := t.affine_inverse() * c._hammer.global_position
	var i := 0
	for from: Vector3 in [Vector3(-0.75, 0.1, 0), Vector3(-0.2, 0.15, 0.75), Vector3(-0.4, 0.6, 0.2), Vector3(-0.4, 0.1, -0.65)]:
		await photo("%s_mao%d" % [name, i], t * (at + from), t * at, 40.0)
		i += 1


## O Ben ouvindo alguem, martelo ao lado do corpo; e de noite, parado.
func _ben_listens() -> void:
	var c: Carpenter = world.shipyard.carpenter
	var trunk := _torso(c.look)
	c.set_process(true)
	await put(c.look.global_position + c.look.global_basis.x * 1.6 + Vector3.UP * 0.2)
	c.listen_to = player
	await wait(1.5)
	var inside := 0.0
	for i in 60:
		await get_tree().process_frame
		inside = maxf(inside, _depth(c._grip.fists.R, trunk))
	check(inside <= 0.0 and c._grip.reach_error < 0.02, "conversando, o Ben nao enfia a mao no corpo (%.3f, faltou %.3f)" % [inside, c._grip.reach_error])
	await _shoot("conversa", ["f", "l", "c"], c.look.global_position, c.look.global_rotation.y)
	await _near("conversa", c)
	c.listen_to = null
	await until(func() -> bool: return c._raised >= 1.0, 20.0)
	check(c._raised >= 1.0, "e volta a martelar")
	DayNight.hour = 22.0
	world.villagers.held["Ben Hale"] = true
	c.set_working(true)
	await wait(12.0)
	check(c._raised <= 0.0, "de noite nao martela")
	DayNight.hour = 9.0


## No lugar de trabalho de verdade: o martelo bate em alguma coisa?
func _on_the_job(who: String, plan: String) -> void:
	var v: Villager = world.villagers.all[who]
	world.villagers.held[who] = true
	v.settle(world.villagers.spot(who, plan, false))
	await put(v.position + Vector3(0, 0.1, 3.0))
	await wait(0.5)
	v._t = Carpenter.HIT
	await get_tree().process_frame
	v.set_process(false)
	v.visible = true
	v._use("martelar")
	v.look.process_mode = Node.PROCESS_MODE_INHERIT
	await _shoot("local_" + who.get_slice(" ", 0), ["f", "l", "c"], v.position, v.look.rotation.y)


## Quanto o punho (raio de 4 cm) entra no tronco, em metros; 0 = livre.
func _depth(p: Vector3, trunk: Dictionary) -> float:
	var band: Array = trunk.get(snappedf(p.y, 0.04), [])
	if band.is_empty():
		return 0.0
	var k := Vector2(p.x / (float(band[0]) + 0.04), p.z / (float(band[1]) + 0.04)).length()
	return maxf(0.0, (1.0 - k) * (float(band[1]) + 0.04))


## Contorno do tronco (sem bracos) em faixas de 4 cm, na pose de repouso: altura -> [meia largura, frente].
func _torso(look: ModularCharacter) -> Dictionary:
	var sk := look.skeleton
	var out_by := {}
	var node: MeshInstance3D = look._nodes["corpo"]
	var mesh: ArrayMesh = node.mesh
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		var fat: Array = []
		var k := node.find_blend_shape_by_name("robusto")
		if k >= 0:
			fat = mesh.surface_get_blend_shape_arrays(i)[k]
		for v in a[Mesh.ARRAY_VERTEX].size():
			var bone: int = a[Mesh.ARRAY_BONES][v * per]
			var label: String = node.skin.get_bind_name(bone) if node.skin.get_bind_name(bone) != "" else sk.get_bone_name(node.skin.get_bind_bone(bone))
			if not label in ["pelvis", "spine", "chest"]:
				continue
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][v]
			if fat:
				p = p.lerp(fat[Mesh.ARRAY_VERTEX][v], float(look.shape.robusto))
			var band: float = snappedf(p.y, 0.04)
			var was: Array = out_by.get(band, [0.0, 0.0])
			out_by[band] = [maxf(was[0], absf(p.x)), maxf(was[1], p.z)]
	return out_by
