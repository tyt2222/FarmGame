class_name Quests
extends Control
## As missoes: a aba embaixo das moedas abre a lista (clique ou J), e cada uma liga ou desliga o rastreio, que e o objetivo no canto da
## tela com o balaozinho (Guide). So uma e rastreada por vez. As missoes: o passo da historia, o favor do Jonah, o gancho do Otto e
## os pedidos aceitos no quadro (NoticeBoard).

const OFF := "-"               # o jogador desligou o rastreio
const TAB := 40.0
const ROW := 62.0
const WIDE := 400.0

static var tracked := ""       # id da missao; vazio: a primeira que houver
static var taken: Array = []   # quem fez os pedidos aceitos no quadro
static var seen: Array = []    # ids ja vistos na lista: as outras acendem a bolinha na aba

var world
var open := false
var _all: Array = []           # {id, title, goal, target}
var _guiding := false
var _over := -2                # -1 a aba, 0.. a linha
var _t := 0.0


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
	set_anchors_preset(PRESET_TOP_RIGHT)
	_fit()


func _down() -> float:
	return 14.0 + Clock.DIGIT.y + 34.0 + Clock.DAY_ROW + 10.0 + 44.0 + 10.0


func _tab() -> Rect2:
	var wide := Clock.STEP * 4.0 + Clock.COLON + 32.0
	return Rect2(size.x - wide, 0, wide, TAB)


func _row(i: int) -> Rect2:
	return Rect2(14, TAB + 22 + i * ROW, WIDE - 28, ROW - 6)


## So a aba, ou a aba e a lista: o que fica de fora continua sendo do jogo.
func _fit() -> void:
	var s := Vector2(WIDE, TAB + 36.0 + maxi(1, _all.size()) * ROW) if open else Vector2(Clock.STEP * 4.0 + Clock.COLON + 32.0, TAB)
	offset_left = -14.0 - s.x
	offset_right = -14.0
	offset_top = _down()
	offset_bottom = _down() + s.y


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


func _process(delta: float) -> void:
	_t += delta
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
	if open and (world.story.scene or world.chat.talking or world.board.reading or world.backpack.open or world.decorate.on):
		show_list(false)
	if open:
		for id: String in ids:
			if not id in seen:
				seen.append(id)
	if before != _all.size():
		_fit()
	queue_redraw()


func show_list(on: bool) -> void:
	if on == open:
		return
	open = on
	_over = -2
	_fit()
	Sfx.play(self, "escolha", 0.6)


## Liga o rastreio desta, ou desliga se ja era ela.
func track(id: String) -> void:
	tracked = OFF if following(id) else id
	Sfx.play(self, "escolha", 0.6)


func following(id: String) -> bool:
	return tracked == id or tracked == "" and not _all.is_empty() and _all[0].id == id


func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.pressed or e.is_echo() or world.story.scene or world.menu != null:
		return
	if e.is_action("missoes") and not world.chat.talking and not world.board.reading and not world.decorate.on:
		show_list(not open)
	elif open and e.is_action("ui_cancel"):
		show_list(false)
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = -1 if _tab().has_point(e.position) else -2
		for i in _all.size() if open else 0:
			if _row(i).has_point(e.position):
				_over = i
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _over == -1:
			show_list(not open)
		elif _over >= 0:
			track(_all[_over].id)
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_over = -2


# ------------------------------------------------------------------ desenho
func _draw() -> void:
	var font := get_theme_default_font()
	var ink := Color("#f6ead2")
	var tab := _tab()
	Hotbar.tray(self, tab)
	if _over == -1 or open:
		Hotbar.blob(self, tab.grow_individual(-7, -7, -7, -8), Vector4(8, 9, 12, 10), Color("#5a4334"), 0.5)
	draw_string(font, tab.position + Vector2(14, 26), "Missões", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
	var fresh := _all.any(func(q: Dictionary) -> bool: return not q.id in seen)
	var dot := Vector2(tab.end.x - 20, tab.position.y + 19.5)
	if fresh:
		draw_circle(dot, 9.0 + 0.8 * sin(_t * 4.0), Color("#b8483c"), true, -1.0, true)
	var many := str(_all.size())
	draw_string(font, dot + Vector2(-font.get_string_size(many, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5, 6), many, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink if fresh else Clock.ON)
	if not open:
		return
	Hotbar.tray(self, Rect2(0, TAB + 8, size.x, size.y - TAB - 8))
	if _all.is_empty():
		draw_string(font, Vector2(24, TAB + 44), "Nenhuma missão agora.", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
		draw_string(font, Vector2(24, TAB + 67), "Veja o quadro de pedidos do prefeito.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 0.65))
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
