extends "res://tests/test.gd"
## O mapa (M): abrir, marcar um lugar, tirar, fechar, guardar no save.


func run() -> void:
	var c: Chart = world.chart
	await put(world.shore._pier * Vector3(0.0, 0.6, 2.0))
	var draws := DisplayServer.get_name() != "headless"      # sem --fotos nada e desenhado
	check(not draws or await until(func() -> bool: return c._shots >= 2, 3.0), "a ilha foi fotografada")
	await key(KEY_M)
	await wait(0.25)
	await photo("a_abrindo")
	await wait(0.8)
	check(c.open and world.camera.first == 1.0 and not player.look.visible and not world._screen.visible, "M abre, nos olhos do personagem")
	var known := Chart.seen.count(1)
	check(known > 20 and known < Chart.seen.size() / 2, "so com o que ja foi visto (%d de %d)" % [known, Chart.seen.size()])
	await photo("b_pouco")
	var goal := Vector2(-70.0, 52.0)
	for i in 2:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = c.get_viewport().get_screen_transform() * c.on_screen(goal)
		e.global_position = e.position
		Input.parse_input_event(e)
		await wait(0.2)
		if i == 0:
			check(Chart.mark.distance_to(goal) < 2.0, "um clique poe a bandeira %s" % Chart.mark)
	check(not Chart.mark.is_finite(), "outro clique tira")
	Chart.mark = goal
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Chart.store()))
	Chart.restore({})
	check(Chart.seen.count(1) == 0 and not Chart.mark.is_finite(), "jogo novo: mapa em branco")
	Chart.restore(kept)
	check(Chart.seen.count(1) == known and Chart.mark.distance_to(goal) < 0.01, "e volta do save")
	Chart.seen.fill(1)
	Chart._fresh = true
	await wait(0.2)
	await photo("c_inteiro")
	if draws:
		c._sheet.get_texture().get_image().save_png(out + "/folha.png")
	var at: Vector3 = player.position
	hold("cima")
	await wait(0.5)
	hold("cima", false)
	check(player.position.distance_to(at) < 0.05, "lendo, nao sai do lugar")
	await key(KEY_M)
	await wait(0.9)
	check(not c.visible and player.look.visible and world._screen.visible and not player.rooted, "M guarda")
	await photo("d_fechado")
	hold("cima")
	await wait(0.6)
	hold("cima", false)
	check(player.position.distance_to(at) > 0.5, "e volta a andar")
	var b: Backpack = world.backpack
	for bag: bool in [false, true]:
		if bag:
			b.toggle()
			await wait(0.3)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = b.get_viewport().get_screen_transform() * b._chart_button().get_center()
		e.global_position = e.position
		Input.parse_input_event(e)
		await wait(1.0)
		check(c.open and not b.open and Chart.mark.distance_to(goal) < 0.01, "clicar no mapa dobrado abre%s, sem por bandeira" % (", e fecha a mochila" if bag else ""))
		await key(KEY_ESCAPE)
		await wait(0.8)
		check(not c.visible and not player.rooted, "Esc tambem guarda")
