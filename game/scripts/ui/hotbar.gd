class_name Hotbar
extends Control
## Barra de itens no pe da tela, com forma feita a mao: cantos diferentes em cima e embaixo e bordas levemente tortas.
## Teclas 1 a 8 ou clique escolhem. O primeiro espaco e o da vara e o segundo o do gancho; peixe escolhido vai para os bracos do personagem (HeldFish).

const SLOTS := 8
const SIDE := 40.0           # lado de cada espaco
const GAP := 4.0
const EDGE := Vector4(10.0, 8.0, 10.0, 11.0)   # moldura: esquerda, cima, direita, baixo (mais grossa embaixo)
const KEYS_ORDER := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]

var fishing: Fishing
var hook: Hook
var player: Player
var backpack: Backpack
var picked := -1
var _hover := -1
var _lift: Array[float] = []   # 0..1: quanto cada espaco esta "aceso", para a troca ser suave


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_lift.resize(SLOTS)
	_lift.fill(0.0)
	custom_minimum_size = Vector2(EDGE.x + EDGE.z + SIDE * SLOTS + GAP * (SLOTS - 1), SIDE + EDGE.y + EDGE.w)
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 14)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BEGIN
	mouse_exited.connect(func() -> void: _hover = -1)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	Input.set_custom_mouse_cursor(load("res://assets/ui/cursor_hand.png"), Input.CURSOR_POINTING_HAND, Vector2(12, 3))


func _slot(i: int) -> Rect2:
	return Rect2(EDGE.x + i * (SIDE + GAP), EDGE.y, SIDE, SIDE)


func pick(i: int) -> void:
	if backpack.open and backpack.page == 0:          # com a mochila aberta o clique guarda nela
		Bag.move(i)
		return
	if fishing.busy() or i < Bag.TOOLS and not Bag.TOOL[i] in Bag.tools:
		return
	var now := _tool()
	if now >= 0 and i < Bag.TOOLS and i != now:      # de um para o outro, sem sentar no barco
		if now == 0:
			fishing.drop()
		else:
			hook.drop()
	elif now >= 0:
		fishing.stow()
		if i == now:
			picked = -1
			return
	if not player.busy:
		if i == 0:
			fishing.take_out()
		elif i == 1:
			hook.take_out()
	picked = -1 if i == picked else i


## O espaco do que esta na mao: 0 a vara, 1 o gancho, -1 nenhum.
func _tool() -> int:
	return 0 if fishing.state != Fishing.S.AWAY else 1 if hook.state != Hook.S.AWAY else -1


func _process(delta: float) -> void:
	# a tecla Q tambem tira e guarda a vara: a selecao acompanha
	if _tool() >= 0:
		picked = _tool()
	elif picked >= 0 and picked < Bag.TOOLS:
		picked = -1
	for i in SLOTS:
		_lift[i] = move_toward(_lift[i], 1.0 if i == picked else 0.0, delta * 8.0)
	Bag.hand = picked if picked >= Bag.TOOLS and Bag.slots[picked].has("kgs") else -1
	queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not (e is InputEventKey and e.pressed and not e.echo):
		return
	var i := KEYS_ORDER.find(e.physical_keycode)
	if i >= 0:
		pick(i)
		get_viewport().set_input_as_handled()
	elif OS.is_debug_build() and e.physical_keycode == KEY_F9:
		_big_fish()


## F9, para testar: um atum grande, ja na mao.
func _big_fish() -> void:
	if fishing.busy() or player.busy:
		return
	for i in range(Bag.TOOLS, SLOTS):
		if Bag.slots[i].is_empty() or Bag.slots[i].id == "atum":
			if Bag.slots[i].is_empty():
				Bag.slots[i] = {"id": "atum", "kgs": []}
			if Bag.slots[i].kgs.is_empty() or Bag.slots[i].kgs.max() < 60.0:
				Bag.slots[i].kgs.append(60.0)
			if picked != i:
				pick(i)
			return


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_hover = -1
		for i in SLOTS:
			if _slot(i).has_point(e.position):
				_hover = i
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if _hover >= 0:
				pick(_hover)
			accept_event()


## Forma arredondada com um raio por canto (cima-esq, cima-dir, baixo-dir, baixo-esq) e os lados um pouco barrigudos.
## wob e quanto entorta; seed muda o torto de uma forma para outra.
static func blob(ci: CanvasItem, r: Rect2, radii: Vector4, color: Color, wob := 0.0, seed := 0.0) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var into := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var pts := PackedVector2Array()
	for c in 4:
		var rad: float = minf(radii[c], minf(r.size.x, r.size.y) * 0.5)
		var mid: Vector2 = corners[c] + into[c] * rad
		for k in 9:
			pts.append(mid + Vector2.from_angle(PI + c * PI * 0.5 + k * PI / 16.0) * rad)
		# o lado ate o proximo canto, em pedacos, para poder entortar
		var next := (c + 1) % 4
		var next_rad: float = minf(radii[next], minf(r.size.x, r.size.y) * 0.5)
		var from: Vector2 = pts[pts.size() - 1]
		var to: Vector2 = corners[next] + into[next] * next_rad + Vector2.from_angle(PI + next * PI * 0.5) * next_rad
		var out := Vector2.from_angle(-PI * 0.5 + c * PI * 0.5)
		var steps := maxi(2, int(from.distance_to(to) / 14.0))
		for k in range(1, steps):
			var t := float(k) / steps
			pts.append(from.lerp(to, t) + out * wob * sin(t * PI) * (0.7 + 0.5 * sin(t * 9.0 + seed + c * 2.3)))
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, color, 1.0, true)   # alisa a borda


