class_name Lighthouse
extends Node3D
## Farol numa ilhota de areia fora da ilha principal, com a porta virada para ela. O interior fica a parte, como outra
## dimensao (bem acima, cercado de escuro): E na porta abre e entra; a escada em espiral sobe ate um patamar, e chegar nele
## leva para a sala da lente, no topo do farol de verdade, onde a cupula some e a camera se afasta para mostrar a paisagem.
## Na sala, E no alcapao desce de volta para a escada. O modelo vem de tools/build_lighthouse.py.

const DIR := 38.0                  # direcao da ilhota a partir do meio da ilha (graus, 90 = sul)
const CHANNEL := 8.0               # agua entre a ilha e a ilhota (m)
const RADIUS := 8.5                # raio da ilhota
const HOME := 5.0                  # quanto ela cresce no lado da casa do Toby
const R0 := 1.75                   # raio de fora da torre no pe e no alto
const R1 := 1.5
const WALL := 0.25
const Z0 := 0.22                   # piso de baixo e piso da sala de cima
const ZT := 11.0
const ROOM := 1.6
const GALLERY := 2.6               # balcao em volta, com o vao para sair na frente (-90 graus no modelo = +Z)
const HATCH := Vector3(0, ZT, 0.95)
const VIEW := 1.8                  # quanto a camera se afasta na sala de cima (e no interior chega mais perto)
const AWAY := Vector3(0, 60, 0)    # onde fica o interior, em relacao a torre
const RI := 2.2                    # interior: raio, altura do patamar, degrau, degraus por volta, primeiro degrau
const HI := 6.16
const RISE := 0.14
const PER_TURN := 16
const START := -65.0
const FADE := 0.35
const PARTS := {
	"farol_fora": ["props", 0.0, Color(1.04, 1.02, 0.98)], "farol_topo": ["props", 0.0, Color(0.9, 0.88, 0.86)],
	"farol_telhado": ["props", 0.0, Color(0.62, 0.42, 0.44)], "farol_piso": ["driftwood", 0.0, Color(1.06, 0.98, 0.88)],
	"farol_pedestal": ["props", 0.0, Color(0.95, 0.92, 0.88)], "farol_base": ["stone", 0.45, Color(1.0, 0.97, 0.92)],
	"farol_porta": ["driftwood", 0.0, Color(1, 1, 1)],
}
const INNER := {
	"int_parede": ["props", 0.0, Color(1.0, 0.94, 0.84)], "int_escada": ["driftwood", 0.0, Color(1.06, 0.98, 0.88)],
	"int_piso": ["stone", 0.15, Color(0.95, 0.92, 0.88)], "int_coluna": ["props", 0.0, Color(0.95, 0.9, 0.84)],
	"int_objetos": ["driftwood", 0.0, Color(1, 1, 1)],
}

var center := Vector2.ZERO        # meio da ilhota
var at := Transform3D.IDENTITY    # do modelo para o mundo (origem no meio da torre, no chao)
var ground := func(_x: float, _z: float) -> float: return 0.0
var can_use := func() -> bool: return true   # o mundo diz se da para usar a porta (nao no barco, nem pescando)
var player: Player
var camera: OrbitCamera
var inside := false               # no interior
var hint := ""                    # o que o E faz aqui, para a dica na tela
var _room: Node3D                 # o interior
var _inner_mats: Array[ShaderMaterial] = []
var _roof: MeshInstance3D
var _lens: MeshInstance3D
var _beams := Node3D.new()      # fachos que giram a noite
var _halo := MeshInstance3D.new()
var _door: MeshInstance3D
var _door_shut := Transform3D.IDENTITY
var _door_open := Transform3D.IDENTITY
var _fade: ColorRect
var _busy := false
var _armed := true                # o patamar so leva para cima depois de se afastar dele
var _closeness := 1.0
var _shape := PackedFloat32Array()       # raio da ilhota em 64 direcoes


