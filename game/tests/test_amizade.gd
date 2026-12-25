extends "res://tests/test.gd"
## Coracoes e presentes: as abas da mochila, o retrato de cada morador, dar um peixe da mao, o que cada um adora, o limite de um por
## dia, encher ate 8 (10 com quem da para casar) e o save. amizade/cenas: as cenas especiais (amizade/cenas/rook: so a dele).

const HER := "Marina Cole"


func run() -> void:
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	if args and args[0] == "cenas":
		await _scenes(args[1] if args.size() > 1 else "")
		return
	DayNight.day = 1
	DayNight.hour = 10.0
	await wait(0.4)
	for name: String in Residents.ALL:
		check(Affection.LOVES.has(name) and Affection.LOVES[name][0].all(func(id: String) -> bool: return not Bag.kind(id).is_empty()), name + " adora alguma coisa")
	for name: String in Routines.PLACES:
		check(Friends.WHERE.has(name), "a aba sabe dizer onde fica " + name)
	check(Affection.most(HER) == 10 and Affection.most("Ben Hale") == 8 and Affection.most("Nina Barlow") == 8, "10 coracoes so com quem da para casar")
	var b: Backpack = world.backpack
	var f: Friends = b.friends
	await key(KEY_TAB)
	check(b.open and b.page == 0 and not f.visible, "TAB abre no inventario")
	await wait(0.3)
	await photo("a_mochila")
	await _tap(b._tab_at(1).get_center())
	check(f.visible and not b.quests.visible, "a aba Amizades")
	await wait(1.6)
	check(f._faces.size() == 20, "os 20 retratos")
	check(f.chosen == "Mayor Abel Thorne" or Affection.knows(f.chosen), "comeca em quem ja se conhece (%s)" % f.chosen)
	await photo("b_amizades")
	var i := f._names.find(HER)
	await _tap(f.position + f._card(i).get_center())
	check(f.chosen != HER, "quem nao se conhece nao abre")
	await key(KEY_ESCAPE)
	check(not b.open and not f.visible, "Esc fecha")
	# presentes
	var c: Chat = world.chat
	await _gift(HER, "sardinha", 0)
	check(int(Chat.bonds[HER]) == Affection.TALK + Affection.GIFT and Bag.count("sardinha") == 0, "conversa e presente comum (%d)" % Chat.bonds[HER])
	Bag.add("atum", 20.0)
	Bag.hand = _hold("atum")
	c.who = HER
	check(not c._giftable(), "um presente por dia")
	DayNight.day = 2
	await wait(0.3)
	Chat.bonds[HER] = 2
	await _gift(HER, "atum", 0, "c_presente")
	check(int(Chat.bonds[HER]) == 2 + Affection.TALK + Affection.LOVED and Affection.hearts(HER) == 1, "o que ela adora vale mais, e enche um coracao")
	DayNight.day = 3
	await wait(0.3)
	await _gift(HER, "cavala", 1)
	check(Bag.count("cavala") == 1 and int(Chat.gifts[HER]) == 2, "desistir nao da o peixe")
	# cheio
	for k in 80:
		Affection.gain(HER, 3)
		Affection.gain("Ben Hale", 3)
	check(Affection.hearts(HER) == 10 and Affection.hearts("Ben Hale") == 8, "enche e para")
	Chat.bonds.merge({"Jo Marsh": 15, "Lia Hart": 52, "Rook": 27, "Nina Barlow": 33, "Grandpa Jonah": 8}, true)
	for name: String in ["Lia Hart", "Rook", "Nina Barlow", "Grandpa Jonah"]:
		Chat.met[name] = 1
	b.show_page(1)
	f.chosen = "Lia Hart"
	await wait(0.6)
	await photo("d_coracoes")
	await _tap(f.position + f._card(f._names.find("Rook")).get_center())
	check(f.chosen == "Rook", "clicar no cartao mostra a pessoa")
	b.toggle()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Chat.store()))
	Chat.restore({})
	check(Affection.hearts(HER) == 0, "jogo novo sem amigos")
	Chat.restore(kept)
	check(Affection.hearts(HER) == 10 and int(Chat.gifts[HER]) == 2, "a amizade volta do save")


