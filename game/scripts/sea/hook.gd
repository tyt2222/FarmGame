class_name Hook
extends Node3D
## O gancho: joga-se na agua e puxa-se pela corda. A madeira e as caixas (Flotsam) em que ele encosta grudam e vem junto para a
## mochila. Mira, arremesso e ficar em pe no barco a remo sao como na vara (Fishing); as maos seguem a corda (RowGrip).

enum S { AWAY, RISING, READY, CHARGE, CAST, OUT, HOME, SITTING }

const MODEL := "gancho_B"         # gancho_A, gancho_B ou gancho_C de salvage.glb
const NEAR := 1.5
const FAR := 14.0
const WINDUP := 0.30
const PULL := 3.0                 # m/s sem nada; cada coisa grudada pesa (Flotsam.KINDS.heavy)
const REACH := 0.85               # encostou a menos disso, gruda
const MOST := 5                   # quantas de uma vez
const LAND_AT := 1.7              # perto assim, sai da agua
const HANG := 0.10                # corda entre a mao e o aro, com ele na mao
const LONG := 0.36                # do aro as garras
const HELD := Vector3(-0.30, 0.80, 0.23)

signal hauled(wood: int, coins: int)

var player: Player
var camera: OrbitCamera
var flotsam: Flotsam
var sea_level := func(_x: float, _z: float) -> float: return 0.0
var ground := func(_x: float, _z: float) -> float: return -2.0
var state := S.AWAY
var rings: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]      # mira e ondinhas, para o water.gdshader
var _t := 0.0
var _mesh: MeshInstance3D
var _rope := MeshInstance3D.new()
var _grip := RowGrip.new()
var _target := Vector3.ZERO
var _aim := Vector3.FORWARD
var _at := Vector3.ZERO           # o aro
var _sway := Vector2.ZERO        # quanto pende na mao: para o lado e para a frente
var _sway_v := Vector2.ZERO
var _pace := 0.0                  # 0.55 andando, 1 correndo
var _was_yaw := 0.0
var _was_speed := Vector3.ZERO
var _down := Vector3.DOWN         # para onde as garras apontam
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _flying := 0.0
var _thrown := false
var _pulling := false
var _pull := 0.0                  # 0 parado, 1 puxando
var _haul := 0.0                  # relogio das maos na corda
var _right := HELD
var _slack := 0.0                 # quanto a corda pende no meio (m); muda aos poucos
var _line: Array[Vector3] = []    # a corda, da mao ao gancho
var _left := 0.0                  # quanto a mao esquerda segura a corda
var _stuck: Array[Dictionary] = []      # {item, off: lugar em volta do gancho, from}
var _ripple := 9.0
var _ripple_at := Vector2.ZERO
var _splash_in := 0.0
var _message := ""
var _message_t := 0.0


func _ready() -> void:
	_mesh = Flotsam.make_part(MODEL)
	_mesh.visible = false
	add_child(_mesh)
	_rope.mesh = ImmediateMesh.new()
	_rope.material_override = Flotsam.skin()
	_rope.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_rope)
	_grip.grips = _hands
	_grip.body = _lean
	_grip.active = false
	player.look.skeleton.add_child(_grip)


# ------------------------------------------------------------------ comandos
func busy() -> bool:
	return state != S.AWAY and state != S.READY


func _unhandled_input(e: InputEvent) -> void:
	if state == S.AWAY:
		return
	if e.is_action_pressed("vara"):      # Q guarda o que estiver na mao
		if state == S.READY:
			put_away()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pescar") and state == S.READY:
		_enter(S.CHARGE)


func take_out() -> void:
	if not player.boat:
		_enter(S.READY)
	elif player.standing:
		_enter(S.READY)
	else:
		player.standing = true
		_enter(S.RISING)
		player.boat.rise(player.look, 0.8).finished.connect(func() -> void: _enter(S.READY))


func put_away() -> void:
	if not player.standing:
		_enter(S.AWAY)
		return
	_enter(S.SITTING)
	player.boat.settle(player.look).finished.connect(func() -> void:
		player.standing = false
		_enter(S.AWAY))


