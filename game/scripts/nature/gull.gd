class_name Gull
extends Node3D
## Gaivota pousada. Olha em volta, se coca, e voa em roda quando alguem chega perto; depois volta para o poleiro.

const SIZE := 1.3
const NEAR := 7.0          # assusta com alguem a menos disso (m): ja da praia em frente
const CALM := 9.5          # so pousa de novo com todos alem disso
const RADIUS := 7.5        # roda que ela faz enquanto espera
const HEIGHT := 4.6
const CRUISE := 5.2        # m/s
const TURN := 1.25         # rad/s
const HEAD_UP := Vector3(0, 0.305, 0.160)    # cabeca com o pescoco erguido, e esticado em voo
const HEAD_FLY := Vector3(0, 0.198, 0.262)

enum {PERCHED, LEAP, CRUISING, LANDING}

var scare := func() -> Array: return []   # quem assusta
var perch := Vector3.ZERO
var state := PERCHED
var _t := 0.0
var _since := 0.0          # tempo neste estado (s)
var _speed := 0.0          # para a frente (m/s)
var _climb := 0.0          # para cima
var _rate := 0.0           # curva (rad/s)
var _side := 1.0           # para que lado roda
var _flap := 0.0           # fase da batida
var _effort := 0.0         # 0 planando .. 1 batendo com tudo
var _calm := 0.0           # ha quanto tempo nao ha ninguem por perto
var _from := Vector3.ZERO  # pouso: de onde, com que velocidade e em quanto tempo
var _pull := Vector3.ZERO
var _long := 1.0
var _body: Node3D
var _body_fly: Node3D
var _yaw := 2.4
var _look := 0.0
var _look_to := 0.0
var _look_in := 1.0
var _act := 0              # 0 olha em volta, 1 ajeita as penas, 2 espia para baixo
var _nod := 0.0
var _turn := 2.4
var _head: Node3D
var _shut: Node3D
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []


func setup(model: Node3D, at: Vector3) -> void:
	perch = at
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/part.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/props.png"))
	_body = _piece(model, "gaivota", mat, self)
	_body_fly = _piece(model, "gaivota_voo", mat, self)
	_shut = _piece(model, "gaivota_dobrada", mat, self)
	_head = _piece(model, "gaivota_cabeca", mat, self)
	for side in ["e", "d"]:
		_wings.append(_piece(model, "gaivota_asa_" + side, mat, self))
		_tips.append(_piece(model, "gaivota_ponta_" + side, mat, _wings[-1]))
	position = perch
	rotation.y = _yaw
	scale = Vector3.ONE * SIZE


func _piece(model: Node3D, part: String, mat: Material, parent: Node3D) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.transform = from.transform
	m.material_override = mat
	parent.add_child(m)
	return m


func _process(delta: float) -> void:
	_t += delta
	var close := INF
	for n: Node3D in scare.call():
		if n and n.is_inside_tree():
			close = minf(close, Vector2(n.global_position.x - perch.x, n.global_position.z - perch.z).length())
	_since += delta
	_calm = _calm + delta if close > CALM else 0.0
	match state:
		PERCHED:
			if close < NEAR:
				_go(LEAP)
				Sfx.play(self, "gaivota", 0.8, Ambience.outside())
				_speed = 0.6
				_climb = 0.0
				_flap = PI * 0.5  # comeca de asas erguidas
		LEAP:
			if position.y > perch.y + HEIGHT * 0.7:
				_go(CRUISING)
		CRUISING:
			if _calm > 2.0 and _since > 4.0:
				_approach()
				_since = delta  # ja anda neste quadro
		LANDING:
			if close < NEAR:
				_go(CRUISING)
			elif _since >= _long:
				_go(PERCHED)
				_turn = rotation.y
				_look = 0.0
	var up := state != PERCHED
	_shut.visible = not up
	for w in _wings:
		w.visible = up
	if not up:
		_rest(delta)
	elif state == LANDING:
		_land(delta)
	else:
		_soar(delta)
	# no salto e no pouso o pescoco fica de pe; no ar, estica
	var stretched := (state == LEAP and _since > 0.30) or state == CRUISING or (state == LANDING and _since < _long - 0.45)
	_body.visible = not stretched
	_body_fly.visible = stretched
	_head.position = HEAD_FLY if stretched else HEAD_UP


func _go(next: int) -> void:
	state = next
	_since = 0.0


## Voo livre: tem velocidade propria e so muda de rumo aos poucos.
func _soar(delta: float) -> void:
	scale = Vector3.ONE * SIZE
	var mid := Vector2(perch.x, perch.z) * (1.0 + 2.5 / Vector2(perch.x, perch.z).length())  # a roda fica mais para o mar
	var out := Vector2(position.x, position.z) - mid
	var yaw := rotation.y
	if state == LEAP and _since < 0.1:  # sai para o mar, do lado que ja estiver mais virada
		var sea := atan2(mid.x, mid.y)
		_side = signf(angle_difference(yaw, sea)) if absf(angle_difference(yaw, sea)) > 0.2 else 1.0
		_rate = 0.0
	# rumo: em volta do centro, puxando para dentro ou para fora ate ficar no raio
	var around := atan2(out.x, out.y) + _side * PI * 0.5
	var want := around + _side * clampf((out.length() - RADIUS) * 0.22, -1.2, 1.2)
	var rate := clampf(angle_difference(yaw, want) * 1.6, -TURN, TURN)
	_rate = lerpf(_rate, rate, 1.0 - exp(-2.6 * delta))
	rotation.y = yaw + _rate * delta
	var goal := perch.y + HEIGHT + 0.7 * sin(_t * 0.43)
	var climb := clampf((goal - position.y) * 0.9, -0.9, 2.3)
	_climb = lerpf(_climb, climb, 1.0 - exp(-(5.0 if state == LEAP else 1.6) * delta))
	_speed = lerpf(_speed, CRUISE if state == CRUISING else 3.6, 1.0 - exp(-1.5 * delta))
	position += Vector3(sin(rotation.y) * _speed, _climb, cos(rotation.y) * _speed) * delta
	rotation.x = lerpf(rotation.x, -0.65 * atan2(_climb, maxf(_speed, 1.2)), 1.0 - exp(-5.0 * delta))
	rotation.z = lerpf(rotation.z, -0.42 * _rate, 1.0 - exp(-3.5 * delta))
	# subindo bate sem parar; na roda, algumas batidas e um bom trecho planando
	var need := 1.0 if state == LEAP else maxf(smoothstep(0.35, 1.2, _climb), 0.55 * smoothstep(0.15, 0.5, sin(_t * 1.15)))
	_beat(need, delta)


