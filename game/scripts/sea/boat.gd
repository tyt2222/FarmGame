class_name Boat
extends AnimatableBody3D
## Barco a remo. Proa em +Z; o remador senta de costas para ela, como num barco de verdade.
## Cada remo tem a propria forca, entao virar e remar mais de um lado.

# medidas de tools/build_boat.py (la a proa e -Y)
const SEAT := 0.385
const FLOOR := 0.095
const LOCK := Vector3(0.592, 0.560, -0.29)
const GRIP := 0.435        # da forqueta ao meio do punho
const DRAFT := 0.15        # quanto do casco fica dentro da agua
const HIP := 0.105         # do banco ao quadril do personagem, na escala 1
const SWING := 0.40        # meio arco do remo (rad)
const DIP := 0.335         # inclinacao com a pa na agua
const LIFT := 0.13
const SPEED := 2.7
const TURN := 1.15         # rad/s
const KEEL := [Vector2(0, 1.25), Vector2(0, -1.25), Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5), Vector2.ZERO]

var sea_level := func(_x: float, _z: float) -> float: return 0.0   # o mundo diz a altura da onda
var ground := func(_x: float, _z: float) -> float: return -2.0     # e a altura do fundo
var hits := func(_p: Vector2, _yaw: float) -> float: return 0.0     # e quanto o casco bate em pedras
var blocked := func(_p: Vector2) -> bool: return false              # tem pier ou pedra aqui? (recolhe o remo)
var rower: ModularCharacter
var stow := 0.0                                                     # 1 = remos recolhidos ao longo do casco
var led := {}                                                       # quem manda nele esta em outro computador (Net): {pos, yaw, speed}
var held := false                                                   # parado enquanto alguem sobe ou desce
var speed := 0.0
var _spin := 0.0
var _clock := 0.0
var _want := Vector2.ZERO   # x = leme (+ direita), y = remada (- para a frente)
var _pull := [0.0, 0.0]    # forca de cada remo, -1..1 (negativo rema ao contrario): [+X, -X]
var _oars: Array[Node3D] = []
var _wet := [true, true]
var _wash := AudioStreamPlayer.new()   # agua correndo no casco
var _quiet := {}            # som -> quanto falta para poder tocar de novo (s)
var _grip: RowGrip
var _heave := 0.0
var _tight := [0.0, 0.0]    # remo recolhido por falta de espaco: [+X, -X]
var _legs: LegPin
var _feet := {}             # tornozelos presos, no espaco do barco


func _ready() -> void:
	sync_to_physics = false
	var model: Node3D = load("res://assets/boat.glb").instantiate()
	add_child(model)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/part.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/boat.png"))
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
	for n in ["remo_e", "remo_d"]:
		var oar: Node3D = model.find_child(n)
		oar.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF  # giram a cada quadro, nao a cada tique
		_oars.append(oar)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.7, 2.6)
	col.shape = box
	col.position.y = 0.3
	add_child(col)
	var water: AudioStreamOggVorbis = load("res://assets/sfx/casco.ogg")
	water.loop = true
	_wash.stream = water
	_wash.volume_linear = 0.0
	add_child(_wash)
	_heave = sea_level.call(position.x, position.z)
	_pose_oars(0.0)


# ------------------------------------------------------------------ quem rema
## Onde o personagem senta, no espaco do barco. Os baixinhos chegam mais perto dos remos.
func seat_transform(c: ModularCharacter) -> Transform3D:
	var s := float(c.shape.altura)
	return Transform3D(Basis(Vector3.UP, PI), Vector3(0, SEAT + HIP - 0.386 * s, 0.02 - 0.34 * (1.0 - s)))


func board(c: ModularCharacter) -> void:
	rower = c
	_grip = RowGrip.new()
	_grip.grips = _grips.bind(c)      # ao sair, a mao ainda solta o cabo depois que rower ja e null
	_grip.influence = 0.0
	c.skeleton.add_child(_grip)
	create_tween().tween_property(_grip, "influence", 1.0, 0.35).set_delay(0.35)
	c.play("sentado")


