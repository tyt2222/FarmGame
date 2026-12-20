class_name Player
extends CharacterBody3D
## Anda em relacao a camera. WASD/setas correm, Shift caminha, E acena.

const RUN := 4.0
const WALK := 1.4
const ACCEL := 28.0
const TURN := 14.0

var camera: OrbitCamera
var look: ModularCharacter
var can_stand := func(_p: Vector3) -> bool: return true  # o mundo usa para barrar a agua funda
var footprints: Footprints
var softness := func(_p: Vector3) -> float: return 0.0  # quanto o chao marca pegada, 0..1
var _waving := 0.0
var _feet := {}          # osso do pe -> esta no ar


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.4
	col.shape = cap
	col.position.y = 0.7
	add_child(col)
	floor_snap_length = 0.3
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	add_child(look)


## Marca o chao quando cada pe desce de verdade, seguindo os ossos da animacao.
func _process(_delta: float) -> void:
	if not footprints:
		return
	var sk := look.skeleton
	for side in ["L", "R"]:
		var i := sk.find_bone("foot." + side)
		if i < 0:
			i = sk.find_bone("foot_" + side)
		var t := sk.global_transform * sk.get_bone_global_pose(i)
		var lift := t.origin.y - look.global_position.y
		if lift > 0.145:
			_feet[side] = true
		elif lift < 0.115 and _feet.get(side, false):
			_feet[side] = false
			if not is_on_floor():
				continue
			var n := get_floor_normal()
			var yaw := look.global_rotation.y
			var p := t.origin + Vector3(sin(yaw), 0, cos(yaw)) * 0.05
			p.y = global_position.y - (n.x * (p.x - global_position.x) + n.z * (p.z - global_position.z)) / n.y
			var s: float = softness.call(p)
			if s > 0.0:
				footprints.stamp(p, n, yaw, side == "L", s)


func _physics_process(delta: float) -> void:
	var cmd := Input.get_vector("esquerda", "direita", "cima", "baixo")
	var speed := WALK if Input.is_action_pressed("caminhar") else RUN
	var want := camera.ground_direction(cmd) * speed
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(want, ACCEL * delta)
	var ahead := flat * delta * 4.0
	if not can_stand.call(position + Vector3(ahead.x, 0, 0)):
		flat.x = 0.0
	if not can_stand.call(position + Vector3(0, 0, ahead.z)):
		flat.z = 0.0
	velocity = Vector3(flat.x, velocity.y - 18.0 * delta, flat.z)
	move_and_slide()

	_waving -= delta
	if Input.is_action_just_pressed("acenar"):
		_waving = 2.4
	if want.length() > 0.1:
		look.rotation.y = lerp_angle(look.rotation.y, atan2(want.x, want.z), 1.0 - exp(-TURN * delta))
		_waving = 0.0
	var v := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if v > 2.4:
		look.play("correr", v / 3.0)
	elif v > 0.25:
		look.play("andar", v / 1.12)
	else:
		look.play("acenar" if _waving > 0.0 else "parado")
