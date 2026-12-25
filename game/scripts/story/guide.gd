class_name Guide
extends CanvasLayer
## O que fazer agora (canto de cima, a esquerda), o balaozinho que aponta para onde ir e as faixas pretas das cenas.

const BAR := 62.0

var goal := ""                               # vazio: nada a fazer
var target := func() -> Vector3: return Vector3.INF
var bars := false
var quiet := false                           # durante uma cena so ficam as faixas
var hush := false                            # conversando, ou com o rastreio desligado (Quests): some tudo daqui
var _shown := 0.0
var _slide := 0.0
var _art := Control.new()
var _t := 0.0
var _text := ""


func _ready() -> void:
	layer = 5
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_paint)
	add_child(_art)


func _process(delta: float) -> void:
	_t += delta
	_shown = move_toward(_shown, 1.0 if bars else 0.0, delta / 0.5)
	var want := goal if not (quiet or hush) else ""
	if want != "" and _text != want and _slide <= 0.0:
		_text = want
	_slide = move_toward(_slide, 1.0 if want != "" and _text == want else 0.0, delta / 0.35)
	_art.queue_redraw()


func _paint() -> void:
	var room := _art.get_viewport_rect().size
	if _shown > 0.0:
		var h := BAR * smoothstep(0.0, 1.0, _shown)
		_art.draw_rect(Rect2(0, 0, room.x, h), Color("#120d0f"))
		_art.draw_rect(Rect2(0, room.y - h, room.x, h), Color("#120d0f"))
	if _slide <= 0.0:
		return
	var font := _art.get_theme_default_font()
	var wide := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var k := smoothstep(0.0, 1.0, _slide)
	var box := Rect2(lerpf(-wide - 90.0, 14.0, k), 14, wide + 62.0, 46)
	Hotbar.tray(_art, box, k)
	_art.draw_circle(box.position + Vector2(24, 23), 5.0, Color("#ffc46b"), true, -1.0, true)
	_art.draw_string(font, box.position + Vector2(38, 30), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f6ead2"))
	if not (quiet or hush):
		_marker(room)


## Em cima do lugar; fora da tela, encosta na beira e aponta.
func _marker(room: Vector2) -> void:
	var p: Vector3 = target.call()
	var cam := _art.get_viewport().get_camera_3d()
	if p == Vector3.INF or not cam:
		return
	var at := cam.unproject_position(p)
	if cam.is_position_behind(p):
		at = room - at
		at.y = room.y
	var free := Rect2(Vector2(46, 90), room - Vector2(92, 210))
	var c := at + Vector2(0, -30.0 + 4.0 * sin(_t * 3.0))
	var tip := Vector2(0, 26)
	if not free.has_point(c):
		var to := (c - free.get_center())
		var s := minf(free.size.x * 0.5 / maxf(absf(to.x), 0.01), free.size.y * 0.5 / maxf(absf(to.y), 0.01))
		c = free.get_center() + to * s
		tip = to.normalized() * 28.0
	var side := tip.normalized().orthogonal() * 8.0
	var line := Speech.LINE
	_art.draw_circle(c, 19.0, line, true, -1.0, true)
	_art.draw_colored_polygon(PackedVector2Array([c + tip * 0.4 + side * 1.35, c + tip * 1.13, c + tip * 0.4 - side * 1.35]), line)
	_art.draw_circle(c, 16.5, Speech.PAPER, true, -1.0, true)
	_art.draw_colored_polygon(PackedVector2Array([c + tip * 0.4 + side, c + tip, c + tip * 0.4 - side]), Speech.PAPER)
	for i in 3:
		_art.draw_circle(c + Vector2((i - 1) * 7.5, 0), 2.6, Color("#b8483c"), true, -1.0, true)
