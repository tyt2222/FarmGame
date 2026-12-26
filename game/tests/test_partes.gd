extends "res://tests/test.gd"
## As partes da vara (RodParts): os bonus na pesca, o save, os baus, a bancada do Otto (RodBench) e o canico do vovo Jonah.
## partes/bancada: so a bancada; partes/combinam --fotos: as varas montadas, na mao.

const NONE := Vector2i(-1, -1)


func run() -> void:
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	Weather.forced = 0.0
	Weather.storm_forced = 0.0
	DayNight.day = 1
	DayNight.hour = 10.0
	await wait(0.4)
	if args.is_empty():
		_rules()
		await _effects()
		await _jonah()
	if args.is_empty() or "bancada" in args:
		await _bench()
	if args.is_empty() or "combinam" in args:
		await _looks()


func _reset() -> void:
	RodParts.restore({})


func _rules() -> void:
	_reset()
	for what: String in ["cast", "heavy", "reel", "tight", "snap", "wait", "luck"]:
		check(RodParts.bonus(what) == 1.0, "a vara do pescador nao muda nada: " + what)
	RodParts.gain("canico_2")
	RodParts.gain("linha_1")
	RodParts.worn = [2, 0, 1]
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Bag.store()))
	Bag.restore({"ferramentas": ["vara", "gancho"]})
	check(RodParts.worn == [0, 0, 0] and RodParts.owned.is_empty(), "save antigo: a vara padrao")
	Bag.restore(kept)
	check(RodParts.worn == [2, 0, 1] and RodParts.owned.size() == 2 and RodParts.news, "as partes voltam do save")
	RodParts.restore({"usa": [1, 9, 1], "tem": ["linha_1", "linha_7", "motor_1", 3]})
	check(RodParts.worn == [0, 0, 1] and RodParts.owned == ["linha_1"], "peca que nao se tem cai na padrao")
	for n in 27:
		RodParts.worn = RodParts.from_code(n)
		if RodParts.code() != n:
			check(false, "codigo %d" % n)
	_reset()
	var got := {}
	for i in 4000:
		for deep: bool in [false, true]:
			var id := RodParts.find(deep)
			var key := id + (" fundo" if deep else "")
			got[key] = int(got.get(key, 0)) + 1
	check(not got.has("linha_2") and got.get("linha_2 fundo", 0) > 100 and got.linha_1 > 400 and got.molinete_2 > 400, "o que vem nos baus: %s" % got)
	RodParts.owned = ["linha_1", "linha_2", "molinete_2"]
	check(range(200).all(func(_i: int) -> bool: return RodParts.find(true) == ""), "com todas, so moedas")
	_reset()


## Segundos segurando ate arrebentar e metros recolhidos num segundo, com um peixe desta forca.
func _fight(k: Array, pull: float) -> Dictionary:
	var f: Fishing = world.fishing
	RodParts.worn = k
	f._enter(f.S.READY)
	f._bob_at = player.look.global_position + Vector3(0, 0, 9.0)
	f._catch = {"id": "robalo", "pull": pull, "way": "corre", "size": 60, "big": 0.5, "kg": 2.0}
	f._enter(f.S.FIGHT)
	hold("pescar")
	var t := 0.0
	var come := 0.0
	while f.state == f.S.FIGHT and t < 20.0:
		f._mood = ""
		f._mood_t = 9.0
		await get_tree().process_frame
		var d: float = get_process_delta_time()
		t += d
		if t >= 1.0 and come == 0.0:
			come = 9.0 - f._dist
		f._dist = maxf(f._dist, 5.0)
	hold("pescar", false)
	f._enter(f.S.READY)
	return {"snap": t, "come": come}


