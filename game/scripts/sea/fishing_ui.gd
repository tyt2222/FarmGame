class_name FishingUI
extends Control
## Interface da pesca, desenhada em pixels: aviso de fisgada e peixe pescado.

const P := 2.0               # tamanho de um pixel da interface na tela
const WOOD := Color("#8a4f2b")
const WOOD_LIGHT := Color("#b9743f")
const WOOD_DARK := Color("#4d2a1e")
const CREAM := Color("#f6ead2")
var camera: Camera3D
var target: Node3D           # o personagem, para as coisas aparecerem ao lado dele
var alert := 0.0             # tempo restante do "!"
var _time := 0.0
var _card := {}
var _card_t := 0.0
var _stage := SubViewport.new()   # o peixe pescado, em 3D, para o cartao
var _pivot := Node3D.new()
var _lens := Camera3D.new()
var _model: MeshInstance3D


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	_stage.size = Vector2i(280, 140)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfd8e8")
	env.ambient_light_energy = 0.7
	_lens.environment = env
	_lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	_lens.position = Vector3(0, 0, 3)
	_stage.add_child(_lens)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	_stage.add_child(sun)
	_stage.add_child(_pivot)


func show_card(title: String, cm: int, id: String) -> void:
	_card = {"title": title, "cm": cm}
	_card_t = 0.0
	_clear_model()
	_model = Fishing.make_part("peixe_" + id)
	var box := _model.get_aabb()
	var lay := Basis(Vector3.BACK, PI * 0.5)  # deitado: cabeca para a esquerda, lombo para cima
	_model.transform = Transform3D(lay, -(lay * box.get_center()))
	_pivot.add_child(_model)
	_lens.size = maxf(box.size.y * 0.58, box.size.x * 1.25)
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func hide_card() -> void:
	_card = {}
	_clear_model()
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _clear_model() -> void:
	if _model:
		_model.queue_free()
		_model = null


func _process(delta: float) -> void:
	_time += delta
	_card_t += delta
	alert = maxf(0.0, alert - delta)
	if _model:  # vira de um lado para o outro, nadando
		_pivot.rotation = Vector3(0.12, sin(_card_t * 1.6) * 0.6, 0.0)
		_model.set_blend_shape_value(0, sin(_card_t * 7.0) * 0.45)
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


func _frame(at: Vector2, w: float, h: float) -> void:  # moldura fina de madeira, quinas arredondadas
	_box(at, 2, 0, w - 4, h, WOOD_DARK)
	_box(at, 0, 2, w, h - 4, WOOD_DARK)
	_box(at, 1, 1, w - 2, h - 2, WOOD_DARK)
	_box(at, 2, 1, w - 4, h - 2, WOOD)
	_box(at, 1, 2, w - 2, h - 4, WOOD)
	_box(at, 2, 1, w - 4, 1, WOOD_LIGHT)
	_box(at, 1, 2, 1, h - 4, WOOD_LIGHT)
	for i in range(9, int(h) - 8, 17):  # veios
		_box(at, 2, i, 1, 6, WOOD_DARK.lerp(WOOD, 0.5))
		_box(at, w - 3, i + 7, 1, 5, WOOD_DARK.lerp(WOOD, 0.5))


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


func _draw_card() -> void:
	var k := clampf(_card_t / 0.35, 0.0, 1.0)
	var pop := 1.0 - pow(1.0 - k, 3.0) + 0.12 * sin(k * PI)
	draw_set_transform(Vector2(get_viewport_rect().size.x * 0.5, 130), 0.0, Vector2.ONE * maxf(pop, 0.01))
	for i in 14:  # raios girando atras
		var d := Vector2.from_angle(_time * 0.5 + TAU * i / 14.0)
		draw_colored_polygon([d * 60.0, d.rotated(0.08) * 215.0, d.rotated(-0.08) * 215.0], Color("#ffe49a", 0.16))
	var at := Vector2(-78, -52) * P
	_frame(at, 156, 104)
	_box(at, 4, 4, 148, 96, WOOD_DARK)
	_box(at, 5, 5, 146, 94, CREAM)
	_box(at, 8, 76, 140, 1, Color(WOOD, 0.45))
	draw_texture_rect(_stage.get_texture(), Rect2(-140, -96 + sin(_time * 3.0) * 2.0, 280, 140), false)
	var text := "%s   %d cm" % [_card.title, roundi(_card.cm * clampf((_card_t - 0.2) / 0.7, 0.0, 1.0))]
	var font := get_theme_default_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(font, Vector2(-roundf(wide * 0.5), 80), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, WOOD_DARK)
	draw_set_transform(Vector2.ZERO)
