class_name Quests
extends Control
## A aba Missoes da mochila (Backpack; o J abre direto nela): cada uma liga ou desliga o rastreio, que e o objetivo no canto da
## tela com o balaozinho (Guide). So uma e rastreada por vez. As missoes: o passo da historia, o favor do Jonah, o gancho do Otto e
## os pedidos aceitos no quadro (NoticeBoard).

const OFF := "-"               # o jogador desligou o rastreio
const ROW := 62.0
const WIDE := 520.0

static var tracked := ""       # id da missao; vazio: a primeira que houver
static var taken: Array = []   # quem fez os pedidos aceitos no quadro
static var seen: Array = []    # ids ja vistos na lista: as outras acendem a bolinha na mochila

var world
var _all: Array = []           # {id, title, goal, target}
var _guiding := false
var _over := -1
var _drawn := 0                # o que esta desenhado: so refaz quando muda


static func store() -> Dictionary:
	return {"rastreada": tracked, "aceitos": taken, "vistas": seen}


static func restore(from: Dictionary) -> void:
	tracked = str(from.get("rastreada", ""))
	taken = Array(from.get("aceitos", [])).filter(func(n: Variant) -> bool: return Lines.ALL.has(n))
	seen = from.get("vistas", [])


## Aceita (e rastreia) ou desiste de um pedido do quadro.
static func take(name: String) -> void:
	if name in taken:
		taken.erase(name)
		if tracked == "pedido:" + name:
			tracked = ""
	else:
		taken.append(name)
		tracked = "pedido:" + name


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_fit()


func _row(i: int) -> Rect2:
	return Rect2(14, 13 + i * ROW, WIDE - 28, ROW - 6)


func _fit() -> void:
	size = Vector2(WIDE, 32.0 + maxi(2, _all.size()) * ROW)


## Ha missao que o jogador ainda nao viu na lista?
func fresh() -> bool:
	return _all.any(func(q: Dictionary) -> bool: return not q.id in seen)


# ------------------------------------------------------------------ as missoes de agora
func list() -> Array:
	var out := []
	var guide: Guide = world.story.guide
	if Story.step != Story.FREE:
		if guide.goal != "":
			out.append({"id": "historia", "title": "Chegada a Saltwick", "goal": guide.goal, "target": guide.target})
		return out
	if not Chat.paid:
		var have := Bag.count()
		var goal := "Fale com o vovô Jonah no píer"
		if Chat.asked:
			goal = "Leve os peixes para o vovô Jonah" if have >= FirstCatch.NEED else "Pesque %d peixes (%d de %d)" % [FirstCatch.NEED, have, FirstCatch.NEED]
		var ready := not Chat.asked or have >= FirstCatch.NEED
		out.append({"id": "jonah", "title": "O favor do vovô Jonah", "goal": goal, "target": _to(FirstCatch.WHO) if ready else _nowhere})
	if Chat.sent and not "gancho" in Bag.tools:
		out.append({"id": "gancho", "title": "Madeira para o barco", "goal": "Compre um gancho com o Otto, na forja (%d moedas)" % Chat.HOOK, "target": _to("Otto Brandt")})
	if RodParts.news:
		out.append({"id": "vara", "title": "Peça nova para a vara", "goal": "Leve a peça para o Otto montar, na forja", "target": _to("Otto Brandt")})
	for id: String in Errands.asked:
		var e: Dictionary = Errands.ALL[id]
		var got := Errands.found(id)
		out.append({"id": id, "title": e.title, "goal": e.back if got else e.goal, "target": _to(e.who) if got else _nowhere})
	var asks := Lines.asks(DayNight.day)
	taken = taken.filter(func(n: String) -> bool: return asks.has(n) and not Chat.done(n))
	for name: String in taken:
		var ask: Dictionary = asks[name]
		var got := Bag.count(ask.id)
		out.append({"id": "pedido:" + name, "title": "Pedido: " + str(Lines.ALL[name].nome),
			"goal": "%s %s para %s" % ["Leve" if got >= ask.n else "Pesque", Lines.wish(ask), Lines.ALL[name].com] + (" (%d de %d)" % [got, ask.n] if got < ask.n else ""),
			"target": _to(name) if got >= ask.n else _nowhere})
	return out


func _nowhere() -> Vector3:
	return Vector3.INF


func _to(name: String) -> Callable:
	return func() -> Vector3: return world.board.person(name)


func _process(_delta: float) -> void:
	var before := _all.size()
	_all = list()
	var ids := _all.map(func(q: Dictionary) -> String: return q.id)
	if tracked != OFF and tracked != "" and not tracked in ids:      # cumprida
		tracked = ""
	var now := {}
	for q: Dictionary in _all:
		if q.id == tracked or tracked == "" and now.is_empty():
			now = q
	var guide: Guide = world.story.guide
	if Story.step == Story.FREE:
		if not now.is_empty():
			guide.goal = now.goal
			guide.target = now.target
			_guiding = true
		elif _guiding:
			guide.goal = ""
			_guiding = false
	guide.hush = world.chat.talking or world.board.reading or world.decorate.on or tracked == OFF
	if is_visible_in_tree():
		for id: String in ids:
			if not id in seen:
				seen.append(id)
	if before != _all.size():
		_fit()
	var state := hash([_over, tracked, _all.map(func(q: Dictionary) -> String: return str(q.title) + str(q.goal))])
	if visible and state != _drawn:
		_drawn = state
		queue_redraw()


## Liga o rastreio desta, ou desliga se ja era ela.
func track(id: String) -> void:
	tracked = OFF if following(id) else id
	Sfx.play(self, "escolha", 0.6)


func following(id: String) -> bool:
	return tracked == id or tracked == "" and not _all.is_empty() and _all[0].id == id


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = -1
		for i in _all.size():
			if _row(i).has_point(e.position):
				_over = i
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _over >= 0:
		track(_all[_over].id)
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_over = -1


# ------------------------------------------------------------------ desenho
func _draw() -> void:
	var font := get_theme_default_font()
	var ink := Color("#f6ead2")
	Hotbar.tray(self, Rect2(Vector2.ZERO, size))
	if _all.is_empty():
		draw_string(font, Vector2(24, 44), "Nenhuma missão agora.", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
		draw_string(font, Vector2(24, 68), "Veja o quadro de pedidos do prefeito.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 0.65))
	for i in _all.size():
		var r := _row(i)
		var on := following(_all[i].id)
		if _over == i:
			Hotbar.blob(self, r, Vector4(9, 11, 14, 12), Color("#5a4334"), 0.5, i)
		var room := r.size.x - 118.0
		draw_string(font, r.position + Vector2(12, 23), _all[i].title, HORIZONTAL_ALIGNMENT_LEFT, room, 17, Color("#ffc46b") if on else ink)
		var small := 14
		while small > 10 and font.get_string_size(_all[i].goal, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > room:
			small -= 1
		draw_string(font, r.position + Vector2(12, 43), _all[i].goal, HORIZONTAL_ALIGNMENT_LEFT, room, small, Color(ink, 0.7))
		draw_string(font, Vector2(r.end.x - 104, r.position.y + 33), "Rastrear", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ink, 0.9 if on else 0.5))
		var sw := Rect2(r.end.x - 46, r.position.y + 18, 36, 20)      # a chave de ligar
		Hotbar.blob(self, sw, Vector4(10, 10, 10, 10), Color("#6f9a4e") if on else Color("#1c1210"), 0.0)
		draw_circle(Vector2(sw.end.x - 10 if on else sw.position.x + 10, sw.get_center().y), 7.5, ink if on else Color("#8a7660"), true, -1.0, true)
