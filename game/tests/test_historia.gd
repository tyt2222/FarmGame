extends "res://tests/test.gd"
## O comeco do jogo: chegada com o prefeito, Ben, taverna, a manha com o Jake e a entrega do barco. E o save.


func _init() -> void:
	step = "chegada"


## historia: o primeiro dia; historia/manha: volta de um save parado nesse passo e vai ate o fim; historia/menu: jogo novo pelo menu.
func start() -> void:
	skip_menu = not "menu" in args
	if "manha" in args:
		step = "manha"
		tools = []
		taught = false
	await super.start()


## Passa as falas ate a condicao valer, fotografando as pedidas {numero da fala: nome}.
func talk(stop: Callable, shots := {}, limit := 90.0) -> int:
	var said := 0
	var last: Object = null
	var frames := int(limit * 60.0)
	while frames > 0 and not stop.call():
		frames -= 1
		var sp: Speech = world.story.speech
		if sp.talking():
			var b := sp._bubble
			if b != last:
				last = b
				said += 1
			b.shown = b.text.length()
			if b.age > 0.3:
				if shots.has(said):
					await wait(1.6)
					await photo(shots[said])
				await press("acenar")
		await get_tree().process_frame
	return said


func run() -> void:
	var st: Story = world.story
	var free := func() -> bool: return not st.scene
	if "manha" in args:
		await talk(func() -> bool: return st._jake != null and free.call(), {2: "h_acorda"})
		check(st._jake != null and st._jake.walking and world.houses.inside == "" and world.ship.model == "trawler", "a manha recomeca do save")
		await _delivery(st, free)
		return
	if "menu" in args:
		await press("ui_down")
		await press("ui_accept")
		check(await until(func() -> bool: return world.menu == null and st.scene, 12.0), "Jogar comeca a chegada")
		await talk(func() -> bool: return Story.step == "ben" and free.call())
		check(Story.step == "ben" and world._screen.visible, "e chega ao pier")
		return
	await wait(1.0)
	check(st.scene and world.ship.aboard(player.global_position), "comeca a bordo do barco do correio")
	await until(func() -> bool: return st.speech.talking() and st.speech._bubble.shown > 22.0, 8.0)
	check(st.speech._voice.stream != null and st.speech._bubble.shown < st.speech._bubble.text.length(), "a vozinha acompanha as letras")
	await photo("a_letras")
	await wait(13.0)      # quem demora na fala do carteiro: o barco ja encostou
	await talk(func() -> bool: return world.ship.moored and st.speech._bubble == null, {1: "a_mar"})
	var frames := Engine.get_process_frames()
	check(await until(func() -> bool: return st.speech.talking(), 12.0), "o prefeito fala")
	var took := (Engine.get_process_frames() - frames) / 60.0
	var abel: Villager = world.villagers.all["Mayor Abel Thorne"]
	check(took < 7.5 and not abel.walking and abel.position.distance_to(st._pier(0, 8.0)) < 0.3, "o prefeito ja esta la quando o jogador desce (%.1f s)" % took)
	await photo("b_pier")
	await talk(func() -> bool: return Story.step == "ben" and free.call(), {1: "c_prefeito", 3: "d_resposta"})
	check(Story.step == "ben" and free.call(), "conversou com o prefeito")
	check(player.position.distance_to(st._pier(0, 9.5)) < 1.0, "desceu no pier")
	await photo("e_objetivo")
	check(await until(func() -> bool: return not world.ship.visible, 20.0), "o barco do correio foi embora")
	var ben := st._body("Ben Hale")
	var toward := (ben.global_basis.z * Vector3(1, 0, 1)).normalized()
	await put(ben.global_position - toward * 1.3 + Vector3.UP * 0.1)
	check(await until(func() -> bool: return st.hint != "", 3.0), "dica de conversar com o Ben")
	await press("acenar")
	await talk(func() -> bool: return Story.step == "taverna" and free.call(), {1: "f_ben"})
	check(Story.step == "taverna", "conversou com o Ben")
	await put(world.houses.at["jo"] * Vector3(0, 0.1, -0.8))
	await press("acenar")
	await until(func() -> bool: return world.houses.inside == "jo" and not world.houses._busy)
	await wait(0.5)
	await walk(st._room("jo") * Vector3(1.0, 0, -2.3), func() -> bool: return st.hint != "")
	check(st.hint != "", "dica de conversar com a Jo")
	await press("acenar")
	await talk(func() -> bool: return Story.step == "quarto" and free.call(), {1: "g_jo"})
	await world.houses._travel(st._room(Story.LOFT) * (Story.BEDS[0] + Vector3(0, 0.05, 0)), Vector3.LEFT, Story.LOFT)
	check(await until(func() -> bool: return st.hint == "E  dormir", 2.0), "dica de dormir")
	await press("acenar")
	await talk(func() -> bool: return Story.step == "manha" and st._jake != null and free.call())
	check(DayNight.day == 1 and absf(DayNight.hour - 7.0) < 0.2, "acordou no dia seguinte (%s)" % DayNight.clock())


