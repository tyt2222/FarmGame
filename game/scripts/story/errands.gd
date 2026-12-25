class_name Errands
extends Node
## Missoes dadas por moradores, todas pela tabela ALL: quando os gatilhos de "when" valem e o jogador passa por perto, a pessoa larga
## o que faz, vai ate ele e pede. Missao nova = uma entrada em ALL (e, se for de achar no mar, uma peca em Flotsam.KINDS).
##
## when, tudo opcional: from [estacao, dia] (desse dia em diante), until [estacao, dia] (com ele, so nessa janela, todo ano; igual ao
## from, so nesse dia), tools (ferramentas que ja tem), hearts (coracoes com a pessoa), after (missoes ja feitas).
## Estacoes: DayNight.SEASONS, 0 = primavera.
## call: o que grita ao vir. say: a conversa; a ultima fala espera a resposta yes/no. sure/later: o que diz depois de cada uma.
## wait: quando se fala com ela sem ter achado. item: o recurso (Bag.STUFF) que se leva de volta, que boia em at (Errands._where).
## fish, no lugar de item: um peixe comum desta especie, que ele mesmo pesca. gives: a peca da vara (RodParts) que se ganha. pace: a pressa com que vem.
## goal/back: o objetivo antes e depois de achar. thanks: a entrega. coins: a recompensa, alem de Affection.FAVOR.
const ALL := {
	"ursinho": {"who": "Nina Barlow", "title": "O ursinho da Nina", "when": {"from": [0, 3], "tools": ["gancho"]},
		"call": ["Ei! Ei, espera!", "Me ajuda! Por favor!"],
		"say": ["Você viu o *Capitão Pompom*? É o meu ursinho!", "Eu brincava lá no *farol* e veio uma onda grandona... e levou ele!", "Você tem um *gancho*, não tem? Pega ele para mim?"],
		"yes": "Vou trazer ele de volta!", "no": "Agora não posso",
		"sure": "Obrigada, obrigada! Ele deve estar na água, *atrás do farol*. Ele não sabe nadar!", "later": "Tá bom... Eu espero aqui. Ele também.",
		"wait": ["Achou o Capitão Pompom? Ele está na água, *atrás do farol*!", "Joga o gancho nele! Mas com carinho, tá?"],
		"item": "ursinho", "at": "farol", "goal": "Pesque o ursinho com o gancho, atrás do farol", "back": "Leve o ursinho de volta para a Nina",
		"thanks": ["CAPITÃO POMPOM! Você está todo molhado!", "Ele disse que viu um *peixe gigante*. E que não teve medo. Só um pouquinho.", "Toma, é a minha mesada *inteirinha*. Você é a pessoa mais legal da ilha!"], "coins": 25},
	"atum": {"who": "Grandpa Jonah", "title": "O caniço guardado", "when": {"from": [0, 6], "tools": ["vara"]}, "pace": 1.7,
		"call": ["Ô, do barco! Espere aí!", "Um minutinho, por favor!"],
		"say": ["Vi você pescando. Mas em *alto-mar* o peixe é outro, sabia?", "Eu tenho um *caniço de alto-mar* guardado, dos meus tempos de barco. Está lá, juntando poeira.", "Me traga um *atum*, para eu lembrar do gosto, e ele é seu. Que tal?"],
		"yes": "Trago um atum!", "no": "Agora não posso",
		"sure": "O atum nada longe, em *alto-mar*. Vá de barco e procure as bolhas. E tenha paciência com ele!", "later": "Sem pressa. Ele me esperou vinte anos, espera mais um dia.",
		"wait": ["Nada de atum ainda? É em *alto-mar*, longe da praia.", "Atum mergulha. Quando ele descer, *solte a linha*."],
		"fish": "atum", "goal": "Pesque um atum em alto-mar para o vovô Jonah", "back": "Leve o atum para o vovô Jonah",
		"thanks": ["Olha o tamanho disso! Já estou sentindo o cheiro da panela.", "Trato é trato. O *caniço de alto-mar* é seu.", "Leve para o *Otto*, na forja. Ele troca a peça para você."], "coins": 0, "gives": "canico_2"},
}
const SEE := 9.0               # de onde a pessoa ve o jogador e vem
const STOP := 1.5
const LOSE := 18.0             # longe assim, desiste
const RUN := 3.1               # m/s
const AGAIN := 25.0            # segundos ate tentar de novo

