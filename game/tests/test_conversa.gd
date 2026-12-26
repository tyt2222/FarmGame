extends "res://tests/test.gd"
## Conversa sem cena, mochila, venda na peixaria, pedidos, moedas, bussola e o que vai para o save.


func run() -> void:
	var c: Chat = world.chat
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	DayNight.day = 0
	DayNight.hour = 9.6
	await wait(0.3)
	# peixe fica na mochila: escolher na barra nao poe nada na mao
	Bag.add("robalo", 4.2)
	Bag.add("robalo", 2.1)
	Bag.add("atum", 54.3)
	Bag.stow("madeira", 7)
	check(Bag.slots[2].kgs.size() == 2 and Bag.slots[3].id == "atum", "peixes iguais dividem o espaco")
	var parts: int = player.look.skeleton.get_child_count()
	await key(KEY_4)
	await wait(0.6)
	check(Bag.hand == 3 and player.look.skeleton.get_child_count() == parts, "o peixe escolhido na barra nao vai para a mao")
	await photo("tela")
	await key(KEY_4)
	# mochila: arrastar, trocar e Shift + clique
	var b: Backpack = world.backpack
	await key(KEY_TAB)
	await wait(0.4)
	await _drag(3, Bag.BAR + 9, "arrasta")
	check(Bag.slots[3].is_empty() and Bag.slots[Bag.BAR + 9].id == "atum", "arrasta da barra para a mochila")
	await _drag(Bag.BAR + 9, 5)
	check(Bag.slots[5].id == "atum" and Bag.slots[Bag.BAR + 9].is_empty(), "e da mochila para a barra")
	await _drag(5, 2)
	check(Bag.slots[2].id == "atum" and Bag.slots[5].id == "robalo" and Bag.slots[5].kgs.size() == 2, "em cima de outro, os dois trocam")
	await _drag(Bag.BAR, 4)
	check(Bag.slots[4].id == "madeira" and Bag.slots[4].n == 7, "madeira tambem")
	await _drag(4, 0)
	check(Bag.slots[4].id == "madeira" and Bag.slots[0].is_empty(), "o lugar da vara nao recebe nada")
	await _drag(4, -1)
	check(Bag.slots[4].id == "madeira" and Hotbar.dragged < 0, "solto fora, volta para o lugar")
	await _shift(4)
	check(Bag.slots[4].is_empty() and Bag.slots[Bag.BAR].id == "madeira", "Shift e clique guarda na hora")
	await _shift(Bag.BAR)
	check(Bag.slots[3].id == "madeira" and Bag.slots[Bag.BAR].is_empty(), "e traz de volta")
	await _mouse(_spot(3), true)
	await key(KEY_TAB)
	await wait(0.2)
	check(not b.open and Hotbar.dragged < 0 and Bag.slots[3].id == "madeira", "fechar no meio nao perde o item")
	await _mouse(_spot(3), false)
	Bag.spend("madeira", 7)
	await key(KEY_TAB)
	await _drag(2, 3)
	await _drag(5, 2)
	await _mouse(_spot(3), true)
	await _mouse(_spot(3), false)
	check(Bag.hand == 3 and Bag.slots[3].id == "atum", "clique sem arrastar escolhe na barra")
	await photo("mochila")
	await key(KEY_TAB)
	await key(KEY_4)
	Bag.add("sardinha", 0.08)
	await _street(c)
	await _shop(c)
	await _favor(c)
	await _compass()
	_save()


## O meio do espaco i de Bag na tela; -1: fora de tudo.
func _spot(i: int) -> Vector2:
	if i < 0:
		return Vector2(60, 300)
	return world.hotbar.global_position + world.hotbar._slot(i).get_center() if i < Bag.BAR else world.backpack._cell(i - Bag.BAR).get_center()


func _mouse(at: Vector2, down: bool, shift := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.shift_pressed = shift
	e.position = get_viewport().get_screen_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)
	await wait(0.05)


