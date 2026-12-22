class_name Carpenter
extends Node3D
## O carpinteiro do estaleiro: martela as tabuas do barco grande na areia, uma vez num ponto, depois anda ate o
## proximo. O martelo e uma malha solta que acompanha a mao (RowGrip leva a mao ate o cabo).

## Pontos de trabalho no barco (z do barco, lado): bate na borda de cima, de pe ao lado do casco
const SPOTS := [[0.25, -1.0], [-1.75, -1.0], [2.0, -1.0], [-0.2, 1.0], [1.9, 1.0]]
const BEAM := 0.95           # meia boca do barco (ver YARD_* em build_town.py)
const LENGTH := 5.4
const DEPTH := 0.58
const KEEL := 0.10
const SWING := 0.78          # uma martelada (s)
const WALK := 1.0
const LANE := 2.3           # corredor em volta do barco, por fora das escoras
const REACH := 0.40         # do punho ao meio da cabeca do martelo
const FACE := 0.105         # do meio da cabeca a face de bater

var yard := Transform3D.IDENTITY
var ground := func(_x: float, _z: float) -> float: return 0.0
var hammer: Mesh
var hammer_mat: Material
var look: ModularCharacter
var _hammer := MeshInstance3D.new()
var _grip := RowGrip.new()
var _sound := AudioStreamPlayer3D.new()
var _spot := 0
var _hits := 0               # marteladas que faltam neste ponto
var _t := 0.0
var _rest := 0.0             # pausa entre series
var _walking := false
var _route: Array[Vector3] = []   # pontos de passagem no espaco do barco
var _strike := Transform3D.IDENTITY  # onde bate: origem na borda, -Z para dentro do casco
var _body := AnimatableBody3D.new()
var _shoulder := Vector3.ZERO  # ombro direito no espaco do personagem
var _arm := 0.3                 # do ombro ao meio do punho, com o cotovelo quase reto


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	look = ModularCharacter.new()
	add_child(look)
	look.apply_config(Residents.ALL["Ben Hale"])
	look.play("parado")
	var sk := look.skeleton
	var up := sk.find_bone("upperarm.R")
	var rest := func(i: int) -> Vector3: return (sk.transform * sk.get_bone_global_rest(i)).origin
	_shoulder = rest.call(up)
	_arm = 0.9 * (rest.call(up).distance_to(rest.call(up + 1)) + rest.call(up + 1).distance_to(rest.call(up + 2))) + RowGrip.PALM
	_hammer.mesh = hammer
	_hammer.material_override = hammer_mat
	add_child(_hammer)
	_grip.grips = _hands
	look.skeleton.add_child(_grip)
	var r := AudioStreamRandomizer.new()
	for i in 3:
		r.add_stream(-1, load("res://assets/sfx/martelo%d.ogg" % i))
	r.random_pitch = 1.08
	_sound.stream = r
	_sound.unit_size = 4.0
	_sound.max_distance = 40.0
	add_child(_sound)
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	(c.shape as CapsuleShape3D).radius = 0.28
	(c.shape as CapsuleShape3D).height = 1.6
	c.position.y = 0.8
	_body.add_child(c)
	_body.sync_to_physics = false
	_body.collision_layer = Villagers.LAYER
	add_child(_body)
	_go(0, true)


## Fora do expediente ele e o martelo somem: quem anda pela ilha e o morador (Villagers).
func set_working(on: bool) -> void:
	if on and not visible:
		_go(0, true)
		look.play("parado", 1.0, 0.0)
	visible = on
	process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED


## Na hora de ir embora volta para o primeiro ponto, de onde o morador sai andando.
func finish() -> bool:
	if not _walking and _spot != 0:
		_go(0)
	return not _walking and _spot == 0


## Meia boca do barco em z (proa em +Z)
func _half(z: float) -> float:
	var u := (LENGTH * 0.5 + z) / LENGTH
	return BEAM * pow(maxf(0.0, 1.0 - pow(u, 2.6)), 0.55) * (0.62 + 0.38 * pow(minf(1.0, u / 0.35), 0.7))


func _go(i: int, now := false) -> void:
	var from := yard.affine_inverse() * look.transform.origin
	_spot = i
	var z: float = SPOTS[i][0]
	var side: float = SPOTS[i][1]
	var u := (LENGTH * 0.5 + z) / LENGTH
	var edge := Vector3(side * _half(z), KEEL + DEPTH + 0.22 * u * u + 0.05, z)
	_strike = yard * Transform3D(Basis.looking_at(Vector3(-side, 0, 0), Vector3.UP), edge)
	_hits = randi_range(5, 9)
	_t = 0.0
	_walking = not now
	if now:
		_place(_stand())
		return
	# sai para o corredor, contorna pela ponta mais perto se for trocar de lado, e entra no ponto
	var goal := yard.affine_inverse() * _stand().origin
	_route = [Vector3(signf(from.x) * LANE, 0, from.z)]
	if signf(from.x) != side:
		var end := LENGTH * 0.5 + 1.0
		end *= 1.0 if from.z + goal.z > 0.0 else -1.0
		_route.append(Vector3(signf(from.x) * LANE, 0, end))
		_route.append(Vector3(side * LANE, 0, end))
	_route.append(Vector3(side * LANE, 0, goal.z))
	_route.append(goal)


