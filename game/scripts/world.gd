extends Node3D
## Ilha jogavel. O personagem e o salvo na tela de customizacao (tecla C abre).

const SAVE := "user://personagem.json"
const EDITOR := "res://demo.tscn"
const SIZE := 100
const KEYS := {"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"caminhar": [KEY_SHIFT], "acenar": [KEY_E], "personalizar": [KEY_C]}
const NPCS := {"Explorador": Vector2(2.0, -5.4), "Vovó": Vector2(7.6, -5.6), "Mecânica": Vector2(-7.5, -3.0), "Praiana": Vector2(-12, 12)}

static var last_position := Vector3(0, 0, 4)

var player: Player
var camera: OrbitCamera
var noise := FastNoiseLite.new()
var npcs: Array[ModularCharacter] = []


func _ready() -> void:
	noise.seed = 4
	noise.frequency = 0.05
	_setup_input()
	_light()
	_terrain()
	_people()
	_hud()


func _process(delta: float) -> void:
	last_position = player.position
	for n in npcs:
		var to := player.position - n.position
		var near := to.length() < 2.6
		n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z) if near else float(n.get_meta("yaw")), 1.0 - exp(-6.0 * delta))
		n.play("acenar" if near else str(n.get_meta("anim")))


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("personalizar"):
		get_tree().change_scene_to_file(EDITOR)


func _setup_input() -> void:
	for a: String in KEYS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k: int in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)


# ------------------------------------------------------------------ terreno
func _shore(x: float, z: float) -> float:  # metros ate a beira; negativo = mar
	return 29.0 + noise.get_noise_2d(x, z) * 9.0 - Vector2(x, z).length()


func height(x: float, z: float) -> float:
	var s := _shore(x, z)
	var h := clampf(s * (0.10 if s > 0.0 else 0.16), -2.2, 0.55) + smoothstep(9.0, 12.0, s) * 0.35
	return h + smoothstep(12.0, 20.0, s) * noise.get_noise_2d(x * 1.5 + 90, z * 1.5) * 0.8


func _path(x: float, z: float) -> float:  # trilha que cruza a ilha
	var d := absf(x - 1.2 - 2.0 * sin(z * 0.22))
	return 1.0 - smoothstep(0.7, 1.5, d)


func _grass(x: float, z: float) -> float:
	return smoothstep(8.0, 11.0, _shore(x, z))


func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SIZE:
		for j in SIZE:
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var x := float(i + k[0]) - SIZE / 2.0
				var z := float(j + k[1]) - SIZE / 2.0
				st.set_color(Color(_grass(x, z), _path(x, z), 0))
				st.add_vertex(Vector3(x, height(x, z), z))
	st.index()
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	m.material_override = mat
	add_child(m)
	m.create_trimesh_collision()

	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	sea.mesh = plane
	sea.position.y = -0.12
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	sea.material_override = wm
	add_child(sea)


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1b4c66")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9b9d6")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, 52, 0)
	sun.light_color = Color("#ffdfad")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _softness(p: Vector3) -> float:  # areia marca bem, trilha de terra marca pouco, grama e agua nao
	if p.y < -0.10:
		return 0.0
	if _path(p.x, p.z) > 0.5:
		return 0.5
	return 1.0 if _grass(p.x, p.z) < 0.45 else 0.0


# ------------------------------------------------------------------ personagens
func _people() -> void:
	player = Player.new()
	player.look = ModularCharacter.new()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	player.look.apply_config(saved if saved is Dictionary else CharacterPresets.ALL["Campo"])
	player.position = Vector3(last_position.x, height(last_position.x, last_position.z) + .05, last_position.z)
	player.can_stand = func(p: Vector3) -> bool: return height(p.x, p.z) > -0.45 or height(p.x, p.z) > height(player.position.x, player.position.z)
	player.softness = _softness
	player.footprints = Footprints.new()
	add_child(player.footprints)
	camera = OrbitCamera.new()
	camera.target = player
	player.camera = camera
	add_child(player)
	add_child(camera)
	camera.make_current()

	var i := 0
	for id: String in NPCS:
		var p: Vector2 = NPCS[id]
		var n := ModularCharacter.new()
		n.apply_config(CharacterPresets.ALL[id])
		n.position = Vector3(p.x, height(p.x, p.y), p.y)
		n.set_meta("yaw", [0.4, -0.5, 0.8, 2.4][i])
		n.set_meta("anim", ["maos_na_cintura", "parado", "maos_na_cintura", "parado"][i])
		add_child(n)
		npcs.append(n)
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = .28
		shape.height = 1.6
		c.shape = shape
		b.position = n.position + Vector3.UP * .8
		b.add_child(c)
		add_child(b)
		i += 1


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var l := Label.new()
	l.text = "WASD  correr     Shift  caminhar     Botão direito  girar a câmera     E  acenar     C  personalizar"
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color("#f6ead2"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#241a1ecc")
	bg.set_corner_radius_all(8)
	bg.set_content_margin_all(8)
	l.add_theme_stylebox_override("normal", bg)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
