class_name Chart
extends Control
## O mapa (tecla M): a camera entra nos olhos do personagem e ele segura um pergaminho com as proprias maos. O desenho e a ilha de
## verdade, fotografada de cima e passada para tinta (chart_sheet.gdshader), e aparece por onde o jogador passa. Um clique poe ou tira
## a bandeirinha, que aparece na bussola. Ao leme, o barco segue navegando.

const ACROSS := Vector2(300, 200)      # o pedaco de mundo que cabe no papel (m), com a ilha no meio
const SHEET := Vector2(1500, 1000)     # pixels da folha
const SEEN := Vector2(320, 240)        # o que foi visto se guarda em quadrados de CELL (m), um pouco alem do papel
const CELL := 5.0
const GRID := Vector2i(64, 48)
const AFOOT := 15.0                    # ate onde se enxerga a pe e navegando (m)
const AFLOAT := 27.0
const SHOT := Rect2(-62, -61, 130, 130)       # o chao que as fotos pegam (x, z)
const TILT := 55.0                     # inclinacao delas: de cima, mas com a frente das casas aparecendo
const SIZE := Vector2(0.45, 0.30)      # o papel nas maos (m)
const NEAR := 0.375                    # dos olhos ate ele
const FOREARM := 5                     # a regiao do corpo que a manga comprida esconde (REGIONS de build_characters.py)
const INK := Color("#45261f")
const FLAG := Color("#b5301f")
const ROSE := Vector2(110, -62)

static var seen := PackedByteArray()
static var mark := Vector2.INF         # a bandeirinha: x, z
static var _fresh := true              # ha o que passar para a folha

var world
var open := false
var _t := 0.0
var _look_t := 0.0
var _over := Vector2.INF               # onde esta o mouse no papel (0..1)
var _held := false                     # fui eu que prendi o jogador no lugar
var _hidden := false
var _seen_tex: ImageTexture
var _shots := 0                        # quantas fotos ja sairam
var _photo: SubViewport
var _ink := ShaderMaterial.new()
var _sheet := SubViewport.new()
var _marks := Control.new()
var _room := SubViewport.new()
var _eye := Camera3D.new()
var _paper := Node3D.new()
var _holder := Node3D.new()
var _hands := []                       # [peca, malha, material]
var _back := ColorRect.new()
var _view := TextureRect.new()


static func store() -> Dictionary:
	return {"visto": Marshalls.raw_to_base64(seen), "marca": [mark.x, mark.y] if mark.is_finite() else []}


static func restore(from: Dictionary) -> void:
	seen = Marshalls.base64_to_raw(str(from.get("visto", ""))) if from.has("visto") else PackedByteArray()
	if seen.size() != GRID.x * GRID.y:
		seen = PackedByteArray()
		seen.resize(GRID.x * GRID.y)
	var m: Array = from.get("marca", [])
	mark = Vector2(m[0], m[1]) if m.size() == 2 else Vector2.INF
	_fresh = true


## Um lugar do mundo na folha (0..1), e de volta.
static func to_sheet(p: Vector2) -> Vector2:
	return p / ACROSS + Vector2(0.5, 0.5)


static func to_place(q: Vector2) -> Vector2:
	return (q - Vector2(0.5, 0.5)) * ACROSS


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	if seen.is_empty():
		restore({})
	_make_sheet()
	_make_room()
	var blur := ShaderMaterial.new()
	blur.shader = load("res://shaders/chart_back.gdshader")
	_back.material = blur
	_view.texture = _room.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for c: Control in [_back, _view]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		c.show_behind_parent = true      # a dica fica por cima
		add_child(c)


# ------------------------------------------------------------------ a folha
func _make_sheet() -> void:
	_seen_tex = ImageTexture.create_from_image(Image.create_empty(GRID.x, GRID.y, false, Image.FORMAT_R8))
	_ink.shader = load("res://shaders/chart_sheet.gdshader")
	_ink.set_shader_parameter("seen", _seen_tex)
	_ink.set_shader_parameter("across", ACROSS)
	_ink.set_shader_parameter("seen_across", SEEN)
	_ink.set_shader_parameter("rose", ROSE)
	_ink.set_shader_parameter("shot", Vector4(SHOT.get_center().x, SHOT.get_center().y, SHOT.size.x, SHOT.size.y))
	_sheet.size = Vector2i(SHEET)
	_sheet.transparent_bg = true
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	var paper := ColorRect.new()
	paper.size = SHEET
	paper.material = _ink
	_sheet.add_child(paper)
	_marks.size = SHEET
	_marks.draw.connect(_draw_marks)
	_sheet.add_child(_marks)


