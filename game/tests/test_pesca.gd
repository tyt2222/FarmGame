extends "res://tests/test.gd"
## Do pier: tira a vara, arremessa num cardume, fisga, puxa sem arrebentar e mostra o peixe. pesca/peixe: direto no peixe na mao;
## pesca/vulto: a sombra de cada especie; pesca/luta: o jeito de cada peixe e o bau; pesca/familia: todas as especies juntas;
## pesca/raro: os raros no cardume, na linha, na mao e na mochila;
## pesca/carrega: parado, andando e correndo com o peixe na mao; pesca/vara: a pegada de perto, parado, esperando e puxando para cada lado.


func run() -> void:
	var f = world.fishing
	var s = world.shore
	await put(s._pier * Vector3(0, 0.9, s.END - 0.5))
	await press("vara")
	check(f.state == f.S.READY, "Q tira a vara")
	await wait(0.6)
	var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
	await photo("vara", t * Vector3(0.9, 1.3, 1.3), t * Vector3(0, 0.75, 0.2), 40.0)
	await photo("vara_2", t * Vector3(-1.0, 1.2, 1.1), t * Vector3(0, 0.75, 0.2), 40.0)
	if "peixe" in args:
		world.camera.yaw = 180.0
		for id: String in ["espada", "atum", "sardinha", "palhaco", "robalo", "moreia", "bau"]:
			f._bob_at = s._pier * Vector3(0, 0, s.END + 3.0)
			f._spot = world.spots.spots[0]
			f._catch = f._choose(id)
			f._enter(f.S.LAND)
			await until(func() -> bool: return f.state == f.S.SHOW, 4.0)
			await _prize(f, id)
		return
	if "carrega" in args:
		await press("vara")
		await _carry()
		await key(KEY_F9)
		await wait(0.6)
		check(world.held.id == "atum" and world.held._lifts(), "F9 poe um atum grande na mao")
		var me := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
		await photo("f9", me * Vector3(1.0, 1.0, 2.0), me * Vector3(0, 1.0, 0), 50.0)
		return
	if "ergue" in args:
		await press("vara")
		await _raise()
		return
	if "vara" in args:
		await _rod(f, s)
		return
	if "familia" in args:
		await _family(s)
		return
	if "vulto" in args:
		await _shadows(f, s)
		return
	if "raro" in args:
		await _rares(f, s)
		return
	if "agua" in args:
		await _water(f, s)
		return
	if "luta" in args:
		await _fights(f, s)
		return
	# um cardume bem na frente do pier, para o teste nao depender do sorteio
	var spot: Dictionary = world.spots.spots[0]
	var goal: Vector3 = s._pier * Vector3(0, 0, s.END + 5.5)
	spot.merge({"pos": Vector2(goal.x, goal.z), "life": 60.0, "show": 1.0, "fish": 2, "wait": 0.0, "deep": false}, true)
	world.camera.yaw = 180.0   # olhando para o mar
	await wait(1.5)
	var e := InputEventMouseMotion.new()
	e.position = get_viewport().get_screen_transform() * (world.camera.unproject_position(Vector3(goal.x, -0.1, goal.z)) as Vector2)
	e.global_position = e.position
	Input.parse_input_event(e)
	await wait(0.2)
	check(Vector2(f._target.x - goal.x, f._target.z - goal.z).length() < 0.6, "a mira vai para o mouse (faltou %.1f m)" % Vector2(f._target.x - goal.x, f._target.z - goal.z).length())
	hold("pescar")
	await wait(0.6)
	hold("pescar", false)
	check(await until(func() -> bool: return f.state == f.S.WAIT, 4.0), "a boia cai na agua")
	check(not f._spot.is_empty(), "a boia cai no cardume mirado")
	check(await until(func() -> bool: return f.state == f.S.BITE, 20.0), "o peixe morde")
	hold("pescar")
	await until(func() -> bool: return f.state == f.S.FIGHT, 0.5)
	await photo("pesca")
	var frames := 60 * 60
	while f.state == f.S.FIGHT and frames > 0:
		frames -= 1
		if f.tension > 0.7:
			hold("pescar", false)
		elif f.tension < 0.3:
			hold("pescar")
		await get_tree().process_frame
	hold("pescar", false)
	check(await until(func() -> bool: return f.state == f.S.SHOW, 4.0), "o peixe vem para a mao")
	await _prize(f)
	await press("vara")
	check(f.state == f.S.AWAY, "Q guarda a vara")