static var asked: Array = []   # aceitas
static var done: Array = []

var world
var _no := {}                  # id -> dia em que o jogador disse que nao podia: so volta a correr atras dele no outro
var _coming := ""              # a missao de quem esta vindo
var _goal := Vector3.ZERO
var _late := 0.0
var _rest := 3.0
var _bear: Node3D              # o que esta na cama da Nina


static func store() -> Dictionary:
	return {"aceitas": asked, "feitas": done}


static func restore(from: Dictionary) -> void:
	asked = Array(from.get("aceitas", [])).filter(func(id: Variant) -> bool: return ALL.has(id))
	done = Array(from.get("feitas", [])).filter(func(id: Variant) -> bool: return ALL.has(id))


# ------------------------------------------------------------------ em que ponto esta
## Os gatilhos valem hoje?
static func due(when: Dictionary, who: String) -> bool:
	if when.has("from"):
		var from: int = when.from[0] * DayNight.SEASON + when.from[1] - 1
		if when.has("until"):
			var now := DayNight.day % (DayNight.SEASON * 4)
			if now < from or now > int(when.until[0] * DayNight.SEASON + when.until[1] - 1):
				return false
		elif DayNight.day < from:
			return false
	return when.get("tools", []).all(func(t: String) -> bool: return t in Bag.tools) and Affection.hearts(who) >= int(when.get("hearts", 0)) and when.get("after", []).all(func(id: String) -> bool: return id in done)


## Falta pedir.
static func open(id: String) -> bool:
	return Story.step == Story.FREE and Chat.paid and not id in asked and not id in done and due(ALL[id].when, ALL[id].who)


static func found(id: String) -> bool:
	return id in asked and (Bag.count(ALL[id].fish) if ALL[id].has("fish") else Bag.stuff(ALL[id].item)) > 0


## A missao que esta pessoa tem para pedir, ou para receber de volta, ou "".
static func for_now(who: String) -> String:
	for id: String in ALL:
		if ALL[id].who == who and (found(id) or open(id)):
			return id
	return ""


## O que ela diz se ainda nao se achou, ou "".
static func waiting(who: String) -> String:
	for id: String in asked:
		if ALL[id].who == who and not found(id):
			return ALL[id].wait.pick_random()
	return ""


# ------------------------------------------------------------------ vir pedir
func _process(delta: float) -> void:
	if Story.step != Story.FREE or not world.villagers.ready_to_walk:
		return
	for id: String in ALL:
		if ALL[id].has("item"):
			_float(id)
	if not _bear:
		_bear = (world.houses._rooms["barlow"] as Node3D).get_meta("t_pelucia", null)
	if _bear:
		_bear.visible = not ("ursinho" in asked or open("ursinho"))
	if _coming != "":
		_come(delta)
		return
	_rest -= delta
	if _rest > 0.0 or not _can():
		return
	for id: String in ALL:
		if open(id) and int(_no.get(id, -1)) != DayNight.day and _sees(ALL[id].who):
			_start(id)
			return


func _can() -> bool:
	return world.houses.inside == "" and not world.chat.talking and not world.on_ship and not world.board.reading and not world.backpack.open and world.chat._free()


func _sees(who: String) -> bool:
	var v: Villager = world.villagers.all[who]
	return not world.villagers.held.has(who) and not v.spot.is_empty() and not v.spot.get("work") and v.visible and v.position.distance_to(world.player.global_position) < SEE


func _start(id: String) -> void:
	var crowd: Villagers = world.villagers
	var v: Villager = crowd.all[ALL[id].who]
	_coming = id
	_late = 0.0
	crowd.held[v.id] = true
	crowd._release(v.id)
	v.pace = ALL[id].get("pace", RUN)
	_head_for(v)
	var d: Dictionary = Lines.ALL[v.id]
	world.story.speech.say(func() -> Vector3: return world.story._head(v.look), d.nome, ALL[id].call.pick_random(), Color(str(d.tint)), 2.2, v.look)


