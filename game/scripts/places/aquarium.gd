class_name Aquarium
extends Node3D
## A agua de um aquario e os peixinhos nadando nele. O tanque (vidro, areia e corais) vem no modelo da casa.

var _fish: Array = []    # [peixe, fase, velocidade, meio percurso, altura, para o lado]
var _t := randf() * 40.0


## where: o meio da agua no mundo (ou na sala); size: as medidas dela; kinds: um peixe por nome.
static func fill(host: Node3D, where: Transform3D, size: Vector3, kinds: Array) -> void:
	var a := Aquarium.new()
	a.transform = where
	var water := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	water.mesh = box
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/aquarium.gdshader")
	mat.set_shader_parameter("size", size)
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(water)
	var light := OmniLight3D.new()
	light.light_color = Color("#7fe6e0")
	light.light_energy = 0.5
	light.omni_range = 1.6 + size.length()
	light.position.y = size.y * 0.3
	a.add_child(light)
	var lane := Node3D.new()      # os peixes vao e vem ao longo do lado comprido
	if size.z > size.x:
		lane.rotation.y = PI * 0.5
	a.add_child(lane)
	var long := maxf(size.x, size.z)
	var wide := minf(size.x, size.z)
	for i in kinds.size():
		var f := FishModel.make_part("peixe_" + str(kinds[i]))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var body := long * (0.15 + 0.03 * (i % 3))
		f.scale = Vector3.ONE * body / f.mesh.get_aabb().size.y
		lane.add_child(f)
		var k := (i + 0.5) / kinds.size()
		a._fish.append([f, k * TAU * 1.7, 0.32 + 0.09 * (i % 3), long * 0.5 - body * 0.62,
			lerpf(-0.18, 0.3, fmod(k * 2.3, 1.0)) * size.y, lerpf(-0.24, 0.24, fmod(k * 3.7, 1.0)) * wide])
	host.add_child(a)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	for f: Array in _fish:
		var m: MeshInstance3D = f[0]
		var u: float = _t * f[2] + f[1]
		var yaw := PI * (0.5 - 0.5 * clampf(cos(u) * 3.5, -1.0, 1.0))   # da meia-volta perto do vidro
		# no modelo a boca aponta para -Y e o dorso para +X
		m.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)) * Basis.from_scale(m.scale),
			Vector3(sin(u) * f[3], f[4] + sin(u * 2.3) * 0.015, f[5]))
		m.set("blend_shapes/nado", sin(_t * 7.0 + f[1]))