func _prize(f: Fishing, tag := "") -> void:
	var turned: float = player.look.global_rotation.y
	await photo("peixe%s_1" % tag)
	await wait(1.3)
	await photo("peixe%s_2" % tag)
	check(absf(angle_difference(turned, player.look.global_rotation.y)) < 0.01, "ergue o peixe sem virar para a camera")
	check(not world.camera.current and (Bag.count() > 0 or f._catch.id == "bau"), "a camera vem ate ele e o peixe vai para a mochila")
	var look: Transform3D = player.look.global_transform
	await photo("mao_%s" % tag, look * Vector3(0.5, 1.4, 2.3), look * Vector3(0, 1.25, 0), 45.0)
	var fists: Dictionary = f._grip.fists
	if f._lifts():
		check(fists.L.y > 1.33 and fists.R.y > 1.33, "%s: acima da cabeca, com as duas maos (%.2f)" % [f._catch.id, fists.L.y])
	else:
		check(fists.L.y > 0.95 and fists.R.y < 0.95, "%s: pelo rabo, com uma mao so (%.2f)" % [f._catch.id, fists.L.y])
	await press("pescar")
	await until(func() -> bool: return f.state == f.S.READY, 4.0)
	await wait(0.4)
	await photo("peixe%s_volta" % tag)
	check(await until(func() -> bool: return world.camera.current, 2.0), "a camera volta")


## Cardume parado na frente do pier, com a boia nele.
func _school(f: Fishing, s, kind: String, deep := false, at := Vector3(0, 0, 5.0)) -> Vector3:
	var goal: Vector3 = s._pier * (at + Vector3(0, 0, s.END))
	world.spots.spots[0].merge({"pos": Vector2(goal.x, goal.z), "life": 90.0, "show": 1.0, "fish": 9, "radius": 1.9 if deep else 1.25, "wait": 0.0, "deep": deep, "kind": kind, "rare": ""}, true)
	f._to = Vector3(goal.x, f.sea_level.call(goal.x, goal.z), goal.z)
	f._bob_at = f._to
	f._from = f._to
	f._shown = 1.0
	f._thrown = true
	f._spot = world.spots.spots[0]
	f._spot.held = true
	return goal


func _shadows(f: Fishing, s) -> void:
	var far := _school(f, s, "robalo")
	for id: String in ["robalo", "espada"]:      # so o cardume
		_school(f, s, id, id == "espada")
		f._spot.held = false
		f._enter(f.S.READY)
		await wait(0.5)
		await photo("cardume_" + id, far + Vector3(0, 4.6, 1.0), far, 40.0)
	for id: String in ["sardinha", "robalo", "baiacu", "moreia", "atum", "espada", "bau"]:
		var goal := _school(f, s, id if id != "bau" else "pargo", id in ["atum", "espada"])
		f._enter(f.S.WAIT)
		f._plan_bite()
		f._catch = f._choose(id)
		f._nibbles.clear()
		f._bite_in = 6.0
		await wait(2.4)
		check(f.hooked.w > 0.4, "%s: o vulto ronda a boia (%.2f m)" % [id, f.hooked.w])
		await photo("vulto_" + id, goal + Vector3(0, 4.6, 1.0), goal, 40.0)
	f._enter(f.S.AWAY)


