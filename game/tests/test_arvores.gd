extends "res://tests/test.gd"
## Arvores da ilha (Flora.TREES): cada uma longe da trilha e dos predios, e o tronco segura quem anda. Com --fotos, cada uma no lugar dela, de longe
## e do alto. "arvores/especies": as quatro especies (com o pinheiro, guardado para depois) numa praia aberta, de perto, por baixo e a versao de longe.


func run() -> void:
	if not args.is_empty() and args[0] == "especies":
		await _kinds()
		return
	if not args.is_empty() and args[0].begins_with("pisca"):
		await _blinks()
		return
	if not args.is_empty() and args[0] == "folhas":
		await _leaves()
		return
	for i in Flora.TREES.size():
		var d: Array = Flora.TREES[i]
		var p: Vector2 = d[0]
		var free := 99.0
		for r: float in [0.0, 0.6, 1.2, 1.8, 2.4]:
			for k in 16:
				var q := p + Vector2.from_angle(k * TAU / 16.0) * r
				if world.flora.keep_out.call(q) or (r < 1.3 and world.flora.trail.call(q.x, q.y) > 0.05):
					free = minf(free, r)
		check(free > 2.4, "%s %d em %s: livre em volta (%.1f)" % [d[1], i, p, free])
		var y: float = world.height(p.x, p.y)
		await photo("%02d_%s_a" % [i, d[1]], Vector3(p.x - 4.0, y + 6.5, p.y + 8.5), Vector3(p.x, y + 1.7, p.y), 45.0)
	var t: Vector2 = Flora.TREES[4][0]
	await put(Vector3(t.x, world.height(t.x, t.y + 2.0) + 0.1, t.y + 2.0))
	await walk(Vector3(t.x, 0, t.y - 2.0), Callable(), 2.0)
	check(Vector2(player.position.x, player.position.z).distance_to(t) > 0.45, "o tronco segura quem anda")
	await photo("ilha_norte", Vector3(1, 24, -52), Vector3(1, 0, -16), 50.0)
	await photo("ilha_sul", Vector3(-2, 26, 46), Vector3(1, 0, 6), 50.0)


func _kinds() -> void:
	var model: Node3D = load("res://assets/trees.glb").instantiate()
	var out_ := Vector2.from_angle(deg_to_rad(19.0))
	var spot: Vector2 = out_ * (world.shore.beach(out_) - 6.5)
	var at := Vector3(spot.x, world.height(spot.x, spot.y), spot.y)
	var b := Basis(Vector3.UP, atan2(-out_.x, -out_.y))      # +Z para dentro da ilha, de onde se fotografa
	await put(at + b * Vector3(1.5, 0.2, 1.6))
	for kind: String in ["amendoeira", "flamboyant", "mangueira", "pinheiro"]:
		var m := MeshInstance3D.new()
		m.mesh = (model.find_child(kind) as MeshInstance3D).mesh
		m.material_override = world.flora._material("arvore_" + kind, 0.14, 1.0)
		m.position = at
		world.add_child(m)
		check(m.mesh.get_aabb().size.y > 3.0, "%s existe" % kind)
		await photo(kind + "_a", at + b * Vector3(-3.4, 2.7, 9.0), at + Vector3.UP * 2.45, 40.0)
		await photo(kind + "_b", at + b * Vector3(-7.0, 7.5, 7.5), at + Vector3.UP * 1.9, 38.0)
		await photo(kind + "_c", at + b * Vector3(-1.6, 1.3, 3.6), at + Vector3.UP * 2.7, 50.0)
		m.mesh = (model.find_child(kind + "_longe") as MeshInstance3D).mesh
		await photo(kind + "_d", at + b * Vector3(-7.0, 7.5, 7.5), at + Vector3.UP * 1.9, 38.0)
		m.queue_free()
	model.free()