func leave() -> void:
	var grip := _grip
	var t := grip.create_tween()
	t.tween_property(grip, "influence", 0.0, 0.25)
	t.tween_callback(grip.queue_free)
	_grip = null
	rower = null
	_want = Vector2.ZERO


## Onde se pesca em pe: entre o banco do meio e o da popa, com os pes onde ja estavam.
func stand_point(c: ModularCharacter) -> Vector3:
	return Vector3(0, FLOOR, -0.02 - 0.32 * float(c.shape.altura))


## Onde se fica em pe ao lado do barco (side: 1 = +X, -1 = -X), no mundo.
func side_point(side: float) -> Vector3:
	var p := global_transform * Vector3(side * 0.95, 0, 0.12)
	p.y = maxf(ground.call(p.x, p.z), -0.55)
	return p


## Desliza ate uma vaga no raso, antes de alguem descer.
func dock(to: Vector2, yaw: float) -> Tween:
	held = true
	var from := Vector2(position.x, position.z)
	var turned := rotation.y
	var time := clampf(from.distance_to(to) * 0.7 + absf(angle_difference(turned, yaw)) * 0.5, 0.05, 2.2)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		var p := from.lerp(to, t)
		position.x = p.x
		position.z = p.y
		rotation.y = lerp_angle(turned, yaw, t), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween


## Passa pela borda, de pe do lado de fora ate em pe no meio do barco (ou o contrario, com out).
## O personagem ja e filho do barco. Os remos ficam recolhidos para as pernas passarem.
func climb(c: ModularCharacter, side: float, out: bool) -> Tween:
	held = true
	var s := float(c.shape.altura)
	var stand := to_local(side_point(side))
	var inside := stand_point(c)
	var a := inside if out else stand  # de onde salta
	var z := stand if out else inside  # onde cai
	var face_boat := -side * PI * 0.5
	var yaw := c.rotation.y
	var yaw_a := -face_boat if out else face_boat
	var yaw_z := -face_boat if out else PI
	# salto de verdade: sobe e cai com gravidade, so o bastante para os pes passarem a borda
	var g := 9.0
	var apex := maxf(maxf(a.y, z.y) + 0.10, 0.24 + 0.5 * maxf(0.0, 1.0 - s))
	var up := sqrt(2.0 * (apex - a.y) / g)
	var air := up + sqrt(2.0 * (apex - z.y) / g)
	var jump := 0.38            # vira e agacha antes
	var total := jump + air + 0.40
	var from := c.position
	var take := _feet_at(c, a, yaw_a)
	var land := _feet_at(c, z, yaw_z)
	var lead := "R" if (side > 0.0) != out else "L"
	var lift := maxf(0.0, 0.70 - (take.L.y + land.L.y) * 0.5)
	c.play("embarcar_" + lead, 1.6 / total)
	_pin(c)
	var hands: RowGrip
	var dry := stand.y > 0.3  # do pier, e nao da agua
	if not out and not dry:  # as maos apoiam na borda para tomar impulso
		var left := Vector3(cos(face_boat), 0, -sin(face_boat)) * 0.17 * s
		var rail := Vector3(side * 0.56, 0.47, stand.z)
		hands = RowGrip.new()
		hands.influence = 0.0
		hands.grips = func() -> Dictionary:
			var frame := get_global_transform_interpolated()
			var out_grips := {}
			for hand: String in ["L", "R"]:
				out_grips[hand] = {"point": frame * (rail + left * (1.0 if hand == "L" else -1.0)), "axis": frame.basis.z, "fingers": frame.basis * Vector3(-side, -0.3, 0)}
			return out_grips
		c.skeleton.add_child(hands)
		var reach := create_tween()
		reach.tween_property(hands, "influence", 1.0, 0.2).set_delay(0.08)
		reach.tween_property(hands, "influence", 0.0, 0.18).set_delay(jump - 0.28 + air * 0.2)
		reach.tween_callback(hands.queue_free)
	var move := func(t: float) -> void:
		var u := clampf((t - jump) / air, 0.0, 1.0)
		var p := a.lerp(z, u)
		var turn := lerp_angle(yaw_a, yaw_z, smoothstep(0.1, 0.95, u))
		if t < jump:
			var k := clampf((t - 0.14) / (jump - 0.14), 0.0, 1.0)
			p = from.lerp(a, smoothstep(0.0, 0.14, t))
			p.y = a.y - 0.14 * s * sin(PI * k)
			turn = lerp_angle(yaw, yaw_a, smoothstep(0.0, 0.2, t))
			var ready := _feet_at(c, p * Vector3(1, 0, 1) + Vector3(0, a.y, 0), turn)
			_feet = ready
		elif u < 1.0:
			var tau := t - jump
			p.y = a.y + g * up * tau - 0.5 * g * tau * tau
			for foot: String in ["L", "R"]:
				var e := smoothstep(0.0, 0.8, u) if foot == lead else smoothstep(0.15, 1.0, u)
				_feet[foot] = (take[foot] as Vector3).lerp(land[foot], e) + Vector3.UP * lift * sin(PI * e)
		else:
			var k := clampf((t - jump - air) / 0.40, 0.0, 1.0)
			p.y = z.y - 0.15 * s * sin(PI * pow(k, 0.6))
			_feet = land.duplicate()
		c.position = p
		c.rotation = Vector3(0, turn, 0)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "stow", 1.0, 0.35)
	var sounds := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	sounds.tween_callback(func() -> void: Sfx.play(self, "madeira" if out or dry else "agua")).set_delay(jump)
	sounds.tween_callback(func() -> void:
		Sfx.play(self, "agua" if out and not dry else "madeira")
		if out and not dry:
			Boat.splash_at(self, side_point(side) * Vector3(1, 0, 1) + Vector3.UP * sea_level.call(global_position.x, global_position.z), true)).set_delay(air)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(move, 0.0, total, total)
	tween.tween_callback(func() -> void: _unpin(0.2))
	return tween


