class_name SitDown
extends RefCounted
## Sentar de verdade, do jogador e dos moradores: anda ate a frente do assento (ou ate o lado, se ha mesa na frente), vira de
## costas e desce com os pes no lugar. Levantar e o caminho de volta.

enum P { WALK, TURN, DOWN, SEATED, UP, BACK, DONE }

const TIME := 0.8           # tamanho das animacoes sentar_* (tools/anims.py)
const WALK := 1.35          # m/s
const FRONT := 0.56         # a frente do assento onde se para de pe
const BEND := {"sentado_cadeira": 84.0, "sentado_banqueta": 66.0}   # coxa quando sentado, em graus

var phase := P.WALK
var look: ModularCharacter
var pose := ""
var pos := Vector3.ZERO
var _seat := Vector3.ZERO   # onde fica o personagem sentado (Seats.hips)
var _yaw := 0.0
var _way: Array[Vector3] = []       # do ponto de partida ate o ponto de pe
var _stand := Vector3.ZERO          # onde ficam os pes
var _i := 1
var _k := 0.0
var _full := false          # na volta, ate o ponto de partida


## seat: um lugar de Seats. there: ja esta sentado.
static func make(space: PhysicsDirectSpaceState3D, who: ModularCharacter, seat: Dictionary, from: Vector3, skip: Array[RID], there := false) -> SitDown:
	var s := SitDown.new()
	s.look = who
	s.pose = seat.pose
	s._yaw = seat.yaw
	var tall := float(who.shape.altura)
	s._seat = Seats.hips(seat.top, tall)
	var ahead := Vector3(sin(s._yaw), 0, cos(s._yaw))
	s._way = approach(space, seat.top, ahead, from, skip)
	s._stand = s._way[-1]
	var flat := s._stand - (seat.top as Vector3)
	if Vector2(flat.x, flat.z).dot(Vector2(ahead.x, ahead.z)) > FRONT - 0.05:
		var sk := who.skeleton
		var thigh := sk.get_bone_rest(sk.find_bone("shin.L")).origin.length() * tall
		var at: Vector3 = seat.top + ahead * thigh * sin(deg_to_rad(BEND[s.pose]))
		s._stand = Vector3(at.x, s._stand.y, at.z)
	s.pos = from
	if there:
		s.phase = P.SEATED
		s._k = 1.0
		s.pos = s._seat
		who.rotation.y = s._yaw
	return s


## O caminho livre mais curto ate a frente do assento; sem frente livre, ate o lado ou atras dele.
static func approach(space: PhysicsDirectSpaceState3D, top: Vector3, ahead: Vector3, from: Vector3, skip: Array[RID]) -> Array[Vector3]:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.2
	cap.height = 1.0
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = cap
	ask.collision_mask = 1
	ask.exclude = skip
	var floor_at := func(p: Vector3) -> Vector3:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, from.y + 0.9, p.z), Vector3(p.x, from.y - 1.0, p.z), 1, skip)
		var hit := space.intersect_ray(ray)
		return hit.position if hit else Vector3(p.x, from.y, p.z)
	var free := func(p: Vector3) -> bool:
		ask.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.72)
		return absf(p.y - from.y) < 0.45 and space.intersect_shape(ask, 1).is_empty()
	var clear := func(a: Vector3, b: Vector3) -> bool:
		var n := ceili(a.distance_to(b) / 0.12)
		for i in range(1, n + 1):
			var p := a.lerp(b, float(i) / n)
			if p.distance_to(from) > 0.15 and not free.call(floor_at.call(p)):
				return false
		return true
	var base := Vector3(top.x, from.y, top.z)
	var side := Vector3(ahead.z, 0, -ahead.x)
	var front: Vector3 = floor_at.call(base + ahead * FRONT)
	var sides: Array[Vector3] = []
	for s: float in [-1.0, 1.0]:
		var d := 0.4
		while d < 1.5:
			var p: Vector3 = floor_at.call(base + side * s * d)
			if free.call(p):
				sides.append(p)
				break
			d += 0.1
	var ways: Array = [[from, front]]
	for p in sides:
		ways.append_array([[from, p, front], [from, floor_at.call(p + ahead * FRONT), front], [from, p, floor_at.call(p + ahead * FRONT), front]])
	var last: Array = []
	for p in sides:
		last.append([from, p])
		last.append([from, floor_at.call(p - ahead * FRONT), p])
		last.append([from, floor_at.call(p + ahead * FRONT), p])
	for group: Array in [ways, last, [[from, floor_at.call(base - ahead * 0.5)]]]:
		var best: Array[Vector3] = []
		var short := INF
		for w: Array in group:
			var long := 0.0
			var ok := true
			for i in w.size() - 1:
				long += (w[i] as Vector3).distance_to(w[i + 1])
				ok = ok and clear.call(w[i], w[i + 1])
			if ok and long < short:
				short = long
				best.assign(w)
		if not best.is_empty():
			return best
	return [from, from]


