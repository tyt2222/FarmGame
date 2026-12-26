class_name Chat
extends Node
## Conversa do dia a dia com os moradores: E perto de alguem. Nao e cena: a camera e o jogador ficam livres, e basta se afastar para
## encerrar. As falas estao em Lines; a Lorraine, no balcao, compra peixe; o Ben, no estaleiro, conserta e pinta o barco (Refit) e vende moveis (Furniture); quem fez um pedido aceita o peixe na hora.
## As ferramentas tambem saem daqui (_receive): a vara estava no bau do barco (Story), e o gancho o Otto vende. Ele tambem troca as partes da vara (RodParts, RodBench).

const REACH := 1.9
const COUNTER := 2.6           # com um balcao ou uma bancada no meio
const LEAVE := 3.8
const HOOK := 60               # quanto o Otto cobra pelo gancho

static var bonds := {}         # nome -> pontos de amizade (Affection)
static var met := {}           # nome -> o ultimo dia
static var gifts := {}         # nome -> dia do ultimo presente
static var scenes := {}        # nome -> coracoes da ultima cena especial vista (HeartScenes)
static var served := {}        # nome -> dia em que recebeu o que pediu
static var asked := false      # o Jonah ja pediu os peixes (FirstCatch)
static var paid := false       # e ja pagou
static var sent := false       # o Ben ja mandou falar com o Otto

var world
var hint := ""
var talking := false
var who := ""
var around: Array = []         # com quem da para falar daqui, do mais perto ao mais longe; o Nearby escolhe
var choices := Choices.new()
var _said := {}
var _turn := 0                 # muda quando a conversa acaba: a que estava esperando a tecla desiste
var _body: ModularCharacter


func _ready() -> void:
	world.story.speech.add_child(choices)


static func store() -> Dictionary:
	return {"lacos": bonds, "dias": met, "presentes": gifts, "vistas": scenes, "pedidos": served, "gancho": sent, "jonah": asked, "aula": paid}


static func restore(from: Dictionary) -> void:
	bonds = from.get("lacos", {})
	met = from.get("dias", {})
	gifts = from.get("presentes", {})
	scenes = from.get("vistas", {})
	for name: String in from.get("cenas", {}):      # save de quando eram 8 coracoes: a primeira cena ja foi
		scenes[name] = 1
	served = from.get("pedidos", {})
	sent = bool(from.get("gancho", false))
	asked = bool(from.get("jonah", false))
	paid = bool(from.get("aula", false))


func _process(_delta: float) -> void:
	hint = ""
	around = []
	if talking:
		if not is_instance_valid(_body) or not _body.is_visible_in_tree() or world.story.scene or world.player.busy or world.player.global_position.distance_to(_body.global_position) > LEAVE:
			_end()
	elif _free():
		around = _around()
		if not around.is_empty():
			who = around[0]
			hint = "E  conversar com " + str(Lines.ALL[who].com)
	world.player.quiet = talking or hint != ""


func _free() -> bool:
	return world.story._can_talk()


## As pessoas ao alcance, para a lista do E (Nearby), e a que ficou marcada.
func options() -> Array:
	return around.map(func(name: String) -> Dictionary: return {"key": "fala:" + name, "text": "conversar com " + str(Lines.ALL[name].com), "at": world.story._body(name).global_position})


func pick(key: String) -> void:
	who = key.trim_prefix("fala:")
	hint = "E  conversar com " + str(Lines.ALL[who].com)


func where() -> Vector3:
	return world.story._body(who).global_position


func _around() -> Array:
	var p: Player = world.player
	var front := Vector3(sin(p.look.global_rotation.y), 0, cos(p.look.global_rotation.y))
	var out := []
	for name: String in world.villagers.all:
		if world.villagers.held.has(name) or (world.villagers.all[name] as Villager).spot.is_empty():
			continue
		var body: ModularCharacter = world.story._body(name)
		if not body.is_visible_in_tree():
			continue
		var to := body.global_position - p.global_position
		var far := Vector2(to.x, to.z).length()
		var reach := COUNTER if _working(name) else REACH
		if far > reach or absf(to.y) > 1.2 or front.dot(Vector3(to.x, 0, to.z).normalized()) < 0.15:
			continue
		out.append([far, name])
	out.sort()
	return out.map(func(o: Array) -> String: return o[1])