func _effects() -> void:
	var f: Fishing = world.fishing
	var s = world.shore
	await put(s._pier * Vector3(0, 0.9, s.END - 0.5))
	await press("vara")
	await wait(0.5)
	check(f._parts == [0, 0, 0], "a vara padrao na mao")
	var plain := await _fight([0, 0, 0], 1.5)
	var brass := await _fight([0, 1, 0], 1.5)
	var drum := await _fight([0, 2, 0], 1.5)
	var braid := await _fight([0, 0, 1], 1.5)
	var gold := await _fight([0, 0, 2], 1.5)
	var bamboo := await _fight([1, 0, 0], 1.5)
	var deep := await _fight([2, 0, 0], 1.5)
	print("arrebenta (s): padrao %.2f, latao %.2f, tambor %.2f, trancada %.2f, dourada %.2f, bambu %.2f, alto-mar %.2f" % [plain.snap, brass.snap, drum.snap, braid.snap, gold.snap, bamboo.snap, deep.snap])
	check(brass.come > plain.come * 1.25 and brass.snap < plain.snap, "latao recolhe depressa e estica mais")
	check(drum.come < plain.come and drum.snap > plain.snap, "tambor recolhe devagar e estica menos")
	check(braid.snap > plain.snap + 0.7 and gold.snap < plain.snap - 0.2, "trancada aguenta, dourada arrebenta")
	check(bamboo.snap < plain.snap and deep.snap > plain.snap, "bambu sofre com peixe forte, alto-mar nao")
	var far := {}
	for k in 3:
		RodParts.worn = [k, 0, 0]
		var m: Vector2 = world.camera.unproject_position(player.look.global_position + (-world.camera.global_basis.z).slide(Vector3.UP).normalized() * 40.0)
		get_viewport().warp_mouse(m)
		far[k] = Fishing.FAR * RodParts.bonus("cast")
	check(far[1] > 16.0 and far[2] < 10.0, "o bambu joga longe (%.1f m) e o de alto-mar perto (%.1f m)" % [far[1], far[2]])
	RodParts.worn = [1, 1, 1]
	f._enter(f.S.READY)
	check(f._parts == [1, 1, 1] and f._rod.visible, "a vara na mao troca de partes")
	var told := f.tell()
	check(told.size() == Fishing.TOLD and int(told[25]) == RodParts.code(), "e vai para os amigos")
	# um bau com peca
	_reset()
	f._catch = {"id": "bau", "name": "Baú do tesouro", "cm": [60, 60], "pull": 1.2, "tint": "#ffd257", "way": "pesa", "big": 0.5, "size": 60, "kg": 0.0, "coins": 50, "part": "molinete_2"}
	f._bob_at = player.look.global_position + Vector3(0, -0.5, 2.0)
	f._spot = world.spots.spots[0]
	f._enter(f.S.LAND)
	await wait(2.9)
	await photo("a_bau")
	await until(func() -> bool: return f.state == f.S.READY, 5.0)
	check("molinete_2" in RodParts.owned and RodParts.news, "o bau traz a peca")
	check(world.backpack.quests.list().any(func(q: Dictionary) -> bool: return q.id == "vara"), "e a missao de levar ao Otto")
	f.put_away()
	await wait(0.5)


