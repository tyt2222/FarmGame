extends "res://tests/test.gd"
## O conserto do casco e do quarto com o Ben (pago de dia, pronto depois de dormir com o barco no pier), as pinturas,
## que trocam na hora, os moveis e o modo de arrumar o quarto. reforma/quarto: ja com tudo consertado.


func run() -> void:
	var c: Chat = world.chat
	var s: Trawler = world.ship
	Refit.restore({})
	Furniture.restore({})
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	if "quarto" in args:
		Refit.done = {"casco": true, "quarto": true}
		world.skipper._furnish()
		await _room(c)
		return
	check(s.rust == 1.0, "o barco comeca enferrujado")
	await _ben(c)
	check(c.choices.options.size() == 6 and not c.choices.options[0].on and not c.choices.options[2].on and not c.choices.options[3].on, "sem moedas nao conserta, e sem conserto nao pinta")
	await photo("a_sem_moedas")
	c.choices.picked.emit(5)
	await wait(0.3)
	check(not c.talking and not player.rooted, "ate logo encerra")
	await key(KEY_F7)
	await key(KEY_F7)
	check(Bag.coins == 1000, "F7 da moedas para testar")
	await _ben(c)
	await press("acenar")
	check(Bag.coins == 550 and Refit.orders == ["casco"] and s.rust == 1.0, "pagou o casco, que so fica pronto depois")
	await wait(0.6)
	check(not c.choices.options[0].on and c.choices._at == 1, "nao paga duas vezes")
	await photo("b_pago")
	await press("acenar")
	check(Bag.coins == 250 and Refit.orders.size() == 2, "pagou o quarto")
	await wait(0.6)
	check(not c.choices.options[2].on, "pintura so com tudo pronto")
	c._end()
	# longe da cidade o Ben nao trabalha
	var home := s.position
	var tied := s.tied
	s.moor({})
	s.position = Vector3(60, 0, 150)
	await _night()
	check(Refit.orders.size() == 2 and s.rust == 1.0 and world.story.speech._bubble != null, "dormiu longe: nada mudou, e o jogador fica sabendo")
	await photo("c_quarto_velho")
	s.position = home
	s.moor(tied)
	await _night()
	check(Refit.finished() and s.rust == 0.0, "dormiu no pier: casco e quarto prontos")
	var room: Node3D = world.houses._rooms[Skipper.ROOM]
	check(room.visible and player.global_position.y > Skipper.ROOM_AT.y - 0.1, "acordou dentro do quarto novo, em cima do piso")
	await photo("d_quarto_novo")
	var at: Vector3 = Skipper.ROOM_AT
	await photo("d_quarto_novo_2", at + Vector3(-1.0, 2.4, 0.4), at + Vector3(0.9, 0.6, -2.0), 65.0)
	check(await walk(at + Vector3(0.2, 0, -0.5)), "anda pelo tapete ate a frente do quarto")
	await walk(at + Vector3(0.1, 0, -1.5))
	check(await walk(at + Skipper.LADDER), "e volta para a escada")
	check(world.hint.text == "B  arrumar     E  subir", "a escada continua ali")
	await press("acenar")
	await until(func() -> bool: return world.houses.inside == "" and not world.skipper._busy, 5.0)
	for v: Array in [["e_casco", Vector3(-7, 3.4, 6)], ["e_casco_2", Vector3(-5.5, 4.2, -8)]]:
		await photo(v[0], s.global_transform * v[1], s.global_transform * Vector3(0, 0.9, 0))
	# pinturas
	await _ben(c)
	check(c.choices.options.size() == 5 and c.choices.options[0].get("on", true), "consertado, sobram as pinturas")
	await press("acenar")
	await wait(1.2)
	check(c.choices.options.size() == Refit.COATS.size() + 1 and not world.camera.current, "o mostruario com a camera no barco")
	await photo("f_vinho")
	var i := 0
	for id: String in Refit.COATS:
		if i > 0:
			await press("baixo")
			check(s.paints.casco == Refit.COATS[id].colors.casco and Refit.coat == "vinho", "experimenta %s sem comprar" % id)
			await photo("f_" + id)
		i += 1
	Bag.coins = 150
	await press("acenar")
	check(Refit.coat == "vinho" and Bag.coins == 150, "sem moedas nao compra")
	await wait(0.3)
	for n in 5:
		await press("cima")
	await press("acenar")
	check(Refit.coat == "marinho" and Bag.coins == 30 and s.paints.casco == Refit.COATS.marinho.colors.casco, "comprou e trocou na hora")
	await wait(0.4)
	await press("cima")
	await press("acenar")
	check(Refit.coat == "vinho" and Bag.coins == 30, "volta para a antiga de graca")
	await wait(0.4)
	await press("baixo")
	await press("acenar")
	await wait(0.4)
	c.choices.picked.emit(-1)
	await wait(1.2)
	check(world.camera.current and Refit.coat == "marinho" and Bag.coins == 30, "a camera volta, e a comprada continua dele")
	c._end()
	await wait(0.3)
	check(not player.rooted and s.paints.casco == Refit.COATS.marinho.colors.casco, "o barco fica com a cor escolhida")
	await _room(c)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Refit.store()))
	Refit.restore({})
	check(not Refit.finished() and Refit.coat == "vinho", "jogo novo comeca abandonado")
	Refit.restore(kept)
	check(Refit.finished() and Refit.coat == "marinho" and Refit.owned.size() == 2, "conserto e pinturas voltam do save")