## Duas fotos da ilha, uma vez so: tudo, e depois so o que esta em cima do chao. Sem luz, para valerem a qualquer hora.
func _take_photo() -> void:
	if _photo == null:
		_photo = SubViewport.new()
		_photo.size = Vector2i(1300, roundi(1300 * SHOT.size.y / SHOT.size.x * sin(deg_to_rad(TILT))))
		_photo.transparent_bg = true
		_photo.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		_photo.msaa_3d = Viewport.MSAA_4X
		_photo.positional_shadow_atlas_size = 0
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = SHOT.size.y * sin(deg_to_rad(TILT))
		cam.far = 260.0
		cam.cull_mask = 1       # sem o mar, os barcos, a chuva e o traco dos pixels
		cam.environment = Environment.new()
		cam.environment.background_mode = Environment.BG_CLEAR_COLOR
		cam.rotation_degrees.x = -TILT
		var mid := SHOT.get_center()
		cam.position = Vector3(mid.x, 0, mid.y) + Vector3(0, sin(deg_to_rad(TILT)), cos(deg_to_rad(TILT))) * 130.0
		cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		_photo.add_child(cam)
		add_child(_photo)
		_ink.set_shader_parameter("shore_map", world.sea_material.get_shader_parameter("shore_map"))
		_ink.set_shader_parameter("shore_span", world.sea_material.get_shader_parameter("shore_span"))
	var people: Array[Node3D] = [world.player]
	people.append_array(world.villagers.all.values())
	var was := {}
	for p in people:
		for m: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
			was[m] = m.layers
			m.layers = Weather.AFLOAT
	if _shots == 1:
		was[world.ground] = world.ground.layers
		world.ground.layers = Weather.AFLOAT
	_photo.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _photo.get_texture().get_image()
	for m: Variant in was:
		if is_instance_valid(m):
			m.layers = was[m]
	if img:
		img.generate_mipmaps()
		_ink.set_shader_parameter("island" if _shots == 0 else "things", ImageTexture.create_from_image(img))
	_shots += 1
	if _shots == 2:
		_photo.queue_free()


## Marca o que se ve daqui.
func look_around(p: Vector2, far: float) -> void:
	var mid := Vector2i(((p + SEEN * 0.5) / CELL).floor())
	var r := ceili(far / CELL)
	for y in range(maxi(mid.y - r, 0), mini(mid.y + r + 1, GRID.y)):
		for x in range(maxi(mid.x - r, 0), mini(mid.x + r + 1, GRID.x)):
			var i := y * GRID.x + x
			if seen[i] == 0 and ((Vector2(x, y) + Vector2(0.5, 0.5)) * CELL - SEEN * 0.5).distance_to(p) < far:
				seen[i] = 1
				_fresh = true


## Onde o jogador esta no mapa: a bordo (ou no quarto do barco), o barco.
func _here() -> Vector2:
	var p: Vector3 = world.ship.global_position if world.on_ship else world.player.global_position
	return Vector2(p.x, p.z)


func _draw_marks() -> void:
	var font := get_theme_default_font()
	_title(font)
	_rose(to_sheet(ROSE) * SHEET, font)
	for f: Dictionary in Net.friends.values():
		if is_instance_valid(f.node) and f.node.sailed:
			var at := _pin(f.node.place())
			_marks.draw_circle(at, 13.0, INK, true, -1.0, true)
			_marks.draw_circle(at, 8.5, Color("#4f7f9c"), true, -1.0, true)
			_word(font, at + Vector2(0, -22), str(f.name), 28)
	var s: Trawler = world.ship
	if s.visible:
		_ship(_pin(Vector2(s.position.x, s.position.z)), Vector2(sin(s.rotation.y), cos(s.rotation.y)))
	if not world.on_ship:
		var at := _pin(_here())
		var yaw: float = world.player.look.global_rotation.y
		var ahead := Vector2(sin(yaw), cos(yaw))
		var side := ahead.orthogonal()
		_marks.draw_colored_polygon(PackedVector2Array([at + ahead * 27, at + side * 12 + ahead * 6, at - side * 12 + ahead * 6]), INK)
		_marks.draw_circle(at, 14.0, INK, true, -1.0, true)
		_marks.draw_circle(at, 9.0, FLAG, true, -1.0, true)
	_word(font, _pin(_here()) + Vector2(0, -34), "Você", 30)
	if mark.is_finite():
		flag(_marks, _pin(mark), 3.0, 1.0)
		_word(font, _pin(mark) + Vector2(0, 36), "%d m" % roundi(mark.distance_to(_here())), 30)
	if _over.is_finite() and not _on_flag():
		flag(_marks, _over * SHEET, 3.0, 0.45)