## Segunda metade: seguir o Jake e receber o barco.
func _delivery(st: Story, free: Callable) -> void:
	await wait(1.0)
	await photo("i_jake")
	# fica para tras: o Jake espera
	await wait(6.0)
	var where: Vector3 = st._jake.position
	await wait(1.5)
	check(st._jake.walking and st._jake.position.distance_to(where) < 0.1, "o Jake espera quem fica para tras")
	# o ritmo do jogador: correndo ele corre, andando ele anda
	for run: bool in [true, false]:
		if not run:
			hold("caminhar")
		var gait: float = Player.RUN if run else Player.WALK
		await put(st._jake.position - Vector3(sin(st._jake._heading()), 0, cos(st._jake._heading())) * 2.8 + Vector3.UP * 0.1)
		var ran := Vector3.ZERO
		for k in 3:
			ran = st._jake.position
			await walk(st._jake.position, func() -> bool: return st._jake.position.distance_to(player.position) < 1.2, 1.0)
		var fast: float = st._jake.pace
		check(st._jake.walking and fast > gait * 0.95 and fast < gait * 1.25 and st._jake.look._anim == ("correr" if run else "andar"), "o Jake %s com o jogador (%.1f m/s, %s)" % ["corre" if run else "anda", fast, st._jake.look._anim])
		await photo("i_corre" if run else "i_anda")
		if not run:
			hold("caminhar", false)
	st._jake.leash = 0.0
	st._jake.s = maxf(st._jake.s, st._jake.length() - 4.0)
	await until(func() -> bool:
		if st._jake:
			st._jake.leash = 0.0
			player.global_position = st._jake.position + Vector3(0, 0.1, -2.0)
		return st.scene, 30.0)
	check(st.scene, "o Jake chegou ao pier")
	await talk(func() -> bool: return Story.step == "barco" and free.call(), {1: "j_barco", 2: "j_alcapao"}, 40.0)
	check(Story.step == "barco" and st.guide.goal.contains("alçapão"), "o Jake manda descer: " + st.guide.goal)
	await put(world.ship.to_global(Trawler.HATCH + Vector3(-0.4, 0.1, 0.0)))
	check(await until(func() -> bool: return world.skipper.hint == "E  descer", 3.0), "o alcapao abre, sem leme ainda (%s)" % world.skipper.hint)
	await press("acenar")
	await until(func() -> bool: return st.scene, 6.0)
	var ben: Villager = world.villagers.all["Ben Hale"]
	await wait(1.6)
	check(ben.visible and ben._act == "martelar", "o Ben martela a parede")
	await photo("k_martela")
	await talk(func() -> bool: return ben._act == "", {}, 12.0)
	await wait(0.1)
	await photo("k_susto")
	await talk(func() -> bool: return st._met and free.call(), {2: "k_ben", 7: "k_bau"}, 60.0)
	check(st._met and not "vara" in Bag.tools, "o Ben fala do bau")
	var trunk: Trunk = world.skipper.trunk
	check(await walk(trunk.global_position + Vector3(-0.8, 0, 0), func() -> bool: return st.hint != ""), "da para chegar ao bau")
	check(st.hint == "E  abrir o baú" and world.skipper.hint == "", "dica do bau: " + st.hint)
	await press("acenar")
	await wait(1.25)
	check(trunk.opened, "a tampa abre")
	await photo("l_aberto")
	check(await until(func() -> bool: return "vara" in Bag.tools, 4.0), "a vara sai do bau")
	await wait(1.4)
	await photo("l_vara")
	await talk(func() -> bool: return Story.step == "livre" and free.call(), {}, 30.0)
	check(Story.step == "livre" and world.ship.moored and world.ship.model == "trawler", "o barco e do jogador")
	await photo("l_quarto")
	await until(func() -> bool: return st._can_talk(), 5.0)
	await put(Skipper.ROOM_AT + Skipper.LADDER)
	check(await until(func() -> bool: return world.skipper.hint == "E  subir", 3.0), "e da para subir")
	await press("acenar")
	await until(func() -> bool: return world.houses.inside == "" and not world.skipper._busy, 6.0)
	var jonah: Villager = world.villagers.all["Grandpa Jonah"]
	check(jonah.visible and not jonah.walking and jonah.position.distance_to(world.shore._pier * Vector3(-2.7, 0, 9.9)) < 1.0, "o Jonah ja esta no pier")
	check(not world.villagers.held.has("Ben Hale") and ben.visible, "e o Ben voltou para a ilha")
	check(await until(func() -> bool: return st.speech._bubble != null and (st.speech._bubble.text.contains("Ei") or st.speech._bubble.text.contains("Aqui")), 8.0), "o Jonah chama")
	await wait(0.8)
	await photo("m_jonah")
	check(await walk(world.ship.to_global(Vector3(0.7, 0.48, -1.75))) or world.ship.aboard(player.global_position), "anda no barco")
	await _saving()


func _saving() -> void:
	SaveGame.on = true
	await wait(0.2)
	DayNight.day = 3
	DayNight.hour = 14.5
	SaveGame.store(world)
	Story.step = "chegada"
	DayNight.day = 0
	SaveGame.data = {}
	SaveGame._read = false
	SaveGame.read()
	check(Story.step == "livre" and DayNight.day == 3 and absf(DayNight.hour - 14.5) < 0.1, "o save guarda a historia, o dia e a hora")
	check(SaveGame.data.a_bordo and SaveGame.ship().moored, "e onde ficaram o jogador e o barco")
	get_tree().reload_current_scene()
	await wait(0.1)
	await until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.get("player") != null)
	world = get_tree().current_scene
	player = world.player
	await wait(0.6)
	check(world.ship.aboard(player.global_position) and not world.story.scene, "volta a bordo, sem repetir a cena")
	SaveGame.wipe()
	check(Story.step == "chegada" and not FileAccess.file_exists(SaveGame.FILE), "comecar de novo apaga o save")
	SaveGame.on = false