func _working(name: String) -> bool:
	var v: Villager = world.villagers.all[name]
	return not v.walking and (v.spot.get("work") != null or name == "Jo Marsh" and v.spot.plan == Routines.SHOPS[name])


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" or talking or not e.is_action_pressed("acenar") or e.is_echo():
		return
	get_viewport().set_input_as_handled()
	talk(who)


func talk(name: String) -> void:
	who = name
	talking = true
	hint = ""
	_turn += 1
	_body = world.story._body(name)
	_listen(world.player)
	var p: Player = world.player
	var to := _body.global_position - p.global_position
	p.look.create_tween().tween_property(p.look, "rotation:y", p.look.rotation.y + angle_difference(p.look.rotation.y, atan2(to.x, to.z)), 0.25)
	var first: bool = int(met.get(name, -1)) != DayNight.day
	if first:
		met[name] = DayNight.day
		_warm(name, Affection.TALK)
	var turn := _turn
	var errand := Errands.for_now(name)
	if errand != "":
		await world.errands.talk(turn, errand)
	elif _giftable() and await _gift(turn):
		pass
	elif turn != _turn:
		return
	elif world.hearts.ready(name):
		await _invite(turn)
	elif name == "Lorraine Pike" and _working(name):
		await _shop(turn)
	elif name == "Ben Hale" and _working(name) and Story.step == Story.FREE:
		await _yard(turn)
	elif name == FirstCatch.WHO and Story.step == Story.FREE and not paid:
		await _favor(turn)
	elif name == "Otto Brandt" and Story.step == Story.FREE and not ("gancho" in Bag.tools and _owes(name)):
		await _smith(turn, first)
	else:
		await _usual(turn, first)
	if turn == _turn:
		_end()


func _usual(turn: int, first: bool) -> void:
	if Lines.asks(DayNight.day).has(who) and not done(who):
		await _asked(turn, first)
	elif Errands.waiting(who) != "":
		await _line(turn, Errands.waiting(who))
	else:
		await _line(turn, _next(first))


func _end() -> void:
	_turn += 1
	talking = false
	world.player.rooted = false
	_listen(null)
	if choices.visible:
		choices.picked.emit(-1)
	var speech: Speech = world.story.speech
	speech.close()
	speech.done.emit()        # solta a espera da fala interrompida


## A pessoa para o que faz e olha para quem fala; sentada ou com as maos ocupadas, continua.
func _listen(to: Node3D) -> void:
	var v: Villager = world.villagers.all[who]
	v.heed = to
	if v.spot.get("work") is Carpenter:
		v.spot.work.listen_to = to
	elif v.spot.get("work") is Fishmonger:
		v.spot.work.listening = to != null


func _next(greet := false) -> String:
	var line := Lines.pick(who, world.weather.rain > 0.15, int(bonds.get(who, 0)), _said.get_or_add(who, []))
	return Lines.greeting() + " " + line if greet else line


## Uma fala; devolve se a conversa continua.
func _line(turn: int, text: String, seconds := 0.0) -> bool:
	if turn != _turn:
		return false
	var d: Dictionary = Lines.ALL[who]
	var body := _body
	var head := func() -> Vector3: return world.story._head(body) if is_instance_valid(body) else Vector3.ZERO
	await world.story.speech.say(head, d.nome, text, Color(str(d.tint)), seconds, body)
	return turn == _turn


## Uma fala que fica na tela com as respostas embaixo.
func _ask(turn: int, text: String, options: Array, from := 0) -> int:
	if not await _line(turn, text, 9999.0):
		return -1
	var p: Player = world.player
	p.rooted = true
	p.look.play("parado")
	var k := await choices.ask(options, from)
	if turn != _turn:
		return -1
	p.rooted = false
	world.story.speech.close()
	return k


