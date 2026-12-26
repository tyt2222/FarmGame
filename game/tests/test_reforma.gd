extends "res://tests/test.gd"
## O conserto do casco e do quarto com o Ben (pago de dia, pronto depois de dormir com o barco no pier), as pinturas,
## que trocam na hora, os moveis e o modo de arrumar. Ja com tudo consertado: reforma/quarto,
## reforma/estampas (casco e pecas) e reforma/conves (moveis la fora).


func run() -> void:
	var c: Chat = world.chat
	var s: Trawler = world.ship
	Refit.restore({})
	Furniture.restore({})
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	if not args.is_empty():
		Refit.done = {"casco": true, "quarto": true}
		world.skipper._furnish()
		Refit.apply(s)
		if "quarto" in args:
			await _room(c)
		if "estampas" in args:
			await _prints(c)
		if "conves" in args:
			await _deck()
		return
	check(s.rust == 1.0, "o barco comeca enferrujado")
	Bag.stow("madeira", 25)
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
	check(Bag.coins == 750 and Bag.stuff("madeira") == 5 and Refit.orders == ["casco"] and s.rust == 1.0, "pagou o casco, que so fica pronto depois")
	await wait(0.6)
	check(not c.choices.options[0].on and c.choices._at != 0, "nao paga duas vezes")
	await photo("b_pago")
	check(not c.choices.options[1].on, "sem madeira nao reforma o quarto (%s)" % c.choices.options[1].note)
	c._end()
	Bag.stow("madeira", 7)
	await _ben(c)
	await press("acenar")
	check(Bag.coins == 570 and Bag.stuff("madeira") == 0 and Refit.orders.size() == 2, "pagou o quarto")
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
	var room: Node3D = world.houses.rooms[Skipper.ROOM]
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
	check(c.choices.options.size() == 8, "o que da para pintar por fora")
	await press("acenar")
	await wait(0.3)
	check(c.choices.options.size() == Refit.COATS.size() + 1 and not world.camera.current, "o mostruario com a camera no barco")
	await photo("f_vinho")
	var i := 0
	for id: String in Refit.COATS:
		if i > 0:
			await press("baixo")
			check(s.paints.casco == Refit.COATS[id].colors.casco and Refit.look.conjunto == "vinho", "experimenta %s sem comprar" % id)
			await photo("f_" + id)
		i += 1
	Bag.coins = 150
	await press("acenar")
	check(Refit.look.conjunto == "vinho" and Bag.coins == 150, "sem moedas nao compra")
	await wait(0.3)
	for n in 5:
		await press("cima")
	await press("acenar")
	check(Refit.look.conjunto == "marinho" and Bag.coins == 30 and s.paints.casco == Refit.COATS.marinho.colors.casco, "comprou e trocou na hora")
	await wait(0.4)
	await press("cima")
	await press("acenar")
	check(Refit.look.conjunto == "vinho" and Bag.coins == 30, "volta para a antiga de graca")
	await wait(0.4)
	await press("baixo")
	await press("acenar")
	await wait(0.4)
	c.choices.picked.emit(-1)
	await wait(0.3)
	c.choices.picked.emit(-1)
	await wait(1.2)
	check(world.camera.current and Refit.look.conjunto == "marinho" and Bag.coins == 30, "a camera volta, e a comprada continua dele")
	c._end()
	await wait(0.3)
	check(not player.rooted and s.paints.casco == Refit.COATS.marinho.colors.casco, "o barco fica com a cor escolhida")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Refit.store()))
	Refit.restore({})
	check(not Refit.finished() and Refit.look.conjunto == "vinho", "jogo novo comeca abandonado")
	Refit.restore(kept)
	check(Refit.finished() and Refit.look.conjunto == "marinho" and Refit.owned.conjunto.size() == 2, "conserto e pinturas voltam do save")
	Refit.restore({"feito": ["casco", "quarto"], "pinturas": ["vinho", "coral"], "pintura": "coral", "pinturas_quarto": ["ceu", "menta"], "pintura_quarto": "menta"})
	check(Refit.look.conjunto == "coral" and Refit.look.parede == "menta" and Refit.has("parede", "menta") and Refit.has("conjunto", "coral"), "o save de antes das estampas continua valendo")


