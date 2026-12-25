class_name Choices
extends Control
## As respostas de uma conversa, embaixo da fala: setas ou W/S e E, ou o mouse. Enquanto estao na tela o jogador fica parado.

signal picked(which: int)
signal looked(which: int)      # a opcao marcada mudou

const ROW := 38.0
const SIZE := 19

var options: Array = []        # {text, note, on, coins, wood, dots: cores, icon: textura}
var aside := false             # a esquerda, para deixar ver o que se escolhe
var _at := 0
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


## Mostra e espera a escolha: o numero da opcao, ou -1 se desistiu (Esc). from: a que comeca marcada.
func ask(all: Array, from := 0) -> int:
	options = all
	_at = from
	while _at < all.size() - 1 and not all[_at].get("on", true):
		_at += 1
	_t = 0.0
	visible = true
	looked.emit(_at)
	var k: int = await picked
	visible = false
	return k


func _box() -> Rect2:
	var font := get_theme_default_font()
	var wide := 0.0
	for o: Dictionary in options:
		var note := font.get_string_size(o.get("note", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		wide = maxf(wide, font.get_string_size(o.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + _dots(o) + (note + 46.0 if note > 0.0 else 0.0) + (font.get_string_size(str(o.coins), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + 34.0 if o.has("coins") else 0.0) + (62.0 if o.has("wood") else 0.0))
	var s := Vector2(wide + 74.0, options.size() * ROW + 26.0)
	return Rect2(Vector2(36.0, (size.y - s.y) * 0.5) if aside else Vector2((size.x - s.x) * 0.5, size.y - s.y - 88.0), s)


func _dots(o: Dictionary) -> float:
	return o.dots.size() * 17.0 + 12.0 if o.has("dots") else 44.0 if o.has("icon") else 0.0


func _fit(t: Texture2D, r: Rect2) -> Rect2:
	var s := t.get_size() * 38.0 / maxf(t.get_width(), t.get_height())
	return Rect2(r.position + Vector2(44, r.size.y * 0.5) - s * 0.5, s)


func _row(i: int) -> Rect2:
	var b := _box()
	return Rect2(b.position + Vector2(12, 11 + i * ROW), Vector2(b.size.x - 24, ROW - 3))


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouseMotion:
		for i in options.size():
			if i != _at and _row(i).has_point(e.position) and options[i].get("on", true):
				_at = i
				looked.emit(_at)
		return
	if e is InputEventMouseButton:
		if e.button_index != MOUSE_BUTTON_LEFT:
			return
		if e.pressed and _t > 0.15 and _row(_at).has_point(e.position):
			_choose(_at)
	elif e.is_action_pressed("ui_cancel"):
		_choose(-1)
	elif e.is_action_pressed("cima") or e.is_action_pressed("ui_up"):
		_step(-1)
	elif e.is_action_pressed("baixo") or e.is_action_pressed("ui_down"):
		_step(1)
	elif (e.is_action_pressed("acenar") or e.is_action_pressed("ui_accept")) and not e.is_echo() and _t > 0.15:
		_choose(_at)
	get_viewport().set_input_as_handled()


func _step(by: int) -> void:
	for i in options.size():
		_at = posmod(_at + by, options.size())
		if options[_at].get("on", true):
			looked.emit(_at)
			return


func _choose(k: int) -> void:
	Sfx.play(self, "escolha", 0.6)
	picked.emit(k)


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var a := clampf(_t / 0.15, 0.0, 1.0)
	var font := get_theme_default_font()
	draw_set_transform(Vector2(0, (1.0 - a) * 12.0))
	Hotbar.tray(self, _box(), a)
	for i in options.size():
		var r := _row(i)
		var on: bool = options[i].get("on", true)
		if i == _at:
			Hotbar.blob(self, r, Vector4(9, 11, 14, 12), Color(Color("#5a4334"), a), 0.5, i)
			draw_circle(r.position + Vector2(14, r.size.y * 0.5), 4.0, Color(Color("#ffc46b"), a), true, -1.0, true)
		var ink := Color(Color("#f6ead2"), a * (1.0 if on else 0.35))
		var base := r.position.y + r.size.y * 0.5 + 6.5
		if options[i].has("icon"):
			draw_texture_rect(options[i].icon, _fit(options[i].icon, r), false, Color(1, 1, 1, a))
		var k := 0
		for c: Color in options[i].get("dots", []):
			var at := Vector2(r.position.x + 36 + k * 17, r.position.y + r.size.y * 0.5)
			draw_circle(at, 8.0, Color(Color("#1c1210"), a), true, -1.0, true)
			draw_circle(at, 6.5, Color(c, a), true, -1.0, true)
			k += 1
		draw_string(font, Vector2(r.position.x + 28 + _dots(options[i]), base), options[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, ink)
		var note: String = options[i].get("note", "")
		if note != "":
			var x := r.end.x - 14.0
			if options[i].has("coins"):
				var sum := str(options[i].coins)
				x -= font.get_string_size(sum, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
				draw_string(font, Vector2(x, base), sum, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(Color("#ffc46b"), a))
				x -= 14.0
				Purse.coin(self, Vector2(x, r.position.y + r.size.y * 0.5), 7.5)
				x -= 20.0
				if options[i].has("wood"):
					var logs := str(options[i].wood)
					x -= font.get_string_size(logs, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
					draw_string(font, Vector2(x, base), logs, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(Color("#e0b184"), a))
					x -= 30.0
					draw_texture_rect(Items.icons.madeira, Rect2(x, r.position.y + r.size.y * 0.5 - 14.0, 28, 28), false, Color(1, 1, 1, a))
					x -= 12.0
			x -= font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
			draw_string(font, Vector2(x, base), note, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(ink, ink.a * 0.7))
