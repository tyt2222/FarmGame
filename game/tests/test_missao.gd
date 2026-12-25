extends "res://tests/test.gd"
## Missoes dadas por moradores (Errands): os gatilhos, a Nina que vem correndo pedir o ursinho, o gancho que o tira da agua atras do
## farol, a entrega e o save. E o gancho em terra, sem respingo.

const NINA := "Nina Barlow"
const BEAR := "ursinho"


func run() -> void:
	var c: Chat = world.chat
	var e: Errands = world.errands
	var h: Hook = world.hook
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	Weather.forced = 0.0
	Weather.storm_forced = 0.0
	# calendario e gatilhos
	DayNight.day = 15
	check(DayNight.date() == "16 de primavera" and DayNight.season() == 0, "o dia 16 e " + DayNight.date())
	check(Errands.due({"from": [0, 16]}, NINA) and Errands.due({"from": [0, 16], "until": [0, 16]}, NINA), "vale no dia 16 da primavera")
	DayNight.day = 16
	check(Errands.due({"from": [0, 16]}, NINA) and not Errands.due({"from": [0, 16], "until": [0, 16]}, NINA), "no 17, so a que nao tem fim")
	DayNight.day = 112 + 15
	check(Errands.due({"from": [0, 16], "until": [0, 16]}, NINA), "e volta no ano seguinte")
	DayNight.day = 30
	check(DayNight.date() == "3 de verão" and not Errands.due({"hearts": 1}, NINA) and not Errands.due({"after": [BEAR]}, NINA), "coracoes e outra missao antes")
	for id: String in Errands.ALL:
		var m: Dictionary = Errands.ALL[id]
		check(Lines.ALL.has(m.who) and (m.has("fish") and not Fish.info(m.fish).is_empty() and Items.icons.has(m.fish) or m.has("item") and Items.is_stuff(m.item) and Flotsam.KINDS.has(m.item) and Items.icons.has(m.item)), id + ": tem pessoa, peca e icone")
	DayNight.day = 1
	DayNight.hour = 10.0
	await wait(0.5)
	check(not Errands.open(BEAR) and e._bear != null and e._bear.visible, "no dia 2 o ursinho ainda esta na cama")
	# ela vem
	DayNight.day = 2
	await wait(0.4)
	Bag.tools = ["vara"]
	check(not Errands.open(BEAR), "sem o gancho ela nao pede")
	Bag.tools = ["vara", "gancho"]
	await wait(0.1)
	check(Errands.open(BEAR) and not e._bear.visible, "dia 3: a cama esta vazia")
	var v: Villager = world.villagers.all[NINA]
	v.settle(world.villagers.spot(NINA, "fonte:0"))
	await put(v.position + Vector3(0, 0.05, 7.0))
	check(await until(func() -> bool: return e._coming == BEAR, 6.0), "ela ve o jogador e vem")
	await wait(0.7)
	await photo("a_vem")
	check(await until(func() -> bool: return c.talking and c.who == NINA, 10.0), "chega e fala")
	await photo("b_fala")
	await _read(func() -> bool: return c.choices.visible)
	await wait(0.4)
	await photo("c_pede")
	c.choices._choose(1)
	await _read(func() -> bool: return not c.talking)
	check(not BEAR in Errands.asked and await until(func() -> bool: return not world.villagers.held.has(NINA), 2.0), "agora nao: ela volta para o que fazia")
	e._rest = 0.0
	await wait(0.6)
	check(e._coming == "", "e nao insiste no mesmo dia")
	c.talk(NINA)
	await _read(func() -> bool: return c.choices.visible)
	c.choices._choose(0)
	await _read(func() -> bool: return not c.talking)
	check(BEAR in Errands.asked and Quests.tracked == BEAR and world.backpack.quests.list().any(func(q: Dictionary) -> bool: return q.id == BEAR), "aceita e entra nas missoes")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Errands.store()))
	Errands.restore({})
	Errands.restore(kept)
	check(BEAR in Errands.asked, "volta do save")
	# em terra
	await put(Vector3(1.2, world.height(1.2, 8.0) + 0.05, 8.0))
	await key(KEY_2)
	await wait(0.4)
	_splashes = 0
	await _throw(h, player.look.global_position + Vector3(0, 0, 5.0))
	check(await until(func() -> bool: return h.state == h.S.HOME, 4.0), "em terra o gancho volta")
	var rings: float = h._ripple
	await wait(0.2)
	check(_splashes == 0 and h._ripple > rings, "sem respingo nem ondinha")
	await until(func() -> bool: return h.state == h.S.READY, 3.0)
	# atras do farol
	var it: Dictionary = world.flotsam.pinned(BEAR)
	check(not it.is_empty(), "o ursinho esta na agua")
	var out: Vector2 = (it.pos - world.lighthouse.center).normalized()
	var r := 2.5
	while world.lighthouse.islet(world.lighthouse.center.x + out.x * r, world.lighthouse.center.y + out.y * r) > 0.8:
		r += 0.1
	var from: Vector2 = world.lighthouse.center + out * r
	await put(Vector3(from.x, world.height(from.x, from.y) + 0.05, from.y))
	check(it.pos.distance_to(from) < Hook.FAR - 2.0, "ao alcance de quem esta na ilhota (%.1f m)" % it.pos.distance_to(from))
	await wait(2.0)
	var goal := Vector3(it.pos.x, 0.0, it.pos.y)
	var side := Vector3(-out.y, 0, out.x)
	await photo("d_boia", goal + side * 1.6 + Vector3(-out.x, 0.75, -out.y) * 1.2, goal + Vector3.UP * 0.2, 40.0)
	world.camera.yaw = rad_to_deg(atan2(-out.x, -out.y))
	await wait(0.6)
	await photo("e_procura")
	_splashes = 0
	await _throw(h, goal + Vector3(out.x, 0, out.y) * 0.8)
	check(await until(func() -> bool: return h.state == h.S.OUT, 4.0) and _splashes > 0, "na agua, respinga")
	hold("pescar")
	check(await until(func() -> bool: return h._stuck.size() == 1, 5.0), "o ursinho gruda")
	await photo("f_puxa")
	check(await until(func() -> bool: return h.state == h.S.READY, 12.0), "e vem")
	hold("pescar", false)
	await wait(0.2)
	await photo("g_achou")
	check(Errands.found(BEAR) and Bag.stuff("madeira") == 0 and world.flotsam.pinned(BEAR).is_empty(), "vai para a mochila")
	check(world.story.guide.goal.begins_with("Leve"), "agora e levar de volta: " + world.story.guide.goal)
	Bag.restore(JSON.parse_string(JSON.stringify(Bag.store())))
	check(Errands.found(BEAR), "o ursinho volta do save")
	await key(KEY_2)
	# entrega
	v.settle(world.villagers.spot(NINA, "fonte:0"))
	await put(v.position + Vector3(0, 0.05, 1.2))
	var coins := Bag.coins
	var was := Affection.points(NINA)
	c.talk(NINA)
	await wait(1.2)
	await photo("h_devolve")
	await _read(func() -> bool: return not c.talking)
	check(BEAR in Errands.done and Bag.stuff(BEAR) == 0 and Bag.coins == coins + 25 and Affection.points(NINA) >= was + Affection.FAVOR, "entregue: moedas e amizade")
	await wait(0.2)
	check(e._bear.visible and Errands.for_now(NINA) == "", "o ursinho volta para a cama")


var _splashes := 0


func _ready() -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Splash:
			_splashes += 1)


func _read(ready: Callable) -> void:
	for i in 40:
		if await until(ready, 0.45):
			return
		if not world.chat.choices.visible:
			await press("acenar")


func _throw(h: Hook, goal: Vector3) -> void:
	hold("pescar")
	await wait(0.4)
	h._aim = (goal - player.look.global_position).slide(Vector3.UP).normalized()
	h._target = goal
	h.state = h.S.CHARGE
	h._enter(h.S.CAST)
	hold("pescar", false)
