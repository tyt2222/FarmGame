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


## Fogo aberto (forja): varias linguas de fogo juntas, o clarao em volta e a luz que treme.
static func burn(host: Node3D, at: Vector3, size: float) -> void:
	var f := LampFlame.new()
	f.position = at
	f.light = OmniLight3D.new()
	f.light.light_color = Color("#ff9a48")
	f.light.omni_range = 4.5 * size
	f.light.position = Vector3(0, 0.45, 0) * size
	f._energy = 1.5
	f.add_child(f.light)
	for k: Array in [[Vector3(0, 0, 0), 0.62], [Vector3(-0.24, 0, 0.06), 0.42], [Vector3(0.24, 0, -0.04), 0.46], [Vector3(-0.08, 0, 0.18), 0.34], [Vector3(0.12, 0, -0.2), 0.38]]:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.72, 1.0) * float(k[1]) * size
		quad.center_offset = Vector3(0, quad.size.y * 0.5, 0)
		f._add(quad, "flame", (k[0] as Vector3) * size)
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * 1.7 * size
	f._add(halo, "lamp_halo", Vector3.UP * 0.3 * size)
	host.add_child(f)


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
