extends "res://tests/test.gd"
## De maos vazias, depois com a vara do bau: a aula de pesca do vovo Jonah jogada de verdade, o Ben fala da madeira, o Otto vende o gancho, e o save lembra de tudo.


func start() -> void:
	tools = []
	taught = false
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
	await _learn(g)
	check(g.goal == "" and Chat.taught and not world.villagers.plans.has("Grandpa Jonah"), "a aula acabou")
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


## A aula inteira: pega a vara, erra uma vez, acerta as bolhas, fisga e traz a sardinha.
func _learn(g: Guide) -> void:
	var c: Chat = world.chat
	var l: Lesson = world.lesson
	var f: Fishing = world.fishing
	await press("acenar")
	await _read(func() -> bool: return c.choices.visible)
	await wait(0.4)
	await photo("b_pergunta")
	await press("acenar")
	await until(func() -> bool: return l.on and not c.talking, 3.0)
	check(l.on and g.goal.begins_with("Pegue a vara"), "comeca a aula: " + g.goal)
	var me: Vector3 = world.shore._pier * Vector3(-2.3, 0.1, 8.6)
	await put(me)
	await press("vara")
	await wait(1.8)
	var pool := Vector3(l._shoal.pos.x, 0, l._shoal.pos.y)
	var far := Vector2(pool.x - me.x, pool.z - me.z).length()
	check(l._shoal.show > 0.9 and l._shoal.kind == "sardinha" and far < Fishing.FAR, "bolhas de sardinha ao alcance (%.1f m)" % far)
	check(g.goal.contains("bolhas") and g.target.call().distance_to(pool) < 1.5, "o balaozinho aponta para as bolhas")
	await photo("c_bolhas")
	await _throw(f, me + (pool - me).rotated(Vector3.UP, 0.75))
	check(l._step == "fora", "errou: ele manda recolher")
	await press("pescar")
	await until(func() -> bool: return f.state == Fishing.S.READY, 3.0)
	await _throw(f, pool)
	check(l._step == "esperar" and f._spot == l._shoal, "acertou: ele manda esperar")
	await until(func() -> bool: return f.state == Fishing.S.BITE, 20.0)
	await get_tree().process_frame
	check(g.goal == "Clique!", "a boia afundou")
	hold("pescar")
	await until(func() -> bool: return f.state == Fishing.S.FIGHT, 1.0)
	check(f._catch.id == "sardinha", "e uma sardinha")
	await wait(0.8)
	await photo("d_puxa")
	await until(func() -> bool: return f.tension > 0.96, 8.0)
	await wait(2.5)
	check(f.state in [Fishing.S.FIGHT, Fishing.S.LAND, Fishing.S.SHOW], "na aula a linha nao arrebenta")
	hold("pescar", false)
	for k in 60 * 40:
		if f.state != Fishing.S.FIGHT:
			break
		hold("pescar", f.tension < 0.6)
		await get_tree().process_frame
	hold("pescar", false)
	check(await until(func() -> bool: return Bag.count("sardinha") == 1 and not l.on, 9.0), "pescou a primeira sardinha")
	await wait(1.0)
	await photo("e_pescou")
	check(await until(func() -> bool: return world.story.speech._bubble != null and world.story.speech._bubble.text.contains("Lorraine"), 8.0), "e manda vender para a Lorraine")
	check(not f.lesson, "depois da aula a pesca volta ao normal")
	await press("vara")
	await wait(0.4)


func _throw(f: Fishing, to: Vector3) -> void:
	hold("pescar")
	await wait(0.6)
	var me: Vector3 = player.look.global_position
	f._aim = Vector3(to.x - me.x, 0, to.z - me.z).normalized()
	f._target = Vector3(to.x, me.y, to.z)
	f.set_process(false)
	hold("pescar", false)
	f._enter(Fishing.S.CAST)
	f.set_process(true)
	await until(func() -> bool: return f.state == Fishing.S.WAIT, 4.0)
	await get_tree().process_frame
	await get_tree().process_frame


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