# ------------------------------------------------------------------ ferramentas
func _favor(turn: int) -> void:
	var left := FirstCatch.NEED - Bag.count()
	if not asked:
		if not await _line(turn, "Então é você que ficou com o barco! Essa vara era do *antigo pescador*, sabia?"):
			return
		if not await _line(turn, "Me faça um favor: pesque *%d peixes* e traga aqui para eu ver. Pago uns trocados." % FirstCatch.NEED):
			return
		asked = true
		Quests.tracked = "jonah"
		SaveGame.store(world)
		await _line(turn, "Procure as *bolhas* na água. É ali que eles ficam.")
	elif left > 0:
		await _line(turn, "Ainda %s! Onde tem *bolhas* na água, tem peixe." % ("falta *um*" if left == 1 else "faltam *%d*" % left))
	else:
		world.jonah.finish()
		if not await _line(turn, "Olha só que beleza! O *antigo pescador* ia gostar de ver. Tome, *%d moedas*." % FirstCatch.PAY):
			return
		if await _line(turn, "E pode ficar com os peixes, são seus!"):
			await _line(turn, "Leve para a *Lorraine*, na peixaria. Ela compra tudo.")


func _smith(turn: int, first: bool) -> void:
	var text := "Monto peça de *pesca*. Caniço, molinete, linha. Diga."
	if not "gancho" in Bag.tools:
		text = "O Ben avisou. *Gancho*, corda boa. Joga no mar, puxa, vem madeira." if sent else "...Hm? Fiz um *gancho* de puxar madeira do mar. Quer?"
	elif RodParts.news:
		text = "Hm. *Peça nova*? Deixa comigo. Eu monto."
	while turn == _turn:
		var short := HOOK - Bag.coins
		var does := []
		var options := []
		if not "gancho" in Bag.tools:
			does.append("gancho")
			options.append({"text": "Comprar o gancho", "on": short <= 0, "note": "faltam %d" % short if short > 0 else "feito à mão", "coins": HOOK})
		if "vara" in Bag.tools:
			does.append("vara")
			options.append({"text": "Trocar peças da vara", "note": "peça nova" if RodParts.news else ""})
		does.append("conversa")
		options.append_array([{"text": "Conversar"}, {"text": "Até logo"}])
		var k := await _ask(turn, text, options)
		if k < 0 or k >= does.size():
			return
		match does[k]:
			"conversa":
				await _usual(turn, first)
				return
			"gancho":
				if Bag.coins < HOOK:
					return
				Bag.coins -= HOOK
				_pay(0)
				await _receive("gancho", "Gancho", "tecla 2 para pegar e guardar")
				await _line(turn, "Aguenta barril cheio. Suas costas, não sei.")
				return
			"vara":
				world.story.speech.close()
				world.player.rooted = true
				var changed: bool = await world.bench.work()
				if turn != _turn:
					return
				world.player.rooted = false
				text = "Pronto. Montado. Agora é com o peixe. Mais alguma coisa?" if changed else "Hm. Sem pressa. Mais alguma coisa?"


## O Otto pediu um peixe no quadro e o jogador ja tem.
func _owes(name: String) -> bool:
	var ask: Dictionary = Lines.asks(DayNight.day).get(name, {})
	return not ask.is_empty() and not done(name) and Bag.count(ask.id) >= ask.n


## Ganhou uma ferramenta: ela aparece na mao, de perto, com o nome. Vai ate o fim mesmo se a conversa acabar.
func _receive(tool: String, title: String, how: String) -> void:
	var p: Player = world.player
	var f: Fishing = world.fishing
	if not tool in Bag.tools:
		Bag.tools.append(tool)
	SaveGame.store(world)
	world.story.speech.close()
	f.stow()
	var from := p.look.global_position + Vector3.UP * 0.95
	var eye := Vector3.ZERO
	var most := -1
	for far: float in [3.0, 2.5, 2.1]:      # de onde se ve melhor a pessoa inteira, e mais ainda a mao direita
		for turn: float in [0.9, -0.9, 1.3, -1.3, 1.8, -1.8, 2.4, -2.4, PI]:
			var way := p.look.global_basis.z.rotated(Vector3.UP, turn)
			var at := from + way * far + Vector3.UP * 0.5
			var side := way.cross(Vector3.UP) * 0.35
			var seen := 0
			for part: Vector3 in [Vector3.UP * 0.4, side, -side, side * 0.7 + Vector3.DOWN * 0.3, side * 1.2 + Vector3.DOWN * 0.3, side + Vector3.DOWN * 0.45, -side + Vector3.DOWN * 0.45]:
				if p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + part, at, 1 | Villagers.LAYER, [p.get_rid()])).is_empty():
					seen += 1
			if seen > most:
				most = seen
				eye = at
	p.look.create_tween().tween_property(p.look, "rotation:y", p.look.rotation.y + angle_difference(p.look.rotation.y, atan2(eye.x - from.x, eye.z - from.z)), 0.3)
	world.story.film(func() -> Vector3: return eye, func() -> Vector3: return from + Vector3.UP * (0.18 if eye.distance_to(from) > 2.8 else 0.0), 0.6)
	world.hotbar.visible = false
	if tool == "vara":
		f.take_out()
	else:
		world.hook.take_out()
	p.rooted = true
	for n: Node in [f, world.hook]:      # um clique agora nao joga nada
		n.set_process_unhandled_input(false)
	f.ui.show_card({"name": title, "gift": how, "tint": "#ffd257", "at": func() -> Vector3: return p.look.global_transform * Vector3(-0.25, 0.75, 0.2)}, false)
	Sfx.play(self, "coleta")
	await get_tree().create_timer(3.0).timeout
	f.ui.hide_card()
	world.hotbar.visible = true
	for n: Node in [f, world.hook]:
		n.set_process_unhandled_input(true)
	p.rooted = false
	await world.story.unfilm()


