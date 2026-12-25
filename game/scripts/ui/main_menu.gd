class_name MainMenu
extends Node3D
## Menu principal dentro do proprio mundo: o logo boia no mar, em frente a ilha, e as opcoes sao placas numa estaca.
## Em Jogar a camera voa ate o personagem, sem trocar de cena. As pecas vem de tools/build_menu.py.

const WORD := "SALTWICK"
const FRONT := 60.0        # direcao da ilha vista daqui (graus, 90 = sul)
const AWAY := 15.5         # da beira da agua ate o logo (m)
const GAP := 0.20          # entre as letras
const SAYS := ["Jogar", "Amigos", "Personagem", "Opções", "Sair"]
const SIGNS := [Vector3(0, 2.24, 0), Vector3(0.10, 1.86, 0), Vector3(-0.06, 1.48, 0), Vector3(0.05, 1.10, 0), Vector3(-0.04, 0.72, 0)]
const HALVES := [0.522, 0.576, 0.926, 0.603, 0.520]   # meia largura de cada placa
const POST := Vector3(5.25, 0, 6.5)
const EYE := Vector3(1.85, 1.60, 14.5)
const LOOK := Vector3(1.85, 1.72, 0)
const WIDE := 60.0         # abertura horizontal da camera (graus)
const FLIGHT := 3.4        # s ate chegar no personagem
const FOG := 0.40
const DIM := Color("#f0d3a0")
const HOUR := 17.3         # no menu e sempre fim de tarde; em Jogar o sol corre ate a hora do jogo

var world: Node3D
var front := FRONT
var _cam := Camera3D.new()
var _letters: Array[Node3D] = []
var _rest: Array[Vector3] = []
var _halves: Array[float] = []
var _level: Array[float] = []
var _boards: Array[Node3D] = []
var _words: Array[Label3D] = []
var _swing: Array[Vector2] = []   # angulo e velocidade de cada placa
var _glow := OmniLight3D.new()
var _gull := Gull.new()
var _scarer := Node3D.new()
var _pick := -1
var _t := 0.0
var _leaving := -1.0              # tempo desde que saiu; < 0 = no menu
var _from := Transform3D.IDENTITY
var _env: Environment


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var dir := Vector2.from_angle(deg_to_rad(front))
	var at: Vector2 = dir * (world.shore.beach(dir) + AWAY)
	position = Vector3(at.x, 0, at.y)
	rotation.y = atan2(dir.x, dir.y)
	var model: Node3D = load("res://assets/menu.glb").instantiate()
	var props: Node3D = load("res://assets/shore.glb").instantiate()
	_build_logo(model)
	_build_signs(model, props)
	_gull.setup(props, Vector3.ZERO)
	_gull.scare = func() -> Array: return [_scarer] if _leaving >= 0.0 else []
	world.add_child(_gull)
	world.add_child(_scarer)
	model.free()
	props.free()
	_foam()
	_sky()
	add_child(_cam)
	_cam.far = 400.0
	_cam.position = EYE
	_cam.look_at_from_position(to_global(EYE), to_global(LOOK))
	_cam.make_current()
	_float(1.0)


func _exit_tree() -> void:
	_gull.queue_free()
	_scarer.queue_free()