## arvores/pisca --fotos: a camera se afasta devagar e depois da a volta numa arvore. O desenho muda aos poucos de um quadro para o outro; um
## salto e troca de modelo ou de sombra aparecendo. So a arvore fica na cena. "arvores/pisca_seco" mede a troca de uma vez, para comparar.
func _blinks() -> void:
	world.day.running = false
	for c: Node in [world.weather, world.villagers]:
		c.process_mode = PROCESS_MODE_DISABLED
	await wait(0.5)
	var d: Array = Flora.TREES[4]
	var at := Vector3(d[0].x, world.height(d[0].x, d[0].y) + 2.4, d[0].y)
	player.set_physics_process(false)
	player.global_position = at + Vector3(25, -2.3, 0)      # de lado: atras da arvore, ela ficaria transparente
	var paths := {
		"afastando": func(k: float) -> Vector3: return at + Vector3(0.1, 0.45, -0.9).normalized() * lerpf(14.0, 32.0, k),
		"girando": func(k: float) -> Vector3: return at + Vector3(0, 6, 0) + Vector3.BACK.rotated(Vector3.UP, k * 0.7) * 11.0,
		"parada": func(_k: float) -> Vector3: return at + Vector3(2, 5, 10),
	}
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.make_current()
	var tree: MeshInstance3D = world.flora._crowns[Flora.PALMS.size() + 4]
	for n: Node in world.get_children() + world.flora.get_children():
		if n is Node3D and not n in [world.flora, world.terrain.ground, world.day, tree] and not n is Light3D and not n is Camera3D:
			n.visible = false
	for l: Dictionary in world.flora._leaves:
		l.wait = 1000.0
	if args[0] == "pisca_seco":
		var parts: Array = [tree] + tree.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D)
		for m: MeshInstance3D in parts:
			m.set_instance_shader_parameter("swap", 0.0)
		parts[0].visibility_range_end = 24.0
		parts[1].visibility_range_end = 24.0
		parts[2].visibility_range_begin = 24.0
		parts[2].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for name: String in paths:
		var before: PackedByteArray = []
		var jumps: Array[float] = []
		for i in 150:
			var from: Vector3 = paths[name].call(i / 150.0)
			_cam.look_at_from_position(from, at, Vector3.UP)
			_cam.fov = rad_to_deg(2.0 * atan(3.4 / from.distance_to(at)))      # a arvore sempre do mesmo tamanho na tela
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_L8)
			shot.resize(160, 90, Image.INTERPOLATE_BILINEAR)
			var now := shot.get_data()
			if not before.is_empty():
				var sum := 0.0
				for p in range(0, now.size()):
					sum += absf(now[p] - before[p])
				jumps.append(sum / now.size())
			before = now
		await photo(name, _cam.position, at, _cam.fov)
		_cam.make_current()
		# cada quadro contra os vizinhos: de perto a imagem inteira muda mais, e isso nao e salto
		var worst := 0.0
		var where := 0
		var seen: Array[String] = []
		for q in jumps.size():
			var beside := jumps.slice(maxi(q - 5, 0), q + 6)
			beside.sort()
			var over: float = jumps[q] - beside[beside.size() / 2]
			if over > 0.3:
				seen.append("%d: +%.2f" % [q, over])
			if over > worst:
				worst = over
				where = q
		print("SALTOS ", name, " ", seen)
		check(worst < 0.6, "%s: o maior salto passa %.2f dos quadros vizinhos (quadro %d)" % [name, worst, where])


## arvores/folhas --fotos: as folhas caindo em volta de cada especie, em varios momentos, e as pousadas de perto.
func _leaves() -> void:
	var f: Flora = world.flora
	for i: int in [0, 4, 5]:
		var d: Array = Flora.TREES[i]
		var at := Vector3(d[0].x, world.height(d[0].x, d[0].y), d[0].y)
		await put(at + Vector3(1.4, 0.1, 2.4))
		for l: Dictionary in f._leaves:
			l.node.visible = false
			l.wait = randf() * 3.0
		await wait(3.5)
		await photo("%s_cai" % d[1], at + Vector3(1.0, 2.0, 6.5), at + Vector3(0, 1.6, 0), 45.0)
		await wait(7.0)
		await photo("%s_chao" % d[1], at + Vector3(1.0, 2.0, 5.0), at + Vector3(0.3, 0.1, 0.6), 50.0)
	var all: Array = f._leaves.filter(func(l: Dictionary) -> bool: return l.node.visible)
	check(all.size() >= 2 and all.size() <= 14, "poucas folhas no ar e no chao (%d)" % all.size())
	# a queda de muitas folhas de cada arvore, quadro a quadro, contra tronco, galhos e raizes
	var one := {"node": MeshInstance3D.new(), "wait": 0.0}
	for i: int in [0, Flora.PALMS.size(), Flora.PALMS.size() + 4, Flora.PALMS.size() + 5]:
		var tree: MeshInstance3D = f._crowns[i]
		var loose := 0
		var bad := 0
		var went := 0
		var tries := 0
		var slow := 0.0
		for k in 40:
			f._pick_leaf(one, tree)
			one.trial = null
			loose += int(f._rehearse(one, 2000, 0.12) < 0)
			one.node.visible = false
			for again in 2000:
				var began := Time.get_ticks_usec()
				f._let_go(one, tree)
				slow = maxf(slow, (Time.get_ticks_usec() - began) / 1000.0)
				tries += 1
				if one.node.visible:
					break
			if one.node.visible:
				went += 1
				bad += int(f._rehearse(one, 2000, 0.12) < 0)
		check(bad == 0 and went >= 30, "%s: %d de %d folhas batem na madeira (sem escolher o caminho, %d de 40); %d quadros de ensaio, o mais lento %.1f ms" % [tree.get_meta("prop"), bad, went, loose, tries, slow])
	one.node.free()
	check(all.all(func(l: Dictionary) -> bool: return l.node.position.y > world.height(l.node.position.x, l.node.position.z) - 0.1), "nenhuma atravessa o chao")