## Troca pela vara sem sentar no barco.
func drop() -> void:
	_enter(S.AWAY)


func hint_text() -> String:
	if _message_t > 0.0:
		return _message
	match state:
		S.READY: return "Clique na água para jogar o gancho     Q  guardar"
		S.CHARGE: return "Solte para arremessar"
		S.OUT:
			if _pulling:
				return "Veio %d!" % _stuck.size() if _stuck.size() > 1 else "Grudou!" if _stuck else ""
			return "Segure o clique para puxar"
	return ""


func _say(text: String) -> void:
	_message = text
	_message_t = 2.6


# ------------------------------------------------------------------ estados
func _enter(next: S) -> void:
	state = next
	_t = 0.0
	var look := player.look
	player.rooted = state in [S.CHARGE, S.CAST, S.OUT, S.HOME]
	match state:
		S.READY:
			_thrown = false
			_aim = look.global_basis.z.normalized()
			_target = look.global_position + _aim * 6.0      # ate o mouse apontar para a agua
			look.play("parado")
		S.CHARGE:
			look.play("pescar_armar")
		S.CAST:
			look.play("pescar_lancar", 1.0, 0.06)
			_to = _target
		S.OUT:
			look.play("pescar_espera")
			_haul = 0.0
		S.HOME:
			look.play("pescar_espera", 1.0, 0.2)
			_from = _at
			for s in _stuck:
				s.from = s.item.node.global_position
			if ground.call(_at.x, _at.z) < sea_level.call(_at.x, _at.z) - 0.10:      # caiu em terra: sem respingo
				_wave_at(_at)
				Splash.at(self, _at, 1.0)


func _process(delta: float) -> void:
	_t += delta
	_message_t -= delta
	match state:
		S.READY:
			_aim_at_mouse()
		S.CHARGE:
			_aim_at_mouse()
			_face(_aim, delta, 16.0)
			if _t >= WINDUP and not Input.is_action_pressed("pescar"):
				_enter(S.CAST)
		S.CAST:
			_face(_aim, delta, 20.0)
			if not _thrown and _t > 0.20:
				_thrown = true
				Sfx.play(self, "lancamento")
				_from = _at
				_flying = 0.0
			if _thrown:
				_fly(delta)
		S.OUT:
			_drag(delta)
		S.HOME:
			_come_home()
	_pulling = state == S.OUT and _t > 0.25 and Input.is_action_pressed("pescar")
	_pull = move_toward(_pull, 1.0 if _pulling else 0.0, delta * 5.0)
	_haul += delta * _pull
	_move_hands(delta)
	_move_hook(delta)
	_loosen(delta)
	if not _shown():
		_draw_rope()
	_update_rings(delta)


func _aim_at_mouse() -> void:
	var m := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(m)
	var dir := camera.project_ray_normal(m)
	if dir.y > -0.02:
		return
	var me := player.look.global_position
	var flat := from + dir * ((-0.1 - from.y) / dir.y) - me
	flat.y = 0.0
	if flat.length() > 0.05:
		_aim = flat.normalized()
	_target = me + _aim * clampf(flat.length(), NEAR, FAR)


func _face(dir: Vector3, delta: float, rate: float) -> void:
	var yaw := atan2(dir.x, dir.z)
	if player.boat:
		yaw -= player.boat.global_rotation.y
	player.look.rotation.y = lerp_angle(player.look.rotation.y, yaw, 1.0 - exp(-rate * delta))


func _fly(delta: float) -> void:
	var far := _from.distance_to(_to)
	_flying = minf(1.0, _flying + delta / (0.35 + 0.05 * far))
	var level: float = sea_level.call(_to.x, _to.z)
	var land: float = ground.call(_to.x, _to.z)
	_to.y = maxf(level, land + 0.05)
	_at = _from.lerp(_to, _flying) + Vector3.UP * (0.35 + 0.035 * far) * 4.0 * _flying * (1.0 - _flying)
	if _flying < 1.0:
		return
	if land > level - 0.10:
		_say("O gancho precisa cair na água")
		_enter(S.HOME)
		return
	Splash.at(self, _to, 1.5)
	Sfx.play(self, "boia")
	_enter(S.OUT)
	_wave_at(_to)
	_catch_near()