## Convida ao conversar, leva ao lugar, acontece uma vez so e devolve o jogo.
func _scenes(only: String) -> void:
	var c: Chat = world.chat
	Weather.forced = 0.0
	Weather.storm_forced = 0.0
	for name: String in HeartScenes.ALL:
		if only != "" and not only in name.to_lower():
			continue
		var s: Dictionary = HeartScenes.ALL[name][0]
		DayNight.day += 1
		DayNight.hour = maxf(s.from + 1.0, 10.0)
		await wait(0.3)
		var tag := name.to_lower().replace(" ", "_").replace(".", "")
		check(not world.hearts.ready(name), name + ": sem coracoes, nada")
		Chat.bonds[name] = 12
		var v: Villager = world.villagers.all[name]
		v.settle(world.villagers.spot(name, "fonte:0"))
		world.villagers.held[name] = true
		await wait(0.2)
		await put(v.look.global_position + Vector3(0, 0.05, 1.3))
		check(world.hearts.ready(name), name + ": com dois, convida")
		c.talk(name)
		check(await until(func() -> bool: return c.choices.visible, 3.0), "o convite")
		c.choices._choose(0)
		check(await until(func() -> bool: return world.story.speech.talking() and world.story.scene, 6.0), "a cena comeca")
		await wait(1.0)
		await photo(tag + "_1")
		var shot := false
		for i in 60:
			if c.choices.visible:
				await wait(0.3)
				await photo(tag + "_3")
				c.choices._choose(i % 2)
				await wait(0.5)
			elif not shot and i == 3:
				shot = true
				await wait(1.3)
				await photo(tag + "_2")
			if not world.story.scene:
				break
			await press("acenar")
			await wait(0.35)
		check(not world.story.scene and world.camera.current and not player.busy, "e o jogo volta")
		check(int(Chat.scenes.get(name, 0)) == 2 and Affection.points(name) == 12 + Affection.TALK + HeartScenes.PRIZE and not world.hearts.ready(name), "uma vez so (%d pontos)" % Affection.points(name))
		check(not world.villagers.held.has(name) and world.villagers.floor_at(player.position.x, player.position.z) > 0.0, "cada um segue o seu caminho")


func _hold(id: String) -> int:
	for i in range(Bag.TOOLS, Bag.BAR):
		if Bag.slots[i].get("id", "") == id:
			world.hotbar.picked = i
			return i
	return -1


## Conversa com o peixe na mao e responde a opcao k.
func _gift(name: String, id: String, k: int, shot := "") -> void:
	var c: Chat = world.chat
	Bag.slots = Bag._empty()
	Bag.add(id, 1.0)
	_hold(id)
	var v: Villager = world.villagers.all[name]
	v.settle(world.villagers.spot(name, "fonte:0"))
	world.villagers.held[name] = true
	await wait(0.3)
	var f := v.look.global_basis.z
	await put(v.look.global_position + Vector3(f.x, 0.05, f.z).normalized() * 1.3)
	c.talk(name)
	check(await until(func() -> bool: return c.choices.visible, 3.0) and c.choices.options[0].text.begins_with("É um presente"), "com o peixe na mao, da para dar")
	await wait(0.4)
	if shot != "":
		await photo(shot)
	c.choices._choose(k)
	await wait(0.7)
	if shot != "":
		check(world.story.guide._cheers.size() > 0, "sobem coracoes")
		await photo(shot + "_2")
	c._end()
	await wait(0.2)


func _tap(at: Vector2) -> void:
	for motion: bool in [true, false]:
		if motion:
			var m := InputEventMouseMotion.new()
			m.position = get_viewport().get_screen_transform() * at
			m.global_position = m.position
			Input.parse_input_event(m)
			await get_tree().process_frame
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait(0.1)
