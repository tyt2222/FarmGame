extends "res://tests/test.gd"
## Do pier: tira a vara, arremessa num cardume, fisga, puxa sem arrebentar e mostra o peixe.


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
	await wait(1.0)
	await photo("peixe")
	await press("pescar")
	await until(func() -> bool: return f.state == f.S.READY, 4.0)
	await press("vara")
	check(f.state == f.S.AWAY, "Q guarda a vara")
