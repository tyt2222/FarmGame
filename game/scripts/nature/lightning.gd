class_name Lightning
extends Node3D
## Os raios da tempestade de alto-mar (weather.gd): o risco no ceu, o clarao, o trovao e a agua que salta onde ele cai, com uma onda
## que balanca os barcos. A hora e o lugar saem do relogio do jogo: quem o sorteia conta aos amigos (Net), e todos veem o mesmo.

const EVERY := 6.5             # segundos entre uma chance e outra
const CHANCE := 0.72
const CELL := 24.0             # o lugar e sorteado em volta do quadrado em que o jogador esta
const NEAR := 10.0
const FAR := 25.0
const CLEAR := 8.5             # nunca mais perto que isto de um barco
const HIGH := 46.0
const LASTS := 7.0             # segundos ate a espuma sumir

var world
var flash := 0.0               # clarao de agora, que day_night.gd soma na luz
var blasts: Array[Dictionary] = []      # {at: Vector2, age, bolt, burst, light}
var _slot := -1


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 3.2)
	for b: Dictionary in blasts.duplicate():
		b.age += delta
		_show(b)
		if b.age > LASTS:
			for n: String in ["bolt", "burst", "light"]:
				if is_instance_valid(b[n]):
					(b[n] as Node).queue_free()
			blasts.erase(b)
	var now := int((DayNight.day * 24.0 + DayNight.hour) * DayNight.HOUR / EVERY)
	if now != _slot:
		_slot = now
		if world.weather.gale > 0.35 and world.menu == null:
			_roll(world.weather.place())


func _roll(p: Vector2) -> void:
	var me := multiplayer.get_unique_id()
	for id: int in Net.friends:      # com um amigo por perto na tempestade, um so sorteia e conta aos outros
		var f: Variant = Net.friends[id].node
		if id < me and is_instance_valid(f) and f.awake():
			var q: Vector2 = f.place()
			if q.distance_to(p) < CELL * 1.5 and world.weather.gale_at(q.x, q.y) > 0.35:
				return
	var cell := p.snappedf(CELL)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([_slot, cell])
	if dice.randf() > CHANCE:
		return
	var at := cell + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(NEAR, FAR)
	if world.weather.gale_at(at.x, at.y) > 0.2:
		Net.tell_strike(strike(at))


## Um raio neste ponto do mar (ou logo ao lado, se ali houver um barco). Devolve onde caiu.
func strike(at: Vector2) -> Vector2:
	for s: Node3D in world._hulls() + [world.boat]:
		var p := Vector2(s.global_position.x, s.global_position.z)
		if p.distance_to(at) < CLEAR:
			at = p + (at - p).normalized() * CLEAR if at.distance_to(p) > 0.1 else p + Vector2(CLEAR, 0)
	while blasts.size() >= 3:      # o mar so conhece tres
		blasts[0].age = LASTS
		for n: String in ["bolt", "burst", "light"]:
			(blasts[0][n] as Node).queue_free()
		blasts.pop_front()
	var b := {"at": at, "age": 0.0, "bolt": _bolt(), "burst": _burst(), "light": OmniLight3D.new()}
	b.light.light_color = Color("#b9c6ff")
	b.light.omni_range = 32.0
	b.light.omni_attenuation = 0.8
	for n: String in ["bolt", "burst", "light"]:
		add_child(b[n])
	blasts.append(b)
	_show(b)
	var far: float = at.distance_to(world.weather.place())
	flash = maxf(flash, clampf(1.15 - far / 60.0, 0.35, 1.0))
	var loud := clampf(1.2 - far / 70.0, 0.4, 1.0)
	_sound("estouro_agua", 0.05 + far / 200.0, loud)
	_sound("trovao", 0.10 + far / 90.0, loud)
	return at


func _sound(kind: String, wait: float, loud: float) -> void:
	await get_tree().create_timer(wait).timeout
	if is_inside_tree():
		Sfx.play(self, kind, loud, Ambience.outside())