## Onde ficam os tornozelos de quem esta em pe em "at" (espaco do barco), virado para "yaw".
func _feet_at(c: ModularCharacter, at: Vector3, yaw: float) -> Dictionary:
	var sk := c.skeleton
	var foot := sk.find_bone("foot.L") if sk.find_bone("foot.L") >= 0 else sk.find_bone("foot_L")
	var rest := sk.get_bone_global_rest(foot).origin * sk.global_basis.get_scale()
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * absf(rest.x)
	return {"L": at + side + Vector3.UP * rest.y, "R": at - side + Vector3.UP * rest.y}


func _pin(c: ModularCharacter) -> void:
	_unpin(0.0)
	_feet = _feet_at(c, c.position, c.rotation.y)
	var legs := LegPin.new()
	legs.feet = func() -> Dictionary:
		var frame := get_global_transform_interpolated()
		return {"L": frame * (_feet.L as Vector3), "R": frame * (_feet.R as Vector3)}
	c.skeleton.add_child(legs)
	_legs = legs


func _unpin(fade: float) -> void:
	if _legs == null:
		return
	var legs := _legs
	_legs = null
	if fade <= 0.0:
		legs.queue_free()
		return
	var t := legs.create_tween()
	t.tween_property(legs, "influence", 0.0, fade)
	t.tween_callback(legs.queue_free)


