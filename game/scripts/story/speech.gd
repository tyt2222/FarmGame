class_name Speech
extends CanvasLayer
## Balao de fala em cima da cabeca de quem fala. O texto aparece aos poucos; E, Espaco, Enter ou clique completa e depois avanca.

signal done

const LETTERS := 42.0      # por segundo
const PAPER := Color("#fbf1dc")
const LINE := Color("#4a2f22")

var _bubble: Bubble


func _ready() -> void:
	layer = 25             # por cima da tela escura das portas


## head: devolve o ponto do mundo de onde sai o balao. seconds > 0: some sozinho e nao segura o jogador.
func say(head: Callable, who: String, text: String, tint: Color, seconds := 0.0) -> void:
	close()
	var b := Bubble.new()
	b.head = head
	b.who = who
	b.text = text
	b.tint = tint
	b.waits = seconds <= 0.0
	_bubble = b
	add_child(b)
	if seconds > 0.0:
		var t := b.create_tween()
		t.tween_interval(seconds)
		t.tween_callback(func() -> void:
			if _bubble == b:
				close())
		return
	await done


func close() -> void:
	if _bubble:
		_bubble.queue_free()
		_bubble = null


func talking() -> bool:
	return _bubble != null and _bubble.waits


func _input(e: InputEvent) -> void:
	if not talking() or e.is_echo():
		return
	if e.is_action_pressed("acenar") or e.is_action_pressed("pescar") or e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _bubble.shown < _bubble.text.length():
			_bubble.shown = _bubble.text.length()
		elif _bubble.age > 0.15:
			close()
			done.emit()


class Bubble extends Control:
	const WIDE := 360.0
	const PAD := Vector2(20, 15)
	const SIZE := 20
	const NAME := 15
	var head: Callable
	var who := ""
	var text := ""
	var tint := Color.WHITE
	var waits := true
	var shown := 0.0
	var age := 0.0
	var _label := Label.new()
	var _paper := StyleBoxFlat.new()
	var _tag := StyleBoxFlat.new()
	var _tip := Vector2.ZERO
	var _name_wide := 0.0

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var font := get_theme_default_font()
		var area := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDE, SIZE)
		_name_wide = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME).x + 24.0 if who != "" else 0.0
		_label.text = text
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		_label.add_theme_font_size_override("font_size", SIZE)
		_label.add_theme_color_override("font_color", Speech.LINE)
		_label.position = PAD
		_label.size = Vector2(minf(area.x + 6.0, WIDE + 6.0), area.y)
		_label.visible_characters = 0
		_label.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(_label)
		size = Vector2(maxf(_label.size.x, _name_wide) + PAD.x * 2.0, area.y + PAD.y * 2.0 + (10.0 if waits else 0.0))
		_paper.bg_color = Speech.PAPER
		_paper.border_color = Speech.LINE
		_paper.set_border_width_all(3)
		_paper.corner_radius_top_left = 18
		_paper.corner_radius_top_right = 24
		_paper.corner_radius_bottom_right = 19
		_paper.corner_radius_bottom_left = 26
		_paper.shadow_color = Color(0, 0, 0, 0.18)
		_paper.shadow_size = 5
		_paper.shadow_offset = Vector2(0, 3)
		_tag.bg_color = tint
		_tag.border_color = Speech.LINE
		_tag.set_border_width_all(2)
		_tag.set_corner_radius_all(11)
		_tag.corner_radius_bottom_right = 6
		_follow()

	func _process(delta: float) -> void:
		age += delta
		if age > 0.12:
			shown = minf(shown + Speech.LETTERS * delta, text.length())
		_label.visible_characters = int(shown)
		_follow()
		queue_redraw()

	func _follow() -> void:
		var cam := get_viewport().get_camera_3d()
		if not cam:
			return
		var p: Vector3 = head.call()
		var room := get_viewport_rect().size
		var at := cam.unproject_position(p) if not cam.is_position_behind(p) else room * Vector2(0.5, 0.4)
		var pos := Vector2(at.x - size.x * 0.42, at.y - size.y - 24.0)
		position = pos.clamp(Vector2(16, 84), (room - size - Vector2(16, 90)).max(Vector2(16, 84)))
		_tip = at - position
		_tip.x = clampf(_tip.x, 30.0, size.x - 30.0)
		_tip.y = clampf(_tip.y, size.y + 14.0, size.y + 24.0)
		# aparece com um pulinho, a partir do bico
		pivot_offset = _tip
		var k := clampf(age / 0.16, 0.0, 1.0)
		scale = Vector2.ONE * (0.7 + 0.3 * k + 0.06 * sin(k * PI))
		modulate.a = k

	func _draw() -> void:
		draw_style_box(_paper, Rect2(Vector2.ZERO, size))
		var base := clampf(_tip.x, 40.0, size.x - 40.0)
		var a := Vector2(base - 11.0, size.y - 4.0)
		var b := Vector2(base + 11.0, size.y - 4.0)
		draw_colored_polygon(PackedVector2Array([a, b, _tip]), Speech.PAPER)
		draw_polyline(PackedVector2Array([a + Vector2(0, 2.5), _tip, b + Vector2(0, 2.5)]), Speech.LINE, 3.0, true)
		if who != "":
			var tag := Rect2(16, -14, _name_wide, 25)
			draw_style_box(_tag, tag)
			draw_string(get_theme_default_font(), Vector2(28, 4), who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME, Color("#fff8e8"))
		if waits and shown >= text.length():     # pode continuar
			var c := Vector2(size.x - 24.0, size.y - 17.0 + 2.0 * sin(age * 6.0))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -4), c + Vector2(6, -4), c + Vector2(0, 4)]), tint)