## As cores de dentro, os moveis e o modo de arrumar.
func _room(c: Chat) -> void:
	var d: Decorate = world.decorate
	var h: Houses = world.houses
	Bag.coins = 700
	await _ben(c)
	c.choices.picked.emit(1)
	await wait(0.6)
	check(h.peek and (h.rooms[Skipper.ROOM] as Node3D).visible and not world.camera.current, "o mostruario do quarto")
	await press("acenar")
	await wait(0.3)
	await photo("g_ceu")
	for id: String in Refit.shelf("papel"):
		c.choices.looked.emit(Refit.shelf("papel").find(id))
		await photo("g_" + id)
	check(Refit.look.parede == "ceu", "so experimentou")
	c.choices.picked.emit(-1)
	await wait(0.3)
	await press("baixo")
	await press("acenar")
	await wait(0.3)
	await press("baixo")
	await press("acenar")
	check(Refit.look.parede == "menta" and Bag.coins == 620, "comprou a menta")
	await wait(0.3)
	c.choices.picked.emit(-1)
	await wait(0.3)
	c.choices.picked.emit(2)
	await wait(0.3)
	c.choices.picked.emit(Refit.shelf("lambri").find("roxo"))
	await wait(0.3)
	check(Refit.look.lambri == "roxo" and Bag.coins == 580, "e uma lata para o lambri")
	await photo("g_lambri")
	c.choices.picked.emit(-1)
	await wait(0.3)
	c.choices.picked.emit(-1)
	await wait(0.8)
	check(not h.peek and world.camera.current and not (h.rooms[Skipper.ROOM] as Node3D).visible, "e a camera volta")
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
	check(Furniture.stored == {"cadeira": 2, "mesa": 1, "relogio": 1} and Bag.coins == 240, "comprou mesa, duas cadeiras e relogio")
	c._end()
	await h.travel(Skipper.ROOM_AT + Skipper.LADDER, Vector3.LEFT, Skipper.ROOM)
	await wait(0.4)
	await key(KEY_B)
	check(d.on and player.rooted and not world.hotbar.visible, "B entra no modo de arrumar")
	check(Furniture.owned("bau") == 1 and Furniture.fits(Furniture.placed.filter(func(p: Dictionary) -> bool: return p.id == "bau")[0]), "o bau continua no quarto reformado")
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
	for spot: Array in [[Vector2(0.72, -1.4), PI * 0.5], [Vector2(-0.68, -0.45), 0.6]]:
		await _mouse(d._well(1).get_center(), true)
		d.turn(spot[1])
		await _point(spot[0])
		await _mouse(_screen(spot[0]), true)
		check(d.held.is_empty(), "poe a cadeira")
	# o bau sai do canto para dar lugar ao relogio, e nunca vai para a bandeja
	await _mouse(_screen(Vector2(1.5, -2.98)), true)
	check(d.held.get("id", "") == "bau", "pega o bau")
	await _mouse(_screen(Vector2(1.5, -0.42)), true)
	check(d.held.is_empty() and Furniture.owned("bau") == 1 and not Furniture.stored.has("bau"), "e muda o bau de lugar")
	await _mouse(d._well(2).get_center(), true)
	await _point(Vector2(1.45, -3.2))
	await photo("i_na_mao")
	await _mouse(_screen(Vector2(1.45, -3.2)), true)
	check(d.held.is_empty() and Furniture.placed.size() == 7, "poe o relogio")
	# mover o que ja esta posto
	var bed := Furniture.bed()
	await _mouse(_screen(bed.pos), true)
	check(d.held.get("id", "") == "cama", "pega a cama")
	await key(KEY_ESCAPE)
	check(d.on and d.held.is_empty() and bed.pos.is_equal_approx(Vector2(-1.13, -2.345)), "Esc devolve ao lugar")
	d._mark(bed)
	await key(KEY_X)
	check(Furniture.placed.size() == 7, "a cama nao se guarda")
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
	check(Furniture.placed.size() == 7 and Furniture.owned("cadeira") == 2, "os moveis voltam do save")
	var old := saved.duplicate(true)      # save de antes de a cabine ir ate a proa
	old.postos.append(["cadeira", 0.0, 2.55, 0.0, true])
	old.postos.append(["cadeira", 0.0, -2.2, 0.0, true])
	Furniture.restore(old)
	check(Furniture.there(true).size() == 1 and Furniture.owned("cadeira") == 4, "a cadeira que estava na proa volta para o guardado; a da popa fica")
	Furniture.restore(saved)
	world.skipper._furnish()
	check(d._nodes.size() == 7, "e para o quarto")
	await put(at + Vector3(-0.1, 0.05, -2.3))
	check(world.hint.text == "B  arrumar     E  dormir", "da para dormir (%s)" % world.hint.text)


