extends "res://tests/test.gd"
## O quadro de pedidos na frente do casarao: papeis, lista, pedido marcado, entrega e o papel que some.


func run() -> void:
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	var b: NoticeBoard = world.board
	var few := {}
	for d in 60:
		var all := Lines.asks(d)
		check(all.size() == 3 and all == Lines.asks(d), "dia %d: %s" % [d, ", ".join(all.keys().map(func(w: String) -> String: return "%s quer %s (%d)" % [Lines.ALL[w].nome, Lines.wish(all[w]), Lines.reward(all[w])]))])
		for who: String in all:
			few[who] = true
	check(few.size() == Lines.ASKS.size(), "todos pedem alguma vez")
	DayNight.day = 1
	DayNight.hour = 10.0
	await wait(0.4)
	var t := b.global_transform
	await photo("quadro", t * Vector3(-0.8, 1.5, 2.6), t * Vector3(0, 1.0, 0), 40.0)
	await photo("frente", t * Vector3(-5.0, 3.0, 8.0), t * Vector3(-2.0, 1.2, -1), 50.0)
	await photo("taverna", world.houses.at["jo"] * Vector3(-4.5, 3.6, 7.5), world.houses.at["jo"] * Vector3(0, 1.0, -1))
	await put(t * Vector3(0.2, 0.1, 2.4))
	player.look.rotation.y = b.global_rotation.y + PI
	await wait(0.2)
	check(b.hint == "", "de longe nao ha dica")
	check(await walk(t * Vector3(0.1, 0, 0.6), func() -> bool: return b.hint != ""), "da para chegar no quadro")
	check(world.hint.text == "E  ver os pedidos", "dica na tela (%s)" % world.hint.text)
	await photo("dica")
	await press("acenar")
	await wait(1.0)
	var c: Choices = world.chat.choices
	check(b.reading and c.visible and c.options.size() == 4 and not player.look.visible, "a lista abre com os tres pedidos")
	await photo("lista")
	await press("acenar")
	await wait(1.0)
	var asks := Lines.asks(1)
	var who: String = asks.keys()[0]
	var ask: Dictionary = asks[who]
	check(not b.reading and player.look.visible and not player.rooted and world.camera.current, "e fecha")
	check(Quests.tracked == "pedido:" + who and world.story.guide.goal.begins_with("Pesque"), "o pedido marcado vira objetivo: " + world.story.guide.goal)
	check(world.story.guide.target.call() == Vector3.INF, "sem os peixes nao aponta ninguem")
	await photo("marcado")
	for i in ask.n:
		Bag.add(ask.id, 0.5)
	await wait(0.6)
	check(world.story.guide.goal.begins_with("Leve") and world.story.guide.target.call() != Vector3.INF, "com os peixes aponta quem pediu: " + world.story.guide.goal)
	await photo("leve")
	# entrega: chama a pessoa para perto do quadro
	var v: Villager = world.villagers.all[who]
	var before := Bag.coins
	world.chat.who = who
	world.houses.inside = v.spot.home if v.spot.inside else ""
	if world.houses.inside != "":
		(world.houses._rooms[world.houses.inside] as Node3D).visible = true
	await wait(0.2)
	var body: ModularCharacter = world.story._body(who)
	var f := body.global_basis.z
	await put(body.global_position + Vector3(f.x, 0.05, f.z).normalized() * 1.2)
	world.chat.talk(who)
	check(await until(func() -> bool: return c.visible, 8.0), who + " aceita a entrega")
	await wait(0.4)
	await photo("entrega")
	await press("acenar")
	await wait(0.4)
	check(Bag.coins - before >= Lines.reward(ask) and Bag.count(ask.id) == 0, "paga o prometido (%d)" % (Bag.coins - before))
	await press("acenar")
	await press("acenar")
	check(Chat.done(who) and Quests.taken.is_empty() and world.story.guide.goal == "", "pedido cumprido, objetivo some")
	world.houses.inside = ""
	await wait(0.3)
	check(not b._papers[who].visible and b._papers.size() == 3, "o papel sai do quadro")
	await put(t * Vector3(0.1, 0.1, 1.0))
	player.look.rotation.y = b.global_rotation.y + PI
	await wait(0.3)
	await press("acenar")
	await wait(0.8)
	check(not c.options[0].on, "na lista aparece entregue")
	await photo("lista_2")
	await press("ui_cancel")
	await wait(0.8)
	check(not b.reading and Quests.taken.is_empty(), "Esc fecha sem marcar")
	DayNight.day = 2
	await wait(0.2)
	check(b._papers.size() == 3 and b._papers.values().all(func(p: Node3D) -> bool: return p.visible), "no dia seguinte, papeis novos")
