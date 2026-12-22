class_name Player
extends CharacterBody3D
## Anda em relacao a camera. WASD/setas correm, Shift caminha, E acena. No barco, W/S rema e A/D vira.

const RUN := 4.0
const WALK := 1.4
const ACCEL := 16.0
const TURN := 14.0

var camera: OrbitCamera
var look: ModularCharacter
var can_stand := func(_p: Vector3) -> bool: return true  # o mundo usa para barrar a agua funda
var hold_back := func(_was: Vector3, now: Vector3) -> Vector3: return now  # o mundo segura quem seria empurrado para fora do pier
var footprints: Footprints
var softness := func(_p: Vector3) -> float: return 0.0  # quanto o chao marca pegada, 0..1
var surface := func(_p: Vector3) -> String: return ""  # tipo de chao, para o som do passo
var boat: Boat            # barco em que esta sentado, ou null
var ship: Trawler         # traineira que esta dirigindo, ou null: ela segura o jogador no leme
var rooted := false       # pescando: nao sai do lugar
var standing := false     # em pe no barco (pesca), incluindo levantar e sentar
var busy := false         # indo para o barco, subindo, descendo ou sentado
var seated := false       # num banco ou cadeira: quem o move e o Sitting
var quiet := false        # ha com quem conversar: o E nao acena
signal arrived             # chegou aonde a cena mandou (lead_to)
var acting := false       # numa cena da historia: anda sozinho e ignora as teclas
var _goal := Vector3.INF
var _facing := INF
var _going: Boat          # barco para onde esta andando
var _side := 1.0
var _walked := 0.0
var _stand := Vector3.ZERO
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
	platform_floor_layers = 0       # quem leva o jogador no conves e a propria traineira
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	add_child(look)


## Marca o chao quando cada pe desce de verdade, seguindo os ossos da animacao.
func _process(_delta: float) -> void:
	if not footprints or boat:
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
			Sfx.play(self, surface.call(p), 1.0 if look.anim.current_animation.begins_with("correr") else 0.7)
			var s: float = softness.call(p)
			if s > 0.0:
				var shoe: String = look.get_config().get("parts", {}).get("pes", {}).get("id", "")
				footprints.stamp(p, n, yaw, side == "L", s, shoe)


## Anda ate a lateral do barco e sobe.
func enter_boat(b: Boat, side: float) -> void:
	busy = true
	_going = b
	_side = side
	_walked = 0.0
	_waving = 0.0


## Desiste de ir para o barco: um amigo chegou antes.
func stay() -> void:
	_going = null
	busy = false


## spot: vaga no raso {pos, yaw, side}. O barco encosta nela antes.
func leave_boat(spot: Dictionary) -> void:
	busy = true
	var side: float = spot.side
	_side = side
	_stand = boat.global_position + Vector3.UP * 0.25
	await boat.dock(spot.pos, spot.yaw).finished
	_stand = boat.side_point(side)
	await boat.rise(look, 0.35).finished
	await boat.climb(look, side, true).finished
	global_position = boat.side_point(side)
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	look.reparent(self)
	look.position = Vector3.ZERO
	look.rotation = Vector3(0, look.rotation.y, 0)
	look.reset_physics_interpolation()
	boat.create_tween().tween_property(boat, "stow", 0.0, 0.6)
	boat.held = false
	boat = null
	busy = false
	look.play("parado")


## O visual vira filho do barco, para balancar junto sem atraso.
func _climb_in() -> void:
	var b := _going
	_going = null
	boat = b
	_feet.clear()
	_stand = b.side_point(_side)
	look.reparent(b)
	await b.climb(look, _side, false).finished
	await b.settle(look).finished
	b.held = false
	busy = false


## Caminho automatico ate o lado do barco.
func _walk_to_boat(delta: float) -> void:
	var goal := _going.side_point(_side)
	var to := Vector3(goal.x - global_position.x, 0, goal.z - global_position.z)
	_walked += delta
	if to.length() < 0.08 or _walked > 3.0:
		_climb_in()
		return
	var flat := to.normalized() * minf(WALK, to.length() / delta)
	velocity = Vector3(flat.x, velocity.y - 18.0 * delta, flat.z)
	move_and_slide()
	look.rotation.y = lerp_angle(look.rotation.y, atan2(to.x, to.z), 1.0 - exp(-TURN * delta))
	look.play("andar", WALK / 1.12)


## Numa cena: anda ate o ponto. Se algo barrar, aparece la.
func lead_to(goal: Vector3) -> void:
	_goal = goal
	_facing = INF
	_walked = 0.0
	await arrived


func face(p: Vector3) -> void:
	_facing = atan2(p.x - global_position.x, p.z - global_position.z)


func _act(delta: float) -> void:
	var flat := Vector3.ZERO
	if _goal != Vector3.INF:
		var to := Vector3(_goal.x - global_position.x, 0, _goal.z - global_position.z)
		_walked += delta
		if to.length() < 0.08 or _walked > 7.0:
			if to.length() >= 0.08:
				global_position = _goal + Vector3.UP * 0.05
				reset_physics_interpolation()
			_goal = Vector3.INF
			arrived.emit()
		else:
			flat = to.normalized() * minf(WALK, to.length() / delta)
	velocity = Vector3(flat.x, velocity.y - 18.0 * delta, flat.z)
	move_and_slide()
	if flat != Vector3.ZERO:
		look.rotation.y = lerp_angle(look.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-TURN * delta))
		look.play("andar", WALK / 1.12)
		return
	if _facing != INF:
		look.rotation.y = lerp_angle(look.rotation.y, _facing, 1.0 - exp(-7.0 * delta))
	look.play("parado")


func _physics_process(delta: float) -> void:
	var cmd := Input.get_vector("esquerda", "direita", "cima", "baixo") if not Music.busy() else Vector2.ZERO     # com amigos o menu nao para o jogo
	if seated:
		return
	if acting:
		_act(delta)
		return
	if ship:
		ship.steer(cmd)
		return
	if _going:
		_walk_to_boat(delta)
		return
	if boat:
		boat.row(Vector2.ZERO if busy or standing else cmd)
		# a camera segue o jogador: acompanha sem pulos o barco (ou o lado dele)
		var follow := _stand if busy else boat.global_position + Vector3.UP * 0.25
		global_position = global_position.lerp(follow, 1.0 - exp(-8.0 * delta))
		velocity = Vector3.ZERO
		return
	if rooted:
		velocity = Vector3(0, velocity.y - 18.0 * delta, 0)
		move_and_slide()
		return
	var speed := WALK if Input.is_action_pressed("caminhar") else RUN
	var want := camera.ground_direction(cmd) * speed
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(want, ACCEL * delta)
	var ahead := flat * delta * 4.0
	if not can_stand.call(position + Vector3(ahead.x, 0, 0)):
		flat.x = 0.0
	if not can_stand.call(position + Vector3(0, 0, ahead.z)):
		flat.z = 0.0
	velocity = Vector3(flat.x, velocity.y - 18.0 * delta, flat.z)
	var was := position
	move_and_slide()
	position = hold_back.call(was, position)

	_waving -= delta
	if Input.is_action_just_pressed("acenar") and not quiet and not Music.busy():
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
