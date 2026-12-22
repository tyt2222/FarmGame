class_name Crab
extends Node3D
## Caranguejo da beira. Anda de lado, para, mexe as garras. Com alguem chegando, encara de garras erguidas
## e corre para o mar, onde se enterra no fundo; depois volta para o seu pedaco de praia.

enum {HOME, ALERT, FLEE, HIDDEN, BACK}

const SEES := 4.4          # encara com alguem a menos disso (m)
const NEAR := 3.0          # e foge com alguem a menos disso
const CALM := 7.0          # so volta com todos alem disso
const BOTTOM := -0.85      # fundo onde se enterra: mais longe do que a personagem alcanca
const STROLL := 0.55       # m/s
const DASH := 3.3
const TURN := 11.0         # rad/s

var ground := func(_x: float, _z: float) -> float: return 0.0
var blocked := func(_p: Vector2) -> bool: return false
var scare := func() -> Node3D: return null   # quem assusta
var size := 1.0
var state := HOME
var _home := Vector2.ZERO
var _p := Vector2.ZERO
var _to := Vector2.ZERO
var _yaw := 0.0
var _wait := 0.0
var _fled := 0.0
var _step := 0.0           # fase das patas
var _sunk := 0.0           # 0 em cima da areia .. 1 enterrado
var _up := 0.0             # garras erguidas
var _t := 0.0
var _legs: Array[Node3D] = []
var _claws: Array[Node3D] = []


func setup(model: Node3D, at: Vector2, mat: Material) -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_home = at
	_p = at
	_to = at
	_t = at.x * 3.7
	_yaw = at.y * 2.3
	_wait = 0.5 + fposmod(at.x, 2.0)
	_piece(model, "caranguejo", mat)
	for k in ["a", "b"]:
		_legs.append(_piece(model, "caranguejo_patas_" + k, mat))
	for k in ["e", "d"]:
		_claws.append(_piece(model, "caranguejo_garra_" + k, mat))


func _ready() -> void:
	_place()


func _piece(model: Node3D, part: String, mat: Material) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.transform = from.transform
	m.material_override = mat
	add_child(m)
	return m


func _process(delta: float) -> void:
	var player: Node3D = scare.call()
	if player == null:
		return
	var q := player.get_global_transform_interpolated().origin
	var hero := Vector2(q.x, q.z)
	var far := hero.distance_to(_p)
	if far > 45.0 and state == HOME:
		return
	_t += delta
	_wait -= delta
	var speed := 0.0
	match state:
		HOME:
			if far < NEAR:
				_flee()
			elif far < SEES:
				state = ALERT
			elif _wait <= 0.0:
				speed = _walk(_to, STROLL, delta)
				if speed == 0.0:  # chegou: para um pouco e escolhe outro canto por perto
					_wait = randf_range(0.8, 3.5)
					var next := _home + Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0)
					if _dry(next):
						_to = next
		ALERT:
			_yaw = rotate_toward(_yaw, atan2(hero.x - _p.x, hero.y - _p.y), 6.0 * delta)
			if far < NEAR:
				_flee()
			elif far > SEES + 0.4:
				state = HOME
		FLEE:
			_fled += delta
			speed = _walk(_p + _escape(hero), DASH, delta)
			if ground.call(_p.x, _p.y) < BOTTOM or _fled > 8.0:
				state = HIDDEN
				_wait = randf_range(7.0, 13.0)
		HIDDEN:
			if _sunk >= 1.0 and _wait <= 0.0 and far > CALM and hero.distance_to(_home) > CALM:
				state = BACK
		BACK:
			if far < NEAR:
				_flee()
			else:
				speed = _walk(_home, STROLL * 1.6, delta)
				if speed == 0.0:
					state = HOME
					_to = _home
	_sunk = move_toward(_sunk, 1.0 if state == HIDDEN else 0.0, delta / 0.5)
	visible = _sunk < 1.0
	_step += speed * delta * 26.0 / size
	_up = lerpf(_up, 1.0 if state == ALERT or state == FLEE else 0.0, 1.0 - exp(-10.0 * delta))
	if visible:
		_pose(speed)
		_place()


func _flee() -> void:
	state = FLEE
	_fled = 0.0


func _dry(p: Vector2) -> bool:
	var h: float = ground.call(p.x, p.y)
	return h > 0.0 and h < 0.6 and not blocked.call(p)


## Para o mar, abrindo um pouco para longe de quem assustou.
func _escape(hero: Vector2) -> Vector2:
	var sea := _p.normalized()
	var dir := (sea + (_p - hero).normalized() * 0.7).normalized()
	if dir.dot(sea) < 0.5:
		dir = sea.rotated(signf(sea.angle_to(dir)) * 1.0)
	return dir


## Anda de lado ate o ponto, contornando o que houver no caminho. Devolve a velocidade (0 = chegou).
func _walk(to: Vector2, pace: float, delta: float) -> float:
	var way := to - _p
	if way.length() < 0.05:
		return 0.0
	var dir := way.normalized()
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		if not blocked.call(_p + dir.rotated(a) * 0.3):
			dir = dir.rotated(a)
			break
	# qualquer um dos lados serve: fica com o que gira menos
	var want := atan2(-dir.y, dir.x)
	if absf(angle_difference(_yaw, want)) > PI * 0.5:
		want += PI
	var off := absf(angle_difference(_yaw, want))
	_yaw = rotate_toward(_yaw, want, TURN * delta)
	var speed := pace * clampf(1.3 - off, 0.25, 1.0)
	_p += dir * minf(speed * delta, way.length())
	return speed


func _pose(speed: float) -> void:
	var stir := clampf(speed / STROLL, 0.0, 1.0)
	for i in 2:
		var a := _step + PI * i
		_legs[i].position = Vector3(0.022 * sin(a), 0.016 * maxf(0.0, cos(a)), 0.0) * stir
		_legs[i].rotation.z = 0.10 * sin(a) * stir
		# parado, belisca a areia ora com uma garra, ora com a outra
		var side := 1.0 if i == 0 else -1.0
		var pinch := maxf(0.0, sin(_t * 1.3 + PI * i)) * (0.5 + 0.5 * sin(_t * 7.0)) * (1.0 - stir)
		_claws[i].rotation = Vector3(lerpf(0.22 * pinch, -0.95 + 0.14 * sin(_t * 9.0 + i), _up), side * 0.35 * _up, 0.0)


func _place() -> void:
	var up := Vector3(ground.call(_p.x - 0.2, _p.y) - ground.call(_p.x + 0.2, _p.y), 0.4, ground.call(_p.x, _p.y - 0.2) - ground.call(_p.x, _p.y + 0.2)).normalized()
	var bob := 0.006 * absf(sin(_step))
	var at := Vector3(_p.x, ground.call(_p.x, _p.y) + bob, _p.y) - up * 0.17 * size * _sunk
	transform = Transform3D((Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, _yaw)).scaled(Vector3.ONE * size), at)