## De fora do papel, na beirada dele.
func _pin(p: Vector2) -> Vector2:
	return (to_sheet(p) * SHEET).clamp(Vector2(70, 80), SHEET - Vector2(70, 70))


func _word(font: Font, at: Vector2, text: String, high: int) -> void:
	_marks.draw_string_outline(font, at - Vector2(150, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 300, high, 10, Color("#e2c79b", 0.75))
	_marks.draw_string(font, at - Vector2(150, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 300, high, INK)


## SALTWICK, em arco por cima da ilha.
func _title(font: Font) -> void:
	var text := "SALTWICK"
	var mid := Vector2(765, 560)
	for i in text.length():
		var a := (i - (text.length() - 1) * 0.5) * 0.135
		_marks.draw_set_transform(mid + Vector2(sin(a), -cos(a)) * 440.0, a)
		_marks.draw_string(font, Vector2(-40, 0), text[i], HORIZONTAL_ALIGNMENT_CENTER, 80, 62, Color(INK, 0.86))
	_marks.draw_set_transform(Vector2.ZERO)


func _ship(at: Vector2, ahead: Vector2) -> void:
	var side := ahead.orthogonal()
	var shape := func(g: float) -> PackedVector2Array:
		return PackedVector2Array([at + ahead * (27 + g), at + ahead * 8 + side * (12 + g), at - ahead * (20 + g) + side * (10 + g), at - ahead * (20 + g) - side * (10 + g), at + ahead * 8 - side * (12 + g)])
	_marks.draw_colored_polygon(shape.call(4.5), INK)
	_marks.draw_colored_polygon(shape.call(0.0), Color("#a33a2c"))
	_marks.draw_circle(at - ahead * 4.0, 6.5, Color("#ecd6ac"), true, -1.0, true)


func _rose(at: Vector2, font: Font) -> void:
	var line := Color(INK, 0.9)
	_marks.draw_arc(at, 56, 0, TAU, 64, line, 5.0, true)
	_marks.draw_arc(at, 44, 0, TAU, 64, Color(INK, 0.55), 2.5, true)
	for i in 8:
		var d := Vector2.UP.rotated(i * PI * 0.25)
		var main := i % 2 == 0
		var long := 82.0 if main else 50.0
		var hip := d.rotated(PI * 0.25) * (17.0 if main else 11.0)
		var other := d.rotated(-PI * 0.25) * (17.0 if main else 11.0)
		_marks.draw_colored_polygon(PackedVector2Array([at + d * long, at + hip, at]), Color(FLAG, 0.95) if i == 0 else line)
		_marks.draw_colored_polygon(PackedVector2Array([at + d * long, at, at + other]), Color("#b98f62"))
		_marks.draw_polyline(PackedVector2Array([at + hip, at + d * long, at + other]), line, 2.0, true)
	for w: Array in [["N", Vector2(0, -92)], ["S", Vector2(0, 128)], ["L", Vector2(108, 17)], ["O", Vector2(-108, 17)]]:
		_marks.draw_string(font, at + w[1] - Vector2(30, 0), w[0], HORIZONTAL_ALIGNMENT_CENTER, 60, 48, FLAG if w[0] == "N" else line)


## A bandeirinha, com o pe em at.
static func flag(ci: CanvasItem, at: Vector2, k: float, a: float) -> void:
	ci.draw_line(at, at + Vector2(0, -15) * k, Color(INK, a), 2.4 * k, true)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -15.5) * k, at + Vector2(11, -11.5) * k, at + Vector2(1, -7) * k]), Color(FLAG, a))
	ci.draw_circle(at, 2.0 * k, Color(INK, a), true, -1.0, true)


# ------------------------------------------------------------------ as maos
## O papel nao e bem plano: as pontas vem para quem olha.
static func _bend(x: float, y: float) -> float:
	return 0.022 * pow(absf(x) / (SIZE.x * 0.5), 2.0) + 0.0028 * sin(x * 38.0 + y * 9.0) - 0.006 * cos(y * 11.0)