func _bench() -> void:
	var c: Chat = world.chat
	var b: RodBench = world.bench
	_reset()
	RodParts.gain("molinete_2")
	Bag.tools = ["vara", "gancho"]
	Bag.coins = 200
	DayNight.day = 1      # terca de manha: ele passa a manha toda na forja
	DayNight.hour = 9.0
	await wait(0.5)
	await _meet("Otto Brandt")
	await press("acenar")
	await until(func() -> bool: return c.choices.visible, 6.0)
	await wait(0.5)
	check(c.choices.options[0].text == "Trocar peças da vara", "o Otto oferece trocar as pecas")
	await photo("b_otto")
	await press("acenar")
	check(await until(func() -> bool: return b.on, 3.0) and not RodParts.news, "abre a bancada")
	await wait(0.5)
	await photo("c_bancada")
	await _point(b, Vector2i(1, 2))
	check(b._shown == [0, 2, 0] and RodParts.worn == [0, 0, 0], "o mouse mostra a peca antes de trocar")
	await photo("d_mostra")
	await _tap(b._well(1, 2).get_center())
	check(RodParts.worn == [0, 2, 0], "o clique troca")
	await _point(b, Vector2i(0, 1))
	await _tap(b._well(0, 1).get_center())
	check(Bag.coins == 200 and RodParts.worn[0] == 0, "o primeiro clique so pergunta")
	await wait(0.3)
	await photo("e_compra")
	await _tap(b._well(0, 1).get_center())
	check(Bag.coins == 50 and RodParts.worn == [1, 2, 0], "o segundo compra e ja monta")
	await _point(b, Vector2i(2, 2))
	await _tap(b._well(2, 2).get_center())
	await wait(0.3)
	check(RodParts.worn[2] == 0 and Bag.coins == 50, "a que nao se tem nao entra")
	await photo("f_procura")
	await _tap(b._well(0, 0).get_center())
	check(RodParts.worn == [0, 2, 0], "e a padrao volta quando quiser")
	await _tap(b._done().get_center())
	check(not b.on and await until(func() -> bool: return c.choices.visible, 6.0), "fecha e a conversa continua")
	c._end()
	await wait(0.3)
	check(not player.rooted and world.hotbar.visible, "o jogador anda de novo")
	for size: Vector2i in [Vector2i(1680, 720), Vector2i(1024, 768)]:      # cartoes em outras telas: nada se sobrepoe
		b.size = size
		for i in 3:
			for j in i:
				check(not b._card(i).intersects(b._card(j)), "cartoes separados em %s" % size)
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _jonah() -> void:
	var c: Chat = world.chat
	var who := "Grandpa Jonah"
	_reset()
	DayNight.day = 4
	check(not Errands.open("atum"), "antes do dia 6 ele nao pede")
	DayNight.day = 5
	check(Errands.open("atum"), "dia 6 da primavera: o vovo Jonah pede um atum")
	c.talk(who)
	await _read(func() -> bool: return c.choices.visible)
	c.choices._choose(0)
	await _read(func() -> bool: return not c.talking)
	check("atum" in Errands.asked, "aceita")
	Bag.add("atum:ouro", 50.0)
	check(not Errands.found("atum"), "um raro nao conta")
	Bag.add("atum", 30.0)
	check(Errands.found("atum"), "pescou o atum")
	var v: Villager = world.villagers.all[who]
	await put(v.position + Vector3(0, 0.05, 1.2))
	c.talk(who)
	await _read(func() -> bool: return not c.talking)
	check("atum" in Errands.done and "canico_2" in RodParts.owned and RodParts.news and Bag.count("atum") == 0 and Bag.count("atum:ouro") == 1, "ele fica com o atum e da o canico")
	Bag.restore({"ferramentas": ["vara", "gancho"]})


## As tres varas inteiras na mao, e uma misturada.
func _looks() -> void:
	var f: Fishing = world.fishing
	var s = world.shore
	await put(s._pier * Vector3(0, 0.9, s.END - 0.5))
	player.look.rotation.y = 0.0
	f._enter(f.S.AWAY)
	await wait(0.3)
	for k: Array in [[0, 0, 0], [1, 1, 1], [2, 2, 2], [1, 2, 2]]:
		RodParts.worn = k
		f.take_out()
		await wait(0.6)
		check(f._parts == k and f._rod.get_child_count() == 4, "na mao: %s" % [k])
		f._spot = {}
		f._bob_at = player.look.global_position + Vector3(0, -0.8, 6.0)
		f._thrown = true
		f._enter(f.S.WAIT)
		await wait(0.8)
		var t: Transform3D = player.look.global_transform
		await photo("g_mao_%d%d%d" % k, t * Vector3(1.5, 1.35, 1.3), t * Vector3(0, 0.95, 0.35), 45.0)
		f.drop()
		await wait(0.2)
	_reset()


func _point(b: RodBench, at: Vector2i) -> void:
	var e := InputEventMouseMotion.new()
	e.position = get_viewport().get_screen_transform() * b._well(at.x, at.y).get_center()
	e.global_position = e.position
	Input.parse_input_event(e)
	await wait(0.35)


func _tap(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = get_viewport().get_screen_transform() * at
	m.global_position = m.position
	Input.parse_input_event(m)
	await get_tree().process_frame
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = m.position
		e.global_position = m.position
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait(0.1)


func _read(over: Callable) -> void:
	for n in 40:
		if await until(over, 0.45):
			return
		if not world.chat.choices.visible:
			await press("acenar")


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