## Antes do terreno: acha onde fica a ilhota, logo depois da beira da ilha principal nessa direcao.
func place(main_shore: Callable) -> void:
	var dir := Vector2.from_angle(deg_to_rad(DIR))
	var r := 20.0
	while main_shore.call(dir.x * r, dir.y * r) > 0.0:
		r += 0.1
	center = dir * (r + CHANNEL + RADIUS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	for i in 64:
		var a := TAU * i / 64.0
		_shape.append(RADIUS * (1.0 + 0.10 * sin(3.0 * a + p1) + 0.06 * sin(5.0 * a + p2)))
		# do lado do mar aberto a areia avanca, para caber a casa do Toby (houses.gd)
		_shape[i] += HOME * exp(-pow(angle_difference(a, dir.angle() - PI / 2.0) / 0.8, 2.0))


## Metros ate a beira da ilhota (negativo = mar), no mesmo jeito que World._shore.
func islet(x: float, z: float) -> float:
	if _shape.is_empty():
		return -INF
	var d := Vector2(x, z) - center
	var a := fposmod(d.angle(), TAU) / TAU * 64.0
	var i := int(a)
	var edge := lerpf(_shape[i % 64], _shape[(i + 1) % 64], a - i)
	return edge - d.length()


func build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var toward := -center.normalized()  # a porta olha para a ilha principal
	var top := -INF
	for i in 9:
		var q := center + (Vector2.from_angle(TAU * i / 8.0) * 1.6 if i > 0 else Vector2.ZERO)
		top = maxf(top, ground.call(q.x, q.y))
	at = Transform3D(Basis.looking_at(Vector3(-toward.x, 0, -toward.y)), Vector3(center.x, top - 0.05, center.y))
	var tower := Node3D.new()
	tower.transform = at
	add_child(tower)
	_room = Node3D.new()
	_room.transform = Transform3D(at.basis, at.origin + AWAY)
	_room.visible = false
	add_child(_room)
	var model: Node3D = load("res://assets/lighthouse.glb").instantiate()
	for part: String in PARTS:
		var look: Array = PARTS[part]
		var mat := _weathered(look[0], look[1], look[2])
		mat.set_shader_parameter("foot", at.origin.y + 0.05)
		var m := _part(model, part, tower, mat)
		match part:
			"farol_telhado":
				_roof = m
			"farol_porta":
				_door = m
	_part(model, "farol_vidro", tower, _glass())
	_part(model, "farol_lanterna", tower, _lantern_glass())
	_dark(tower)
	_lens = _part(model, "farol_lente", tower, _glow())
	_floors(_part(model, "farol_colisao", tower, null))
	for part: String in INNER:
		var look: Array = INNER[part]
		var m := _weathered(look[0], look[1], look[2])
		_inner_mats.append(m)
		_part(model, part, _room, m)
	_part(model, "int_janela", _room, _window())
	_floors(_part(model, "int_colisao", _room, null))
	model.free()
	_door_shut = _door.transform
	var tip := _door.mesh.get_aabb().get_center()
	for s: float in [1.0, -1.0]:  # abre para dentro da torre
		var b := _door_shut.basis.rotated(Vector3.UP, deg_to_rad(105.0) * s)
		var end := _door_shut.origin + b * tip
		if Vector2(end.x, end.z).length() < Vector2(_door_shut.origin.x, _door_shut.origin.z).length() - 0.2:
			_door_open = Transform3D(b, _door_shut.origin)
			break
	_walls(tower)
	_inner_walls()
	_void()
	_lights(tower)
	_overlay()


func _floors(m: MeshInstance3D) -> void:
	m.visible = false
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := m.mesh.create_trimesh_shape() as ConcavePolygonShape3D
	shape.backface_collision = true
	col.shape = shape
	col.transform = m.transform
	body.add_child(col)
	m.get_parent().add_child(body)


func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/props.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.emission_enabled = true
	m.emission = Color(1.0, 0.82, 0.45)
	m.emission_energy_multiplier = 1.3
	return m


func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#2c4656")
	m.metallic = 0.4
	m.roughness = 0.15
	return m


func _lantern_glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.9, 0.95, 0.22)
	m.metallic = 0.3
	m.roughness = 0.05
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Atras da porta da torre de verdade so ha uma nevoa escura: o interior fica em outro lugar.
func _dark(tower: Node3D) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = R0 - WALL - 0.02
	c.bottom_radius = c.top_radius
	c.height = 2.6
	c.flip_faces = true
	m.mesh = c
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	// mais claro so junto da porta e do chao, como fumaca escura
	float near_door = smoothstep(-0.2, 1.6, local.z) * (1.0 - smoothstep(-1.0, 0.6, local.y));
	ALBEDO = mix(vec3(0.012, 0.016, 0.02), vec3(0.07, 0.075, 0.08), near_door);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, Z0 + 1.3, 0)
	tower.add_child(m)


