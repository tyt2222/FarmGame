class_name Backpack
extends Control
## Mochila no canto da tela (Tab ou clique abre), com o mapa dobrado ao lado (M ou clique: Chart), e quatro abas: o inventario (Bag), as amizades (Friends), as missoes (Quests) e o que da para criar (Crafting).
## No inventario, arrasta-se o item de um espaco para outro, da barra tambem; Shift e clique
## manda direto para o outro lado. Aqui tambem se fotografam os modelos que servem de icone.

const ICON := 76.0
const CHART := 58.0             # o mapa dobrado, ao lado
const COLUMNS := 8
const ROWS := 3
const SIDE := 46.0
const GAP := 5.0
const TABS := ["Mochila", "Amizades", "Missões", "Criar"]
const CRAFT := 3
const TAB := Vector2(96, 38)      # as quatro cabem em cima do painel mais estreito, o da mochila
const TOP := 128.0             # onde comecam as abas

var world
var open := false
var page := 0                 # de TABS
var friends := Friends.new()
var quests := Quests.new()
var crafting := Crafting.new()
var _pages: Array[Control] = [null, friends, quests, crafting]      # o painel de cada aba; a primeira se desenha aqui
var _icon: ViewportTexture
var _chart: ViewportTexture
var _t := 0.0                # 0 fechado, 1 aberto
var _bump := 0.0
var _drawn := 0              # o que esta desenhado: so refaz quando muda
var _hover := false
var _hover_chart := false
var _over := -1              # espaco sob o mouse
var _tab := -1               # e a aba
var _press := Vector2.ZERO    # onde o botao desceu
var _ghost := Control.new()  # o item sob o mouse, enquanto e arrastado
var _rod_icon: Node
var _rod_code := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_ghost.mouse_filter = MOUSE_FILTER_IGNORE
	_ghost.z_index = 10
	_ghost.draw.connect(_draw_ghost)
	add_child(_ghost)
	for p: Control in _pages.slice(1):
		p.set("world", world)
		p.visible = false
		add_child(p)
	var model: Node3D = load("res://assets/backpack.glb").instantiate()
	model.rotation.y = -0.5
	_icon = _shoot(model, 1.30, Vector3(0, 0.52, 0), Vector3(0, 0.36, 1.0), int(ICON * 2.5))
	var sheet: Node3D = load("res://assets/folded_map.glb").instantiate()
	sheet.rotation = Vector3(-0.25, -0.35, 0.12)
	_chart = _shoot(sheet, 1.22, Vector3.ZERO, Vector3(0, 0.25, 1.0), int(CHART * 2.5))
	for id: String in Items.icons.keys():
		if ":" in id:
			Items.icons.erase(id)
	for f: Dictionary in Fish.ALL:
		Items.icons[f.id] = _shoot_long(FishModel.make_part("peixe_" + str(f.id)), 62.0, 0.94)
	Items.icons["bau_mar"] = _shoot(FishModel.make_chest(), 0.62, Vector3(0, 0.16, 0), Vector3(-0.5, 0.4, 1.0), 128)      # o do CatchNote
	_shoot_rod()
	for id: String in Items.ALL:
		if Items.ALL[id].has("icon"):
			var i: Dictionary = Items.ALL[id].icon
			var piece := Flotsam.make_piece(i.model, i.get("tex", ""))
			if i.has("extra"):
				piece.add_child(Flotsam.make_piece(i.extra[0], i.extra[1]))
			Items.icons[id] = _shoot(piece, i.wide, i.mid, i.from, 128)


## A vara do jogador, com as partes de agora.
func _shoot_rod() -> void:
	if _rod_icon:
		_rod_icon.queue_free()
	_rod_code = RodParts.code()
	Items.icons["vara"] = _shoot_long(RodParts.make(RodParts.worn), -45.0, 0.76)
	_rod_icon = get_child(-1)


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
	return Rect2(size - Vector2(ICON + 16, ICON + 26), Vector2(ICON, ICON))


func _chart_button() -> Rect2:
	return Rect2(size - Vector2(ICON + CHART + 32, CHART + 30), Vector2(CHART, CHART))


func _panel() -> Rect2:
	var s := Vector2(COLUMNS * SIDE + (COLUMNS - 1) * GAP + 28, ROWS * SIDE + (ROWS - 1) * GAP + 30)
	return Rect2(Vector2((size.x - s.x) * 0.5, TOP + TAB.y), s)


func _tab_at(i: int) -> Rect2:
	return Rect2(Vector2(size.x * 0.5 + (i - TABS.size() * 0.5) * (TAB.x + 6.0) + 3.0, TOP), TAB)


