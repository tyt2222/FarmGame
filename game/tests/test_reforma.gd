extends "res://tests/test.gd"
## O conserto do casco e do quarto com o Ben (pago de dia, pronto depois de dormir com o barco no pier) e as pinturas, que trocam na hora.


func run() -> void:
	var c: Chat = world.chat
	var s: Trawler = world.ship
	Refit.restore({})
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	check(s.rust == 1.0, "o barco comeca enferrujado")
	await _ben(c)
	check(c.choices.options.size() == 5 and not c.choices.options[0].on and not c.choices.options[2].on, "sem moedas nao conserta, e sem conserto nao pinta")
	await photo("a_sem_moedas")
	c.choices.picked.emit(4)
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
	check(world.hint.text == "E  subir", "a escada continua ali")
	await press("acenar")
	await until(func() -> bool: return world.houses.inside == "" and not world.skipper._busy, 5.0)
	for v: Array in [["e_casco", Vector3(-7, 3.4, 6)], ["e_casco_2", Vector3(-5.5, 4.2, -8)]]:
		await photo(v[0], s.global_transform * v[1], s.global_transform * Vector3(0, 0.9, 0))
	# pinturas
	await _ben(c)
	check(c.choices.options.size() == 3 and c.choices.options[0].on, "consertado, sobram as pinturas")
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
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Refit.store()))
	Refit.restore({})
	check(not Refit.finished() and Refit.coat == "vinho", "jogo novo comeca abandonado")
	Refit.restore(kept)
	check(Refit.finished() and Refit.coat == "marinho" and Refit.owned.size() == 2, "conserto e pinturas voltam do save")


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
