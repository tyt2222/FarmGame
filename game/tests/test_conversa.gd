extends "res://tests/test.gd"
## Conversa sem cena, peixe nos bracos, venda na peixaria, pedidos, moedas, bussola e o que vai para o save.


func run() -> void:
	var c: Chat = world.chat
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	DayNight.day = 0
	DayNight.hour = 9.6
	await wait(0.3)
	# peixe nos bracos
	Bag.add("robalo", 4.2)
	Bag.add("robalo", 2.1)
	Bag.add("atum", 54.3)
	Bag.add("sardinha", 0.08)
	check(Bag.slots[2].kgs.size() == 2 and Bag.slots[3].id == "atum", "peixes iguais dividem o espaco")
	await key(KEY_4)
	await wait(0.6)
	check(world.held.id == "atum", "o peixe escolhido na barra vai para os bracos")
	for id: String in ["atum", "robalo", "sardinha"]:
		if Bag.slots[world.hotbar.picked].id != id:
			world.hotbar.pick({"atum": 3, "robalo": 2, "sardinha": 4}[id])
		await wait(0.6)
		await _portrait(id)
	hold("cima")
	await wait(0.8)
	await _portrait("andando")
	hold("cima", false)
	await photo("tela")
	await wait(0.6)
	check(world.held.id != "" and world.held._grip.reach_error < 0.05, "as maos alcancam o peixe (%.3f)" % world.held._grip.reach_error)
	await press("vara")
	check(world.held.id == "", "com a vara na mao o peixe sai dos bracos")
	await press("vara")
	# mochila
	await key(KEY_TAB)
	world.hotbar.pick(3)
	check(Bag.slots[3].is_empty() and Bag.slots[Bag.BAR].id == "atum", "com a mochila aberta o clique guarda nela")
	await wait(0.4)
	await photo("mochila")
	Bag.move(Bag.BAR)
	check(Bag.slots[3].id == "atum", "e tira dela")
	await key(KEY_TAB)
	await _street(c)
	await _shop(c)
	await _favor(c)
	await _compass()
	_save()


func _portrait(name: String) -> void:
	var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
	await photo("braco_" + name, t * Vector3(0.9, 1.35, 2.0), t * Vector3(0, 0.8, 0), 40.0)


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
	(world.houses._rooms["lorraine"] as Node3D).visible = true
	await wait(0.2)
	var her: Node3D = world.market.fishmonger.look
	check(her.is_visible_in_tree(), "a Lorraine esta no balcao")
	await _meet(her, 1.75)
	await key(KEY_4)
	await wait(0.4)
	check(Bag.hand == 3 and world.held.id == "atum", "atum nos bracos dentro da loja")
	check(c.hint == "E  conversar com a Lorraine", "da para falar por cima do balcao (%s)" % c.hint)
	await press("acenar")
	await wait(2.2)
	check(c.choices.visible and c.choices.options.size() == 4 and c.choices.options[0].on, "as respostas aparecem embaixo da fala")
	await photo("venda")
	var due := Bag.worth(3)
	await press("acenar")
	check(Bag.coins == due and Bag.slots[3].is_empty(), "vende o que esta na mao (%d moedas)" % due)
	await wait(0.5)
	check(c.choices.visible and not c.choices.options[0].on and c.choices._at == 1, "sem nada na mao so da para vender todos")
	await photo("venda_2")
	due += Bag.worth_all()
	await press("acenar")
	check(Bag.coins == due and Bag.count() == 0, "vende todos (%d moedas)" % due)
	await press("acenar")
	await press("acenar")
	check(not c.talking and not player.rooted, "acabou o peixe, acabou a conversa")
	await wait(2.0)
	check(roundi(world.purse._shown) == Bag.coins, "o painel mostra as moedas")
	(world.houses._rooms["lorraine"] as Node3D).visible = false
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