func _head_for(v: Villager) -> void:
	var crowd: Villagers = world.villagers
	_goal = world.player.global_position
	var p := _goal + (v.position - _goal).slide(Vector3.UP).normalized() * 1.2
	p.y = crowd.floor_at(p.x, p.z)
	var to: Dictionary = world.story._place(v.id, p, world.story._yaw(p, _goal))
	var way := crowd.way(v.here(), to, true)
	if way.size() < 2:
		way = crowd._even([v.position, p])
	v.go(to, [{"way": way, "home": ""}])


func _come(delta: float) -> void:
	var v: Villager = world.villagers.all[ALL[_coming].who]
	if world.chat.talking and world.chat.who == v.id:      # a conversa e que manda
		return
	var me: Vector3 = world.player.global_position
	var far := v.position.distance_to(me)
	_late += delta
	if _late > 20.0 or far > LOSE or not _can():
		_let_go()
	elif far < STOP:
		v.settle(world.story._place(v.id, v.position, world.story._yaw(v.position, me)), true)
		await world.chat.talk(v.id)
		_let_go()
	elif _goal.distance_to(me) > 1.0 or not v.walking:
		_head_for(v)


func _let_go() -> void:
	if _coming == "":
		return
	var who: String = ALL[_coming].who
	_coming = ""
	_rest = AGAIN
	(world.villagers.all[who] as Villager).pace = Villager.PACE * float(Routines.ALL[who].get("passo", 1.0))
	world.villagers.free_again(who)


# ------------------------------------------------------------------ a conversa (Chat.talk)
func talk(turn: int, id: String) -> void:
	var c: Chat = world.chat
	var e: Dictionary = ALL[id]
	if found(id):
		if e.has("fish"):
			Bag.give(e.fish)
		else:
			Bag.spend(e.item, 1)
		if e.has("gives"):
			RodParts.gain(e.gives)
		asked.erase(id)
		done.append(id)
		Bag.coins += e.coins
		c._warm(e.who, Affection.FAVOR)
		if e.coins > 0:
			c._pay(e.coins)
		else:
			Sfx.play(self, "coleta")
			SaveGame.store(world)
		for text: String in e.thanks:
			if not await c._line(turn, text):
				return
		return
	for text: String in e.say.slice(0, -1):
		if not await c._line(turn, text):
			return
	var k := await c._ask(turn, e.say[-1], [{"text": e.yes}, {"text": e.no}])
	if k == 0:
		asked.append(id)
		Quests.tracked = id
		SaveGame.store(world)
		await c._line(turn, e.sure)
	elif k == 1:
		_no[id] = DayNight.day
		await c._line(turn, e.later)


# ------------------------------------------------------------------ o que se procura
## Aceita e ainda nao achada: a coisa esta no lugar, sem ir embora com a corrente.
func _float(id: String) -> void:
	var item: String = ALL[id].item
	var there: Dictionary = world.flotsam.pinned(item)
	if id in asked and not found(id):
		if there.is_empty():
			var at := _where(ALL[id].at)
			var home: Vector2 = world.lighthouse.center - at      # de frente para a ilhota
			world.flotsam.pin(item, at, atan2(home.x, home.y))
	elif not there.is_empty() and not there.held:
		world.flotsam.unpin(there)


## Na agua, atras do farol, ao lado das pedras: ao alcance de quem joga o gancho da ilhota.
func _where(place: String) -> Vector2:
	var light: Lighthouse = world.lighthouse
	var out := light.center.normalized().rotated(-0.52)
	var r := 4.0
	while light.islet(light.center.x + out.x * r, light.center.y + out.y * r) > -5.0 or world.terrain.bottom(light.center.x + out.x * r, light.center.y + out.y * r) > Flotsam.SHALLOW:
		r += 0.25
	return light.center + out * r