## Na agua: segurando, vem pela corda e leva o que encosta.
func _drag(delta: float) -> void:
	var me := player.look.global_position
	var to := Vector3(me.x - _at.x, 0, me.z - _at.z)
	_face(-to.normalized(), delta, 8.0)
	if _pulling:
		var heavy := 0.0
		for s in _stuck:
			heavy += Flotsam.KINDS[s.item.kind].heavy
		var tug := 0.65 + 0.45 * maxf(0.0, sin(_haul * TAU * 1.5))      # aos puxoes, mao depois de mao
		_at += to.normalized() * PULL / (1.0 + 0.16 * heavy) * tug * delta
		_splash_in -= delta
		if _splash_in <= 0.0:
			_splash_in = randf_range(0.30, 0.45)
			_wave_at(_at)
			Splash.at(self, Vector3(_at.x, sea_level.call(_at.x, _at.z), _at.z), randf_range(0.35, 0.55))
	_at.y = sea_level.call(_at.x, _at.z) + 0.02
	_catch_near()
	for s in _stuck:
		var it: Dictionary = s.item
		var spot: Vector2 = Vector2(_at.x, _at.z) - Vector2(to.x, to.z).normalized().rotated(s.off.x) * s.off.y
		it.pos = it.pos.lerp(spot, 1.0 - exp(-7.0 * delta))
		flotsam.lay(it, 1.0 + _pull)
	var next := _at + to.normalized() * 0.5
	if to.length() < LAND_AT or _pulling and ground.call(next.x, next.z) > -0.30:
		_enter(S.HOME)


func _catch_near() -> void:
	for it in flotsam.near(Vector2(_at.x, _at.z), REACH):
		if _stuck.size() >= MOST:
			return
		it.held = true
		it.show = 1.0
		var k := _stuck.size()      # em leque atras do gancho, sem uma entrar na outra
		_stuck.append({"item": it, "off": Vector2([0.0, 0.95, -0.95, 0.42, -0.42][k], [0.50, 0.70, 0.70, 1.25, 1.25][k]), "from": Vector3.ZERO})
		Sfx.play(self, "madeira")
		Splash.at(self, Vector3(it.pos.x, _at.y, it.pos.y), 0.9)
		_wave_at(_at)


## Sai da agua: o gancho volta para a mao e o resto pula para a mochila.
func _come_home() -> void:
	var chest := _seen(player.look.global_transform * Vector3(0, 0.95, 0.15))
	for i in _stuck.size():
		var n: Node3D = _stuck[i].item.node
		var k := clampf((_t - 0.12 * i) / 0.55, 0.0, 1.0)
		n.global_position = _stuck[i].from.lerp(chest, k) + Vector3.UP * 3.6 * k * (1.0 - k)
		n.scale = Vector3.ONE * lerpf(1.0, 0.15, smoothstep(0.55, 1.0, k))
	if _t < 0.65 + 0.12 * maxi(0, _stuck.size() - 1):
		return
	var wood := 0
	var coins := 0
	var more := {"corda": 0, "pregos": 0}
	var gift := ""
	for s in _stuck:
		if Flotsam.KINDS[s.item.kind].has("gives"):      # coisa de uma missao (Errands)
			gift = Flotsam.KINDS[s.item.kind].gives
			flotsam.unpin(s.item)
			if not Bag.stow(gift, 1):
				gift = "-"
			continue
		var got := Flotsam.loot(s.item.kind)
		wood += got.wood
		coins += got.coins
		for id: String in more:
			more[id] += got[id]
		flotsam.remove(s.item, randf_range(6.0, 12.0))
	var any := not _stuck.is_empty()
	_stuck.clear()
	_enter(S.READY)
	if not any:
		return
	var fits := wood == 0 or Bag.stow("madeira", wood)
	var said: Array[String] = []
	if wood > 0 and fits:
		said.append("+%d madeira%s" % [wood, "s" if wood > 1 else ""])
	for id: String in more:
		if more[id] > 0 and Bag.stow(id, more[id]):
			said.append("+%d %s" % [more[id], {"corda": "corda", "pregos": "prego"}[id] + ("s" if more[id] > 1 else "")])
	if coins > 0:
		said.append("+%d moedas" % coins)
	Bag.coins += coins
	Sfx.play(self, "coleta")
	if coins > 0:
		Sfx.play(self, "moeda")
	if not said.is_empty():
		_say("   ".join(said))
	if not fits:
		_say("A mochila está cheia: a madeira ficou no mar")
	if gift == "-":
		_say("A mochila está cheia: abra um espaço e tente de novo")
	elif gift != "":
		_say("Você achou: %s!" % Items.name_of(gift))
	hauled.emit(wood, coins)