## Pouso: uma curva suave que sai da velocidade atual e chega devagar, por cima da estaca.
func _approach() -> void:
	_go(LANDING)
	_from = position
	_pull = Vector3(sin(rotation.y) * _speed, _climb, cos(rotation.y) * _speed)
	_long = clampf(position.distance_to(perch) / 2.7, 2.2, 4.5)


func _land(delta: float) -> void:
	scale = Vector3.ONE * SIZE
	var k := clampf(_since / _long, 0.0, 1.0)
	var flat := (perch - _from) * Vector3(1, 0, 1)
	var arrive := flat.normalized() * 0.7 + Vector3.DOWN * 0.5
	var was := position
	var a := k * k
	var b := a * k
	position = _from * (2.0 * b - 3.0 * a + 1.0) + _pull * _long * (b - 2.0 * a + k) + perch * (3.0 * a - 2.0 * b) + arrive * _long * (b - a)
	var v := (position - was) / maxf(delta, 0.0001)
	var level := Vector2(v.x, v.z).length()
	var before := rotation.y
	if level > 0.25:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 1.0 - exp(-7.0 * delta))
	_rate = lerpf(_rate, angle_difference(before, rotation.y) / maxf(delta, 0.0001), 1.0 - exp(-5.0 * delta))
	_speed = level
	_climb = v.y
	# freia: ergue o peito e bate as asas; nos ultimos instantes volta a ficar de pe
	var flare := smoothstep(0.62, 0.86, k) * (1.0 - smoothstep(0.90, 1.0, k))
	rotation.x = lerpf(rotation.x, -0.55 * flare, 1.0 - exp(-8.0 * delta))
	rotation.z = lerpf(rotation.z, clampf(-0.42 * _rate, -0.6, 0.6) * (1.0 - smoothstep(0.6, 0.9, k)), 1.0 - exp(-5.0 * delta))
	_beat(smoothstep(0.55, 0.75, k), delta)


## Asas em dois tempos: o braco puxa e a ponta vem atrasada. Planando, ficam em M.
func _beat(need: float, delta: float) -> void:
	_effort = lerpf(_effort, need, 1.0 - exp(-5.0 * delta))
	_flap += lerpf(8.0, 19.0, _effort) * delta
	var beat := sin(_flap)
	var lag := sin(_flap - 1.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_wings[i].rotation = Vector3(0.22 * cos(_flap) * _effort, 0.0, s * (0.20 + 0.03 * sin(_t * 1.7) + (0.62 * beat + 0.06) * _effort))
		_tips[i].rotation = Vector3(0.0, s * 0.16 * maxf(0.0, -cos(_flap)) * _effort, s * (-0.30 + 0.50 * lag * _effort))
	position.y += 0.10 * -cos(_flap) * _effort * delta * 3.0 if state != LANDING else 0.0  # o corpo sobe quando a asa desce
	_head.rotation = Vector3(-rotation.x * 0.75, 0.25 * _rate, -rotation.z * 0.6)  # a cabeca fica no nivel do horizonte


func _rest(delta: float) -> void:
	position = perch
	rotation.x = lerpf(rotation.x, 0.0, 1.0 - exp(-12.0 * delta))
	rotation.z = lerpf(rotation.z, 0.0, 1.0 - exp(-12.0 * delta))
	_yaw = rotation.y
	_look_in -= delta
	if _look_in <= 0.0:  # vira a cabeca aos trancos, como passaro
		_act = [0, 0, 0, 1, 2][randi() % 5]
		_look_in = randf_range(1.6, 2.6) if _act == 1 else randf_range(0.5, 2.4)
		_look_to = [randf_range(-1.2, 1.2), 2.0 * signf(randf() - 0.5), randf_range(-0.4, 0.4)][_act]
		if randf() < 0.25:
			_turn += randf_range(-0.9, 0.9)
	_look = lerp_angle(_look, _look_to, 1.0 - exp(-14.0 * delta))
	# bica as penas das costas, aos tremidinhos
	var nod: float = [0.05 * sin(_t * 1.8), 0.36 + 0.10 * sin(_t * 19.0), 0.42][_act]
	_nod = lerpf(_nod, nod, 1.0 - exp(-12.0 * delta))
	_head.rotation = Vector3(_nod, _look, 0.0)
	# muda de posicao com passinhos e respira
	var left := angle_difference(rotation.y, _turn)
	rotation.y += clampf(left, -2.2 * delta, 2.2 * delta)
	position.y = perch.y + (0.012 * absf(sin(_t * 16.0)) if absf(left) > 0.02 else 0.0)
	scale = Vector3.ONE * SIZE * Vector3(1.0 + 0.012 * sin(_t * 2.6), 1.0, 1.0)