func _rares(f: Fishing, s) -> void:
	seed(3)
	var drawn := {}
	for i in 20000:
		var r := Fish.draw_rare()
		drawn[r] = drawn.get(r, 0) + 1
	print("   em 20000 cardumes: ", drawn)
	check(drawn.size() == 5 and drawn[""] > 17500 and drawn.ouro < drawn.gigante, "raros sao raros, e o de ouro mais ainda")
	Bag.restore({})
	for q: Array in [["sardinha", "gigante"], ["robalo", "mini"], ["atum", "ouro"], ["dourado", "gigante_ouro"]]:
		var id := "%s:%s" % q
		var deep: bool = Fish.kind(q[0]).open
		var goal := _school(f, s, q[0], deep)
		f._spot.rare = q[1]
		f._spot.held = false
		f._enter(f.S.READY)
		await wait(0.6)
		await photo("cardume_" + id.replace(":", "_"), goal + Vector3(0, 4.6, 1.0), goal, 40.0)
		f.hooked = Vector4.ZERO
		_school(f, s, q[0], deep)      # a linha de volta na agua
		f._spot.rare = q[1]
		f._enter(f.S.WAIT)
		f._plan_bite()
		check(f._catch.id == id and f.shade_id() == id, "%s: e ele que vem" % f._catch.name)
		var most: float = Fish.kind(q[0]).cm[1]
		check(q[1] == "ouro" or (f._catch.size > most if q[1] != "mini" else f._catch.size < Fish.kind(q[0]).cm[0]), "%d cm, fora do comum" % f._catch.size)
		f._nibbles.clear()
		f._bite_in = 6.0
		var lead: Vector3 = world.spots.leader(f._spot)
		check(Vector2(lead.x, lead.y).distance_to(Vector2(f.hooked.x, f.hooked.y)) < 0.05, "sai da roda, de onde estava")
		await wait(0.1)
		await photo("saiu_" + id.replace(":", "_"), goal + Vector3(0, 4.6, 1.0), goal, 40.0)
		check(world.spots.sizes()[0].z == 1.0, "e os outros ficam")
		await wait(2.4)
		await photo("vulto_" + id.replace(":", "_"), goal + Vector3(0, 4.6, 1.0), goal, 40.0)
		var plain := Fish.price(q[0], f._catch.kg / pow(Fish.kind(id).get("scale", 1.0), 3.0))
		check(Fish.price(id, f._catch.kg) > plain * 1.8, "vale mais: %d em vez de %d (%s)" % [Fish.price(id, f._catch.kg), plain, Fish.weigh(f._catch.kg)])
		f._enter(f.S.FIGHT)
		check(f._spot.rare == "", "fisgado, sai do cardume")
		var time := 0.0
		while f.state == f.S.FIGHT and time < 90.0:
			hold("pescar", f.tension < (0.62 if f._holding else 0.35) and not (f._mood == "age" and f._act in ["incha", "mergulha"]))
			f._mouse = f.pull_goal()
			time += get_process_delta_time()
			await get_tree().process_frame
		hold("pescar", false)
		check(f.state == f.S.LAND, "vem, em %.0f s" % time)
		await until(func() -> bool: return f.state == f.S.SHOW, 4.0)
		await wait(1.5)
		await photo("mao_" + id.replace(":", "_"))
		await press("pescar")
		await until(func() -> bool: return f.state == f.S.READY, 5.0)
	# um amigo levou o raro enquanto eu esperava
	_school(f, s, "robalo")
	f._spot.rare = "ouro"
	f._enter(f.S.WAIT)
	f._plan_bite()
	f._spot.rare = ""
	f._bite_in = 0.1
	await until(func() -> bool: return f.state == f.S.BITE, 2.0)
	check(Fish.rare(f._catch.id) == "", "levaram antes: vem um comum")
	await wait(0.2)
	f._enter(f.S.AWAY)
	Bag.add("pargo", 1.0)
	check(Bag.count("pargo") == 1 and Bag.rares() == 4, "cada raro no seu espaco, fora da conta dos pedidos")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Bag.store()))
	Bag.restore(kept)
	check(Bag.rares() == 4, "e volta do save")
	world.backpack.toggle()
	await wait(0.6)
	check(Items.icons.has("atum:ouro"), "com icone")
	await photo("mochila")
	world.backpack.toggle()
	Bag.sell()
	check(Bag.count() == 4, "vender todos guarda os raros")
	var id := str(Bag.slots[2].id)
	Bag.sell(2)
	check(Bag.count(id) == 0 and Bag.rares() == 3, "na mao, vende")


