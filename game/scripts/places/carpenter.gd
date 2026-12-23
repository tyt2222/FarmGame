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
const SWING := 0.92          # uma martelada (s)
const HIT := 0.70            # em que ponto dela o martelo bate
const WALK := 1.0
const LANE := 2.3           # corredor em volta do barco, por fora das escoras
const REACH := 0.40         # do punho ao meio da cabeca do martelo
const TILT := 0.20          # na batida a cabeca do martelo fica um pouco mais alta que a mao (rad)
const BENT := 0.92          # na batida o cotovelo fica alto e dobrado: o antebraco desce e o cabo sai reto da mao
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
var _raised := 0.0           # 0 = martelo ao lado do corpo, 1 = pronto para bater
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
	_grip.held = _keep
	_carry = _carried()
	_grip.body = func() -> Dictionary: return _bend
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
	var s := _strike.origin - f * (REACH * cos(TILT) + _arm * BENT * cos(a))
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
	return asin(clampf((_strike.origin.y + FACE - REACH * sin(TILT) - g - _shoulder.y) / (_arm * BENT), -0.95, 0.4))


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
	# depois de uma conversa, vira de novo para o barco antes de erguer o martelo
	var stand := _stand()
	look.transform = Transform3D(look.transform.basis.orthonormalized().slerp(stand.basis, 1.0 - exp(-7.0 * delta)), stand.origin)
	var turned := look.transform.basis.z.dot(stand.basis.z) > 0.995
	_rest -= delta
	if _rest > 0.0 or not turned or not _on_duty():
		look.play("parado")
		_pose_hammer(0.0, false)
		return
	if _raised < 1.0:
		_pose_hammer(0.0, true)
		return
	var before := _t
	_t += delta / SWING
	if before < HIT and _t >= HIT:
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
				_rest = randf_range(5.0, 11.0)
	_pose_hammer(_t, true)


## Na historia ele espera o jogador no estaleiro a qualquer hora, mas so martela no expediente.
func _on_duty() -> bool:
	var h := DayNight.hour
	return h >= 7.0 and h < 12.4 or h >= 13.0 and h < 17.4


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


## Altura do martelo (0 = na peca, 1 = armado) em t de 0 a 1: ergue, segura, desce rapido, bate em HIT e quica.
static func lift_at(t: float) -> float:
	if t < 0.42:
		return lerpf(0.10, 1.0, smoothstep(0.0, 0.42, t))
	if t < 0.52:
		return 1.0
	if t < HIT:
		return 1.0 - pow((t - 0.52) / (HIT - 0.52), 2.4)
	if t < 0.82:
		return 0.15 * sin(PI * 0.5 * (t - HIT) / (0.82 - HIT))
	return lerpf(0.15, 0.10, smoothstep(0.82, 1.0, t))


## Onde ficam a mao e o martelo. Armado, ele sobe por fora da cabeca, com o cotovelo dobrado e o cabo para tras.
## b: base do corpo, frente em +Z; low: angulo do braco na batida; reach: do ombro ao punho nela.
static func swing_pose(lift: float, shoulder: Vector3, b: Basis, low: float, reach: float) -> Dictionary:
	var a := lerpf(low, deg_to_rad(74.0), lift)
	var h := lerpf(TILT, deg_to_rad(132.0), pow(lift, 0.8))
	var arm := b.z * cos(a) + b.y * sin(a)
	var handle := (b.z * cos(h) + b.y * sin(h) - b.x * 0.24 * lift).normalized()
	return {"grip": shoulder + arm * reach * lerpf(BENT, 0.80, lift) - b.x * reach * lerpf(0.16, 0.48, lift), "handle": handle, "pole": Vector3(0.9, 0.35, -0.2).lerp(Vector3(0.9, -0.5, 0.35), smoothstep(0.1, 0.8, lift)),
		"down": (b.z * sin(h) - b.y * cos(h)).slide(handle).normalized(), "fingers": handle.cross(-b.x)}


## O corpo ajuda: arma girando para tras e cai para a frente com o golpe; a cabeca nao tira os olhos da peca.
static func swing_bend(lift: float) -> Dictionary:
	var lean := lerpf(7.0, -3.0, lift)
	var turn := lerpf(6.0, -8.0, lift)
	return {"spine": Vector2(lean, turn), "chest": Vector2(lean, turn), "head": Vector2(12.0 - 2.0 * lean, -2.0 * turn)}


func _pose_hammer(t: float, working: bool) -> void:
	_raised = move_toward(_raised, 1.0 if working else 0.0, get_process_delta_time() * 2.5)
	_firm = smoothstep(0.0, 1.0, _raised)
	if working:
		look.transform = _stand()
		look.play("pescar_espera")      # de pe, joelhos soltos
	var lift := lift_at(t)
	var p := swing_pose(lift, look.transform * _shoulder, look.transform.basis, _strike_arm(), _arm)
	_pose = {"R": hammer_grip(p).merged({"weight": _firm, "fist": 1.0})}
	_want = hammer_at(p)
	_bend = swing_bend(lift)
	for part: String in _bend:
		_bend[part] *= _firm


static func hammer_at(p: Dictionary) -> Transform3D:
	var z: Vector3 = -p.handle
	return Transform3D(Basis((p.down as Vector3).cross(z).normalized(), p.down, z), p.grip)


static func hammer_grip(p: Dictionary) -> Dictionary:
	return {"point": p.grip, "axis": p.handle, "thumb": true, "grasp": true, "free": true, "pole": p.pole, "fingers": p.fingers}


## O martelo vai sempre com a mao: batendo, como a pose manda; andando, pendurado no punho que balanca.
func _keep(_side: String, firm: Transform3D, now: Transform3D) -> void:
	_hammer.global_transform = now * _carry.interpolate_with(firm.affine_inverse() * _want, _firm)


## O martelo no punho direito com o braco solto, no espaco da mao: cabo para a frente, a cabeca um pouco caida.
func _carried() -> Transform3D:
	var sk := look.skeleton
	var bone := sk.find_bone("hand.R") if sk.find_bone("hand.R") >= 0 else sk.find_bone("hand_R")
	var rest := sk.get_bone_global_rest(bone).basis.orthonormalized()
	var fingers := rest.y
	var thumb := Vector3.BACK.slide(fingers).normalized()
	var handle := thumb
	var at := hammer_at({"handle": handle, "down": fingers.slide(handle).normalized(), "grip": fingers * RowGrip.HOLLOW.x - fingers.cross(thumb) * RowGrip.HOLLOW.y})
	return Transform3D(rest.inverse(), Vector3.ZERO) * at


var _pose := {}
var _want := Transform3D.IDENTITY
var _carry := Transform3D.IDENTITY
var _firm := 0.0             # quanto o braco obedece a martelada; 0: solto, com a animacao
var _bend := {}


func _hands() -> Dictionary:
	return _pose