## Janela do interior: claridade do lado de fora, sem sombra, cortada como o resto.
func _window() -> ShaderMaterial:
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded;
global uniform vec3 daylight;
global uniform float lamps;
uniform float cut = 100000.0;
varying float wy;
void vertex() { wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	if (wy > cut) discard;
	ALBEDO = mix(vec3(0.62, 0.80, 0.92), vec3(0.93, 0.97, 1.0), smoothstep(0.0, 1.0, fract(wy * 0.75))) * daylight * mix(vec3(1.0), vec3(0.26, 0.32, 0.46), lamps);
}"""
	var m := ShaderMaterial.new()
	m.shader = s
	_inner_mats.append(m)
	return m


## Em volta do interior so ha escuro: uma esfera por dentro, sem luz e sem sombra.
func _void() -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 34.0
	s.height = 68.0
	s.flip_faces = true
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#070b10")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 3, 0)
	_room.add_child(m)


func _lights(tower: Node3D) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(0, ZT + 1.1, 0)
	l.light_color = Color("#ffd27a")
	l.light_energy = 1.1
	l.omni_range = 14.0
	tower.add_child(l)
	_beams.position = Vector3(0, ZT + 1.1, 0)
	_beams.visible = false
	tower.add_child(_beams)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/beam.gdshader")
	var quad := QuadMesh.new()       # clarao em volta da lampada
	quad.size = Vector2.ONE * 5.0
	_halo.mesh = quad
	_halo.material_override = ShaderMaterial.new()
	_halo.material_override.shader = load("res://shaders/lamp_halo.gdshader")
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position = _beams.position
	tower.add_child(_halo)
	for yaw: float in [0.0, PI]:     # dois fachos opostos, apontando um pouco para baixo
		var arm := Node3D.new()
		arm.rotation = Vector3(deg_to_rad(-4.0), yaw, 0)
		_beams.add_child(arm)
		var air := BoxMesh.new()        # so o espaco onde o shader procura luz
		air.size = Vector3(18, 18, 60)
		var m := MeshInstance3D.new()
		m.mesh = air
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.z = -30.0
		arm.add_child(m)
		var spot := SpotLight3D.new()
		spot.light_color = Color("#ffe2a4")
		spot.spot_range = 85.0
		spot.spot_angle = 9.0
		spot.spot_angle_attenuation = 0.5     # a mancha no chao tambem nao tem borda
		spot.spot_attenuation = 0.6
		arm.add_child(spot)
	for i in 4:  # lampioes ao longo da escada
		var a := deg_to_rad(START + 90.0 + 270.0 * i)
		var p := Vector3((RI - 0.5) * cos(a), 1.6 + 1.5 * i, -(RI - 0.5) * sin(a))
		var o := OmniLight3D.new()
		o.position = p
		o.light_color = Color("#ffc47a")
		o.light_energy = 1.0
		o.omni_range = 5.0
		o.shadow_enabled = false
		_room.add_child(o)


func light_up(k: float) -> void:
	_beams.visible = k > 0.01
	_halo.visible = _beams.visible
	_halo.material_override.set_shader_parameter("flicker", k * 1.3)
	for arm in _beams.get_children():
		(arm.get_child(1) as SpotLight3D).light_energy = 5.0 * k


func _overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


## Paredes da torre (fechadas: por dentro e outro lugar), da sala de cima e o pedestal da lente.
func _walls(tower: Node3D) -> void:
	var body := StaticBody3D.new()
	tower.add_child(body)
	for tier: Array in [[Z0 - 0.4, 3.8], [3.8, 7.4], [7.4, ZT]]:
		var z0: float = tier[0]
		var z1: float = tier[1]
		var r := _r_out((z0 + z1) * 0.5) - WALL * 0.5
		for k in 24:
			_box(body, TAU * (k + 0.5) / 24.0, r, z0, z1, WALL + 0.1, TAU * r / 24.0 + 0.06)
	for k in 24:
		var a := TAU * (k + 0.5) / 24.0
		if absf(angle_difference(a, deg_to_rad(-90.0))) > deg_to_rad(20.0):
			_box(body, a, ROOM - 0.1, ZT, ZT + 1.1, 0.2, TAU * ROOM / 24.0 + 0.05)
	for k in 40:  # grade
		_box(body, TAU * (k + 0.5) / 40.0, GALLERY, ZT, ZT + 1.0, 0.14, TAU * GALLERY / 40.0 + 0.04)
	_column(body, 0.32, ZT, ZT + 1.6)


func _inner_walls() -> void:
	var body := StaticBody3D.new()
	_room.add_child(body)
	for k in 32:
		_box(body, TAU * (k + 0.5) / 32.0, RI + 0.1, -0.5, HI + 2.5, 0.2, TAU * RI / 32.0 + 0.06)
	_column(body, 0.3, -0.5, HI + 2.5)
	var barrel := Vector3((RI - 0.4) * cos(deg_to_rad(-150.0)), 0, -(RI - 0.4) * sin(deg_to_rad(-150.0)))
	var col := CollisionShape3D.new()
	col.shape = CylinderShape3D.new()
	(col.shape as CylinderShape3D).radius = 0.3
	(col.shape as CylinderShape3D).height = 0.7
	col.position = barrel + Vector3(0, 0.35, 0)
	body.add_child(col)


func _column(body: StaticBody3D, radius: float, z0: float, z1: float) -> void:
	var col := CollisionShape3D.new()
	col.shape = CylinderShape3D.new()
	(col.shape as CylinderShape3D).radius = radius
	(col.shape as CylinderShape3D).height = z1 - z0
	col.position = Vector3(0, (z0 + z1) * 0.5, 0)
	body.add_child(col)


func _box(body: StaticBody3D, a: float, r: float, z0: float, z1: float, thick: float, wide: float) -> void:
	# o modelo tem Z para cima e a porta em -Y; no Godot Y para cima e a porta em +Z
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(thick, z1 - z0, wide)
	c.transform = Transform3D(Basis(Vector3.UP, a), Vector3(r * cos(a), (z0 + z1) * 0.5, -r * sin(a)))
	body.add_child(c)


func _r_out(z: float) -> float:
	return lerpf(R0, R1, clampf((z - Z0) / (ZT - Z0), 0.0, 1.0))


## Um ponto da escada do interior (local), no degrau i, a r do meio, e para onde se olha descendo.
func _step(i: int, r: float) -> Array:
	var a := deg_to_rad(START) + (i + 0.5) * TAU / PER_TURN
	return [Vector3(r * cos(a), (i + 1) * RISE + 0.05, -r * sin(a)), Vector3(sin(a), 0, cos(a))]


func _process(delta: float) -> void:
	_lens.rotate_y(delta * 0.6)
	_beams.rotate_y(delta * 0.3)
	if not player:
		return
	hint = ""
	var up_top := false
	if inside:
		var q := _room.transform.affine_inverse() * player.global_position
		for m in _inner_mats:
			m.set_shader_parameter("cut", player.global_position.y + 1.25)
		if q.y < HI - 0.6:
			_armed = true
		if not _busy and _armed and q.y > HI - 0.2:
			_up()
		elif not _busy and q.y < 0.5 and q.distance_to(Vector3(0, q.y, RI - 0.6)) < 1.0:
			hint = "E  sair"
	else:
		var q := at.affine_inverse() * player.global_position
		up_top = q.y > ZT - 0.3 and Vector2(q.x, q.z).length() < GALLERY
		if _busy or player.boat or player.busy or player.standing:
			pass
		elif up_top and Vector2(q.x - HATCH.x, q.z - HATCH.z).length() < 0.8:
			hint = "E  descer"
		elif not up_top and q.y < Z0 + 1.0 and Vector2(q.x, q.z - R0 - 0.5).length() < 1.1:
			hint = "E  entrar"
	_roof.visible = not up_top
	var want := VIEW if up_top else (0.7 if inside else 1.0)
	if want != _closeness and camera:
		_closeness = want
		camera.closeness = want


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" or _busy or not e.is_action_pressed("acenar") or not can_use.call():
		return
	get_viewport().set_input_as_handled()
	match hint:
		"E  entrar":
			_enter()
		"E  sair":
			_leave()
		"E  descer":
			_down()


func _enter() -> void:
	_hold()
	await _swing(_door_open)
	var back := _room.transform.basis * Vector3.FORWARD
	await _travel(_room.transform * Vector3(0, 0.05, RI - 0.7), back, true)
	_door.transform = _door_shut


func _leave() -> void:
	_hold()
	_door.transform = _door_open
	await _travel(at * Vector3(0, Z0 + 0.05, R0 + 0.9), at.basis * Vector3.BACK, false)
	await _swing(_door_shut)


## Chegou no patamar: sobe para a sala da lente, em cima do alcapao.
func _up() -> void:
	_hold()
	await _travel(at * (HATCH + Vector3(0, 0.05, 0)), at.basis * Vector3.BACK, false)


func _down() -> void:
	_hold()
	var spot := _step(int(HI / RISE) - 7, 1.25)
	_armed = false
	await _travel(_room.transform * (spot[0] as Vector3), _room.transform.basis * (spot[1] as Vector3), true)


func _hold() -> void:
	_busy = true
	hint = ""
	player.rooted = true
	player.velocity = Vector3.ZERO
	player.look.play("parado")


func _swing(to: Transform3D) -> void:
	var t := create_tween()
	t.tween_property(_door, "transform", to, 0.35).set_trans(Tween.TRANS_SINE)
	await t.finished


func _travel(dest: Vector3, facing: Vector3, into_room: bool) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, FADE)
	await t.finished
	inside = into_room
	_room.visible = into_room
	for n: Node in get_parent().get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).visible = not into_room
	player.global_position = dest
	player.velocity = Vector3.ZERO
	player.look.rotation.y = atan2(facing.x, facing.z)
	player.reset_physics_interpolation()
	player.look.reset_physics_interpolation()
	await get_tree().create_timer(0.12).timeout
	player.rooted = false
	_busy = false
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, FADE)
	await t.finished


## Escada e piso da sala de cima sao de madeira.
func on_wood(p: Vector3) -> bool:
	if inside:
		return (_room.transform.affine_inverse() * p).y > 0.1
	var q := at.affine_inverse() * p
	return Vector2(q.x, q.z).length() < GALLERY and q.y > ZT - 0.3


## Na base de pedra e no chao de baixo do interior.
func paved(p: Vector3) -> bool:
	if inside:
		return (_room.transform.affine_inverse() * p).y <= 0.1
	var q := at.affine_inverse() * p
	return Vector2(q.x, q.z).length() < R0 + 0.15 and q.y > -0.2 and q.y < Z0 + 0.2


## Para o chao em volta: a torre.
func blots() -> Array:
	return [[Vector4(at.origin.x, at.origin.z, R0 + 0.13, -1.0), Vector2.RIGHT]]


## A torre, a base e as pedras em volta: a praia nao poe nada aqui.
func covers(p: Vector2, margin := 0.6) -> bool:
	return p.distance_to(Vector2(at.origin.x, at.origin.z)) < R0 + 2.0 + margin


func _weathered(tex: String, moss: float, tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/shore.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	mat.set_shader_parameter("moss_tex", load("res://assets/textures/moss.png"))
	mat.set_shader_parameter("moss", moss)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("chunk", 2.0)
	return mat


func _part(model: Node3D, part: String, parent: Node3D, mat: Material) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.material_override = mat
	m.transform = from.transform
	parent.add_child(m)
	return m