func _fights(f: Fishing, s) -> void:
	var runs := {}
	world.camera.yaw = 270.0
	var open := Vector3(8.0, 0, -0.5)      # ao lado do pier, longe da traineira
	_school(f, s, "robalo", false, open)
	f._enter(f.S.WAIT)
	f._plan_bite()
	f._bite_in = 9.0
	f._nibbles.clear()
	f._face(f._bob_at - player.look.global_position, 1.0, 50.0)
	await wait(3.0)
	await photo("linha")
	for id: String in ["sardinha", "robalo", "baiacu", "atum", "espada", "bau"]:
		_school(f, s, "sardinha", false, open)
		var coins := Bag.coins
		f._catch = f._choose(id)
		f._enter(f.S.FIGHT)
		var seen := false
		var shot := {}
		var time := 0.0
		while f.state == f.S.FIGHT and time < 60.0:
			var age: bool = f._mood == "age"
			var way: String = f._act
			hold("pescar", f.tension < (0.62 if f._holding else 0.35) and not (age and way in ["incha", "mergulha"]))
			var goal: Vector2 = f.pull_goal()
			f._mouse = goal
			if goal != Vector2.ZERO and age:
				var slant := absf(goal.x) > 0.3 and absf(goal.y) > 0.3
				runs[slant] = true
				if f._mood_t < 0.5 and not shot.has(slant):
					shot[slant] = true
					await photo("fuga_%s_%d" % [id, int(slant)])
			if age and not seen and f._mood_t < f.BURST[way] * 0.55:
				seen = true
				await photo("luta_" + id)
			time += get_process_delta_time()
			await get_tree().process_frame
		for a: String in ["pescar"]:
			hold(a, false)
		check(f.state == f.S.LAND, "%s: vem, em %.0f s" % [id, time])
		check(await until(func() -> bool: return f.state == f.S.SHOW, 4.0), "e chega na mao")
		await wait(1.6)
		await photo("fim_" + id)
		await press("pescar")
		await until(func() -> bool: return f.state == f.S.READY, 5.0)
		if id == "bau":
			check(Bag.coins > coins, "o bau da moedas (%d)" % (Bag.coins - coins))
		else:
			check(Bag.slots.any(func(x: Dictionary) -> bool: return x.get("id", "") == id), "na mochila")
	check(runs.has(true), "alguem fugiu na diagonal")
	# a camera gira no meio da fuga: o lado certo na tela muda junto
	_school(f, s, "sardinha", false, open)
	f._catch = f._choose("robalo")
	f._enter(f.S.FIGHT)
	f._run = f._on_ground(Vector2.RIGHT)
	check(f.pull_goal().distance_to(Vector2.LEFT) < 0.01, "foge para a direita: puxa para a esquerda")
	var move := InputEventMouseMotion.new()
	move.screen_relative = Vector2(-400, 0)
	f._mouse = Vector2.ZERO
	f._caught = true
	f._input(move)
	check(f._mouse.distance_to(Vector2.LEFT) < 0.01, "mouse para a esquerda inclina ate o fim")
	var fled: Vector3 = f._run      # o peixe pode sortear outra fuga enquanto a camera gira
	world.camera.yaw += 90.0
	await wait(1.0)
	f._run = fled
	var seen: Vector2 = f.pull_goal()
	check(absf(seen.x) < 0.2 and absf(seen.y) > 0.9, "camera girada um quarto: agora e para cima ou para baixo (%s)" % seen)
	f._enter(f.S.AWAY)


## Todas as especies e o bau, de lado, na frente do pier.
func _family(s) -> void:
	var at: Vector3 = s._pier * Vector3(0, 2.6, s.END + 2.0)
	var i := 0
	for id: String in Fish.ALL.map(func(x: Dictionary) -> String: return x.id) + ["bau"]:
		var m := FishModel.make_catch(id)
		world.add_child(m)
		var size := 0.62 / maxf(m.get_aabb().size.y, 0.5) if id != "bau" else 1.0
		if id == "bau":
			(m.get_node("tampa") as Node3D).rotation.x = -1.4
		var spin := Basis.IDENTITY if id == "bau" else FishModel.swim_basis(Vector3.LEFT)
		var spot := at + Vector3((i % 4 - 1.5) * 0.8, 1.0 - 0.45 * (i / 4), 0)
		m.global_transform = Transform3D(spin.scaled(Vector3.ONE * size), spot) * Transform3D(Basis.IDENTITY, -m.get_aabb().get_center())
		i += 1
	await photo("familia", at + Vector3(0, 0.75, 4.2), at + Vector3(0, 0.35, 0), 34.0)