func _drag(from: int, to: int, shot := "") -> void:
	await _mouse(_spot(from), true)
	for k in 4:
		var e := InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = get_viewport().get_screen_transform() * _spot(from).lerp(_spot(to), (k + 1) / 4.0)
		e.global_position = e.position
		Input.parse_input_event(e)
		await wait(0.03)
		if k == 2 and shot != "":
			await photo(shot)
	await _mouse(_spot(to), false)


func _shift(i: int) -> void:
	await _mouse(_spot(i), true, true)
	await _mouse(_spot(i), false, true)


## Fica na frente do corpo, a esta distancia, olhando para ele.
func _meet(body: Node3D, far: float) -> void:
	var f := body.global_basis.z
	await put(body.global_position + Vector3(f.x, 0.05, f.z).normalized() * far)
	var to: Vector3 = body.global_position - player.global_position
	player.look.rotation.y = atan2(to.x, to.z)
	await wait(0.2)


func _street(c: Chat) -> void:
	var name := "Clara Barlow"
	var v: Villager = world.villagers.all[name]
	DayNight.hour = 8.6       # no varal
	Chat.served = {"Clara Barlow": 0}
	await wait(0.4)
	v.spot.act = "parado"
	await _meet(v.look, 1.4)
	check(c.hint == "E  conversar com a Clara", "perto de alguem o E conversa (%s)" % c.hint)
	await press("acenar")
	check(c.talking and not world.story.scene and not player.busy and world._screen.visible, "a conversa nao e uma cena")
	check(world.camera.current, "a camera continua a do jogo")
	check(not player.look._anim == "acenar", "e o jogador nao acena")
	await wait(2.5)
	await photo("fala")
	await press("acenar")
	check(not c.talking and v.heed == null, "E passa a fala e encerra")
	await wait(0.2)
	check(int(Chat.bonds.get(name, 0)) == 1, "a primeira conversa do dia conta para a amizade")
	await press("acenar")
	check(c.talking, "da para conversar de novo")
	await wait(0.5)
	var from: Vector3 = player.position
	for way: String in ["direita", "baixo"]:
		hold(way)
		await wait(0.25)
		hold(way, false)
	check(c.talking and player.position.distance_to(from) > 0.3, "da para andar durante a conversa (%.1f m)" % player.position.distance_to(from))
	await put(world.shore._pier * Vector3(0, 0.9, 4.0))
	check(not c.talking and v.heed == null, "longe demais, a conversa acaba")
	var said := []
	for i in 12:
		said.append(Lines.pick(name, true, 9, c._said[name]))
	check(said.slice(0, 3).all(func(l: String) -> bool: return l in Lines.ALL[name].chuva + Lines.ALL[name].amizade + Lines.ALL[name].geral), "ha fala de chuva e de amizade")
	for i in 11:
		check(said[i] != said[i + 1], "nao repete a mesma fala em seguida")
	for who: String in Routines.ALL:
		var d: Dictionary = Lines.ALL[who]
		check(d.geral.size() >= 3 and d.chuva.size() > 0 and d.noite.size() > 0 and d.amizade.size() > 0 and Speech.VOICES.has(d.nome), "falas de %s" % who)


