extends "res://tests/test.gd"
## Do pier: pega o gancho na barra, joga perto de uma tora e de uma caixa, puxa e guarda a madeira na mochila; a madeira nao se vende
## com os peixes e volta do save; no barco a remo troca pela vara sem sentar. gancho/boia: cada peca na agua, de perto.


func run() -> void:
	var h: Hook = world.hook
	var w: Flotsam = world.flotsam
	var s = world.shore
	await put(world.shore._pier * Vector3(0, 0.9, world.shore.END - 0.5))
	await wait(4.0)
	var many := func() -> int: return w.items.filter(func(i: Dictionary) -> bool: return i.node != null).size()
	check(many.call() == 0, "do pier nao se ve tralha no mar")
	var berth: Vector3 = world.ship.global_position
	check(w.to_shore.call(berth.x, berth.z) < Flotsam.OUT_AT - 3.0, "nem do barco atracado (%.0f m da beira)" % w.to_shore.call(berth.x, berth.z))
	await photo("mar")
	var real := w.player
	var ghost := Node3D.new()      # como se o jogador estivesse no mar alto
	add_child(ghost)
	var off := Vector2.from_angle(PI * 0.5)
	var far := 20.0
	while w.to_shore.call(off.x * far, off.y * far) < 60.0:
		far += 1.0
	ghost.position = Vector3(off.x * far, 0, off.y * far)
	w.player = ghost
	await wait(8.0)
	var afloat := w.items.filter(func(i: Dictionary) -> bool: return i.node != null)
	check(afloat.size() >= 4 and afloat.size() <= Flotsam.COUNT, "de barco ha madeira em volta (%d)" % afloat.size())
	check(afloat.all(func(i: Dictionary) -> bool: return w.to_shore.call(i.pos.x, i.pos.y) > Flotsam.AWAY - 0.5), "longe da praia")
	check(afloat.all(func(i: Dictionary) -> bool: return afloat.all(func(o: Dictionary) -> bool: return is_same(i, o) or i.pos.distance_to(o.pos) > Flotsam.APART - 3.0)), "e nunca amontoada")
	w.player = real
	await wait(2.5)
	check(many.call() == 0, "voltando para terra, some")
	world.camera.yaw = 270.0      # para o lado do pier, longe da traineira
	var kinds := Flotsam.KINDS.keys()
	var at := func(x: float, z: float) -> Vector2:
		var p: Vector3 = s._pier * Vector3(z, 0, s.END - 0.5 + x)
		return Vector2(p.x, p.z)
	if "boia" in args:
		for i in kinds.size():
			w.pin(kinds[i], at.call(-2.0 + 2.0 * (i % 3), 4.0 + 2.0 * (i / 3)))
		await wait(3.0)
		var c: Vector3 = s._pier * Vector3(5.0, 0, s.END - 0.5)
		await photo("boia", c + Vector3(0, 3.0, -4.5), c, 45.0)
		await photo("boia_2", c + Vector3(3.0, 1.0, 3.0), c, 45.0)
		return
	await key(KEY_2)
	await _steady(h)
	await key(KEY_2)
	w.pin("tora", at.call(0.3, 7.9))
	w.pin("caixote", at.call(-0.2, 5.4))
	w.pin("tabuas", at.call(3.6, 6.0))
	await wait(2.0)
	await key(KEY_2)
	check(h.state == h.S.READY, "2 tira o gancho")
	await wait(0.6)
	await photo("a_mao")
	await _close("a_perto")
	await wait(0.4)      # a camera do jogo volta
	var goal: Vector3 = s._pier * Vector3(8.6, 0, s.END - 0.4)
	var e := InputEventMouseMotion.new()
	e.position = get_viewport().get_screen_transform() * (world.camera.unproject_position(Vector3(goal.x, -0.1, goal.z)) as Vector2)
	e.global_position = e.position
	Input.parse_input_event(e)
	await wait(0.2)
	if DisplayServer.get_name() == "headless":
		check(Vector2(h._target.x - goal.x, h._target.z - goal.z).length() < 0.6, "a mira vai para o mouse")
	else:      # na janela escondida das fotos o mouse nao vale: mira direto
		h._aim = (goal - player.look.global_position).slide(Vector3.UP).normalized()
		h._target = Vector3(goal.x, player.look.global_position.y, goal.z)
	hold("pescar")
	await wait(0.5)
	await _close("b_gira")
	hold("pescar", false)
	await wait(0.45)
	check(_belly(h) < 0.16, "voando, a corda vai quase reta (%.2f m)" % _belly(h))
	await photo("c_voa")
	await _side("c_lado")
	check(await until(func() -> bool: return h.state == h.S.OUT, 4.0), "o gancho cai na agua")
	await wait(0.4)
	var stay := h._at
	await wait(0.5)
	check(_belly(h) < 0.27 and _dry(h), "na agua, pouca folga e nada debaixo dela (%.2f m)" % _belly(h))
	await _side("d_solta")
	check(Vector2(h._at.x - stay.x, h._at.z - stay.z).length() < 0.1, "sem segurar, fica onde caiu")
	hold("pescar")
	check(await until(func() -> bool: return h._stuck.size() == 2, 8.0), "a tora e a caixa grudam")
	check(_belly(h) < 0.10 and _dry(h), "puxando, esticada (%.2f m)" % _belly(h))
	await photo("d_puxa")
	await _side("d_lado")
	check(await until(func() -> bool: return h.state == h.S.HOME, 8.0), "chega perto de quem puxa")
	await wait(0.3)
	await photo("e_vem")
	check(await until(func() -> bool: return h.state == h.S.READY, 4.0), "tudo vai para a mochila")
	hold("pescar", false)
	await photo("f_ganhou")
	for id: String in Items.ids():
		check(Items.exists(id) and Items.get_info(id).id == id and Items.get_info(id).type in ["peixe", "recurso", "missao", "ferramenta"] and Items.name_of(id) != "" and Items.icons.has(id), "catalogo: %s tem nome e icone" % id)
	check(not Items.exists("bau") and not Items.exists("nada"), "e o que nao se carrega nao esta nele")
	var wood := Bag.stuff("madeira")
	check(wood >= 3 and Bag.coins >= 5, "madeira e moedas (%d e %d)" % [wood, Bag.coins])
	check(not w.pinned("tabuas").is_empty() and not w.pinned("tabuas").held, "o que nao foi tocado fica na agua")
	# mochila
	Bag.add("robalo", 1.0)
	Bag.sell()
	check(Bag.count() == 0 and Bag.stuff("madeira") == wood, "vender os peixes nao leva a madeira")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Bag.store()))
	Bag.restore(kept)
	check(Bag.stuff("madeira") == wood, "a madeira volta do save")
	Bag.restore({"ferramentas": ["vara", "gancho"], "espacos": [{}, {"id": "robalo", "kgs": [1.0]}, {"id": "atum", "kgs": [9.0]}]})
	check(Bag.slots[1].is_empty() and Bag.count("robalo") == 1 and Bag.count("atum") == 1, "save antigo: o peixe sai do lugar do gancho")
	check(not Bag.spend("madeira", 1), "nao gasta o que nao tem")
	Bag.stow("madeira", 5)
	check(Bag.spend("madeira", 5) and Bag.stuff("madeira") == 0, "gasta a madeira")
	Bag.stow("madeira", 12)
	world.backpack.toggle()
	await wait(0.4)
	await photo("g_mochila")
	world.backpack.toggle()
	# do conves da traineira, por cima da amurada
	var ship: Trawler = world.ship
	await put(ship.global_transform * Vector3(0, Trawler.DECK + 0.1, 2.0))
	var side := ship.global_basis.x.normalized() * (1.0 if world.terrain.shore(ship.global_position.x + ship.global_basis.x.x * 8.0, ship.global_position.z + ship.global_basis.x.z * 8.0) < world.terrain.shore(ship.global_position.x, ship.global_position.z) else -1.0)
	var out: Vector3 = player.global_position + side * 7.0
	w.pin("barril", Vector2(out.x, out.z))
	await wait(2.0)
	h._enter(h.S.READY)
	h._aim = side
	h._target = out
	h._enter(h.S.CAST)
	check(await until(func() -> bool: return h.state == h.S.OUT, 4.0), "joga do conves")
	hold("pescar")
	check(await until(func() -> bool: return h._stuck.size() == 1, 6.0), "o barril gruda")
	var t: Vector3 = player.look.global_position + Vector3(0, 1.0, 0)
	await photo("i_conves", t + side * 3.0 + side.cross(Vector3.UP) * 5.0 + Vector3.UP * 1.6, t + side * 2.6 - Vector3.UP * 0.6, 50.0)
	check(await until(func() -> bool: return h.state == h.S.READY, 8.0) and Bag.stuff("madeira") == 13, "e vem para bordo")
	hold("pescar", false)
	# Q troca e guarda
	await press("vara")
	check(h.state == h.S.AWAY and world.fishing.state == Fishing.S.AWAY, "Q guarda o gancho")
	# no barco a remo
	world.use_rowboat(true)
	await put(world.boat.side_point(world._boarding_side()) + Vector3.UP * 0.1)
	await press("barco")
	await until(func() -> bool: return player.boat != null and not player.busy, 6.0)
	await key(KEY_2)
	check(await until(func() -> bool: return h.state == h.S.READY, 6.0), "no barco, fica em pe com o gancho")
	await key(KEY_1)
	check(world.fishing.state == Fishing.S.READY and h.state == h.S.AWAY and player.standing, "troca pela vara sem sentar")
	await key(KEY_2)
	check(h.state == h.S.READY and world.fishing.state == Fishing.S.AWAY, "e de volta")
	await wait(0.5)
	await photo("h_barco")
	await key(KEY_2)
	check(await until(func() -> bool: return h.state == h.S.AWAY and not player.standing, 6.0), "guarda e senta")