func toggle() -> void:
	open = not open
	_bump = 1.0
	_turn()


## Abre nesta aba; se ja esta nela, fecha.
func show_page(i: int) -> void:
	open = not (open and page == i)
	page = i
	_turn()


func _turn() -> void:
	_over = -1
	for p: Control in _pages.slice(1):
		p.visible = open and _pages[page] == p
		p.position = Vector2(roundf((size.x - p.size.x) * 0.5), TOP + TAB.y)


## Conversa, cena ou arrumacao: a mochila fecha.
func _away() -> bool:
	return Free.busy_screen(world)


## Algo novo caiu aqui dentro: um pulinho.
func bump() -> void:
	_bump = 1.0


func _cell(i: int) -> Rect2:
	return Rect2(_panel().position + Vector2(14, 13) + Vector2(i % COLUMNS, i / COLUMNS) * (SIDE + GAP), Vector2(SIDE, SIDE))


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_TAB or (open and e.physical_keycode == KEY_ESCAPE)):
		if open or not _away():
			toggle()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("missoes") and not e.is_echo() and not _away() and not Music.busy():
		show_page(2)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		if Hotbar.dragged >= 0:
			if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_ghost.position = e.position
			else:      # soltou fora da janela
				_let_go()
		_tab = -1
		for i in TABS.size() if open else 0:
			if _tab_at(i).has_point(e.position):
				_tab = i
		var over := _button().has_point(e.position)
		var chart := _chart_button().has_point(e.position)
		if over != _hover or chart != _hover_chart:
			_hover = over
			_hover_chart = chart
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over or chart else Input.CURSOR_ARROW)
		_over = -1
		for i in COLUMNS * ROWS if open and page == 0 else 0:
			if _cell(i).has_point(e.position):
				_over = i
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Hotbar.dragged >= 0:
		_drop(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		if _button().has_point(e.position):
			toggle()
			get_viewport().set_input_as_handled()
		elif _chart_button().has_point(e.position):
			if open:
				toggle()
			if world.chart.can_open():
				_hover_chart = false
				Input.set_default_cursor_shape(Input.CURSOR_ARROW)
				world.chart.unroll()
			get_viewport().set_input_as_handled()
		elif open and _which(e.position) >= 0:
			if _which(e.position) != page:
				show_page(_which(e.position))
				Sfx.play(self, "escolha", 0.5)
			get_viewport().set_input_as_handled()
		elif open and page == 0 and (_panel().has_point(e.position) or world.hotbar.slot_at(e.position) >= Bag.TOOLS):
			_grab(_slot_at(e.position), e.position, e.shift_pressed)
			get_viewport().set_input_as_handled()   # clique no painel nao joga a boia


## O espaco de Bag neste ponto da tela, na mochila ou na barra, ou -1.
func _slot_at(at: Vector2) -> int:
	for i in COLUMNS * ROWS:
		if _cell(i).grow(GAP * 0.5).has_point(at):
			return Hotbar.SLOTS + i
	return world.hotbar.slot_at(at)


## Pega o item para arrastar; com Shift, ele vai direto para o outro lado.
func _grab(i: int, at: Vector2, quick: bool) -> void:
	if i < Bag.TOOLS or Bag.slots[i].is_empty():
		return
	if quick:
		Bag.move(i)
		Sfx.play(self, "escolha", 0.5)
		return
	Hotbar.dragged = i
	_press = at
	_ghost.position = at
	_ghost.queue_redraw()


## Solta: em outro espaco, muda ou troca; no mesmo da barra, escolhe; fora, volta para onde estava.
func _drop(at: Vector2) -> void:
	var from := Hotbar.dragged
	var to := _slot_at(at)
	_let_go()
	if to == from and from < Hotbar.SLOTS and at.distance_to(_press) < 8.0:
		world.hotbar.pick(from)
	elif to >= Bag.TOOLS and to != from:
		Bag.swap(from, to)
		Sfx.play(self, "escolha", 0.5)


func _let_go() -> void:
	Hotbar.dragged = -1
	_ghost.queue_redraw()


func _draw_ghost() -> void:
	if Hotbar.dragged >= 0:
		var id: String = Bag.slots[Hotbar.dragged].get("id", "")
		if Items.icons.has(id):
			_ghost.draw_texture_rect(Items.icons[id], Rect2(Vector2.ONE * -SIDE * 0.55, Vector2.ONE * SIDE * 1.1), false)


func _which(at: Vector2) -> int:
	for i in TABS.size():
		if _tab_at(i).has_point(at):
			return i
	return -1


func _process(delta: float) -> void:
	if open and _away():
		open = false
	if Hotbar.dragged >= 0 and (not open or page != 0 or Bag.slots[Hotbar.dragged].is_empty()):
		_let_go()
	if _pages.slice(1).any(func(p: Control) -> bool: return p.visible != (open and _pages[page] == p)) or quests.visible and quests.position.x != roundf((size.x - quests.size.x) * 0.5):
		_turn()
	_t = move_toward(_t, 1.0 if open else 0.0, delta * 7.0)
	_bump = move_toward(_bump, 0.0, delta * 4.0)
	if _rod_code != RodParts.code():
		_shoot_rod()
	for s: Dictionary in Bag.slots:
		if not s.is_empty() and not Items.icons.has(s.id):
			Items.icons[s.id] = _shoot_long(FishModel.make_fish(s.id), 62.0, {"mini": 1.7, "ouro": 0.94}.get(Fish.rare(s.id), 0.78))
	var now := hash([_t, _bump, _hover, _hover_chart, _over, _tab, page, open, size, Hotbar.dragged, quests.fresh(), Bag.slots if _t > 0.0 and page == 0 else [], Items.icons.size()])
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	if _t > 0.0:
		_draw_tabs()
	if _t > 0.0 and page == 0:
		var p := _panel()
		p.position.y += (1.0 - _t) * 14.0
		Hotbar.tray(self, p, _t)
		for i in COLUMNS * ROWS:
			var cell := Vector2(i % COLUMNS, i / COLUMNS) * (SIDE + GAP)
			Hotbar.well(self, Rect2(p.position + Vector2(14, 13) + cell, Vector2(SIDE, SIDE)), i, i == _over, _t)
			Hotbar.item(self, Rect2(p.position + Vector2(14, 13) + cell, Vector2(SIDE, SIDE)), Hotbar.SLOTS + i, _t)
		if open and _over >= 0 and Hotbar.dragged < 0:
			Hotbar.tip(self, _cell(_over), Bag.label(Hotbar.SLOTS + _over))
	# a mochila, que da um pulinho ao abrir e cresce um pouco sob o mouse
	var b := _button().grow((3.0 if _hover else 0.0) + 5.0 * sin(_bump * PI))
	draw_texture_rect(_icon, b, false)
	draw_texture_rect(_chart, _chart_button().grow(3.0 if _hover_chart else 0.0), false)
	if quests.fresh():      # missao nova
		var dot := _button().position + Vector2(ICON - 8, 10)
		draw_circle(dot, 11.0, Color("#3a2416"), true, -1.0, true)
		draw_circle(dot, 9.0, Color("#c9483c"), true, -1.0, true)
		draw_string(get_theme_default_font(), dot + Vector2(-9, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 18, 17, Color("#f6ead2"))
	_key(_button(), "TAB", 36.0)
	_key(_chart_button(), "M", 24.0)


## A tecla, embaixo do icone.
func _key(icon: Rect2, text: String, wide: float) -> void:
	var key := Rect2(Vector2(roundf(icon.get_center().x - wide * 0.5), size.y - 33.0), Vector2(wide, 21))
	Hotbar.blob(self, Rect2(key.position + Vector2(0, 2), key.size), Vector4(7, 7, 9, 9), Color("#3a2416"), 0.5)
	Hotbar.blob(self, key.grow(-1.5), Vector4(6, 6, 8, 8), Color("#f1e2bd"), 0.5)
	draw_string(get_theme_default_font(), key.position + Vector2(0, 15), text, HORIZONTAL_ALIGNMENT_CENTER, wide, 12, Color("#4a2f1c"))


func _draw_tabs() -> void:
	var font := get_theme_default_font()
	for i in TABS.size():
		var on := i == page
		var r := _tab_at(i)
		r = r.grow_individual(0, 0 if on else -5, 0, 6)
		var round := Vector4(13, 15, 3, 3)
		Hotbar.blob(self, r.grow(2.0), round, Color(Color("#3a2416"), _t), 0.8, i)
		Hotbar.blob(self, r, round, Color(Color("#b08a4c" if on else "#7a5c33"), _t), 0.8, i)
		Hotbar.blob(self, r.grow_individual(-4, -4, -4, 0), round - Vector4(3, 3, 0, 0), Color(Color("#5a4334" if on or i == _tab else "#2f211b"), _t), 0.5, i)
		var text: String = TABS[i]
		draw_string(font, Vector2(r.position.x, r.position.y + (27 if on else 23)), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18 if on else 16, Color(Color("#ffc46b" if on else "#f6ead2"), _t * (1.0 if on else 0.75)))
		if i == 2 and quests.fresh():
			draw_circle(Vector2(r.end.x - 13, r.position.y + 13), 5.0, Color(Color("#c9483c"), _t), true, -1.0, true)