## Do banco para em pe: recolhe os remos (stow_time) e levanta, com os pes no lugar.
func rise(c: ModularCharacter, stow_time: float) -> Tween:
	var seat := seat_transform(c).origin
	var yaw := c.rotation.y
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "stow", 1.0, stow_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		leave()
		c.play("levantar")
		_pin(c))
	tween.tween_method(func(k: float) -> void:
		c.rotation.y = lerp_angle(yaw, PI, smoothstep(0.0, 0.5, k))
		c.position = seat.lerp(stand_point(c), smoothstep(0.1, 0.95, k))
		_feet = _feet_at(c, stand_point(c), c.rotation.y), 0.0, 1.0, 0.9)
	tween.tween_callback(func() -> void: _unpin(0.2))
	return tween


## De pe no meio do barco para o banco, ja com as maos nos remos.
func settle(c: ModularCharacter) -> Tween:
	var from := c.position
	var yaw := c.rotation.y
	var seat := seat_transform(c).origin
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_callback(func() -> void: _pin(c))
	tween.tween_method(func(k: float) -> void:
		c.rotation.y = lerp_angle(yaw, PI, smoothstep(0.0, 1.0, k))
		_feet = _feet_at(c, stand_point(c), c.rotation.y), 0.0, 1.0,
		0.05 + 0.35 * absf(angle_difference(yaw, PI)) / PI)
	tween.tween_callback(func() -> void: c.play("levantar", -1.0))
	tween.tween_method(func(k: float) -> void: c.position = from.lerp(seat, smoothstep(0.05, 0.9, k)), 0.0, 1.0, 0.9)
	tween.tween_callback(func() -> void:
		board(c)
		_unpin(0.3))
	tween.tween_property(self, "stow", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween


## Comando do remador, sempre em relacao ao barco: a camera nao interfere.
func row(cmd: Vector2) -> void:
	_want = cmd


func _grips(who: ModularCharacter) -> Dictionary:
	var out := {}
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var t := _oars[i].global_transform
		# o remador esta virado: o remo de +X fica na mao direita dele
		var hand := "R" if i == 0 else "L"
		# remo recolhido ao longo do barco fica longe: a mao solta o cabo e descansa na coxa
		var rest := smoothstep(0.15, 0.7, maxf(stow, _tight[i]))
		var sk := who.skeleton
		var thigh := sk.get_bone_global_pose(RowGrip.find(sk, "thigh", hand)).origin
		var knee := sk.get_bone_global_pose(RowGrip.find(sk, "shin", hand)).origin
		var lap := sk.global_transform * (thigh.lerp(knee, 0.78) + Vector3(0.02 * -s, 0.12, 0))
		var face := sk.global_transform.basis.orthonormalized()
		out[hand] = {"point": (t * Vector3(-s * GRIP, 0, 0)).lerp(lap, rest), "axis": (t.basis.x * -s).normalized().slerp(face.x * s, rest).normalized(), "shrug": 0.06 * (1.0 - rest),
			"thumb": true, "grasp": lerpf(1.0, 0.3, rest), "free": rest < 0.5, "bend": 0.9, "fingers": face.z}
	return out


# ------------------------------------------------------------------ movimento
func _physics_process(delta: float) -> void:
	_clock += delta
	if held:
		speed = 0.0
		_spin = 0.0
	var turn := -_want.x if rower else 0.0   # + = para +X, a esquerda de quem olha da popa
	var ahead := -_want.y if rower else 0.0  # - = remando para tras, mais devagar
	if ahead < 0.0:
		ahead *= 0.5
	# girar para +X (esquerda da proa) pede mais forca no remo de -X
	var k := 1.0 - exp(-5.0 * delta)
	_pull[0] = lerpf(_pull[0], clampf(ahead - turn * (1.0 - 0.45 * absf(ahead)), -1.0, 1.0), k)
	_pull[1] = lerpf(_pull[1], clampf(ahead + turn * (1.0 - 0.45 * absf(ahead)), -1.0, 1.0), k)

	# o barco ganha velocidade na puxada e desliza na volta
	var drive := 1.0 + 0.75 * sin(_phase() * TAU) if _rowing() else 1.0
	speed = move_toward(speed, ahead * SPEED, (2.6 * drive if absf(ahead * SPEED) > absf(speed) else 1.1) * delta)
	speed *= 1.0 - 0.25 * delta
	_spin = lerpf(_spin, turn * TURN * (0.75 + 0.25 * drive), 1.0 - exp(-2.6 * delta))
	var yaw := rotation.y + _spin * delta
	if not _floats(position, yaw):
		yaw = rotation.y
		_spin = 0.0
	var step := Vector3(sin(yaw), 0, cos(yaw)) * speed * delta
	if not led.is_empty():
		yaw = led.yaw
		position = Vector3(led.pos.x, position.y, led.pos.y)
		speed = led.speed
	elif _floats(position + step, yaw):
		position += step
	else:
		if absf(speed) > 0.7:
			_sound("batida", clampf(absf(speed) / SPEED, 0.3, 1.0), 1.5)
		speed *= exp(-9.0 * delta)  # encosta na areia e para

	# sobe com a onda, balanca, levanta a proa quando arranca e deita para dentro da curva
	_heave = lerpf(_heave, sea_level.call(position.x, position.z), 1.0 - exp(-8.0 * delta))
	position.y = _heave - DRAFT + 0.008 * sin(_clock * 1.7)
	var pitch := 0.014 * sin(_clock * 1.3) - 0.012 * speed
	if _rowing():
		pitch += 0.016 * cos(_phase() * TAU) * maxf(absf(_pull[0]), absf(_pull[1]))
	var roll := 0.020 * sin(_clock * 0.9 + 1.0) - 0.035 * _spin
	# deita conforme a vaga: compara a altura na proa e na popa, e nos dois bordos
	var fore := Vector3(sin(yaw), 0, cos(yaw)) * 1.2
	var port := Vector3(cos(yaw), 0, -sin(yaw)) * 0.5
	pitch -= atan((_level(position + fore) - _level(position - fore)) / 2.4)
	roll += 0.7 * atan(_level(position + port) - _level(position - port))
	rotation = Vector3(pitch, yaw, roll)


func _level(p: Vector3) -> float:
	return sea_level.call(p.x, p.z)


## Ha agua embaixo do casco inteiro? Saindo do raso sempre pode.
func _floats(p: Vector3, yaw: float) -> bool:
	var bump: float = hits.call(Vector2(p.x, p.z), yaw)
	if bump > 0.0 and bump > float(hits.call(Vector2(position.x, position.z), rotation.y)) + 0.0005:
		return false
	for q: Vector2 in KEEL:
		var v := q.rotated(-yaw)
		var to: float = ground.call(p.x + v.x, p.z + v.y)
		var w := q.rotated(-rotation.y)
		if to > -0.34 and to > float(ground.call(position.x + w.x, position.z + w.y)) + 0.0005:
			return false
	return true


func _rowing() -> bool:
	return rower != null and str(rower.anim.current_animation) == "remar"


func _phase() -> float:
	return rower.anim.current_animation_position / rower.anim.current_animation_length


## Os dois remos entram juntos: um som so para os dois. gap = intervalo minimo (s)
func _sound(kind: String, weight: float, gap: float) -> void:
	if _quiet.get(kind, 0.0) > 0.0:
		return
	_quiet[kind] = gap
	Sfx.play(self, kind, weight * _near())


## Remado por um amigo, soa mais baixo quanto mais longe.
func _near() -> float:
	var eye := get_viewport().get_camera_3d()
	return 1.0 if led.is_empty() or not eye else clampf(1.5 - eye.global_position.distance_to(global_position) / 24.0, 0.0, 1.0)


## Agua no casco conforme a velocidade, e a madeira estalando de vez em quando.
func _listen(delta: float) -> void:
	for kind: String in _quiet:
		_quiet[kind] -= delta
	var loud := clampf(absf(speed) / SPEED + 0.25 * absf(_spin), 0.0, 1.0) if rower else 0.0
	_wash.volume_linear = lerpf(_wash.volume_linear, 0.22 * loud * _near() * Music.sfx_level, 1.0 - exp(-4.0 * delta))
	_wash.pitch_scale = 0.85 + 0.3 * loud
	if _wash.volume_linear > 0.0002 and not _wash.playing:
		_wash.play(randf() * 5.0)
	elif _wash.volume_linear <= 0.0002 and _wash.playing:
		_wash.stop()
	if rower and not _rowing():  # parado, so o balanco
		_sound("rangido", 0.45, randf_range(4.0, 9.0))


func _process(delta: float) -> void:
	_listen(delta)
	for i in 2:
		var near := false
		for at: Vector2 in [Vector2(0.95, -0.9), Vector2(0.95, -0.2), Vector2(0.95, 0.5), Vector2(1.6, -0.5), Vector2(1.6, 0.2)]:
			var q := to_global(Vector3(at.x * (1.0 if i == 0 else -1.0), 0, at.y))
			near = near or blocked.call(Vector2(q.x, q.z))
		_tight[i] = move_toward(_tight[i], 1.0 if near else 0.0, delta / 0.35)
	if rower:
		var force := maxf(absf(_pull[0]), absf(_pull[1]))
		if force > (0.10 if _rowing() else 0.16):
			rower.play("remar", lerpf(0.75, 1.1, force))
		else:
			rower.play("sentado")
	_pose_oars(_phase() if _rowing() else 0.0)


## O remo gira na forqueta: vai, mergulha, puxa, sai e volta com a pa deitada.
func _pose_oars(phase: float) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var f: float = _pull[i] if _rowing() else 0.0
		var a := absf(f)
		var up := -sin(phase * TAU) * signf(f)         # >0 na volta, fora da agua
		up = signf(up) * pow(absf(up), 0.6) * a
		var yaw := SWING * cos(phase * TAU) * a        # + = cabo para a popa, pa para a proa
		var tilt := DIP - LIFT * up * (1.3 if up > 0.0 else 0.2)
		var feather := smoothstep(0.15, 0.8, up) * 1.15
		var tuck := maxf(stow, smoothstep(0.0, 1.0, _tight[i]))
		yaw = lerpf(yaw, 1.42, tuck)  # cabo para a popa, pa ao longo da proa
		tilt = lerpf(tilt, 0.02, tuck)
		var b := Basis(Vector3.UP, -s * yaw) * Basis(Vector3.BACK, -s * tilt) * Basis(Vector3.RIGHT, feather)
		_oars[i].basis = b
		var wet := up < 0.05
		if a > 0.25 and tuck < 0.5 and wet != _wet[i]:
			var blade := _oars[i].global_transform * Vector3(s * 1.3, 0, 0)
			var level := _level(blade)
			if absf(blade.y - level) < 0.25:
				splash_at(self, Vector3(blade.x, level + 0.02, blade.z), wet)
				_sound("remo" if wet else "remo_sai", clampf(a, 0.4, 1.0), 0.3)
				if wet and randf() < 0.6:  # o remo range na forqueta quando comeca a puxar
					_sound("rangido", 0.9, 1.2)
		_wet[i] = wet


## Um emissor novo por respingo: reaproveitado, ele mostraria as gotas antigas la atras.
static func splash_at(host: Node, at: Vector3, big: bool) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.045
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#e6f2eb")
	mat.roughness = 1.0
	cube.material = mat
	p.mesh = cube
	p.top_level = true
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 12 if big else 6
	p.lifetime = 0.5
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = 0.6 if big else 0.3
	p.initial_velocity_max = 1.5 if big else 0.8
	p.gravity = Vector3(0, -6.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.10
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = shrink
	p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	host.add_child(p)
	p.global_position = at
	p.emitting = true
	host.get_tree().create_timer(p.lifetime + 0.2).timeout.connect(p.queue_free)