## Onde ficar para bater: de frente para o casco, com o ombro direito alinhado ao ponto
func _stand() -> Transform3D:
	var f := _forward()
	var b := Basis.looking_at(-f, Vector3.UP)  # o personagem olha para +Z
	var a := _strike_arm()
	var s := _strike.origin - f * (REACH + _arm * cos(a))
	var p := s - b * Vector3(_shoulder.x, 0, _shoulder.z)
	p.y = ground.call(p.x, p.z)
	return Transform3D(b, p)


func _forward() -> Vector3:
	var f := -_strike.basis.z
	f.y = 0.0
	return f.normalized()


## Angulo do braco (acima da horizontal) na batida: o martelo deitado, com a face na borda
func _strike_arm() -> float:
	var g: float = ground.call(_strike.origin.x, _strike.origin.z)
	return asin(clampf((_strike.origin.y + FACE - g - _shoulder.y) / _arm, -0.95, 0.4))


func _place(t: Transform3D) -> void:
	look.transform = t
	_body.transform = Transform3D(Basis.IDENTITY, t.origin)


var listen_to: Node3D        # conversando: para de bater e olha para a pessoa


func _process(delta: float) -> void:
	if listen_to:
		var to := listen_to.global_position - look.global_position
		look.rotation.y = lerp_angle(look.rotation.y, atan2(to.x, to.z), 1.0 - exp(-7.0 * delta))
		look.play("parado")
		_pose_hammer(0.0, false)
		return
	if _walking:
		_walk(delta)
		return
	if _rest > 0.0:
		_rest -= delta
		_pose_hammer(0.99, true)
		return
	var before := _t
	_t += delta / SWING
	if before < 0.82 and _t >= 0.82:
		_sound.global_position = _strike.origin
		_sound.volume_db = -4.0 + linear_to_db(maxf(Music.sfx_level, 0.0001))
		if Music.sfx_level > 0.0:
			_sound.play()
	if _t >= 1.0:
		_t = 0.0
		_hits -= 1
		if _hits <= 0:
			if randf() < 0.45:
				_go((_spot + randi_range(1, SPOTS.size() - 1)) % SPOTS.size())
				return
			else:
				_hits = randi_range(4, 8)
				_rest = randf_range(1.0, 2.5)
	_pose_hammer(_t, true)


func _walk(delta: float) -> void:
	_pose_hammer(0.0, false)
	var at := look.transform.origin
	var budget := WALK * delta
	var dir := Vector3.ZERO
	while not _route.is_empty() and budget > 0.0:
		var to := yard * _route[0] - at
		to.y = 0.0
		if to.length() <= budget:
			at += to
			budget -= to.length()
			_route.pop_front()
			continue
		dir = to.normalized()
		at += dir * budget
		budget = 0.0
	at.y = ground.call(at.x, at.z)
	if _route.is_empty():
		_walking = false
		_place(_stand())
		look.play("parado")
		return
	var face := look.transform.basis
	if dir != Vector3.ZERO:
		face = face.slerp(Basis.looking_at(-dir, Vector3.UP), minf(1.0, delta * 8.0)).orthonormalized()
	_place(Transform3D(face, at))
	look.play("andar", WALK / 1.12)


## t de 0 a 1: o braco gira no ombro e o cabo sai do punho; ergue acima da cabeca com o cabo para tras, segura,
## desce num arco rapido, bate em 0,82 e quica
func _pose_hammer(t: float, working: bool) -> void:
	if not working:
		var grip := look.transform * Vector3(-0.20, 0.62, 0.10)
		var handle := (look.transform.basis * Vector3(0, -0.15, 1)).normalized()
		_set_hammer(grip, handle, (look.transform.basis * Vector3(0, -1, 0)).slide(handle).normalized(), handle)
		return
	var lift := 0.0
	if t < 0.5:
		lift = lerpf(0.08, 1.0, smoothstep(0.0, 0.5, t))
	elif t < 0.62:
		lift = 1.0
	elif t < 0.82:
		lift = 1.0 - pow((t - 0.62) / 0.20, 2.2)
	else:
		lift = 0.08 * sin(PI * 0.5 * minf(1.0, (t - 0.82) / 0.12)) if t < 0.94 else 0.08
	var stand := _stand()
	look.transform = stand
	var f := _forward()
	var up := Vector3.UP
	var a := lerpf(_strike_arm(), deg_to_rad(70.0), lift)    # braco
	var h := lerpf(0.0, deg_to_rad(165.0), pow(lift, 0.8))  # cabo, armando o punho no alto
	var arm := f * cos(a) + up * sin(a)
	var handle := f * cos(h) + up * sin(h)
	var down := f * sin(h) - up * cos(h)
	var grip := stand * _shoulder + arm * _arm
	_set_hammer(grip, handle, down, arm)


func _set_hammer(grip: Vector3, handle: Vector3, down: Vector3, fingers: Vector3) -> void:
	var y := down
	var z := -handle
	_hammer.transform = Transform3D(Basis(y.cross(z).normalized(), y, z), grip)
	_grip_point = grip
	_grip_axis = handle
	_fingers = fingers


var _grip_point := Vector3.ZERO
var _grip_axis := Vector3.FORWARD
var _fingers := Vector3.FORWARD


func _hands() -> Dictionary:
	return {"R": {"point": _grip_point, "axis": _grip_axis, "fingers": _fingers}}