## As estampas do casco e a cor de cada peca.
func _prints(c: Chat) -> void:
	var s: Trawler = world.ship
	Bag.coins = 600
	await _ben(c)
	c.choices.picked.emit(0)
	await wait(1.2)
	await photo("m_pecas")
	c.choices.picked.emit(1)
	await wait(0.3)
	var ids := Refit.shelf("estampa")
	for id: String in ids.slice(1):
		c.choices.looked.emit(ids.find(id))
		await photo("m_" + id)
	check(s.print_id == "retro" and Refit.look.estampa == "" and Bag.coins == 600, "so experimentou as estampas")
	c.choices.picked.emit(ids.find("rali"))
	await wait(0.3)
	check(Refit.look.estampa == "rali" and s.print_id == "rali" and s.paints.casco == Refit.TINS.rali[1] and Bag.coins == 380, "a estampa vem com a cor dela")
	c.choices.picked.emit(-1)
	await wait(0.3)
	c.choices.picked.emit(3)
	await wait(0.3)
	await photo("m_tintas")
	c.choices.picked.emit(Refit.shelf("cabine").find("amarelo"))
	await wait(0.3)
	check(Refit.look.cabine == "amarelo" and Bag.coins == 340 and s.paints.cabine == Refit.TINS.amarelo[1] and s.paints.casco == Refit.TINS.rali[1], "so a cabine mudou")
	c.choices.picked.emit(-1)
	await wait(0.3)
	c.choices.picked.emit(4)
	await wait(0.3)
	c.choices.picked.emit(Refit.shelf("teto").find("amarelo"))
	await wait(0.3)
	check(Refit.look.teto == "amarelo" and Bag.coins == 340, "a mesma lata serve em outra peca")
	c._end()
	await wait(0.8)
	check(s.print_id == "rali" and not player.rooted and world.camera.current, "e fica assim")
	var f := Trawler.new()      # como um amigo ve
	Refit.wear_code(f, Refit.code())
	check(f.print_id == "rali" and f.paints == s.paints and f.rust == 0.0, "o codigo da rede leva tudo")
	f.free()
	check(Refit.with("estampa", "").casco == "", "sem a estampa a cor dela sai junto")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Refit.store()))
	var had := Refit.look.duplicate()
	Refit.restore({})
	Refit.restore(kept)
	check(Refit.look == had and Refit.has("casco", "amarelo"), "e volta do save")
	for id: String in ids.slice(1):
		Refit.wear(s, true, Refit.with("estampa", id))
		await photo("n_%s_lado" % id, s.global_transform * Vector3(-7.6, 1.6, 0.4), s.global_transform * Vector3(0, 0.75, 0.2), 45.0)
	for id: String in ["rali", "tubarao", "magica"]:
		Refit.wear(s, true, Refit.with("estampa", id))
		await photo("o_%s_proa" % id, s.global_transform * Vector3(-3.8, 1.8, 7.0), s.global_transform * Vector3(0, 0.7, 1.0), 50.0)
		await photo("o_%s_popa" % id, s.global_transform * Vector3(-4.2, 2.4, -7.0), s.global_transform * Vector3(0, 0.6, -1.0), 50.0)


