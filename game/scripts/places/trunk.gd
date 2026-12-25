class_name Trunk
extends Node3D
## O bau: caixa e tampa, que abre de verdade. Origem no meio do fundo, a frente para +Z.

const SIZE := Vector3(0.72, 0.54, 0.50)
const OPEN := 1.48             # quanto a tampa gira (rad)

static var _skin: ShaderMaterial
var opened := false
var _lid: MeshInstance3D


func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if not _skin:
		_skin = ShaderMaterial.new()
		_skin.shader = load("res://shaders/part.gdshader")
		_skin.set_shader_parameter("albedo_tex", load("res://assets/textures/bau.png"))
	var model: Node3D = load("res://assets/trunk.glb").instantiate()
	for part: String in ["bau", "bau_tampa"]:
		var from: MeshInstance3D = model.find_child(part)
		var m := MeshInstance3D.new()
		m.mesh = from.mesh
		m.material_override = _skin
		m.transform = from.transform
		add_child(m)
		_lid = m
	model.free()


## Uma caixa solida em volta, para ninguem passar por dentro.
func solid() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	shape.shape = box
	shape.position.y = SIZE.y * 0.5
	body.add_child(shape)
	add_child(body)


func open(on := true) -> void:
	if on == opened:
		return
	opened = on
	Sfx.play(self, "porta_abre" if on else "porta_fecha")
	var t := create_tween()
	t.tween_property(_lid, "rotation:x", -OPEN if on else 0.0, 0.7 if on else 0.45).set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)