# ------------------------------------------------------------------ peixaria
func _shop(turn: int) -> void:
	var text := "Olha quem chegou! O que tem para mim hoje?" if Bag.count() > 0 else "Sem peixe hoje? Pesque uns e traga aqui, que eu *compro todos*!"
	while turn == _turn:
		var hand := Bag.hand
		var held: bool = hand > 0 and not Bag.slots[hand].is_empty()
		var kept := Bag.rares()
		var n := Bag.count() - kept
		var mine := {"text": "Vender o escolhido na barra", "on": held, "note": "nenhum peixe escolhido"}
		if held:
			mine.note = "%s%s" % [Fish.info(Bag.slots[hand].id).name, " ×%d" % Bag.slots[hand].kgs.size() if Bag.slots[hand].kgs.size() > 1 else ""]
			mine.coins = Bag.worth(hand)
		var all := {"text": "Vender todos", "on": n > 0, "note": "nenhum peixe"}
		if n > 0:
			all.note = "%d peixe%s" % [n, "s" if n > 1 else ""]
			all.coins = Bag.worth_all()
		if kept > 0:
			all.note = "%d comuns, os raros ficam" % n if n > 0 else "raro só se vende escolhido na barra"
		match await _ask(turn, text, [mine, all, {"text": "Conversar"}, {"text": "Até logo"}]):
			0:
				var f := Fish.info(Bag.slots[hand].id)
				text = "Que beleza de %s! Aqui estão *%d moedas*." % [str(f.name).to_lower(), _pay(Bag.sell(hand))]
			1:
				text = "Levo tudo! São *%d moedas* para você." % _pay(Bag.sell())
			2:
				await _line(turn, _next())
				return
			_:
				return
		if Bag.count() == 0:
			await _line(turn, text)
			return
		text += " Mais alguma coisa?"


func _pay(sum: int) -> int:
	Sfx.play(self, "moeda")
	SaveGame.store(world)
	return sum