## Moveis no conves.
func _deck() -> void:
	var d: Decorate = world.decorate
	var s: Trawler = world.ship
	DayNight.hour = 10.0
	var spot := Vector3(0.0, Trawler.DECK + 0.05, -0.75)
	await put(s.global_transform * spot)
	check(world.skipper.spare == "", "sem moveis nao ha dica no conves")
	Furniture.stored = {"mesa": 1, "cadeira": 2, "relogio": 1}
	await wait(0.4)
	check(world.hint.text == "B  arrumar", "com moveis guardados, B arruma o conves (%s)" % world.hint.text)
	await key(KEY_B)
	await wait(1.2)
	check(d.on and d.deck and player.rooted, "entra no modo de arrumar la fora")
	await photo("p_vazio")
	await _mouse(d._well(0).get_center(), true)
	await _point(Vector2(0.0, 1.0))
	check(not Furniture.fits(d.held), "dentro da cabine nao cabe")
	await _point(Vector2(1.25, -1.75))
	check(not Furniture.fits(d.held), "nem tapando o portalo")
	await photo("p_nao_cabe")
	await _point(Vector2(0.15, -2.2))
	check(Furniture.fits(d.held), "no meio da popa cabe")
	await _mouse(_screen(Vector2(0.15, -2.2)), true)
	for at: Array in [[Vector2(0.1, -1.55), 0.0], [Vector2(0.9, -0.55), PI - 0.5]]:
		await _mouse(d._well(1).get_center(), true)
		d.turn(at[1])
		await _mouse(_screen(at[0]), true)
	await _mouse(d._well(2).get_center(), true)
	await _mouse(_screen(Vector2(-1.0, -0.75)), true)
	check(d.held.is_empty() and Furniture.there(true).size() == 4 and Furniture.there(false).size() == 3, "mesa, cadeiras e relogio no conves")
	await photo("p_pronto")
	await key(KEY_B)
	await wait(0.8)
	check(not d.on and not s.open_up, "B termina")
	for v: Array in [["q_popa", Vector3(-3.6, 3.0, -5.4)], ["q_lado", Vector3(5.5, 3.2, -2.5)]]:
		await photo(v[0], s.global_transform * v[1], s.global_transform * Vector3(0, 0.8, -1.2), 50.0)
	# anda junto com o barco, com colisao, e da para sentar
	var chair: Node3D = d._nodes.filter(func(e: Dictionary) -> bool: return e.data.id == "cadeira")[0].node
	await put(s.global_transform * Vector3(0.6, Trawler.DECK + 0.05, -1.2))
	check(world.hint.text == "B  arrumar     E  sentar", "da para sentar no conves (%s)" % world.hint.text)
	await press("acenar")
	await wait(0.3)
	check(player.seated, "sentou")
	await photo("q_sentado", s.global_transform * Vector3(3.4, 2.6, -3.4), s.global_transform * Vector3(0, 0.9, -1.4), 45.0)
	var from := s.to_local(player.global_position)
	var rest := s.to_local(chair.global_position)
	s.moor({})
	s.position += Vector3(0, 0, 9)
	player.global_position += Vector3(0, 0, 9)
	s.speed = 2.5
	await wait(1.5)
	check(s.to_local(player.global_position).distance_to(from) < 0.12, "sentado, anda com o barco (%.2f)" % s.to_local(player.global_position).distance_to(from))
	check(s.to_local(chair.global_position).distance_to(rest) < 0.01, "e a cadeira tambem")
	await press("acenar")
	await wait(0.4)
	check(not player.seated and s.aboard(player.global_position), "levanta no conves")
	await put(s.global_transform * Vector3(0.15, Trawler.DECK + 0.05, -1.0))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Furniture.store()))
	Furniture.restore({})
	Furniture.restore(saved)
	check(Furniture.there(true).size() == 4 and Furniture.tell_deck().size() == 16, "o conves volta do save")
	world.skipper._furnish()
	check(d._nodes.size() == 7 and s.find_children("*", "Node3D", false, false).filter(func(n: Node) -> bool: return n.has_node("pendulo")).size() == 1, "sem moveis repetidos")


func _screen(at: Vector2) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(world.decorate._place() * Vector3(at.x, 0, at.y))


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
	await world.houses.travel(Skipper.ROOM_AT + Skipper.BED + Vector3(0, 0.05, 0), Vector3.LEFT, Skipper.ROOM)
	DayNight.hour = 22.0
	await wait(0.4)
	world.skipper.sleep()
	await until(func() -> bool: return not world.skipper._busy, 6.0)
	await wait(0.3)