func _make_room() -> void:
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.msaa_3d = Viewport.MSAA_4X
	_room.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_room)
	_eye.fov = 50.0
	_eye.near = 0.03
	_eye.position.z = -NEAR
	_eye.far = 10.0
	_eye.environment = Environment.new()
	_eye.environment.background_mode = Environment.BG_CLEAR_COLOR
	_eye.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_eye.environment.ambient_light_color = Color("#d9cfd2")
	_eye.environment.ambient_light_energy = 0.70
	_eye.rotation.y = PI      # o personagem olha para +Z
	_room.add_child(_eye)
	var lamp := OmniLight3D.new()       # um calor vindo de baixo, como de um lampiao
	lamp.light_color = Color("#ffe6cb")
	lamp.light_energy = 0.42
	lamp.omni_range = 1.3
	_eye.add_child(lamp)
	lamp.position = Vector3(-0.16, -0.20, 0.10)
	_room.add_child(_holder)
	_holder.add_child(_paper)
	_paper.rotation.y = PI
	var pen := SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := Vector2i(30, 20)
	for y in many.y:
		for x in many.x:
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var uv := Vector2(float(x + c[0]) / many.x, float(y + c[1]) / many.y)
				var at := Vector2(uv.x - 0.5, 0.5 - uv.y) * SIZE
				pen.set_uv(uv)
				pen.add_vertex(Vector3(at.x, at.y, _bend(at.x, at.y)))
	pen.index()
	pen.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = pen.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/chart_paper.gdshader")
	mat.set_shader_parameter("sheet", _sheet.get_texture())
	m.material_override = mat
	_paper.add_child(m)


## As maos (tools/build_hands.py), com a pele do jogador e a manga da blusa dele, se ela for comprida.
func _dress() -> void:
	if _hands.is_empty():
		var model: Node3D = load("res://assets/map_hands.glb").instantiate()
		for s: float in [1.0, -1.0]:
			var h := Node3D.new()
			h.scale.x = s
			h.position = Vector3(s * SIZE.x * 0.5, -0.02, _bend(SIZE.x * 0.5, 0.0) - 0.002)
			_paper.add_child(h)
			for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				var m := MeshInstance3D.new()
				m.mesh = part.mesh
				m.transform = part.transform
				var mat := ShaderMaterial.new()
				mat.shader = load("res://shaders/chart_hand.gdshader")
				m.material_override = mat
				h.add_child(m)
				_hands.append([str(part.name), m, mat])
		model.free()
	var how: Dictionary = world.player.look.get_config()
	var skin := Color(how.colors.pele)
	var top: Dictionary = how.parts.get("cima", {})
	var long: bool = not top.is_empty() and int(ModularCharacter.item_info("cima", top.id).hide) & (1 << FOREARM) != 0
	for h: Array in _hands:
		var c := skin
		match h[0]:
			"unha_pele": c = skin.lerp(Color("#fff1e6"), 0.42)
			"manga_pano":
				h[1].visible = long
				c = Color(top.colors[0]) if long and not top.colors.is_empty() else Color.WHITE
		(h[2] as ShaderMaterial).set_shader_parameter("tint", c)


# ------------------------------------------------------------------ abrir e fechar
## Da para abrir agora? No leme tambem: o barco continua.
func can_open() -> bool:
	var p: Player = world.player
	if open or _t > 0.0 or world.menu != null or world.story.scene or p.acting or world.chat.talking or world.decorate.on or world.backpack.open or not world._screen.visible:
		return false
	if get_viewport().get_camera_3d() != world.camera or world.houses._busy or world.lighthouse.inside and p.busy:
		return false
	return world.ship.steering and not world.skipper._busy or world.skipper._free()


func unroll() -> void:
	open = true
	_over = Vector2.INF
	var p: Player = world.player
	if not p.ship:
		_held = true
		p.rooted = true
		p.velocity = Vector3.ZERO
		p.look.play("parado")
	_dress()
	world.camera.eyes = _head
	world._screen.visible = false
	Sfx.play(self, "folha")


func roll_up() -> void:
	open = false
	world.camera.eyes = Callable()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Sfx.play(self, "folha")
	SaveGame.store(world)
	if _held:
		_held = false
		await get_tree().create_timer(0.12).timeout      # o E que fecha nao e um aceno
		world.player.rooted = false


## Os olhos do personagem.
func _head() -> Transform3D:
	var p: Player = world.player
	var at := p.get_global_transform_interpolated().origin + Vector3.UP * 1.28 * float(p.look.shape.altura)
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-9.0), p.look.get_global_transform_interpolated().basis.get_euler().y + PI, 0)), at)