func _part(model: Node3D, part: String, parent: Node3D, tex: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = (model.find_child(part) as MeshInstance3D).mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/part.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	m.material_override = mat
	parent.add_child(m)
	return m


func _build_logo(model: Node3D) -> void:
	var x := 0.0
	for i in WORD.length():
		var n := Node3D.new()
		add_child(n)
		var part := "letra_%d" % i
		var front_part := _part(model, part, n, "boat")
		front_part.material_override.shader = load("res://shaders/logo.gdshader")
		front_part.material_override.set_shader_parameter("seed", float(i))
		var half := front_part.mesh.get_aabb().size.x * 0.5
		for layer in ["_fundo", "_cravos"]:
			_part(model, part + layer, n, "boat")
		x += half
		_letters.append(n)
		_halves.append(half)
		_rest.append(Vector3(x, 0, 0.35 * sin(i * 1.7)))
		_level.append(0.0)
		x += half + GAP
	for i in _rest.size():
		_rest[i].x -= (x - GAP) * 0.5


func _build_signs(model: Node3D, props: Node3D) -> void:
	var post := Node3D.new()
	add_child(post)
	post.position = POST
	post.rotation.y = -0.16
	_part(model, "estaca", post, "boat")
	for i in SIGNS.size():
		var n := Node3D.new()
		post.add_child(n)
		n.position = SIGNS[i]
		_part(model, "placa_%d" % i, n, "boat")
		_words.append(_word(SAYS[i], n))
		_boards.append(n)
		_swing.append(Vector2([0.03, -0.02, -0.025, 0.02, -0.03][i], 0))
	var lamp := _part(props, "lampiao", post, "fishing")
	lamp.position = Vector3(-0.70, 2.84, -0.16)
	lamp.scale = Vector3.ONE * 1.35
	var flame := MeshInstance3D.new()
	flame.mesh = (props.find_child("lampiao_luz") as MeshInstance3D).mesh
	lamp.add_child(flame)
	var near := OmniLight3D.new()
	near.light_color = Color("#ffa850")
	near.light_energy = 1.3
	near.omni_range = 2.6
	near.position = Vector3(0, -0.28, 0.12)
	lamp.add_child(near)
	LampFlame.light_up(flame, near)
	_glow.light_color = Color("#ffc069")
	_glow.omni_range = 2.2
	_glow.position = Vector3(0, SIGNS[0].y, 0.7)
	_glow.light_energy = 0.0
	post.add_child(_glow)


## A palavra pintada na placa, com a letra do jogo.
func _word(text: String, parent: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/fonte.tres")
	l.font_size = 112
	l.pixel_size = 0.0024
	l.outline_size = 22
	l.outline_modulate = Color("#4a2416")
	l.shaded = false
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = Vector3(0, -0.006, 0.042)
	parent.add_child(l)
	return l


## Espuma em volta dos tocos e da estaca, por cima do mapa da praia (so enquanto o menu existe).
func _foam() -> void:
	var img: Image = world.shore.foam_map.get_image()
	var k := Shore.FOAM_SIZE / Shore.FOAM_SPAN
	var boxes := [[POST + Vector3(0, 0, -0.16), 0.0, 0.14]]
	for i in _rest.size():
		boxes.append([_rest[i] + Vector3(0, 0, -0.03), _halves[i], 0.13])
	for b: Array in boxes:
		var mid: Vector3 = to_global(b[0])
		var r := ceili((float(b[1]) + 1.0) * k)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var px := Vector2i(roundi(mid.x * k) + x, roundi(mid.z * k) + y) + Vector2i.ONE * (Shore.FOAM_SIZE / 2)
				if not Rect2i(0, 0, Shore.FOAM_SIZE, Shore.FOAM_SIZE).has_point(px):
					continue
				var q := to_local(Vector3((px.x + 0.5) / k - Shore.FOAM_SPAN * 0.5, 0, (px.y + 0.5) / k - Shore.FOAM_SPAN * 0.5)) - (b[0] as Vector3)
				var off := Vector2(maxf(0.0, absf(q.x) - float(b[1])), q.z).length() - float(b[2])
				var v := clampf(1.0 - off / Shore.FOAM_REACH, 0.0, 1.0)
				if v > img.get_pixelv(px).r:
					img.set_pixelv(px, Color(v, 0, 0))
	world.sea_material.set_shader_parameter("foam_map", ImageTexture.create_from_image(img))


func _sky() -> void:
	world.day.shown = HOUR
	world.day.refresh()
	_env = world.find_children("*", "WorldEnvironment", true, false)[0].environment
	# a ilha recua: nevoa que comeca logo atras do logo, e um leve desfoque
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = world.day.horizon
	_env.fog_sky_affect = 0.0
	_env.fog_depth_begin = EYE.z + 3.0
	_env.fog_depth_end = EYE.z + 60.0
	_env.fog_depth_curve = 0.55
	_env.fog_density = FOG
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = EYE.z + 4.0
	lens.dof_blur_far_transition = 14.0
	lens.dof_blur_amount = 0.06
	_cam.attributes = lens


# ------------------------------------------------------------------ cada quadro
func _process(delta: float) -> void:
	_t += delta
	_float(1.0 - exp(-4.0 * delta))
	_move_signs(delta)
	if _leaving >= 0.0:
		_fly(delta)
		return
	_cam.fov = _fov()
	var sway := Vector3(0.10 * sin(_t * 0.31), 0.05 * sin(_t * 0.83), 0)
	_cam.look_at_from_position(to_global(EYE + sway), to_global(LOOK + sway * 0.4))


## A abertura e fixa na largura, para o logo caber em qualquer formato de janela.
func _fov() -> float:
	var size := get_viewport().get_visible_rect().size
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(WIDE * 0.5)) * size.y / size.x))


## Cada letra segue a agua no seu ponto, e a ondulacao passa por elas da esquerda para a direita.
func _float(k: float) -> void:
	for i in _letters.size():
		var p := to_global(_rest[i])
		_level[i] = lerpf(_level[i], world._sea_level(p.x, p.z), k)
		var a := _t * 1.35 - i * 0.62
		var n := _letters[i]
		n.position = _rest[i] + Vector3(0.02 * cos(a), _level[i] + 0.02 + 0.075 * sin(a), 0)
		n.rotation = Vector3(0.045 * sin(_t * 1.1 + i * 1.9), 0.05 * sin(_t * 0.5 + i * 2.3), 0.055 * cos(a) + 0.015 * sin(_t * 0.9 + i))
		if _leaving >= 0.0:  # pula e mergulha, uma depois da outra
			var t := maxf(0.0, _leaving - 0.25 - 0.09 * i)
			n.position.y += 1.6 * t - 4.2 * t * t
			n.rotation.z += 0.5 * t * (1.0 if i % 2 else -1.0)
			n.visible = n.position.y > -3.0
			if t > 0.42 and not n.has_meta("caiu"):
				n.set_meta("caiu", true)
				Sfx.play(world, "agua", 0.8)
				Boat.splash_at(world, to_global(_rest[i] * Vector3(1, 0, 1)) + Vector3.UP * _level[i], true)
	_gull.perch = _letters[3].to_global(Vector3(0.36, 1.755, 0.05))
	_scarer.global_position = _gull.perch