## Na mao, parado, andando e correndo: o gancho balanca sem tremer e nao desgruda do punho.
func _steady(h: Hook) -> void:
	player.set_physics_process(false)
	var fist := [Vector3.ZERO]
	h._grip.held = func(side: String, _firm: Transform3D, now: Transform3D) -> void:
		if side == "R":
			fist[0] = now.origin
	for gait: String in ["parado", "andar", "correr"]:
		player.look.play(gait, 1.0, 0.0)
		await wait(1.0)
		var was: Array[Vector3] = []
		var shake := 0.0
		var swing := 0.0
		var gaps := Vector2(9.0, 0.0)
		for i in 120:
			await get_tree().process_frame
			var inv: Transform3D = player.look.get_global_transform_interpolated().affine_inverse()
			var gap := (fist[0] as Vector3).distance_to(h._mesh.global_transform * Vector3(0, h.HANG, 0))
			gaps = Vector2(minf(gaps.x, gap), maxf(gaps.y, gap))
			was.append(inv * (h._mesh.global_transform * Vector3(0, -0.3, 0)) - inv * h._mesh.global_position)
			if i > 1:
				swing = maxf(swing, was[i].distance_to(was[0]))
				shake = maxf(shake, (was[i] - 2.0 * was[i - 1] + was[i - 2]).length())
		check(shake < 0.004 and swing > (0.01 if gait == "parado" else 0.05) and gaps.y - gaps.x < 0.03, "na mao, %s: balanca %.0f mm, treme %.1f mm, desgruda %.1f mm" % [gait, swing * 1000.0, shake * 1000.0, (gaps.y - gaps.x) * 1000.0])
	h._grip.held = Callable()
	player.look.play("parado")
	player.set_physics_process(true)


func _side(tag: String) -> void:      # a corda inteira, vista de lado
	var p: Vector3 = player.look.global_position
	var mid: Vector3 = (p + world.hook._at) * 0.5
	await photo(tag, mid + Vector3(-1.0, 2.2, -6.0), mid + Vector3.UP * 0.3, 50.0)


func _close(tag: String) -> void:
	var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
	await photo(tag, t * Vector3(-1.5, 1.4, 1.7), t * Vector3(0, 0.75, 0.15), 45.0)


## Quanto a corda se afasta da linha reta entre a mao e o gancho.
func _belly(h: Hook) -> float:
	var worst := 0.0
	for p in h._line:
		worst = maxf(worst, p.distance_to(Geometry3D.get_closest_point_to_segment(p, h._line[0], h._line[-1])))
	return worst


func _dry(h: Hook) -> bool:
	return h._line.all(func(p: Vector3) -> bool: return p.y > world.sea.level(p.x, p.z) - 0.02)