func _process(delta: float) -> void:
	var outside: bool = world.houses.inside == "" and not world.lighthouse.inside
	if _shots < 2 and outside and world.is_node_ready() and Engine.get_process_frames() % 20 == 0:
		_take_photo()
	_look_t -= delta
	if _look_t <= 0.0 and world.menu == null and outside:
		_look_t = 0.4
		look_around(_here(), AFLOAT if world.on_ship and not world.ship.moored else AFOOT)
	if open and world.player.acting:
		roll_up()
	var was := _t
	_t = move_toward(_t, 1.0 if open else 0.0, delta / 0.45)
	var hide: bool = world.camera.first > 0.45
	if hide != _hidden:
		_hidden = hide
		world.player.look.visible = not hide
	if _t <= 0.0:
		if was > 0.0:
			visible = false
			world._screen.visible = not world.player.acting
			_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	visible = true
	if _fresh:
		_fresh = false
		var bytes := PackedByteArray()
		for b in seen:
			bytes.append(255 if b else 0)
		_seen_tex.update(Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_R8, bytes))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_room.size = Vector2i((size * get_viewport().get_stretch_transform().get_scale()).max(Vector2(64, 64)))
	(_back.material as ShaderMaterial).set_shader_parameter("much", smoothstep(0.2, 1.0, _t))
	# sobe de baixo da tela e fica respirando de leve
	var up := 1.0 - pow(1.0 - clampf((_t - 0.2) / 0.8, 0.0, 1.0), 3.0)
	var now := Time.get_ticks_msec() * 0.001
	_holder.position = Vector3(0.0012 * sin(now * 0.9), -0.46 * (1.0 - up) + 0.0018 * sin(now * 1.7), 0)
	_holder.rotation = Vector3(0, 0, 0.003 * sin(now * 0.7))
	_marks.queue_redraw()
	queue_redraw()


# ------------------------------------------------------------------ o mouse
## Onde um ponto da tela cai no papel (0..1); INF fora dele.
func on_paper(q: Vector2) -> Vector2:
	var tall := tan(deg_to_rad(_eye.fov * 0.5))
	var ray := _eye.global_basis * Vector3((q.x / size.x * 2.0 - 1.0) * tall * size.x / size.y, (1.0 - q.y / size.y * 2.0) * tall, -1.0)
	var inv := _paper.global_transform.affine_inverse()
	var o := inv * _eye.global_position
	var d := inv.basis * ray
	var at := o + d * (-o.z / d.z)
	for i in 4:
		at = o + d * ((_bend(at.x, at.y) - o.z) / d.z)
	var uv := Vector2(at.x / SIZE.x + 0.5, 0.5 - at.y / SIZE.y)
	return uv if Rect2(0.02, 0.03, 0.96, 0.94).has_point(uv) else Vector2.INF


## E de volta: onde um lugar do mundo aparece na tela.
func on_screen(p: Vector2) -> Vector2:
	var uv := to_sheet(p)
	var at := Vector2(uv.x - 0.5, 0.5 - uv.y) * SIZE
	var v := _eye.global_transform.affine_inverse() * (_paper.global_transform * Vector3(at.x, at.y, _bend(at.x, at.y)))
	var tall := tan(deg_to_rad(_eye.fov * 0.5))
	return Vector2(v.x / -v.z / tall * size.y / size.x * 0.5 + 0.5, 0.5 - v.y / -v.z / tall * 0.5) * size


func _on_flag() -> bool:
	return mark.is_finite() and _over.is_finite() and ((to_sheet(mark) - _over) * SHEET + Vector2(8, -20)).length() < 32.0


func _input(e: InputEvent) -> void:
	if not open or Music.busy():
		return
	if e is InputEventMouse:
		_over = on_paper(e.position)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _over.is_finite():
			mark = Vector2.INF if _on_flag() else to_place(_over)
			Sfx.play(self, "escolha")
	elif e is InputEventKey:
		if e.physical_keycode == KEY_F11:
			return
		if e.pressed and not e.echo and e.physical_keycode in [KEY_M, KEY_E, KEY_ESCAPE]:
			roll_up()
	else:
		return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if _t < 1.0:
		return
	var font := get_theme_default_font()
	var text := "Clique  %s     M  guardar" % ("tirar a bandeira" if _on_flag() else "marcar um lugar")
	var at := Vector2(0, size.y - 14)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 8, Color("#241a1e"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Speech.PAPER)
