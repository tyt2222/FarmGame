class_name Sparkle
extends RefCounted
## Estrelinhas do que se pesca de especial: um rastro no salto e um estouro quando cai na mochila.

static var _quad: QuadMesh


static func _make(color: Color, amount: int, life: float) -> CPUParticles3D:
	if not _quad:
		_quad = QuadMesh.new()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/star.gdshader")
		_quad.material = mat
	var p := CPUParticles3D.new()
	p.mesh = _quad
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.color = color
	p.scale_amount_min = 0.07
	p.scale_amount_max = 0.17
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.3))
	fade.add_point(Vector2(0.2, 1.0))
	fade.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return p


## Solta estrelas enquanto o peixe voa.
static func trail(fish: MeshInstance3D, color: Color) -> void:
	var p := _make(color, 34, 0.7)
	var box := fish.mesh.get_aabb()
	p.position = box.get_center()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box.size * 0.4
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0, -0.5, 0)
	fish.add_child(p)


static func burst(host: Node3D, where: Vector3, color: Color, amount: int) -> void:
	var p := _make(color, amount, 0.9)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 1.3
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -3.2, 0)
	p.top_level = true
	p.emitting = false
	host.add_child(p)
	p.global_position = where
	p.emitting = true
	p.finished.connect(p.queue_free)
