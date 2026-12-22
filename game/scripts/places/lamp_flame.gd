class_name LampFlame
extends Node3D
## Acende um lampiao: troca o vidro chapado por vidro ambar com uma chama dentro. Fica como filho do vidro.

const BASE := Vector3(0, -0.375, 0)   # pavio, no espaco do lampiao

var light: OmniLight3D     # opcional: tremula junto
var _energy := 0.0
var _t := randf() * 50.0
var _mats: Array[ShaderMaterial] = []


static func light_up(glass: MeshInstance3D, lamp_light: OmniLight3D) -> void:
	var f := LampFlame.new()
	f.light = lamp_light
	f._energy = lamp_light.light_energy
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.material_override = f._mat("lamp_back")
	glass.scale *= Vector3(1.16, 1, 1.16)  # encosta nas barras
	glass.add_child(f)
	f._add(glass.mesh, "lamp_glass", Vector3.ZERO)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.125, 0.190)
	quad.center_offset = Vector3(0, 0.095, 0)
	f._add(quad, "flame", BASE)
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * 0.75
	f._add(halo, "lamp_halo", BASE + Vector3.UP * 0.08)


## Fogo de lenha (forja, lareiras): o fogo, as brasas (so na forja), o clarao em volta e a luz que treme.
static func burn(host: Node3D, at: Vector3, size: float, coals := false) -> void:
	var f := LampFlame.new()
	f.position = at
	f.light = OmniLight3D.new()
	f.light.light_color = Color("#ff9a48")
	f.light.omni_range = 4.5 * size
	f.light.position = Vector3(0, 0.45, 0) * size
	f._energy = 1.5
	f.add_child(f.light)
	if coals:
		f._coals(size)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.15, 1.25) * size
	quad.center_offset = Vector3(0, quad.size.y * 0.5, 0)
	f._add(quad, "fire", Vector3.UP * 0.02 * size)
	f._mats[-1].set_shader_parameter("size", quad.size)
	(f.get_child(-1) as MeshInstance3D).extra_cull_margin = size
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * 1.7 * size
	f._add(halo, "lamp_halo", Vector3.UP * 0.3 * size)
	host.add_child(f)


## As chamas marcadas no modelo (flame, em tools/houses/ignatius.py): uma hastezinha de quatro lados em cada pavio, da altura da
## chama. As pequenas sao velas, todas num desenho so; as grandes, fogo de lenha.
static func candles(host: Node3D, marks: Mesh) -> void:
	var tips: Array = []       # [base, altura]
	for p: Vector3 in marks.get_faces():
		var found := false
		for t: Array in tips:
			if Vector2(t[0].x - p.x, t[0].z - p.z).length() < 0.03:
				t[1] = maxf(t[1], p.y)
				t[0].y = minf(t[0].y, p.y)
				t[2].merge({p: true})
				found = true
				break
		if not found:
			tips.append([p, p.y, {p: true}])
	var small: Array = []
	for t: Array in tips:
		var mid := Vector3.ZERO
		for p: Vector3 in t[2]:
			mid += p
		mid /= (t[2] as Dictionary).size()
		var h: float = t[1] - t[0].y
		mid.y = t[0].y
		if h > 0.3:
			burn(host, mid, h)
		else:
			small.append(Transform3D(Basis.from_scale(Vector3.ONE * h), mid))
	if small.is_empty():
		return
	for k: Array in [["flame", Vector2(0.72, 1.15), 0.5], ["lamp_halo", Vector2(3.4, 3.4), 0.0]]:
		var quad := QuadMesh.new()
		quad.size = k[1]
		quad.center_offset = Vector3(0, quad.size.y * float(k[2]), 0)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = quad
		many.instance_count = small.size()
		for i in small.size():
			var at: Transform3D = small[i]
			many.set_instance_transform(i, at if k[0] == "flame" else at.translated(Vector3.UP * at.basis.y.length() * 0.45))
		var m := MultiMeshInstance3D.new()
		m.multimesh = many
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % k[0])
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(m)


## Brasas: pedacos de carvao amontoados debaixo da lenha, menores para fora.
func _coals(size: float) -> void:
	var lump := SphereMesh.new()
	lump.radius = 0.5
	lump.height = 0.8
	lump.radial_segments = 6
	lump.rings = 2
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = lump
	many.instance_count = 26
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	for i in many.instance_count:
		var far := sqrt((i + 0.5) / many.instance_count)
		var turn := i * 2.4
		var big := lerpf(0.20, 0.10, far) * rnd.randf_range(0.8, 1.25) * size
		var b := Basis.from_euler(Vector3(rnd.randf_range(-0.4, 0.4), rnd.randf() * TAU, rnd.randf_range(-0.4, 0.4))).scaled(Vector3(big, big * 0.8, big))
		many.set_instance_transform(i, Transform3D(b, Vector3(cos(turn) * 0.25 * far, -0.09 + 0.05 * (1.0 - far), sin(turn) * 0.25 * far) * size))
	var m := MultiMeshInstance3D.new()
	m.multimesh = many
	m.material_override = _mat("ember")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _mat(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	_mats.append(m)
	return m


func _add(mesh: Mesh, shader: String, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _mat(shader)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	add_child(m)


func _process(delta: float) -> void:
	_t += delta
	var k := 1.0 + 0.07 * sin(_t * 7.3) + 0.05 * sin(_t * 12.7 + 1.0) + 0.05 * sin(_t * 3.1 + 2.0)
	light.light_energy = _energy * k
	for m in _mats:
		m.set_shader_parameter("flicker", k)
