class_name Footprints
extends MultiMeshInstance3D
## Pegadas que somem aos poucos. Reaproveita as mais antigas, entao o custo e fixo.

const MAX := 240
const LIFE := 16.0
const SOLES := {"": 0, "botas": 1, "tenis": 2, "sandalias": 3, "tamancos": 4}  # id do calcado -> desenho no shader

var _next := 0
var _clock := 0.0


func _ready() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.28, 0.42)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MAX
	for i in MAX:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.DOWN * 50))
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/footprint.gdshader")
	mat.set_shader_parameter("life", LIFE)
	material_override = mat
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 10, 120))


func _process(delta: float) -> void:
	_clock += delta
	material_override.set_shader_parameter("clock", _clock)


## left espelha a sola; strength 0..1 diz quanto o chao marca; shoe e o id do calcado ("" = descalco).
func stamp(pos: Vector3, normal: Vector3, yaw: float, left: bool, strength := 1.0, shoe := "") -> void:
	var fwd := Vector3(sin(yaw), 0, cos(yaw)).slide(normal).normalized()
	var b := Basis(normal.cross(fwd), normal, fwd)
	if left:
		b.x = -b.x
	multimesh.set_instance_transform(_next, Transform3D(b, pos + normal * 0.012))
	multimesh.set_instance_custom_data(_next, Color(_clock, strength, SOLES.get(shoe, 0), 0))
	_next = (_next + 1) % MAX