# ------------------------------------------------------------------ corpo e maos
func _shown() -> bool:
	return not state in [S.AWAY, S.RISING, S.SITTING]


func _lean() -> Dictionary:
	if _pull <= 0.01:
		return {}
	var k := _pull * (0.6 + 0.4 * sin(_haul * TAU * 1.5))
	return {"spine": Vector2(-5.0 * k, 0), "chest": Vector2(-5.0 * k, 5.0 * _pull * sin(_haul * TAU * 0.75)), "head": Vector2(8.0 * k, 0)}


## Uma mao na corda: vai la na frente, agarra e traz.
func _haul_at(side: float) -> Vector3:
	var a := _haul * TAU * 0.75 + (0.0 if side < 0.0 else PI)
	return Vector3(side * 0.10, 0.86 + 0.05 * maxf(0.0, sin(a)) * _pull, 0.29 + 0.08 * cos(a) * _pull)


func _move_hands(delta: float) -> void:
	var goal := HELD
	var rate := 10.0
	match state:
		S.CHARGE:
			goal = Vector3(-0.33, 0.98, 0.10)
		S.CAST:
			goal = Vector3(-0.33, 1.00, 0.0) if _t < 0.12 else Vector3(-0.20, 1.02, 0.34)
			rate = 18.0
		S.OUT:
			goal = _haul_at(-1.0)
			rate = 14.0
	_right = _right.lerp(goal, 1.0 - exp(-rate * delta))
	_left = move_toward(_left, 1.0 if state == S.OUT else 0.0, delta * 5.0)
	_grip.active = _shown()


func _chest() -> Transform3D:
	var sk := player.look.skeleton
	var i := sk.find_bone("chest")
	return sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()


func _hands() -> Dictionary:
	var sk := player.look.skeleton
	if _in_hand():      # so agora o braco esta onde vai ser desenhado
		_at = _hand(_right) + _down * HANG
		_lay()
	_draw_rope()
	var t := sk.global_transform * _chest()
	var b := t.basis.orthonormalized()
	var out := {"R": {"point": t * _right, "axis": b.y, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "shrug": 0.05, "pole": Vector3(0.35, -1.0, -0.7), "fingers": b * Vector3(0.2, 0.1, 1)}}
	if _left > 0.0:
		out["L"] = {"point": t * _haul_at(1.0), "axis": b.y, "weight": _left, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "shrug": 0.05, "pole": Vector3(0.35, -1.0, -0.7), "fingers": b * Vector3(-0.2, 0.1, 1)}
	return out


## Um ponto do personagem onde ele esta sendo desenhado (entre dois tiques de fisica).
func _seen(p: Vector3) -> Vector3:
	var look := player.look
	return look.get_global_transform_interpolated() * (look.global_transform.affine_inverse() * p)


func _hand(p: Vector3) -> Vector3:
	return _seen(player.look.skeleton.global_transform * (_chest() * p))


