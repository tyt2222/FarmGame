extends "res://tests/test.gd"
## De maos vazias, depois com a vara do bau: o favor do vovo Jonah (3 peixes) e a aba de missoes, o Ben fala da madeira, o Otto vende o gancho, e o save lembra de tudo.


func start() -> void:
	tools = []
	paid = false
	await super()


func run() -> void:
	var c: Chat = world.chat
	var g: Guide = world.story.guide
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	DayNight.day = 1
	DayNight.hour = 9.0
	await wait(0.5)
	for code: Key in [KEY_1, KEY_2, KEY_Q]:
		await key(code)
	check(world.fishing.state == Fishing.S.AWAY and world.hook.state == Hook.S.AWAY and world.hotbar.picked < 0, "sem ferramentas, 1, 2 e Q nao pegam nada")
	check(g.goal.contains("Jonah") and (g.target.call() as Vector3).is_finite(), "o objetivo aponta para o Jonah: " + g.goal)
	await photo("a_vazia")
	Bag.tools = ["vara"]
	DayNight.hour = 15.0
	await wait(0.5)
	await _meet("Grandpa Jonah")
	check(world.villagers.all["Grandpa Jonah"].spot.plan == "pesca_no_pier", "ele espera no pier a qualquer hora")
	await _favor(g)
	await _meet("Ben Hale")
	await press("acenar")
	await _read(func() -> bool: return c.choices.visible)
	await wait(0.5)
	check(Chat.sent and not c.choices.options[0].on and c.choices.options[0].note == "falta madeira e moedas", "o Ben pede madeira")
	await photo("c_ben")
	c._end()
	await wait(0.3)
	check(g.goal.contains("Otto"), "e manda falar com o Otto: " + g.goal)
	await _meet("Otto Brandt")
	await press("acenar")
	await wait(0.6)
	check(c.choices.visible and not c.choices.options[0].on, "sem moedas nao vende (%s)" % c.choices.options[0].note)
	c._end()
	Bag.coins = 75
	await _meet("Otto Brandt")
	await press("acenar")
	await wait(0.6)
	await photo("d_otto")
	await press("acenar")
	await until(func() -> bool: return "gancho" in Bag.tools, 3.0)
	check(Bag.coins == 15 and world.hook.state == Hook.S.READY, "comprou o gancho")
	await wait(1.4)
	await photo("e_gancho")
	await wait(2.6)
	await _read(func() -> bool: return not c.talking)
	check(not g.goal.contains("Otto"), "nada mais a fazer")
	await photo("f_barra")
	var kept: Dictionary = JSON.parse_string(JSON.stringify({"m": Bag.store(), "c": Chat.store()}))
	Bag.restore({})
	Chat.restore({})
	check(Bag.tools.is_empty() and not Chat.sent, "jogo novo comeca de maos vazias")
	Bag.restore(kept.m)
	Chat.restore(kept.c)
	check(Bag.tools == ["vara", "gancho"] and Chat.sent, "as ferramentas voltam do save")


## Pede tres peixes, reclama se faltam, paga e deixa os peixes; e a aba de missoes liga e desliga o rastreio.
func _favor(g: Guide) -> void:
	var c: Chat = world.chat
	var b: Backpack = world.backpack
	var q: Quests = b.quests
	await press("acenar")
	await wait(0.6)
	check(g.hush and g._slide < 0.1, "conversando, o objetivo some da tela")
	await photo("b_conversa")
	await _read(func() -> bool: return not c.talking)
	check(Chat.asked and g.goal == "Pesque 3 peixes (0 de 3)", "ele pede os peixes: " + g.goal)
	await wait(0.6)
	check(not g.hush and g._slide > 0.9 and g.target.call() == Vector3.INF, "o objetivo volta, sem apontar ninguem")
	check(q.fresh(), "missao nova acende a bolinha na mochila")
	await key(KEY_TAB)
	await _tap(b._tab_at(2).get_center())
	check(b.open and q.visible and q._all.size() == 1 and not q.fresh(), "a aba Missoes da mochila mostra a lista")
	await wait(0.4)
	await photo("c_missoes")
	await _tap(q.global_position + q._row(0).get_center())
	await wait(0.5)
	check(Quests.tracked == Quests.OFF and g.hush and g._slide < 0.1, "desligar o rastreio tira o objetivo da tela")
	await photo("c_desligada")
	await _tap(q.global_position + q._row(0).get_center())
	await wait(0.5)
	check(Quests.tracked == "jonah" and g._slide > 0.9, "e ligar de novo traz de volta")
	await key(KEY_J)
	check(not b.open and not q.visible, "J fecha")
	await key(KEY_J)
	check(b.open and b.page == 2, "e abre direto nas missoes")
	await key(KEY_J)
	b.page = 0
	Bag.add("sardinha", 0.05)
	Bag.add("pargo", 0.9)
	await _meet("Grandpa Jonah")
	await press("acenar")
	await _read(func() -> bool: return not c.talking)
	check(not Chat.paid and Bag.coins == 0, "com dois ainda nao vale")
	Bag.add("robalo", 1.5)
	await wait(0.2)
	check(g.goal.begins_with("Leve") and g.target.call() != Vector3.INF, "com tres, aponta para ele: " + g.goal)
	await _meet("Grandpa Jonah")
	await press("acenar")
	await wait(0.8)
	await photo("d_paga")
	await _read(func() -> bool: return world.story.speech._bubble != null and world.story.speech._bubble.text.contains("Lorraine"))
	check(world.story.speech._bubble != null and world.story.speech._bubble.text.contains("Lorraine"), "e diz onde vender")
	await _read(func() -> bool: return not c.talking)
	check(Chat.paid and Bag.coins == FirstCatch.PAY and Bag.count() == 3, "paga e deixa os peixes")
	await wait(0.2)
	check(g.goal == "" and q._all.is_empty() and not world.villagers.plans.has("Grandpa Jonah"), "missao cumprida")
	Bag.coins = 0


func _tap(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := _click(down)
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait(0.1)


func _click(down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	return e


## Le as falas, uma a uma, ate a condicao valer.
func _read(over: Callable) -> void:
	for n in 12:
		if over.call():
			return
		await press("acenar")
		await wait(0.5)


## Fica de frente para a pessoa, onde der para conversar.
func _meet(name: String) -> void:
	var c: Chat = world.chat
	var body: ModularCharacter = world.story._body(name)
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var way := body.global_basis.z.rotated(Vector3.UP, turn)
		await put(body.global_position + Vector3(way.x, 0.1, way.z).normalized() * 1.5)
		var to: Vector3 = body.global_position - player.global_position
		player.look.rotation.y = atan2(to.x, to.z)
		await wait(0.15)
		if c.who == name and c.hint != "":
			break
	check(c.who == name and c.hint != "", "perto de " + name)
