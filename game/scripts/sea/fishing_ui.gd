class_name FishingUI
extends Control
## Interface da pesca: o aviso de fisgada, em pixels, e a ferramenta que se acaba de ganhar. O aviso do peixe e o CatchNote.

const P := 2.0               # tamanho de um pixel da interface na tela
const WOOD_DARK := Color("#4d2a1e")
const CREAM := Color("#f6ead2")
var camera: Camera3D
var target: Node3D           # o personagem, para as coisas aparecerem ao lado dele
var alert := 0.0             # tempo restante do "!"
var _time := 0.0
var _card := {}
var _card_t := 0.0


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST


## Uma ferramenta nova: {name, gift: como se pega, tint, at: onde brilha}.
func show_card(card: Dictionary) -> void:
	_card = card
	_card_t = 0.0


func hide_card() -> void:
	_card = {}


func _process(delta: float) -> void:
	_time += delta
	_card_t += delta
	alert = maxf(0.0, alert - delta)
	queue_redraw()


# ------------------------------------------------------------------ desenho
func _draw() -> void:
	if not camera or not target:
		return
	var head := camera.unproject_position(target.get_global_transform_interpolated().origin + Vector3.UP * 1.65).round()
	if alert > 0.0:
		_draw_alert(head)
	if not _card.is_empty():
		_draw_card()


func _box(at: Vector2, x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(at + Vector2(x, y) * P, Vector2(w, h) * P), c)


func _draw_alert(head: Vector2) -> void:
	var pop := 1.0 + 2.0 * maxf(0.0, alert - 0.8)
	var at := head + Vector2(sin(_time * 50.0) * 1.5, -26 * P - absf(sin(_time * 12.0)) * 6.0)
	draw_set_transform(at, 0.0, Vector2.ONE * pop)
	for part in [[-4, -1, 8, 16], [-4, 17, 8, 8]]:  # contorno
		_box(Vector2.ZERO, part[0] + 1, part[1], part[2] - 2, part[3], WOOD_DARK)
		_box(Vector2.ZERO, part[0], part[1] + 1, part[2], part[3] - 2, WOOD_DARK)
	_box(Vector2.ZERO, -3, 0, 6, 9, Color("#ffd54f"))
	_box(Vector2.ZERO, -2, 9, 4, 5, Color("#ffd54f"))
	_box(Vector2.ZERO, -3, 18, 6, 6, Color("#ffd54f"))
	_box(Vector2.ZERO, -2, 1, 1, 8, CREAM)
	draw_set_transform(Vector2.ZERO)


## O nome em letras grandes e, em volta do que se ganhou, uns brilhos.
func _draw_card() -> void:
	var room := get_viewport_rect().size
	var font := get_theme_default_font()
	var k := clampf((_card_t - 0.18) / 0.3, 0.0, 1.0)
	var lens := get_viewport().get_camera_3d()
	var glow := Color(str(_card.tint))
	if lens and _card_t > 0.25:
		var mid := lens.unproject_position((_card.at as Callable).call())
		for i in 7:
			var beat := fmod(_card_t * 0.8 + i * 0.37, 1.0)
			var p := mid + Vector2.from_angle(i * 2.4 + 0.4) * Vector2(room.y * 0.17, room.y * 0.10) * (0.85 + 0.25 * sin(i * 5.0))
			if get_rect().grow(50.0).has_point(p):      # nao atras da camera
				spark(self, p, 11.0 * sin(beat * PI), Color(glow.lerp(Color.WHITE, 0.6), 0.95 * sin(beat * PI)))
	if k <= 0.0:
		return
	_draw_gift(font, k)


## Uma ferramenta nova: o nome e como se pega.
func _draw_gift(font: Font, k: float) -> void:
	var room := get_viewport_rect().size
	var pop := 1.0 - pow(1.0 - k, 3.0) + 0.14 * sin(k * PI)
	draw_set_transform(Vector2(room.x * 0.5, room.y * 0.86), 0.0, Vector2.ONE * maxf(pop, 0.01))
	for line: Array in [[_card.name, 0.0, 50, 14, Color(str(_card.tint))], [_card.gift, 35.0, 21, 8, CREAM]]:
		var at := Vector2(-font.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2]).x * 0.5, line[1])
		draw_string_outline(font, at + Vector2(0, 2), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], line[3], Color("#2a1a18"))
		draw_string(font, at, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], line[4])
	draw_set_transform(Vector2.ZERO)


## Estrelinha de quatro pontas.
static func spark(ci: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	if r < 1.5:
		return
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(i * PI / 4.0) * (r if i % 2 == 0 else r * 0.26))
	ci.draw_colored_polygon(pts, color)