# ------------------------------------------------------------------ gancho e corda
func _move_hook(delta: float) -> void:
	var was := _mesh.visible
	_mesh.visible = _shown()
	if not _mesh.visible:
		return
	var hand := _hand(_right)
	var face := player.look.get_global_transform_interpolated().basis.orthonormalized()
	if state == S.HOME:
		var k := smoothstep(0.0, 1.0, minf(1.0, _t / 0.55))
		_at = _from.lerp(hand + Vector3.DOWN * HANG, k) + Vector3.UP * 2.2 * k * (1.0 - k)
		_down = _down.slerp(Vector3.DOWN, 1.0 - exp(-8.0 * delta)).normalized()
	elif _thrown and state == S.CAST:
		_down = (_at.direction_to(_to) + Vector3.DOWN * 0.4).normalized()
	elif state == S.OUT:      # deitado na agua, as garras para longe de quem puxa
		var me := player.look.global_position
		var away := Vector3(_at.x - me.x, 0, _at.z - me.z).normalized()
		_down = _down.slerp((away + Vector3.DOWN * lerpf(0.9, 0.35, _pull)).normalized(), 1.0 - exp(-6.0 * delta)).normalized()
	elif state == S.CHARGE or state == S.CAST:      # gira do lado do corpo, cada vez mais depressa
		var a := minf(_t, 1.2) * 5.0 + _t * 6.0 if state == S.CHARGE else 0.0
		var swing := face * Vector3(-0.22, -cos(a), -sin(a)).normalized()
		if state == S.CAST:
			swing = face * Vector3(-0.2, -0.3, -1.0).normalized()
		_down = _down.slerp(swing, 1.0 - exp(-22.0 * delta)).normalized()
	else:
		_dangle(delta, was)
		_down = face * Vector3(_sway.x - 0.22, -1.0, _sway.y + 0.10).normalized()      # um pouco longe da perna
	if _in_hand():
		return      # _hands poe no lugar, depois da animacao
	_lay()


## O balanco na mao, no espaco do personagem: um peso pendurado, que vai com o passo, fica para tras na arrancada, passa para a
## frente na parada, abre nas viradas e demora a sossegar.
func _dangle(delta: float, was: bool) -> void:
	var look := player.look
	var yaw := look.global_rotation.y
	var speed := Vector3.ZERO if player.rooted else player.velocity
	if not was:
		_sway = Vector2(0, 0.25)
		_sway_v = Vector2.ZERO
		_was_yaw = yaw
		_was_speed = speed
	var dt := clampf(delta, 0.001, 0.05)
	var turn := clampf(angle_difference(_was_yaw, yaw), -0.3, 0.3)
	_was_yaw = yaw
	var jolt := (speed - _was_speed).limit_length(4.0).rotated(Vector3.UP, -yaw)
	_was_speed = speed
	_sway_v -= Vector2(jolt.x, jolt.z) * 0.55
	_sway_v.x -= turn * 1.6
	var gait: String = look.anim.current_animation
	_pace = move_toward(_pace, 1.0 if gait.begins_with("correr") else 0.55 if gait.begins_with("andar") else 0.0, dt * 4.0)
	var beat := TAU * look.anim.current_animation_position / maxf(look.anim.current_animation_length, 0.1) if _pace > 0.0 and look.anim.is_playing() else 0.0
	var goal := Vector2(-0.10 * _pace + 0.02 * sin(_t * 1.3), -0.10 * _pace + 0.035 * sin(_t * 1.9))      # parado, a respiracao o embala
	goal += Vector2(0.10 * sin(beat * 2.0) * _pace, 0.90 * sin(beat) * pow(_pace, 2.3))
	for i in 4:
		_sway_v += ((goal - _sway) * 34.0 - _sway_v * 2.6) * dt * 0.25
		_sway += _sway_v * dt * 0.25
	_sway = _sway.limit_length(0.75)
	if _sway.x > 0.12:      # ali esta a perna
		_sway.x = 0.12
		_sway_v.x = minf(_sway_v.x, 0.0)


func _in_hand() -> bool:
	return state in [S.READY, S.CHARGE] or state == S.CAST and not _thrown


