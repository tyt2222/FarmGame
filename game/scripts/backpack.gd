class_name Backpack
extends Control
## Mochila no canto da tela (Tab ou clique abre) e o painel do inventario, ainda vazio.

const ICON := 104.0
const COLUMNS := 8
const ROWS := 3
const SIDE := 46.0
const GAP := 5.0

var open := false
var _icon: ViewportTexture
var _t := 0.0                # 0 fechado, 1 aberto
var _bump := 0.0
var _hover := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_icon = _shoot()


## Fotografa o modelo (tools/build_backpack.py) de tres quartos, com fundo transparente.
func _shoot() -> ViewportTexture:
	var stage := SubViewport.new()
	stage.size = Vector2i(ICON * 2, ICON * 2)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(stage)
	var model: Node3D = load("res://assets/backpack.glb").instantiate()
	model.rotation.y = -0.5
	stage.add_child(model)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 1.5
	lens.position = Vector3(0, 0.64, 0) + Vector3(0, 0.45, 1.0).normalized() * 4.0
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cbd0e0")
	env.ambient_light_energy = 0.65
	lens.environment = env
	stage.add_child(lens)
	lens.look_at_from_position(lens.position, Vector3(0, 0.64, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color("#ffe6bd")
	sun.light_energy = 1.2
	stage.add_child(sun)
	return stage.get_texture()


func _button() -> Rect2:
	return Rect2(size - Vector2(ICON + 18, ICON + 20), Vector2(ICON, ICON))


func _panel() -> Rect2:
	var s := Vector2(COLUMNS * SIDE + (COLUMNS - 1) * GAP + 28, ROWS * SIDE + (ROWS - 1) * GAP + 30)
	return Rect2((size - s) * 0.5 - Vector2(0, 30), s)


func toggle() -> void:
	open = not open
	_bump = 1.0


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_TAB or (open and e.physical_keycode == KEY_ESCAPE)):
		toggle()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		var over := _button().has_point(e.position)
		if over != _hover:
			_hover = over
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over else Input.CURSOR_ARROW)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		if _button().has_point(e.position):
			toggle()
			get_viewport().set_input_as_handled()
		elif open and _panel().has_point(e.position):
			get_viewport().set_input_as_handled()   # clique no painel nao joga a boia


func _process(delta: float) -> void:
	_t = move_toward(_t, 1.0 if open else 0.0, delta * 7.0)
	_bump = move_toward(_bump, 0.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	if _t > 0.0:
		var p := _panel()
		p.position.y += (1.0 - _t) * 14.0
		Hotbar.tray(self, p, _t)
		for i in COLUMNS * ROWS:
			var cell := Vector2(i % COLUMNS, i / COLUMNS) * (SIDE + GAP)
			Hotbar.well(self, Rect2(p.position + Vector2(14, 13) + cell, Vector2(SIDE, SIDE)), i, false, _t)
	# a mochila, que da um pulinho ao abrir e cresce um pouco sob o mouse
	var b := _button().grow((3.0 if _hover else 0.0) + 5.0 * sin(_bump * PI))
	draw_texture_rect(_icon, b, false)
	# a tecla
	var key := Rect2(_button().position + Vector2(-18, ICON - 18), Vector2(38, 23))
	Hotbar.blob(self, Rect2(key.position + Vector2(0, 2), key.size), Vector4(7, 7, 9, 9), Color("#3a2416"), 0.5)
	Hotbar.blob(self, key.grow(-1.5), Vector4(6, 6, 8, 8), Color("#f1e2bd"), 0.5)
	var font := get_theme_default_font()
	draw_string(font, key.position + Vector2(0, 16), "TAB", HORIZONTAL_ALIGNMENT_CENTER, key.size.x, 12, Color("#4a2f1c"))