## As cores de dentro, os moveis e o modo de arrumar.
func _room(c: Chat) -> void:
	var d: Decorate = world.decorate
	var h: Houses = world.houses
	Bag.coins = 700
	await _ben(c)
	c.choices.picked.emit(1)
	await wait(0.6)
	check(h.peek and (h._rooms[Skipper.ROOM] as Node3D).visible and not world.camera.current, "o mostruario do quarto")
	await photo("g_ceu")
	for id: String in Refit.ROOMS.keys().slice(1):
		await press("baixo")
		await photo("g_" + id)
	check(Refit.room == "ceu", "so experimentou")
	for n in 4:
		await press("cima")
	await press("acenar")
	check(Refit.room == "menta" and Bag.coins == 620, "comprou a menta")
	await wait(0.4)
	c.choices.picked.emit(-1)
	await wait(0.8)
	check(not h.peek and world.camera.current and not (h._rooms[Skipper.ROOM] as Node3D).visible, "e a camera volta")
	c.choices.picked.emit(2)
	await wait(1.0)
	await photo("h_moveis")
	for n in 2:
		c.choices.picked.emit(1)
		await wait(0.6)
	c.choices.picked.emit(0)
	await wait(0.6)
	c.choices.picked.emit(2)
	await wait(0.6)
	check(Furniture.stored == {"cadeira": 2, "mesa": 1, "relogio": 1} and Bag.coins == 280, "comprou mesa, duas cadeiras e relogio")
	c._end()
	await h._travel(Skipper.ROOM_AT + Skipper.LADDER, Vector3.LEFT, Skipper.ROOM)
	await wait(0.4)
	await key(KEY_B)
	check(d.on and player.rooted and not world.hotbar.visible, "B entra no modo de arrumar")
	await wait(1.0)
	await photo("i_vazio")
	await _mouse(d._well(0).get_center(), true)
	check(d.held.get("id", "") == "mesa" and Furniture.stored.mesa == 0, "tira a mesa da bandeja")
	await _point(Vector2(-1.1, -2.3))
	check(not Furniture.fits(d.held), "em cima da cama nao cabe")
	await photo("i_nao_cabe")
	await _mouse(_screen(Vector2(-1.1, -2.3)), true)
	check(not d.held.is_empty(), "e nao solta ali")
	await _point(Vector2(1.7, -1.4))
	d.turn(PI * 0.5)
	check(d.held.pos.x < Furniture.HALF - 0.41 and Furniture.fits(d.held), "encosta na parede sem atravessar")
	await _mouse(_screen(Vector2(1.7, -1.4)), true)
	check(d.held.is_empty(), "poe a mesa")
	for spot: Array in [[Vector2(0.72, -1.4), PI * 0.5], [Vector2(-1.2, -0.6), 0.6]]:
		await _mouse(d._well(1).get_center(), true)
		d.turn(spot[1])
		await _point(spot[0])
		await _mouse(_screen(spot[0]), true)
		check(d.held.is_empty(), "poe a cadeira")
	await _mouse(d._well(2).get_center(), true)
	await _point(Vector2(1.45, -3.2))
	await photo("i_na_mao")
	await _mouse(_screen(Vector2(1.45, -3.2)), true)
	check(d.held.is_empty() and Furniture.placed.size() == 5, "poe o relogio")
	# mover o que ja esta posto
	var bed := Furniture.bed()
	await _mouse(_screen(bed.pos), true)
	check(d.held.get("id", "") == "cama", "pega a cama")
	await key(KEY_ESCAPE)
	check(d.on and d.held.is_empty() and bed.pos.is_equal_approx(Vector2(-1.13, -2.345)), "Esc devolve ao lugar")
	d._mark(bed)
	await key(KEY_X)
	check(Furniture.placed.size() == 5, "a cama nao se guarda")
	await photo("i_pronto")
	await key(KEY_B)
	check(not d.on and not player.rooted and world.hotbar.visible, "B termina")
	await wait(0.8)
	await photo("j_quarto")
	var at := Skipper.ROOM_AT
	await photo("j_quarto_2", at + Vector3(-1.2, 1.9, -0.2), at + Vector3(1.0, 0.7, -2.4), 65.0)
	for yaw: float in [35.0, 75.0, 120.0, 180.0, 235.0, 300.0]:
		world.camera.yaw = yaw
		await wait(0.6)
		await photo("k_giro_%d" % yaw)
	world.camera.yaw = 0.0
	await wait(0.5)
	check(await walk(at + Vector3(0.0, 0, -0.9)), "anda no quarto")
	await walk(at + Vector3(0.35, 0, -1.25), func() -> bool: return world.sitting.hint != "")
	check(world.hint.text.ends_with("E  sentar"), "da para sentar na cadeira posta (%s)" % world.hint.text)
	await press("acenar")
	await wait(0.4)
	check(player.seated, "sentou")
	await photo("l_sentado")
	await press("acenar")
	await wait(0.4)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Furniture.store()))
	Furniture.restore({})
	check(Furniture.placed.size() == 1, "jogo novo so tem a cama")
	Furniture.restore(saved)
	check(Furniture.placed.size() == 5 and Furniture.owned("cadeira") == 2, "os moveis voltam do save")
	world.skipper._furnish()
	check(d._nodes.size() == 5, "e para o quarto")
	await put(at + Vector3(-0.1, 0.05, -2.3))
	check(world.hint.text == "B  arrumar     E  dormir", "da para dormir (%s)" % world.hint.text)