func _move_signs(delta: float) -> void:
	for i in _boards.size():
		var s := _swing[i]
		s.y += (-70.0 * (s.x - 0.02 * sin(i * 2.4)) - 3.2 * s.y) * delta
		s.x += s.y * delta
		_swing[i] = s
		_boards[i].rotation.z = s.x
		var on := i == _pick
		_boards[i].position = _boards[i].position.lerp(SIGNS[i] + (Vector3(-0.07, 0, 0.10) if on else Vector3.ZERO), 1.0 - exp(-14.0 * delta))
		_words[i].modulate = Color("#fff3d6") if on else DIM
	var k := 1.0 - exp(-10.0 * delta)
	if _pick >= 0:
		_glow.position.y = lerpf(_glow.position.y, SIGNS[_pick].y + 0.05, k)
	_glow.light_energy = lerpf(_glow.light_energy, 1.1 if _pick >= 0 else 0.0, k)


# ------------------------------------------------------------------ escolha
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or (e is InputEventKey and e.physical_keycode == KEY_F11):
		if _leaving >= 0.0 and e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return  # o menu do Esc cuida destas
	get_viewport().set_input_as_handled()  # nada passa para o jogo
	if _leaving >= 0.0:
		return
	if e is InputEventMouseMotion:
		_choose(_under(e.position))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_choose(_under(e.position))
		_go()
	elif e.is_action_pressed("ui_down"):
		_choose((_pick + 1) % SIGNS.size())
	elif e.is_action_pressed("ui_up"):
		_choose((maxi(_pick, 0) + SIGNS.size() - 1) % SIGNS.size())
	elif e.is_action_pressed("ui_accept"):
		_go()


func _under(mouse: Vector2) -> int:
	for i in _boards.size():
		var poly := PackedVector2Array()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			poly.append(_cam.unproject_position(_boards[i].to_global(Vector3(c.x * (HALVES[i] + 0.03), c.y * 0.17, 0.03))))
		if Geometry2D.is_point_in_polygon(mouse, poly):
			return i
	return -1


func _choose(i: int) -> void:
	if i == _pick:
		return
	_pick = i
	if i >= 0:
		_swing[i].y += 0.75 if i % 2 else -0.75
		Sfx.play(world, "placa")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if i >= 0 else Input.CURSOR_ARROW)


func _go() -> void:
	if _pick < 0:
		return
	Sfx.play(world, "escolha")
	_swing[_pick].y += 1.6
	match _pick:
		0:
			if CharacterPresets.fresh():       # primeira vez: cria o personagem antes da ilha
				_to_editor()
			else:
				play()
		1:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			Music.open_friends(true)
		2:
			_to_editor()
		3:
			Music.open_menu(true)
		4:
			get_tree().quit()


func _to_editor() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	world.started = true  # de la se volta direto para a ilha
	get_tree().change_scene_to_file.call_deferred(world.EDITOR)


func play() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_from = _cam.global_transform
	_leaving = 0.0


## Sobe por cima do logo e desce ate a camera do jogo, que ja esta no lugar dela.
func _fly(delta: float) -> void:
	_leaving += delta
	var goal: Camera3D = world.camera
	var u := clampf((_leaving - 0.35) / FLIGHT, 0.0, 1.0)
	var k := u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	var a := _from.origin
	var z := goal.global_position
	var lift := Vector3.UP * 4.0
	var p := (a + lift).lerp(z + lift, 0.5)
	p = a * (1 - k) * (1 - k) + p * 2.0 * k * (1 - k) + z * k * k
	_cam.global_transform = Transform3D(Basis(_from.basis.get_rotation_quaternion().slerp(goal.global_basis.get_rotation_quaternion(), smoothstep(0.1, 1.0, k))), p)
	_cam.fov = lerpf(_fov(), goal.fov, k)
	var day: DayNight = world.day
	day.shown = fposmod(lerpf(HOUR, DayNight.hour, smoothstep(0.0, 0.85, u)), 24.0)
	day.refresh()
	_env.fog_light_color = day.horizon
	_env.fog_density = FOG * (1.0 - smoothstep(0.0, 0.6, u))
	(_cam.attributes as CameraAttributesPractical).dof_blur_amount = 0.06 * (1.0 - smoothstep(0.0, 0.35, u))
	if u >= 1.0:
		_env.fog_enabled = false
		day.shown = -1.0
		world.begin()
		queue_free()