func _rod(f: Fishing, s) -> void:
	await _shoulder(f)
	world.camera.yaw = 270.0
	var open := Vector3(8.0, 0, -0.5)
	for step: Array in [["pronta", f.S.READY, Vector2.ZERO], ["espera", f.S.WAIT, Vector2.ZERO], ["puxa", f.S.FIGHT, Vector2.ZERO], ["puxa_esquerda", f.S.FIGHT, Vector2.LEFT],
			["puxa_direita", f.S.FIGHT, Vector2.RIGHT], ["puxa_tras", f.S.FIGHT, Vector2.DOWN]]:
		_school(f, s, "robalo", false, open)
		f._thrown = step[1] != f.S.READY
		f._catch = f._choose("robalo")
		f._bite_in = 60.0
		f._nibbles.clear()
		f._enter(step[1])
		f._mood_t = 60.0
		f._face(f._bob_at - player.look.global_position, 1.0, 50.0)
		var frames := 90
		while frames > 0:
			frames -= 1
			f._mouse = step[2]
			await get_tree().process_frame
		var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
		var r: Vector3 = t.affine_inverse() * f._rod.global_position
		check(f._grip.reach_error < 0.02, "%s: a mao alcanca a vara (%.3f)" % [step[0], f._grip.reach_error])
		check(f._grip.wrist_bend.R < 1.0, "%s: o pulso nao quebra (%.2f)" % [step[0], f._grip.wrist_bend.R])
		await photo("mao_%s" % step[0], t * (r + Vector3(-0.55, 0.15, 0.45)), t * r, 38.0)
		await photo("dentro_%s" % step[0], t * (r + Vector3(0.35, 0.35, 0.65)), t * r, 38.0)
		await photo("lado_%s" % step[0], t * Vector3(-2.2, 1.2, 1.2), t * Vector3(0, 0.85, 0.2), 42.0)
		await photo("frente_%s" % step[0], t * Vector3(0.7, 1.2, 2.5), t * Vector3(0, 0.85, 0.2), 42.0)
		if step[1] == f.S.FIGHT:
			await photo("corpo_%s" % step[0], t * Vector3(0.3, 1.9, -2.9), t * Vector3(0, 0.95, 0.3), 45.0)


## A vara no ombro, parado, andando e correndo: encosta nele e a mao balanca com o passo.
func _shoulder(f: Fishing) -> void:
	f._enter(f.S.READY)
	player.set_physics_process(false)
	player.set_process(false)
	for pace: String in ["parado", "andar", "correr"]:
		player.look.play(pace, 1.0, 0.0)
		await wait(0.6)
		var low := INF
		var high := -INF
		var wrist := 0.0
		for i in 60:
			await get_tree().process_frame
			low = minf(low, f._grip.fists.R.y)
			high = maxf(high, f._grip.fists.R.y)
			wrist = maxf(wrist, f._grip.wrist_bend.R)
			if i in [5, 12, 19, 26]:
				var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
				await photo("ombro_%s%d_l" % [pace, i], t * Vector3(-2.0, 1.4, 0.9), t * Vector3(0, 0.95, 0), 42.0)
				await photo("ombro_%s%d_f" % [pace, i], t * Vector3(0.4, 1.3, 2.3), t * Vector3(0, 0.95, 0), 42.0)
				await photo("ombro_%s%d_c" % [pace, i], t * Vector3(-0.9, 1.8, -1.9), t * Vector3(0, 0.95, 0), 42.0)
		check((high - low > 0.02) == (pace != "parado") and f._grip.reach_error < 0.02 and wrist < 1.0, "%s com a vara no ombro: a mao balanca %.3f, faltou %.3f, pulso %.2f" % [pace, high - low, f._grip.reach_error, wrist])
	player.set_physics_process(true)
	player.set_process(true)


## pesca/ergue --fotos: os bracos de perto, erguendo o peixe grande, com e sem manga, parado e correndo.
func _raise() -> void:
	player.set_physics_process(false)
	player.set_process(false)
	var held := HeldFish.new()
	held.look = player.look
	player.look.add_child(held)
	held.hold("atum", 60.0)
	var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
	for top: String in ["", "faixa", "regata", "camiseta", "gola_botao", "sueter"]:
		var parts := {"cabelo": {"id": "curto"}, "baixo": {"id": "macacao" if top == "camiseta" else "short"}}
		if top != "":
			parts.cima = {"id": top}
		player.look.apply_config({"parts": parts, "colors": {"pele": "#f2c39b"}, "shape": {"feminino": 1.0}})
		for pace: String in ["parado", "correr"]:
			player.look.play(pace, 1.0, 0.0)
			await wait(0.4)
			for side: int in [0, 60, 120, 180]:
				var eye := Vector3(0, 1.1, 0) + Vector3(sin(deg_to_rad(side)), 0.05, cos(deg_to_rad(side))) * 1.7
				await photo("%s_%s_%d" % [top if top != "" else "pele", pace, side], t * eye, t * Vector3(0, 1.08, 0), 38.0)
	check(held._grip.reach_error < 0.02, "as duas maos no peixe")
	held.hold("")
	held._grip.queue_free()
	held.queue_free()