# ------------------------------------------------------------------ estaleiro
func _yard(turn: int) -> void:
	var text := "Seu barco ainda está sofrendo, hein? Deixe *no píer* e vá dormir, que eu conserto de noite."
	if Refit.fresh:
		text = "Trabalhei a noite toda. *Novo em folha*! Gostou?" if Refit.finished() else "Trabalhei a noite toda, mas ainda falta uma parte. Vamos terminar?"
		Refit.fresh = false
	elif not Refit.orders.is_empty():
		text = "Já separei as ferramentas. Deixe o barco *no píer da cidade* e durma, que de manhã está pronto."
	elif Refit.finished():
		text = "Barco bom merece *cor bonita*. O que vai ser hoje?"
	elif not "gancho" in Bag.tools:
		sent = true
		SaveGame.store(world)
		if not await _line(turn, "Seu barco ainda está sofrendo, hein? Eu conserto, mas me falta *madeira*. Tem um monte boiando *longe da praia*."):
			return
		text = "Peça um *gancho* para o Otto, na forja, e puxe umas para cá."
	elif Bag.stuff("madeira") < Refit.WOOD[Refit.WORKS.keys().filter(func(k: String) -> bool: return not Refit.done.has(k))[0]]:
		text = "Ainda falta *madeira*. Jogue o gancho no mar e traga o que vier."
	while turn == _turn:
		var works := []
		var options := []
		for k: String in Refit.WORKS:
			if Refit.done.has(k):
				continue
			works.append(k)
			var o := {"text": {"casco": "Consertar o casco", "quarto": "Reformar o quarto"}[k], "on": false, "note": "pago, falta dormir"}
			if not k in Refit.orders:
				var short: int = Refit.WORKS[k] - Bag.coins
				var logs: int = Refit.WOOD[k] - Bag.stuff("madeira")
				o.on = short <= 0 and logs <= 0
				o.coins = Refit.WORKS[k]
				o.wood = Refit.WOOD[k]
				o.note = "falta madeira e moedas" if short > 0 and logs > 0 else "faltam %d madeiras" % logs if logs > 0 else "faltam %d moedas" % short if short > 0 else "de um dia para o outro"
			options.append(o)
		var ready := Refit.finished()
		var more := ["casa", "quarto"] if ready else ["nada"]
		options.append_array([{"text": "Pintar por fora"}, {"text": "Pintar o quarto"}] if ready else [{"text": "Pinturas", "on": false, "note": "só com o barco consertado"}])
		more.append_array(["moveis", "conversa", "tchau"])
		options.append_array([{"text": "Móveis", "on": Refit.done.has("quarto"), "note": "" if Refit.done.has("quarto") else "só com o quarto reformado"}, {"text": "Conversar"}, {"text": "Até logo"}])
		var pick := await _ask(turn, text, options)
		if pick < 0:
			return
		if pick < works.size():
			if Refit.order(works[pick]):
				_pay(0)
			text = "Fechado! Deixe o barco *no píer da cidade* e vá dormir. De manhã está pronto."
			continue
		match more[pick - works.size()]:
			"casa", "quarto":
				text = "Ficou uma beleza! Mais alguma coisa?" if await _paints(turn, more[pick - works.size()] == "quarto") else "Sem pressa. Tinta não estraga. Mais alguma coisa?"
			"moveis":
				text = "Já mandei levar para o barco. No *quarto* ou no *convés*, aperte *B* e ponha onde quiser." if await _furniture(turn) else "Quando precisar, é só falar. Mais alguma coisa?"
			"conversa":
				await _line(turn, _next())
				return
			_:
				return


## O mostruario: a camera vai ate o barco, ou ate o quarto dele, que ja veste o que esta marcado. Devolve se trocou.
const SHELVES := [
	[["conjunto", "Conjuntos de cores"], ["estampa", "Estampas do casco"], ["casco", "Cor do casco"], ["cabine", "Cor da cabine"], ["teto", "Cor do teto"], ["detalhes", "Cor dos detalhes"], ["borda", "Cor da borda"]],
	[["papel", "Papel de parede"], ["parede", "Cores lisas"], ["lambri", "Cor do lambri"]]]


func _paints(turn: int, inside: bool) -> bool:
	var ship: Trawler = world.ship
	var p: Player = world.player
	var changed := false
	var side: float = -float(ship.tied.get("side", 1.0))       # do lado do mar
	var eye: Vector3 = ship.position + Vector3(side * 9.4, 3.2, 4.6).rotated(Vector3.UP, ship.rotation.y)
	var aim := ship.position + Vector3.UP * 0.9
	if inside:
		eye = Skipper.ROOM_AT + Vector3(0.0, 5.3, 5.6)
		aim = Skipper.ROOM_AT + Vector3(0, 0.9, -1.7)
	aim -= (aim - eye).cross(Vector3.UP).normalized() * (1.6 if inside else 2.0)       # a direita do menu
	p.rooted = true
	p.look.play("parado")
	choices.aside = true
	if inside:
		world.skipper.peek(true)
	world.story.film(func() -> Vector3: return eye, func() -> Vector3: return aim, 0.0 if inside else 0.75)
	var shelves: Array = SHELVES[1 if inside else 0]
	var from := 0
	while turn == _turn:
		var k := await choices.ask(shelves.map(func(s: Array) -> Dictionary: return {"text": s[1]}) + [{"text": "Voltar"}], from)
		if turn != _turn or k < 0 or k >= shelves.size():
			break
		from = k
		if await _shelf(turn, shelves[k][0], inside):
			changed = true
	choices.aside = false
	if inside:
		await world.story.unfilm(0.0)
		world.skipper.peek(false)
	else:
		world.story.unfilm()
	p.rooted = false
	return changed