## 0 de pe, 1 sentado.
func amount() -> float:
	return 1.0 if phase == P.SEATED else minf(_k, 0.99)


## Levanta; full: volta ate o ponto de partida, e nao so ate ficar de pe fora do assento.
func rise(full := false) -> void:
	if phase >= P.UP:
		return
	_full = full
	if phase >= P.DOWN:
		phase = P.UP
		look.play(pose.replace("sentado", "sentar"), -1.0, 0.1)
	else:
		_turn_back()


func _turn_back() -> void:
	phase = P.BACK
	var back: Array[Vector3] = [pos]
	if _full:
		for i in range(mini(_i, _way.size() - 1), -1, -1):
			back.append(_way[i])
	else:
		back.append(_way[-1])
	_way = back
	_i = 1


func step(delta: float) -> Vector3:
	match phase:
		P.WALK, P.BACK:
			var left := WALK * delta
			while left > 0.0 and _i < _way.size():
				var d := pos.distance_to(_way[_i])
				var dir := _way[_i] - pos
				if d > 0.12:
					look.rotation.y = lerp_angle(look.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-12.0 * delta))
				pos = pos.move_toward(_way[_i], left)
				left -= d
				if left >= 0.0:
					_i += 1
			if _i >= _way.size():
				phase = P.TURN if phase == P.WALK else P.DONE
			else:
				look.play("andar", WALK / 1.12 / float(look.shape.altura))
		P.TURN:
			look.rotation.y = lerp_angle(look.rotation.y, _yaw, 1.0 - exp(-11.0 * delta))
			var near := absf(angle_difference(look.rotation.y, _yaw)) < 0.12
			pos = pos.move_toward(_stand, 0.7 * delta)
			look.play("parado" if near and pos.is_equal_approx(_stand) else "andar", 0.8)
			if near and pos.is_equal_approx(_stand):
				phase = P.DOWN
				_k = 0.0
				look.play(pose.replace("sentado", "sentar"), 1.0, 0.15)
		P.DOWN:
			_k = minf(1.0, _k + delta / TIME)
			look.rotation.y = lerp_angle(look.rotation.y, _yaw, 1.0 - exp(-11.0 * delta))
			pos = _along(_k)
			if _k >= 1.0:
				phase = P.SEATED
		P.SEATED:
			look.play(pose)
			look.rotation.y = _yaw
			pos = _seat
		P.UP:
			_k = maxf(0.0, _k - delta / TIME)
			pos = _along(_k)
			if _k <= 0.0:
				_i = _way.size() - 1
				_turn_back()
	return pos


## Do ponto de pe ao assento: a coxa gira em volta do joelho, que nao sai do lugar.
func _along(k: float) -> Vector3:
	var full := deg_to_rad(BEND[pose])
	var a := full * smoothstep(0.0, 1.0, k)
	var p := _stand.lerp(_seat, sin(a) / sin(full))
	p.y = lerpf(_stand.y, _seat.y, (1.0 - cos(a)) / (1.0 - cos(full)))
	return p