func _show(b: Dictionary) -> void:
	var t: float = b.age
	var y: float = world._sea_level(b.at.x, b.at.y)
	for n: String in ["bolt", "burst", "light"]:
		if not is_instance_valid(b[n]):
			continue
		(b[n] as Node3D).position = Vector3(b.at.x, y + (3.0 if n == "light" else 0.0), b.at.y)
	# acende, quase apaga e acende de novo, mais fraco
	var glow := maxf(1.0 - t / 0.13, 0.75 * (1.0 - absf(t - 0.22) / 0.13))
	(b.bolt as Node3D).visible = glow > 0.01
	((b.bolt as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", clampf(glow, 0.0, 1.0))
	(b.light as OmniLight3D).light_energy = 9.0 * maxf(glow, 0.0)
	(b.light as OmniLight3D).visible = glow > 0.01
	(b.burst as Node3D).visible = t < 2.6
	((b.burst as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("age", t)
	var tilt := Vector2(world._sea_level(b.at.x + 2.5, b.at.y) - world._sea_level(b.at.x - 2.5, b.at.y),
		world._sea_level(b.at.x, b.at.y + 2.5) - world._sea_level(b.at.x, b.at.y - 2.5)) / 5.0
	((b.burst as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("slope", tilt)


# ------------------------------------------------------------------ desenhos
func _bolt() -> MeshInstance3D:
	var pen := SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := _crooked(Vector3(randf_range(-9, 9), HIGH, randf_range(-9, 9)), Vector3(0, -0.3, 0), 15, 1.7)
	for layer: Array in [[1.0, 0.0], [4.5, 1.0]]:
		_tube(pen, trunk, 0.17 * layer[0], 0.10 * layer[0], layer[1])
	for k in 4:
		var i := randi_range(3, 11)
		var from: Vector3 = trunk[i]
		var arm := _crooked(from, from + Vector3(randf_range(-8, 8), randf_range(-11, -5), randf_range(-8, 8)), 5, 0.9)
		for layer: Array in [[1.0, 0.0], [4.0, 1.0]]:
			_tube(pen, arm, 0.09 * layer[0], 0.02 * layer[0], layer[1])
	return _piece(pen.commit(), "bolt", AABB(Vector3(-25, -2, -25), Vector3(50, HIGH + 4, 50)))


func _crooked(a: Vector3, z: Vector3, parts: int, shake: float) -> PackedVector3Array:
	var out := PackedVector3Array([a])
	for i in range(1, parts):
		out.append(a.lerp(z, float(i) / parts) + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * shake)
	out.append(z)
	return out


## Haste de cinco lados ao longo dos pontos: tem volume, nao vira para a camera.
func _tube(pen: SurfaceTool, way: PackedVector3Array, thick: float, thin: float, layer: float) -> void:
	pen.set_uv(Vector2(layer, 0))
	for i in way.size() - 1:
		var ra := lerpf(thick, thin, float(i) / (way.size() - 1))
		var rb := lerpf(thick, thin, float(i + 1) / (way.size() - 1))
		for k in 5:
			var u := Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0))
			var v := Vector3(cos(TAU * (k + 1) / 5.0), 0, sin(TAU * (k + 1) / 5.0))
			for q: Array in [[way[i], u, ra], [way[i], v, ra], [way[i + 1], v, rb], [way[i], u, ra], [way[i + 1], v, rb], [way[i + 1], u, rb]]:
				pen.set_normal(q[1])
				pen.add_vertex((q[0] as Vector3) + (q[1] as Vector3) * float(q[2]))


static var _water: ArrayMesh


func _burst() -> MeshInstance3D:
	if not _water:
		var pen := SurfaceTool.new()
		pen.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in 2:
			pen.set_uv2(Vector2(part, 0))
			for i in 28:
				for j in 9:
					for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
						pen.set_uv(Vector2((i + q.x) / 28.0, (j + q.y) / 9.0))
						pen.add_vertex(Vector3.ZERO)
		var one := BoxMesh.new().get_mesh_arrays()
		for k in 70:
			pen.set_uv2(Vector2(2, k))
			pen.set_uv(Vector2.ZERO)
			for i: int in one[Mesh.ARRAY_INDEX]:
				pen.add_vertex(one[Mesh.ARRAY_VERTEX][i])
		_water = pen.commit()
	var m := _piece(_water, "burst", AABB(Vector3(-14, -2, -14), Vector3(28, 14, 28)))
	(m.material_override as ShaderMaterial).set_shader_parameter("seed", randf() * 40.0)
	return m


func _piece(mesh: Mesh, shader: String, box: AABB) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.custom_aabb = box
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/%s.gdshader" % shader)
	m.material_override = mat
	return m
