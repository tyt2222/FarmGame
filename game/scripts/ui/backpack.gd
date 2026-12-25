class_name Backpack
extends Control
## Mochila no canto da tela (Tab ou clique abre) e o painel do inventario (Bag). Com ela aberta, um clique passa o item da barra para
## ela e de volta. Aqui tambem se fotografam os modelos que servem de icone.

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
var _over := -1              # espaco sob o mouse


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var model: Node3D = load("res://assets/backpack.glb").instantiate()
	model.rotation.y = -0.5
	_icon = _shoot(model, 1.5, Vector3(0, 0.64, 0), Vector3(0, 0.45, 1.0), int(ICON * 2.0))
	for id: String in Bag.icons.keys():
		if ":" in id:
			Bag.icons.erase(id)
	for f: Dictionary in Fishing.FISH:
		Bag.icons[f.id] = _shoot_long(Fishing.make_part("peixe_" + str(f.id)), 62.0, 0.94)
	var rod := Fishing.make_part("vara")
	var crank := Fishing.make_part("manivela")
	rod.add_child(crank)
	crank.position = Fishing.CRANK
	Bag.icons["vara"] = _shoot_long(rod, -45.0, 0.76)
	Bag.icons["gancho"] = _shoot(Flotsam.make_part(Hook.MODEL), 0.44, Vector3(0, -0.13, 0), Vector3(0.5, 0.35, 1.0), 128)
	Bag.icons["madeira"] = _shoot(Flotsam.make_part("feixe"), 0.80, Vector3(0, 0.02, 0), Vector3(0.8, 0.7, 1.0), 128)


## Peca comprida (deitada ao longo de Y), atravessada no espaco: turn em graus, room a folga em volta.
func _shoot_long(m: MeshInstance3D, turn: float, room: float) -> ViewportTexture:
	var lay := Basis(Vector3.BACK, deg_to_rad(turn))
	var box := m.get_aabb()
	m.transform = Transform3D(lay, -(lay * box.get_center()))
	var pivot := Node3D.new()
	pivot.add_child(m)
	return _shoot(pivot, box.size.y * room, Vector3.ZERO, Vector3(0, 0.15, 1.0), 128)


## Fotografa o modelo com fundo transparente: wide e o tamanho do quadro (m), from de que lado se olha para o meio.
func _shoot(model: Node3D, wide: float, mid: Vector3, from: Vector3, pixels: int) -> ViewportTexture:
	var stage := SubViewport.new()
	stage.size = Vector2i(pixels, pixels)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(stage)
	stage.add_child(model)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = wide
	lens.position = mid + from.normalized() * 4.0
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cbd0e0")
	env.ambient_light_energy = 0.65
	lens.environment = env
	stage.add_child(lens)
	lens.look_at_from_position(lens.position, mid)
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


## Algo novo caiu aqui dentro: um pulinho.
func bump() -> void:
	_bump = 1.0


func _cell(i: int) -> Rect2:
	return Rect2(_panel().position + Vector2(14, 13) + Vector2(i % COLUMNS, i / COLUMNS) * (SIDE + GAP), Vector2(SIDE, SIDE))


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
		_over = -1
		for i in COLUMNS * ROWS if open else 0:
			if _cell(i).has_point(e.position):
				_over = i
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		if _button().has_point(e.position):
			toggle()
			get_viewport().set_input_as_handled()
		elif open and _panel().has_point(e.position):
			if _over >= 0:
				Bag.move(Hotbar.SLOTS + _over)
			get_viewport().set_input_as_handled()   # clique no painel nao joga a boia


func _process(delta: float) -> void:
	_t = move_toward(_t, 1.0 if open else 0.0, delta * 7.0)
	_bump = move_toward(_bump, 0.0, delta * 4.0)
	for s: Dictionary in Bag.slots:
		if not s.is_empty() and not Bag.icons.has(s.id):
			Bag.icons[s.id] = _shoot_long(Fishing.make_fish(s.id), 62.0, {"mini": 1.7, "ouro": 0.94}.get(Fishing.rare(s.id), 0.78))
	queue_redraw()


func _draw() -> void:
	if _t > 0.0:
		var p := _panel()
		p.position.y += (1.0 - _t) * 14.0
		Hotbar.tray(self, p, _t)
		for i in COLUMNS * ROWS:
			var cell := Vector2(i % COLUMNS, i / COLUMNS) * (SIDE + GAP)
			Hotbar.well(self, Rect2(p.position + Vector2(14, 13) + cell, Vector2(SIDE, SIDE)), i, i == _over, _t)
			Hotbar.item(self, Rect2(p.position + Vector2(14, 13) + cell, Vector2(SIDE, SIDE)), Hotbar.SLOTS + i, _t)
		if open and _over >= 0:
			Hotbar.tip(self, _cell(_over), Bag.label(Hotbar.SLOTS + _over))
	# a mochila, que da um pulinho ao abrir e cresce um pouco sob o mouse
	var b := _button().grow((3.0 if _hover else 0.0) + 5.0 * sin(_bump * PI))
	draw_texture_rect(_icon, b, false)
	# a tecla
	var key := Rect2(_button().position + Vector2(-18, ICON - 18), Vector2(38, 23))
	Hotbar.blob(self, Rect2(key.position + Vector2(0, 2), key.size), Vector4(7, 7, 9, 9), Color("#3a2416"), 0.5)
	Hotbar.blob(self, key.grow(-1.5), Vector4(6, 6, 8, 8), Color("#f1e2bd"), 0.5)
	var font := get_theme_default_font()
	draw_string(font, key.position + Vector2(0, 16), "TAB", HORIZONTAL_ALIGNMENT_CENTER, key.size.x, 12, Color("#4a2f1c"))
