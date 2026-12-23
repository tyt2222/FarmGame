extends "res://tests/test.gd"
## Moradores e visuais prontos em fila, na luz da ilha, para conferir o corpo com roupa, cabelo, barba e chapeu.
## "corpo/rook" mostra so quem tem "rook" no nome. Com "aberto" fica na tela: arrastar gira, rolar aproxima, Espaco troca a animacao.

const ANIMS := ["parado", "andar", "correr", "acenar", "sentado"]
const ROW := 5
var stand: Array[Node3D] = []
var heroes: Array[ModularCharacter] = []
var _yaw := 20.0
var _far := 6.2
var _high := 0.85
var _anim := 0
var _eye: Camera3D


func start() -> void:
	pass


func run() -> void:
	_stage()
	var cast: Dictionary = Residents.ALL.merged(CharacterPresets.ALL)
	var who := cast.keys()
	var asked := Array(args).filter(func(a: String) -> bool: return a not in ["corpo", "aberto"] and "/" not in a)
	if not asked.is_empty():
		who = who.filter(func(k: String) -> bool: return asked.any(func(a: String) -> bool: return a.to_lower() in k.to_lower()))
	check(not who.is_empty(), "achou quem mostrar")
	for start_ in range(0, who.size(), ROW):
		var row := who.slice(start_, start_ + ROW)
		for i in row.size():
			_put(cast[row[i]], (i - (row.size() - 1) / 2.0) * 1.15, row[i])
		while "aberto" in args:
			await get_tree().process_frame
		var n := start_ / ROW
		for side: int in [20, 90, 160, 250]:
			_yaw = side
			await _shot("fila%d_%d" % [n, side])
		_yaw = 60.0
		for a: String in ["andar", "correr", "sentado"]:
			for h in heroes:
				h.play(a, 1.0, 0.0)
			await wait(0.35)
			await _shot("fila%d_%s" % [n, a])
		for s in stand:
			s.queue_free()
		stand.clear()
		heroes.clear()


func _stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a9c7c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#a8b4d8")
	env.environment.ambient_light_energy = 0.55
	env.environment.ssao_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_color = Color("#ffe6bf")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(40, 40)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6f9a48")
	mat.roughness = 1.0
	floor_.material_override = mat
	add_child(floor_)
	_eye = Camera3D.new()
	_eye.fov = 32.0
	add_child(_eye)
	_eye.make_current()


func _put(cfg: Dictionary, x: float, title: String) -> void:
	var at := Node3D.new()
	at.position.x = x
	add_child(at)
	var h := ModularCharacter.new()
	h.apply_config(cfg)
	at.add_child(h)
	stand.append(at)
	heroes.append(h)
	var l := Label3D.new()
	l.text = title
	l.font_size = 40
	l.pixel_size = 0.0035
	l.outline_size = 12
	l.position.y = 1.72
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	at.add_child(l)


func _process(_d: float) -> void:
	if not _eye:
		return
	for s in stand:
		s.rotation_degrees.y = _yaw
	_eye.position = Vector3(0, _high + _far * 0.12, _far)
	_eye.look_at(Vector3(0, _high, 0))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask:
		_yaw += e.relative.x * 0.4
		_high = clampf(_high + e.relative.y * 0.002, 0.2, 1.4)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		_far = maxf(_far * 0.9, 1.6)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_far = minf(_far * 1.1, 9.0)
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
		_anim = (_anim + 1) % ANIMS.size()
		for h in heroes:
			h.play(ANIMS[_anim])


func _shot(name: String) -> void:
	await wait(0.15)
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