func _screen(at: Vector2) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(Skipper.ROOM_AT + Vector3(at.x, 0, at.y))


func _point(at: Vector2) -> void:
	await _mouse(_screen(at), false)


func _mouse(p: Vector2, click: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	world.decorate._input(m)
	if click:
		for down in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.position = p
			b.pressed = down
			world.decorate._input(b)
	await wait(0.1)


## Fala com o Ben no estaleiro e espera as respostas aparecerem.
func _ben(c: Chat) -> void:
	DayNight.hour = 9.0
	while DayNight.day % 7 == 6:
		DayNight.day += 1
	await wait(0.5)
	var body: ModularCharacter = world.story._body("Ben Hale")
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var way := body.global_basis.z.rotated(Vector3.UP, turn)
		var p: Vector3 = body.global_position + Vector3(way.x, 0, way.z).normalized() * 1.5
		await put(Vector3(p.x, world.height(p.x, p.z) + 0.05, p.z))
		var to: Vector3 = body.global_position - player.global_position
		player.look.rotation.y = atan2(to.x, to.z)
		await wait(0.15)
		if c.who == "Ben Hale" and c.hint != "":
			break
	check(c.hint == "E  conversar com o Ben", "da para falar com o Ben no estaleiro (%s)" % c.hint)
	await press("acenar")
	await until(func() -> bool: return c.choices.visible, 4.0)
	await wait(0.4)


func _night() -> void:
	await world.houses._travel(Skipper.ROOM_AT + Skipper.BED + Vector3(0, 0.05, 0), Vector3.LEFT, Skipper.ROOM)
	DayNight.hour = 22.0
	await wait(0.4)
	world.skipper.sleep()
	await until(func() -> bool: return not world.skipper._busy, 6.0)
	await wait(0.3)
