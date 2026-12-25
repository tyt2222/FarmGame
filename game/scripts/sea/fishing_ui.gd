class_name FishingUI
extends Control
## Interface da pesca: o aviso de fisgada, em pixels, e o nome e o peso do peixe pescado.

const P := 2.0               # tamanho de um pixel da interface na tela
const WOOD_DARK := Color("#4d2a1e")
const CREAM := Color("#f6ead2")
var camera: Camera3D
var target: Node3D           # o personagem, para as coisas aparecerem ao lado dele
var alert := 0.0             # tempo restante do "!"
var _time := 0.0
var _card := {}
var _card_t := 0.0
var shine := func() -> Vector3: return Vector3.ZERO   # o meio do peixe, para os brilhos em volta


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST


## fish: o que saiu na linha (Fishing._choose). record: o maior da especie ate agora.
func show_card(fish: Dictionary, record: bool) -> void:
	_card = fish
	_card.record = record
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


## O nome e o peso em letras grandes, na cor da especie; em volta do peixe, uns brilhos.
func _draw_card() -> void:
	var room := get_viewport_rect().size
	var font := get_theme_default_font()
	var k := clampf((_card_t - 0.18) / 0.3, 0.0, 1.0)
	var lens := get_viewport().get_camera_3d()
	var glow := Color(str(_card.tint))
	if lens and _card_t > 0.25:
		var mid := lens.unproject_position((_card.get("at", shine) as Callable).call())
		for i in 7:
			var beat := fmod(_card_t * 0.8 + i * 0.37, 1.0)
			var p := mid + Vector2.from_angle(i * 2.4 + 0.4) * Vector2(room.y * 0.17, room.y * 0.10) * (0.85 + 0.25 * sin(i * 5.0))
			_spark(p, 11.0 * sin(beat * PI), Color(glow.lerp(Color.WHITE, 0.6), 0.95 * sin(beat * PI)))
	if k <= 0.0:
		return
	if _card.has("gift"):
		_draw_gift(font, k)
		return
	var pop := 1.0 - pow(1.0 - k, 3.0) + 0.14 * sin(k * PI)
	var kg: float = _card.kg * clampf((_card_t - 0.25) / 0.6, 0.0, 1.0)
	var name: String = _card.name
	var weight := "  " + Bag.weigh(kg if _card_t < 0.85 else _card.kg)
	var full := "  " + Bag.weigh(_card.kg)
	if _card.has("coins"):
		full = "  +%d" % _card.coins
		weight = "  +%d" % roundi(_card.coins * clampf((_card_t - 0.7) / 0.7, 0.0, 1.0))
	var a := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
	var b := font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_set_transform(Vector2(room.x * 0.5, room.y * 0.19), 0.0, Vector2.ONE * maxf(pop, 0.01))
	var dark := Color("#2a1a18")
	var at := Vector2(-(a + b) * 0.5, 0)
	for step in 2:
		var out := step == 0
		for part: Array in [[at, name, 50, glow], [at + Vector2(a, 0), weight, 40, CREAM]]:
			if out:
				draw_string_outline(font, part[0] + Vector2(0, 2), part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], 14, dark)
			else:
				draw_string(font, part[0], part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], part[3])
	var under := "%d cm%s" % [_card.size, "   ·   raro!" if Fishing.rare(_card.id) != "" else "   ·   o maior até agora!" if _card.record else ""] if not _card.has("coins") else "e veio também: %s!" % RodParts.info(_card.part).name if _card.has("part") else "moedas do fundo do mar"
	var c := font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	draw_string_outline(font, Vector2(-c * 0.5, 33), under, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 8, dark)
	draw_string(font, Vector2(-c * 0.5, 33), under, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#ffe08a") if _card.record or _card.has("coins") or Fishing.rare(_card.id) != "" else CREAM)
	draw_set_transform(Vector2.ZERO)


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
func _spark(p: Vector2, r: float, color: Color) -> void:
	if r < 1.5 or not get_rect().grow(50.0).has_point(p):      # sumindo, ou atras da camera
		return
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(i * PI / 4.0) * (r if i % 2 == 0 else r * 0.26))
	draw_colored_polygon(pts, color)