## Com o peixe da mochila na mao: as maos nao largam o peixe nem viram no meio do passo.
func _carry() -> void:
	var held := HeldFish.new()
	held.look = player.look
	player.look.add_child(held)
	player.set_physics_process(false)
	player.set_process(false)
	for id: String in ["sardinha", "robalo", "baiacu", "atum", "garoupa", "moreia", "dourado", "espada"]:
		held.hold(id)
		await wait(0.4)
		for pace: Array in [["parado", 1.0], ["andar", 1.0], ["correr", 1.0]]:
			player.look.play(pace[0], pace[1], 0.0)
			var last := {}
			var turn := 0.0
			var miss := 0.0
			for i in 40:
				await get_tree().process_frame
				miss = maxf(miss, held._grip.reach_error)
				for side: String in ["L", "R"] if held._lifts() else ["R"]:
					var now: Quaternion = held._grip.turned[side]
					turn = maxf(turn, now.angle_to(last.get(side, now)))
					last[side] = now
				if i in [10, 25] and pace[0] != "parado" or i == 10:
					var t: Transform3D = Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
					var c := Vector3(0, 1.35, 0.1) if held._lifts() else Vector3(-0.3, 0.85, 0.15)
					await photo("%s_%s%d" % [id, pace[0], i], t * (c + Vector3(-0.5, 0.05, 1.7) * (1.0 if held._lifts() else 0.7)), t * c, 50.0)
			check(miss < 0.02 and turn < 0.5, "%s, %s: a mao fica no peixe (faltou %.3f, girou %.2f num quadro)" % [id, pace[0], miss, turn])
	held.hold("")
	held._grip.queue_free()
	held.queue_free()
	player.set_physics_process(true)
	player.set_process(true)


## pesca/agua --fotos: de perto, a espuma e os respingos da briga, a linha no limite e o peixe saindo do mar.
func _water(f: Fishing, s) -> void:
	world.camera.yaw = 270.0
	_school(f, s, "sardinha", false, Vector3(8.0, 0, -0.5))
	f._catch = f._choose("atum")
	f._enter(f.S.FIGHT)
	await wait(0.6)
	var near := func(name: String) -> void:
		var at: Vector3 = f._bob_at
		await photo(name, at + Vector3(2.0, 2.2, 2.6), at, 45.0)
	var peak := 0.0
	for i in 4:
		f._mood = "age"
		f._act = "corre"
		f._mood_t = 5.0
		f._run = f._flight(false)
		f.tension = 0.95 if i % 2 else 0.4
		f._over = 0.0
		f._dist = 7.0
		await wait(0.5)
		peak = maxf(peak, f.thrash)
		await near.call("briga_%d" % i)
	check(peak > 0.8, "na arrancada ele bate na agua (%.2f)" % peak)
	f._mood = "cansou"
	f._mood_t = 5.0
	f._run = Vector3.ZERO
	f._dist = 6.0
	await wait(1.5)
	check(f.thrash < 0.3, "cansado, sossega (%.2f)" % f.thrash)
	await near.call("cansado")
	var out_: Vector3 = f._bob_at
	f._enter(f.S.LAND)
	for i in 4:
		await wait(0.02)
		await photo("sai_%d" % i, out_ + Vector3(2.4, 2.0, 3.0), out_ + Vector3(0, 0.6, 0), 50.0)
	await until(func() -> bool: return f.state == f.S.SHOW, 4.0)
	check(f.thrash == 0.0 and f.hooked.w == 0.0, "a espuma acaba quando ele sai")
	await wait(0.4)
	var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
	await photo("pinga", t * Vector3(0.6, 1.5, 2.6), t * Vector3(0, 1.1, 0), 45.0)
	await wait(1.2)
	check(f.find_children("*", "Splash", true, false).is_empty(), "os respingos somem")