func _shop(c: Chat) -> void:
	DayNight.hour = 10.0
	await wait(0.4)
	world.houses.inside = "lorraine"
	(world.houses.rooms["lorraine"] as Node3D).visible = true
	await wait(0.2)
	var her: Node3D = world.market.fishmonger.look
	check(her.is_visible_in_tree(), "a Lorraine esta no balcao")
	await _meet(her, 1.75)
	await key(KEY_4)
	await wait(0.4)
	check(Bag.hand == 3 and Bag.slots[3].id == "atum", "atum escolhido na barra dentro da loja")
	check(c.hint == "E  conversar com a Lorraine", "da para falar por cima do balcao (%s)" % c.hint)
	await press("acenar")
	await wait(2.2)
	check(c.choices.visible and c.choices.options.size() == 4 and c.choices.options[0].on, "as respostas aparecem embaixo da fala")
	await photo("venda")
	var due := Bag.worth(3)
	await press("acenar")
	check(Bag.coins == due and Bag.slots[3].is_empty(), "vende o escolhido (%d moedas)" % due)
	await wait(0.5)
	check(c.choices.visible and not c.choices.options[0].on and c.choices._at == 1, "sem nada escolhido so da para vender todos")
	await photo("venda_2")
	due += Bag.worth_all()
	await press("acenar")
	check(Bag.coins == due and Bag.count() == 0, "vende todos (%d moedas)" % due)
	await press("acenar")
	await press("acenar")
	check(not c.talking and not player.rooted, "acabou o peixe, acabou a conversa")
	await wait(2.0)
	check(roundi(world.purse._shown) == Bag.coins, "o painel mostra as moedas")
	(world.houses.rooms["lorraine"] as Node3D).visible = false
	world.houses.inside = ""


func _favor(c: Chat) -> void:
	for d in 7:
		DayNight.day = d
		DayNight.hour = 9.4
		await wait(0.2)
		for who: String in Lines.asks(d):
			var body: ModularCharacter = world.story._body(who)
			if not body.is_visible_in_tree():
				continue
			var ask: Dictionary = Lines.asks(d)[who]
			var id: String = ask.id
			for i in ask.n:
				Bag.add(id, 1.0)
			await _meet(body, 1.4)
			if c.who != who or c.hint == "":
				continue
			var had := Bag.coins
			await press("acenar")
			await wait(0.4)
			check(c.choices.visible, "%s pede %s" % [who, id])
			await photo("pedido")
			await press("acenar")
			check(Bag.coins - had > Fish.price(id, 1.0) * ask.n and Bag.coins - had >= Lines.reward(ask) and Bag.count(id) == 0, "e paga acima da peixaria")
			await press("acenar")
			await press("acenar")
			return
	check(false, "algum pedido da semana pode ser entregue na rua")


func _compass() -> void:
	var b: Compass = world.compass
	world.camera.yaw = 180.0
	await put(world.shore._pier * Vector3(0, 0.9, world.shore.END - 0.5))
	await wait(1.5)
	check(absf(b.heading - 180.0) < 2.0, "olhando para o mar a bussola marca sul (%d)" % b.heading)
	check(b._sea == 0.0, "no pier nao precisa do sinal de casa")
	var s: Trawler = world.ship
	s.moor({})
	s.position = Vector3(60, 0, 150)
	await put(s.to_global(Vector3(0, Trawler.DECK + 0.1, -1.6)))
	await wait(1.5)
	var to: Vector2 = world.skipper.berth.pos - Vector2(player.position.x, player.position.z)
	check(b._sea > 0.9 and absf(angle_difference(deg_to_rad(b.home), atan2(to.x, -to.y))) < 0.03, "no mar a casinha aponta para o pier (%d)" % b.home)
	await photo("bussola_fora")
	world.camera.yaw = 20.0
	await wait(1.2)
	await photo("bussola")
	world.skipper.take_helm()
	hold("cima")
	await wait(3.0)
	hold("cima", false)
	check(s._engine.playing and s._engine.volume_linear > 0.1 and Music.place == "mar", "o motor bate e toca a musica do mar")
	world.skipper.leave_helm()


func _save() -> void:
	Bag.add("pargo", 1.5)
	var kept: Dictionary = JSON.parse_string(JSON.stringify({"m": Bag.store(), "c": Chat.store()}))
	var coins := Bag.coins
	Bag.restore({})
	Chat.restore({})
	check(Bag.coins == 0 and Bag.count() == 0, "jogo novo comeca sem nada")
	Bag.restore(kept.m)
	Chat.restore(kept.c)
	check(Bag.coins == coins and Bag.count("pargo") >= 1 and int(Chat.bonds["Clara Barlow"]) == 1, "moedas, peixes e amizades voltam do save")