func _lay() -> void:
	var up := -_down
	var x := player.look.get_global_transform_interpolated().basis.orthonormalized().x.slide(up).normalized()
	_mesh.global_transform = Transform3D(Basis(x, up, x.cross(up)), _at)


## A folga da corda: quase reta no ar, um pouco solta na agua e esticada ao puxar.
func _loosen(delta: float) -> void:
	var far := _hand(_right).distance_to(_at)
	var goal := 0.0
	if state == S.CAST and _thrown:
		goal = minf(0.02 * far, 0.15)
	elif state == S.OUT:
		goal = minf(0.03 * far, 0.25) * (1.0 - _pull)
	elif state == S.HOME:
		goal = minf(0.04 * far, 0.20)
	_slack = lerpf(_slack, goal, 1.0 - exp(-7.0 * delta))


func _draw_rope() -> void:
	var im: ImmediateMesh = _rope.mesh
	im.clear_surfaces()
	if not _shown():
		return
	var hand := _hand(_right)
	var tail: Vector3 = _mesh.global_position + _mesh.global_basis.y * 0.07
	var far := hand.distance_to(tail)
	if far < 0.01:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := clampi(int(far / 0.4), 2, 24)
	var pts: Array[Vector3] = []
	if _left > 0.3 and state == S.OUT:      # sobra da corda, caindo da mao de tras
		var other := _hand(_haul_at(1.0))
		var foot := _seen(player.look.global_transform * Vector3(0.16, 0.03, 0.26))
		var back := other if other.distance_to(tail) > hand.distance_to(tail) else hand
		pts.append_array([foot, foot.lerp(back, 0.5) + (foot - back).slide(Vector3.UP) * 0.2, back])
		hand = hand if back == other else other
	_line.clear()
	for i in n + 1:
		var k := i / float(n)
		var p := hand.lerp(tail, k) + Vector3.DOWN * _slack * 4.0 * k * (1.0 - k)
		if state == S.OUT:      # por cima da agua
			p.y = maxf(p.y, sea_level.call(p.x, p.z) + 0.02)
		_line.append(p)
	pts.append_array(_line)
	for i in pts.size() - 1:
		_piece(im, pts[i], pts[i + 1])
	im.surface_end()


## Um pedaco de corda virado para a camera, com o trancado de sucata.png.
func _piece(im: ImmediateMesh, a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 0.002:
		return
	var eye := get_viewport().get_camera_3d().global_position
	var mid := (a + b) * 0.5
	var wide := (b - a).cross(eye - mid).normalized() * maxf(0.011, 0.0011 * eye.distance_to(mid))
	var u := minf(0.48, a.distance_to(b) * 1.4)
	var quad := [[a - wide, Vector2(0.01, 0.648)], [a + wide, Vector2(0.01, 0.57)], [b + wide, Vector2(u, 0.57)], [b - wide, Vector2(u, 0.648)]]
	for i: int in [0, 2, 1, 0, 3, 2]:
		im.surface_set_normal(Vector3.UP)
		im.surface_set_color(Color.WHITE)
		im.surface_set_uv(quad[i][1])
		im.surface_add_vertex(quad[i][0])


func _wave_at(p: Vector3) -> void:
	if _ripple > 0.5:
		_ripple = 0.0
		_ripple_at = Vector2(p.x, p.z)


func _update_rings(delta: float) -> void:
	rings[0] = Vector4.ZERO
	if state in [S.READY, S.CHARGE]:
		rings[0] = Vector4(_target.x, _target.z, 0.32 + 0.04 * sin(_t * (12.0 if state == S.CHARGE else 4.0)), 1.0 if state == S.CHARGE else 0.7)
	elif state == S.OUT:
		rings[0] = Vector4(_at.x, _at.z, 0.16, 0.55)
	_ripple += delta
	rings[1] = Vector4(_ripple_at.x, _ripple_at.y, 0.12 + 0.6 * _ripple, maxf(0.0, 1.0 - _ripple / 1.1))