func _shelf(turn: int, kind: String, inside: bool) -> bool:
	var ids := Refit.shelf(kind)
	var changed := false
	var dress := func(how: Dictionary) -> void:
		if inside:
			world.skipper.wear_room(how)
		else:
			Refit.wear(world.ship, true, how)
	var show := func(i: int) -> void:
		dress.call(Refit.with(kind, ids[i]) if i < ids.size() and ids[i] != Refit.worn(kind) else Refit.look)
	choices.looked.connect(show)
	var from := maxi(ids.find(Refit.worn(kind)), 0)
	while turn == _turn:
		var options := ids.map(func(id: String) -> Dictionary: return _ware(kind, id))
		options.append({"text": "Voltar"})
		var k := await choices.ask(options, from)
		if turn != _turn or k < 0 or k >= ids.size():
			break
		from = k
		var had := Bag.coins
		if ids[k] != Refit.worn(kind) and Refit.take(kind, ids[k]):
			changed = true
			if Bag.coins != had:
				Sfx.play(self, "moeda")
			SaveGame.store(world)
	choices.looked.disconnect(show)
	dress.call(Refit.look)
	return changed


## Uma linha do mostruario.
func _ware(kind: String, id: String) -> Dictionary:
	var o := {"note": "usando" if id == Refit.worn(kind) else "sua" if Refit.price(kind, id) > 0 else ""}
	match kind:
		"conjunto":
			var paints: Dictionary = Trawler.PAINTS.merged(Refit.COATS[id].colors, true)
			o.merge({"text": Refit.COATS[id].name, "dots": [paints.casco, paints.teto, paints.cabine]})
		"estampa":
			o.text = Refit.PRINTS[id].name
			if id != "":
				o.icon = _cut("estampa_" + id, Refit.PRINTS[id].mark)
		"parede":
			var c: Dictionary = Refit.ROOMS[id]
			o.merge({"text": c.name, "dots": [c.panel, Color("#a5714a") if c.has("wood") else c.wall]})
		"papel":
			o.merge({"text": Refit.ROOMS[id].name, "icon": _cut("papel_" + str(Refit.ROOMS[id].paper), Rect2(0, 0, 48, 48))})
		_:
			var plain := Refit.look.duplicate()
			plain[kind] = ""
			var tone: Color = Refit.TINS[id][1] if id != "" else Refit.panel(plain) if kind == "lambri" else Refit.colors(plain)[Refit.PARTS[kind][0]]
			o.merge({"text": Refit.TINS[id][0] if id != "" else "Original", "dots": [tone]})
	if not Refit.has(kind, id):
		o.coins = Refit.price(kind, id)
		o.note = "faltam %d" % (o.coins - Bag.coins) if o.coins > Bag.coins else "comprar"
	return o


func _cut(texture: String, part: Rect2) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = load("res://assets/textures/%s.png" % texture)
	out.region = part
	return out


## Moveis para o barco. Devolve se comprou algum.
func _furniture(turn: int) -> bool:
	var bought := false
	var from := 0
	while turn == _turn:
		var options := []
		for id: String in Furniture.SALE:
			var c: Dictionary = Furniture.KINDS[id]
			var n := Furniture.owned(id)
			options.append({"text": c.name, "icon": Items.icons[id], "coins": c.price, "on": Bag.coins >= c.price,
				"note": "faltam %d" % (c.price - Bag.coins) if c.price > Bag.coins else "tem %d" % n if n > 0 else "comprar"})
		options.append({"text": "Voltar"})
		var k := await _ask(turn, "Faço tudo de *madeira boa*. Escolha à vontade." if not bought else "Boa escolha! Vai mais algum?", options, from)
		if k < 0 or k >= Furniture.SALE.size():
			break
		from = k
		if Furniture.buy(Furniture.SALE[k]):
			bought = true
			_pay(0)
	return bought