## Painel: sombra curta, contorno, moldura de madeira mais grossa embaixo e o fundo escuro. a = opacidade.
static func tray(ci: CanvasItem, all: Rect2, a := 1.0) -> void:
	var shape := Vector4(15, 19, 25, 21)
	var c := func(hex: String) -> Color: return Color(Color(hex), a)
	blob(ci, Rect2(all.position + Vector2(0, 2), all.size).grow(2.0), shape, Color(0, 0, 0, 0.14 * a), 1.2, 1.0)
	blob(ci, all.grow(2.0), shape, c.call("#3a2416"), 1.4, 1.0)
	blob(ci, all, shape, c.call("#8d6a37"), 1.4, 1.0)
	blob(ci, Rect2(all.position, all.size - Vector2(0, 3.5)), shape, c.call("#b08a4c"), 1.4, 1.0)
	blob(ci, Rect2(all.position + Vector2(7, 2), Vector2(all.size.x * 0.56, 2.5)), Vector4(1, 1, 1, 1), Color(1.0, 0.9, 0.62, 0.4 * a))
	var inner := Rect2(all.position + Vector2(EDGE.x - 4.5, EDGE.y - 3.5), all.size - Vector2(EDGE.x + EDGE.z - 9.0, EDGE.y + EDGE.w - 7.0))
	blob(ci, inner.grow(1.0), Vector4(11, 13, 18, 15), c.call("#6e4f2a"), 0.8, 4.0)
	blob(ci, inner, Vector4(10, 12, 17, 14), c.call("#2f211b"), 0.8, 4.0)


## Espaco escavado; cada um um pouco diferente do vizinho.
static func well(ci: CanvasItem, r: Rect2, i: int, over: bool, a := 1.0) -> Vector4:
	var tl := 8.0 + 1.5 * sin(i * 2.4)
	var tr := 9.5 + 1.5 * sin(i * 3.7 + 1.0)
	var radii := Vector4(tl, tr, tr + 4.5, tl + 3.5)
	blob(ci, r, radii, Color(Color("#5a4334"), a), 0.5, i * 1.7)
	blob(ci, Rect2(r.position, r.size - Vector2(0, 2)), radii, Color(Color("#241813"), a), 0.5, i * 1.7)
	blob(ci, Rect2(r.position + Vector2(1, 3), r.size - Vector2(2, 5)), radii - Vector4(1.5, 1.5, 1.5, 1.5), Color(Color("#44322a" if over else "#382822"), a), 0.4, i * 1.7)
	return radii


func _draw() -> void:
	tray(self, Rect2(Vector2.ZERO, size))
	for i in SLOTS:
		var r := _slot(i)
		var radii := well(self, r, i, i == _hover)
		var k: float = _lift[i]
		if k > 0.0:   # escolhido: so um fio azulado em volta
			blob(self, r, radii, Color(Color("#8fb0b4"), 0.9 * k), 0.5, i * 1.7)
			blob(self, Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4.5)), radii - Vector4(2, 2, 2, 2), Color("#3d3a34", k), 0.4, i * 1.7)
		if i < Bag.TOOLS:
			if Bag.TOOL[i] in Bag.tools:
				draw_texture_rect(Items.icons[Bag.TOOL[i]], r.grow(-2.0), false)
		else:
			item(self, r, i)
	if _hover >= 0 and (_hover >= Bag.TOOLS or Bag.TOOL[_hover] in Bag.tools):
		tip(self, _slot(_hover), Items.name_of(Bag.TOOL[_hover]) if _hover < Bag.TOOLS else Bag.label(_hover))


## O que esta guardado neste espaco: o peixe ou o recurso e, se houver mais de um, quantos.
static func item(ci: CanvasItem, r: Rect2, i: int, a := 1.0) -> void:
	var s: Dictionary = Bag.slots[i]
	if s.is_empty() or not Items.icons.has(s.id):      # o icone de um raro e fotografado quando ele chega (Backpack)
		return
	ci.draw_texture_rect(Items.icons[s.id], r.grow(1.0), false, Color(1, 1, 1, a))
	var n := Bag.held(i)
	if n > 1:
		var font := ThemeDB.get_default_theme().default_font
		var at := r.position + Vector2(0, r.size.y - 4.0)
		ci.draw_string_outline(font, at, str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 4.0, 15, 6, Color(Color("#241813"), a))
		ci.draw_string(font, at, str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 4.0, 15, Color(Color("#ffe08a"), a))


## Etiqueta com o nome e o peso, em cima do espaco.
static func tip(ci: CanvasItem, r: Rect2, text: String) -> void:
	if text == "":
		return
	var font := ThemeDB.get_default_theme().default_font
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var box := Rect2(r.position + Vector2(r.size.x * 0.5 - wide * 0.5 - 11.0, -38.0), Vector2(wide + 22.0, 27.0))
	blob(ci, box.grow(1.5), Vector4(9, 10, 12, 10), Color("#3a2416"), 0.4)
	blob(ci, box, Vector4(8, 9, 11, 9), Speech.PAPER, 0.4)
	ci.draw_string(font, box.position + Vector2(11, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Speech.LINE)
