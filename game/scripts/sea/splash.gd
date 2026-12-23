class_name Splash
extends MeshInstance3D
## Respingo da pesca: a boia caindo, o peixe se debatendo e saindo da agua. O desenho e todo do splash.gdshader; aqui so passa o tempo.

const DROPS := 44
static var _shape: ArrayMesh
static var _mat: ShaderMaterial

var power := 1.0
var _age := 0.0


## power: 0.3 um tapinha na agua, 1 a boia caindo, 2 um peixe enorme saindo.
static func at(host: Node, where: Vector3, strength: float) -> void:
	var s := Splash.new()
	s.power = strength
	s.top_level = true
	host.add_child(s)
	s.global_position = where


## Agua escorrendo do peixe que acabou de sair do mar; para sozinha.
static func drip(fish: MeshInstance3D) -> void:
	var p := CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.011
	drop.height = 0.045
	drop.radial_segments = 5
	drop.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#d3eeee")
	mat.roughness = 1.0
	drop.material = mat
	p.mesh = drop
	var box := fish.mesh.get_aabb() if fish.mesh else AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)
	p.position = box.get_center()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box.size * 0.36
	p.amount = 18
	p.lifetime = 0.55
	p.local_coords = false
	p.direction = Vector3.DOWN
	p.spread = 12.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0, -7.0, 0)
	p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	fish.add_child(p)
	p.create_tween().tween_property(p, "emitting", false, 0.0).set_delay(2.6)


func _ready() -> void:
	if not _shape:
		_shape = _build()
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/splash.gdshader")
	mesh = _shape
	material_override = _mat
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-2, -0.3, -2), Vector3(4, 3, 4))
	set_instance_shader_parameter("power", power)
	set_instance_shader_parameter("seed", randf() * 50.0)


func _process(delta: float) -> void:
	_age += delta
	set_instance_shader_parameter("age", _age)
	if _age > 0.8 * sqrt(maxf(power, 1.0)):
		queue_free()


static func _build() -> ArrayMesh:
	var pen := SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		for k in 4:
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				pen.set_uv(Vector2((i + c[0]) / 40.0, (k + c[1]) / 4.0))
				pen.set_uv2(Vector2.ZERO)
				pen.add_vertex(Vector3.ZERO)
	var tips := [Vector3.UP, Vector3.DOWN]
	var belt := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	for d in DROPS:
		for tip: Vector3 in tips:
			for i in 4:
				for v: Vector3 in [tip, belt[i], belt[(i + 1) % 4]]:
					pen.set_uv2(Vector2(1, d))
					pen.add_vertex(v)
	return pen.commit()