# ------------------------------------------------------------------ amizade
## Mais amigos: um coracao sobe da cabeca e, quando enche mais um, aparece o aviso.
func _warm(name: String, n: int) -> void:
	if Affection.points(name) >= Affection.most(name) * Affection.HEART:
		return
	var full := Affection.gain(name, n)
	var body: ModularCharacter = world.story._body(name)
	world.story.guide.cheer(func() -> Vector3: return world.story._head(body) if is_instance_valid(body) else Vector3.INF, 3 if full else 2 if n >= Affection.LOVED else 1)
	if full:
		var h := Affection.hearts(name)
		Net.panel.toast("Amizade com %s: %d %s" % [Lines.ALL[name].com, h, "coração" if h == 1 else "corações"])


## Com um peixe escolhido na barra, da para dar de presente: um por dia. No balcao da Lorraine ele e venda, e o do pedido e do pedido.
func _giftable() -> bool:
	if Story.step != Story.FREE or Bag.hand < 0 or int(gifts.get(who, -1)) == DayNight.day or who == "Lorraine Pike" and _working(who) or who == FirstCatch.WHO and not paid:
		return false
	var asks := Lines.asks(DayNight.day)
	return not (asks.has(who) and not done(who) and asks[who].id == Bag.slots[Bag.hand].id)


## Devolve se deu.
func _gift(turn: int) -> bool:
	var id: String = Bag.slots[Bag.hand].id
	var fish: String = Fish.info(id).name.to_lower()
	if await _ask(turn, "Olá! O que você trouxe aí?", [{"text": "É um presente: %s" % fish, "icon": Items.icons[id]}, {"text": "Nada, só vim conversar"}]) != 0:
		return false
	Bag.give(id)
	gifts[who] = DayNight.day
	_warm(who, Affection.worth(who, id))
	Sfx.play(self, "coleta", 0.7)
	SaveGame.store(world)
	await _line(turn, Affection.thanks(who, id))
	return true


## Tem uma cena especial para mostrar: leva o jogador, ou espera outro dia.
func _invite(turn: int) -> void:
	var name := who
	var k := await _ask(turn, HeartScenes.waiting(name).invite, [{"text": "Vamos!"}, {"text": "Agora não"}])
	if k == 0:
		_end()
		await world.hearts.play(name)
	elif k == 1:
		HeartScenes.later[name] = DayNight.day
		await _line(turn, "Tudo bem, fica para outro dia.")


# ------------------------------------------------------------------ pedidos
func _asked(turn: int, first: bool) -> void:
	var ask: Dictionary = Lines.asks(DayNight.day)[who]
	var text: String = (Lines.greeting() + " " if first else "") + str(Lines.ASKS[who]) % Lines.wish(ask)
	if Bag.count(ask.id) < ask.n:
		if await _line(turn, text):
			await _line(turn, _next())
		return
	if await _ask(turn, text, [{"text": "Entregar %s" % Lines.wish(ask), "note": "paga", "coins": _pays(ask)}, {"text": "Agora não"}]) == 0:
		var sum := _pays(ask)
		for i in ask.n:
			Bag.give(ask.id)
		Bag.coins += sum
		served[who] = DayNight.day
		_warm(who, Affection.ASK)
		_pay(sum)
		await _line(turn, "Era disso que eu precisava! Tome, *%d moedas*. Muito obrigad%s!" % [sum, "o" if str(Lines.ALL[who].com).begins_with("o ") else "a"])


## O prometido no quadro, ou mais se os peixes forem grandes. Vao os menores.
func _pays(ask: Dictionary) -> int:
	var kgs := []
	for s: Dictionary in Bag.slots:
		if s.get("id", "") == ask.id:
			kgs.append_array(s.kgs)
	kgs.sort()
	var worth := 0
	for kg: float in kgs.slice(0, ask.n):
		worth += Fish.price(ask.id, kg)
	return maxi(Lines.reward(ask), ceili(worth * Lines.LEAST))


## Ja entregou hoje o que esta pessoa pediu?
static func done(name: String) -> bool:
	return int(served.get(name, -1)) == DayNight.day
