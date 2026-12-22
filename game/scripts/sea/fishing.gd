class_name Fishing
extends Node3D
## Pesca: vara na mao, arremesso, espera, fisgada, disputa e peixe na mao. No barco a personagem fica em pe antes.
## O corpo vem das animacoes "pescar_*"; a vara e movida aqui e as maos vao atras dela (RowGrip).

enum S { AWAY, RISING, READY, CHARGE, CAST, WAIT, BITE, FIGHT, LAND, SHOW, LOST, REEL, SITTING }

# medidas de tools/build_fishing.py (la a frente e -Y)
const TIP := Vector3(0, 1.10, 0.166)
const TIP_BENT := Vector3(0, 0.90, 0.566)
const CRANK := Vector3(0.037, 0.135, 0.088)
const KNOB := Vector3(0.044, -0.052, 0)
const DANGLE := 0.26       # linha solta quando a vara esta recolhida
const NEAR := 1.2          # alcance do arremesso (m)
const FAR := 12.0
const WINDUP := 0.22        # tempo minimo com a vara atras antes de soltar
const BITE_TIME := 1.1
const WAIT_BITE := [7.0, 16.0]  # segundos ate o peixe fisgar
const REEL_SPEED := 0.8         # m/s que o peixe vem enquanto se segura
const DRIFT := 0.3              # m/s que ele se afasta com a linha frouxa (mais a forca dele)
const RED := 0.75               # tensao em que a linha fica vermelha
const SNAP_TIME := 0.8          # segurando no maximo por isso, arrebenta
const LAND_AT := 1.6            # perto assim, o peixe esta na mao
const ESCAPE := 4.0             # afastou isso alem de onde fisgou, fugiu
const PRIZE := Vector3(0, 1.80, 0.16)   # o peixe erguido acima da cabeca
const RAISE := 0.32             # segundos ate la em cima
## Mesma ordem de tools/fish_shapes.py. open: so em alto-mar; pull: forca na linha; fat: quilos por metro cubico de comprimento;
## price: moedas por peixe e por quilo; tint: a cor do nome.
const FISH := [
	{"id": "sardinha", "name": "Sardinha", "cm": [12, 24], "pull": 0.7, "weight": 5.0, "open": false, "fat": 9.5, "price": [5.0, 20.0], "tint": "#a9dcee"},
	{"id": "pargo", "name": "Pargo", "cm": [28, 55], "pull": 1.0, "weight": 3.0, "open": false, "fat": 17.5, "price": [14.0, 12.0], "tint": "#ff9478"},
	{"id": "robalo", "name": "Robalo", "cm": [40, 90], "pull": 1.2, "weight": 2.0, "open": false, "fat": 11.0, "price": [18.0, 10.0], "tint": "#ffd257"},
	{"id": "baiacu", "name": "Baiacu", "cm": [15, 32], "pull": 0.9, "weight": 2.0, "open": false, "fat": 27.0, "price": [16.0, 25.0], "tint": "#ffab4a"},
	{"id": "atum", "name": "Atum", "cm": [70, 160], "pull": 1.4, "weight": 3.0, "open": true, "fat": 16.0, "price": [45.0, 3.5], "tint": "#8db4ff"},
]

signal landed(id: String, kg: float)   # o peixe foi para a mochila

const TOLD := 15                # quantos numeros o tell() manda

var puppet := false             # a pesca de um amigo: so desenha o que o follow() contou
var player: Player
var camera: OrbitCamera
var spots: FishSpots
var ui := FishingUI.new()
var sea_level := func(_x: float, _z: float) -> float: return 0.0
var ground := func(_x: float, _z: float) -> float: return -2.0
var open_sea := func(_x: float, _z: float) -> float: return 0.0
var film := func(_eye: Callable, _aim: Callable) -> void: pass   # leva a camera para o peixe erguido (Story.film)
var unfilm := func() -> void: pass
var state := S.AWAY
var rings: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]  # mira e ondinhas, para o water.gdshader

var _t := 0.0                              # tempo no estado atual
var _rod: MeshInstance3D
var _crank: MeshInstance3D
var _bob: MeshInstance3D
var _fish_mesh: MeshInstance3D
var _line := MeshInstance3D.new()
var _grip: RowGrip
var _shown := 0.0
var _pos := Vector3(-0.16, 0.80, 0.0)      # punho da vara, no espaco do personagem
var _pitch := -0.6                         # 0 = em pe, + = para a frente
var _roll := 0.3
var _bend := 0.0
var _bend_v := 0.0
var _left := 0.0                           # quanto a mao esquerda segue a vara (ou o peixe)
var _spin := 0.0
var _target := Vector3.ZERO                 # onde o mouse aponta, ja dentro do alcance
var _aim := Vector3.FORWARD
var _bob_at := Vector3.ZERO
var _bob_v := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _flying := 0.0
var _thrown := false
var _spot := {}
var _bite_in := 0.0
var _nibbles: Array[float] = []
var _dip := 0.0                            # boia puxada para baixo
var _jig := 0.0                            # tremido da boia (beliscada, fisgada), some sozinho
var _drag := Vector3.ZERO                  # para onde o peixe arrasta a boia na fisgada
var _ripple: Array[float] = [9.0, 9.0]
var _ripple_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ripple_n := 0
var _catch := {}
var hooked := Vector4.ZERO                 # peixe na linha: x, z, rumo, comprimento (para o water.gdshader)
var tension := 0.0                         # 0 linha frouxa .. 1 no limite
var _holding := false
var _over := 0.0                           # tempo no limite
var _dist := 0.0                           # do personagem ao peixe
var _start := 0.0
var _way := 0.0                            # direcao (angulo no chao) em que o peixe esta
var _surge := 0.0                          # arrancada em curso
var _surge_in := 2.0
var _line_mat := StandardMaterial3D.new()
var _reel := AudioStreamPlayer.new()
var _told := PackedFloat32Array()
var _message := ""
var _message_t := 0.0


# ------------------------------------------------------------------ pecas
static func make_part(part: String) -> MeshInstance3D:
	var model: Node3D = load("res://assets/fishing.glb").instantiate()
	var m: MeshInstance3D = model.find_child(part)
	m.owner = null
	m.get_parent().remove_child(m)
	model.free()
	m.transform = Transform3D.IDENTITY
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/part.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % ("fish" if part.begins_with("peixe") else "fishing")))
	m.material_override = mat
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return m


## Peixe de barriga para baixo com a cabeca em dir (no modelo: cabeca +Y, costas +X).
static func swim_basis(dir: Vector3) -> Basis:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var back := side.cross(dir)
	return Basis(back, dir, back.cross(dir))


func _ready() -> void:
	_rod = make_part("vara")
	_crank = make_part("manivela")
	_rod.add_child(_crank)
	_crank.position = CRANK
	_rod.visible = false
	player.look.skeleton.add_child(_rod)
	_bob = make_part("boia")
	_bob.visible = false
	add_child(_bob)
	var mat := _line_mat
	mat.albedo_color = Color("#e9dfc4")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line.mesh = ImmediateMesh.new()
	_line.material_override = mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_line)
	var spin: AudioStreamOggVorbis = load("res://assets/sfx/molinete.ogg")
	spin.loop = true
	_reel.stream = spin
	add_child(_reel)
	_grip = RowGrip.new()
	_grip.grips = _hold
	_grip.active = false
	player.look.skeleton.add_child(_grip)
	ui.camera = camera
	ui.target = player
	if puppet:
		set_process_unhandled_input(false)
		ui.queue_free()


# ------------------------------------------------------------------ com amigos (Net, Friend)
func tell() -> PackedFloat32Array:
	if _shown <= 0.0:
		return PackedFloat32Array()
	return PackedFloat32Array([state, _pos.x, _pos.y, _pos.z, _pitch, _roll, _bend, _left, _spin, tension, 1.0 if _holding else 0.0, _bob_at.x, _bob_at.y, _bob_at.z, 1.0 if _thrown else 0.0])


func caught() -> String:
	return _catch.id if _fish_mesh else ""


func follow(r: PackedFloat32Array, fish: String) -> void:
	_told = r
	var next: S = clampi(int(r[0]), 0, S.size() - 1) as S if not r.is_empty() else S.AWAY
	if next != state:
		if state == S.CAST and next == S.WAIT or next in [S.BITE, S.LAND]:
			Boat.splash_at(self, _bob_at, true)
		if next == S.LAND:
			_from = _bob_at
		state = next
		_t = 0.0
	if state in [S.LAND, S.SHOW] and not _fish_mesh and FISH.any(func(f: Dictionary) -> bool: return f.id == fish):
		_fish_mesh = make_part("peixe_" + fish)
		add_child(_fish_mesh)
	elif not state in [S.LAND, S.SHOW] and _fish_mesh:
		_fish_mesh.queue_free()
		_fish_mesh = null


func _mirror(delta: float) -> void:
	_shown = move_toward(_shown, 0.0 if state in [S.AWAY, S.RISING, S.SITTING] else 1.0, delta / 0.28)
	_rod.visible = _shown > 0.0
	_grip.active = _shown > 0.0
	_bob.visible = _shown > 0.5 and not state in [S.LAND, S.SHOW]
	if not _told.is_empty():
		var k := 1.0 - exp(-22.0 * delta)
		_pos = _pos.lerp(Vector3(_told[1], _told[2], _told[3]), k)
		_pitch = lerpf(_pitch, _told[4], k)
		_roll = lerpf(_roll, _told[5], k)
		_bend = lerpf(_bend, _told[6], k)
		_left = _told[7]
		_spin = lerpf(_spin, _told[8], k)
		tension = _told[9]
		_holding = _told[10] > 0.5
		var there := Vector3(_told[11], _told[12], _told[13])
		if _told[14] < 0.5:      # pendurada na vara
			there = _tip() + Vector3.DOWN * DANGLE
			k = 1.0
		_thrown = _told[14] > 0.5
		_bob_at = there if _bob_at.distance_to(there) > 6.0 else _bob_at.lerp(there, k)
	_rod.set_blend_shape_value(0, _bend)
	_crank.rotation.x = _spin
	_bob.global_position = _bob_at
	_move_fish()
	_draw_line()


# ------------------------------------------------------------------ comandos
func busy() -> bool:
	return state != S.AWAY and state != S.READY


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("vara"):
		if state == S.READY:
			put_away()
		elif state == S.AWAY and not player.busy:
			take_out()
	elif e.is_action_pressed("pescar"):
		match state:
			S.READY:
				_enter(S.CHARGE)
			S.WAIT:
				_enter(S.REEL)
			S.BITE:
				_enter(S.FIGHT)
			S.SHOW:
				if _t > 0.8:
					_t = 99.0


func take_out() -> void:
	if player.boat:
		_stand_up()
	else:
		_enter(S.READY)


func put_away() -> void:
	if player.standing:
		_sit_down()
	else:
		_enter(S.AWAY)


## No barco: recolhe os remos, levanta e so entao pega a vara.
func _stand_up() -> void:
	player.standing = true
	_enter(S.RISING)
	player.boat.rise(player.look, 0.8).finished.connect(func() -> void: _enter(S.READY))


func _sit_down() -> void:
	_enter(S.SITTING)
	player.boat.settle(player.look).finished.connect(func() -> void:
		player.standing = false
		_enter(S.AWAY))


func hint_text() -> String:
	if _message_t > 0.0:
		return _message
	match state:
		S.READY: return "Clique onde quer jogar a boia     Q  guardar a vara"
		S.CHARGE: return "Solte para arremessar"
		S.WAIT: return "Nada por aqui: mire no círculo de bolhas     Clique  recolher" if _spot.is_empty() else "Espere a boia afundar"
		S.BITE: return "Clique!"
		S.FIGHT: return "Solte!" if tension >= RED else "Segure o clique para puxar     Linha vermelha: solte"
	return ""


func _say(text: String) -> void:
	_message = text
	_message_t = 2.2


# ------------------------------------------------------------------ estados
func _enter(next: S) -> void:
	state = next
	_t = 0.0
	var look := player.look
	player.rooted = state in [S.CHARGE, S.CAST, S.WAIT, S.BITE, S.FIGHT, S.LAND, S.SHOW, S.LOST, S.REEL]
	match state:
		S.READY:
			_thrown = false
			look.play("parado")
		S.CHARGE:
			look.play("pescar_armar")
		S.CAST:
			look.play("pescar_lancar", 1.0, 0.06)
			_to = _target
		S.WAIT:
			look.play("pescar_espera")
		S.BITE:
			ui.alert = 1.0
			var away := randf() * TAU
			_drag = Vector3(cos(away), 0, sin(away)) * 0.45  # o peixe leva a boia um pouco
			Sfx.play(self, "fisgada")
			_wave_at(_bob_at)
			Boat.splash_at(self, _bob_at, true)
		S.FIGHT:
			ui.alert = 0.0
			Sfx.play(self, "puxada")
			look.play("pescar_fisgar", 1.0, 0.06)
			_catch = _choose()
			_from = _bob_at
			_bend_v += 6.0
			var out := _bob_at - look.global_position
			_way = atan2(out.x, out.z)
			_dist = Vector2(out.x, out.z).length()
			_start = maxf(_dist, 3.2)
			tension = 0.2
			_over = 0.0
			_surge = 0.0
			_surge_in = randf_range(1.5, 3.0)
			Boat.splash_at(self, _bob_at, true)
		S.LAND:
			look.play("pescar_fisgar", 0.8, 0.1)
			spots.take(_spot)
			_release_spot()
			_fish_mesh = make_part("peixe_" + _catch.id)
			add_child(_fish_mesh)
			_from = _bob_at
			_wave_at(_bob_at)
			Boat.splash_at(self, _bob_at, true)
		S.SHOW:
			look.play("pescar_mostrar", 1.0, 0.2)
			Sfx.play(self, "coleta")
			ui.show_card(_catch, Bag.add(_catch.id, _catch.kg))
			ui.shine = _prize_at
			film.call(_eye, func() -> Vector3: return _seen(look.global_transform * Vector3(0, 1.30, 0)))
		S.LOST:
			look.play("pescar_triste", 1.0, 0.2)
			_release_spot()
			_from = _bob_at
		S.REEL:
			look.play("pescar_puxar", 1.2)
			_release_spot()
			_from = _bob_at


func _release_spot() -> void:
	if not _spot.is_empty():
		_spot.held = false
	_spot = {}


func _choose() -> Dictionary:
	var off: float = open_sea.call(_bob_at.x, _bob_at.z)
	var weights: Array[float] = []
	var total := 0.0
	for f: Dictionary in FISH:
		var w: float = f.weight * (smoothstep(0.1, 0.5, off) if f.open else 1.0)
		if not _spot.is_empty():  # cardume de alto-mar: mais peixe grande; perto da praia, so os da costa
			w *= (3.0 if f.open else 0.6) if _spot.deep else (0.0 if f.open else 1.0)
		weights.append(w)
		total += w
	var r := randf() * total
	var i := 0
	while i < FISH.size() - 1 and r > weights[i]:
		r -= weights[i]
		i += 1
	if weights[i] <= 0.0:
		i = 0
	var c: Dictionary = FISH[i].duplicate()
	var skew := 0.9 if not _spot.is_empty() and _spot.deep else 1.6
	c.big = pow(randf(), skew)      # de 0, o menor da especie, a 1
	c.size = roundi(lerpf(c.cm[0], c.cm[1], c.big))
	c.kg = snappedf(c.fat * pow(c.size * 0.01, 3.0) * randf_range(0.92, 1.10), 0.01)
	return c


func _process(delta: float) -> void:
	_t += delta
	if puppet:
		_mirror(delta)
		return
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
			if not _thrown and _t > 0.22:
				_thrown = true
				Sfx.play(self, "lancamento")
				_from = _bob_at
				_flying = 0.0
			if _thrown:
				_fly(delta)
		S.WAIT:
			_wait(delta)
		S.BITE:
			_dip = lerpf(_dip, 0.30 + 0.04 * sin(_t * 30.0), 1.0 - exp(-18.0 * delta))  # vai para baixo d'agua
			_jig = maxf(_jig, 0.6)
			_bob_at += _drag * delta
			if _t > BITE_TIME:
				_say("Soltou a isca... espere de novo")
				_plan_bite()
				_enter(S.WAIT)
		S.FIGHT:
			_fight(delta)
		S.LAND:
			if _t > 0.85:
				_enter(S.SHOW)
		S.SHOW:
			if _t > 4.2:
				_drop_fish()
				_shown = 0.0
				_enter(S.READY)
		S.LOST:
			if _t > 1.5:
				_enter(S.READY)
		S.REEL:
			if _t > 0.9:
				_enter(S.READY)
	camera.lead = ((_bob_at if state == S.FIGHT else _to) - player.look.global_position) * Vector3(0.45, 0, 0.45) if state in [S.CAST, S.WAIT, S.BITE, S.FIGHT] else Vector3.ZERO
	_move_rod(delta)
	_move_bobber(delta)
	_move_fish()
	_draw_line()
	_update_rings(delta)
	_sound_reel()


## De frente para quem ergue o peixe, um pouco de lado e acima do chao.
func _eye() -> Vector3:
	var p := _seen(player.look.global_transform * Vector3(0.75, 1.50, 3.9))
	return Vector3(p.x, maxf(p.y, ground.call(p.x, p.z) + 0.7), p.z)


func _prize_at() -> Vector3:
	return _seen(player.look.global_transform * PRIZE)


## O peixe erguido encolhe para dentro da mochila.
func _drop_fish() -> void:
	ui.hide_card()
	unfilm.call()
	landed.emit(_catch.id, _catch.kg)
	var f := _fish_mesh
	_fish_mesh = null
	var tween := f.create_tween()
	tween.tween_property(f, "scale", Vector3.ONE * 0.01, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(f.queue_free)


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
	_flying = minf(1.0, _flying + delta / (0.35 + 0.055 * far))
	var level: float = sea_level.call(_to.x, _to.z)
	var land: float = ground.call(_to.x, _to.z)
	_to.y = maxf(level, land + 0.05)
	_bob_at = _from.lerp(_to, _flying) + Vector3.UP * (0.55 + 0.07 * far) * 4.0 * _flying * (1.0 - _flying)
	if _flying < 1.0:
		return
	if land > level - 0.10:
		_say("A boia precisa cair na água")
		_enter(S.REEL)
		return
	Boat.splash_at(self, _to, true)
	Sfx.play(self, "boia")
	_wave_at(_to)
	_dip = 0.16
	_spot = spots.at(_to)
	if not _spot.is_empty():
		_spot.held = true
		_plan_bite()
	_enter(S.WAIT)


func _plan_bite() -> void:
	_bite_in = randf_range(WAIT_BITE[0], WAIT_BITE[1])
	_nibbles.clear()
	for i in randi_range(2, 4):  # beliscadas de mentira antes da fisgada
		_nibbles.append(randf_range(0.9, _bite_in - 0.5))


func _wait(delta: float) -> void:
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-5.0 * delta))
	if _spot.is_empty():
		return
	for n in _nibbles:
		if _t >= n and _t - delta < n:
			_dip = 0.12
			_jig = 1.0
			Sfx.play(self, "beliscada")
			_wave_at(_bob_at)
	if _t >= _bite_in:
		_enter(S.BITE)


## Segurar puxa e estica a linha; soltar alivia, e o peixe aproveita para se afastar.
func _fight(delta: float) -> void:
	_holding = Input.is_action_pressed("pescar")
	var pull: float = _catch.pull
	_surge -= delta
	_surge_in -= delta
	if _surge_in <= 0.0:  # arrancada: a tensao sobe mais depressa
		_surge = 0.6
		_surge_in = randf_range(2.5, 4.0)
		Boat.splash_at(self, _bob_at, true)
		Sfx.play(self, "boia")
	var hard := 1.7 if _surge > 0.0 else 1.0
	if _holding:
		tension = minf(1.0, tension + (0.24 + 0.14 * pull) * hard * delta)
		_dist -= REEL_SPEED / sqrt(pull) * delta
	else:
		tension = maxf(0.0, tension - 0.9 * delta)
		_dist += (DRIFT + 0.15 * pull) * hard * delta
	_over = _over + delta if tension >= 1.0 else 0.0

	# nada de um lado para o outro, e vem (ou vai) na direcao do personagem
	var me := player.look.global_position
	var way := _way + sin(_t * 1.3) * 0.22 + sin(_t * 3.1) * 0.06 * hard
	var away := Vector3(sin(way), 0, cos(way))
	var go := me + away * _dist
	_bob_at = _bob_at.lerp(Vector3(go.x, _bob_at.y, go.z), 1.0 - exp(-4.0 * delta))
	var level: float = sea_level.call(_bob_at.x, _bob_at.z)
	_dip = lerpf(_dip, 0.08 + 0.10 * tension + 0.03 * sin(_t * 9.0), 1.0 - exp(-8.0 * delta))
	var head := way + sin(_t * (13.0 if _holding else 8.0)) * 0.18
	hooked = Vector4(_bob_at.x, _bob_at.z, head, 0.75 + minf(0.7, _catch.size * 0.006))
	_face(_bob_at - me, delta, 6.0)
	player.look.anim.speed_scale = 1.0
	if _t >= 0.5:
		player.look.play("pescar_puxar", 1.3 if _holding else 0.45, 0.2)
	if fmod(_t, 0.42 if _holding else 0.7) < delta:
		var at := Vector3(_bob_at.x, level, _bob_at.z)
		Boat.splash_at(self, at, false)
		_wave_at(at)

	if _over >= SNAP_TIME:
		_say("A linha arrebentou!")
		Sfx.play(self, "lancamento")
		_enter(S.LOST)
	elif _dist > _start + ESCAPE:
		_say("O peixe fugiu!")
		_enter(S.LOST)
	elif _dist <= LAND_AT or (_dist < _start - 0.8 and ground.call(_bob_at.x, _bob_at.z) > level - 0.14):
		_enter(S.LAND)


func _sound_reel() -> void:
	var on := Music.sfx_level > 0.0 and (state == S.REEL or (state == S.FIGHT and _holding))
	if state != S.FIGHT:
		hooked.w = 0.0
	if on != _reel.playing:
		if on:
			_reel.play(randf() * 1.5)
		else:
			_reel.stop()
	if on:
		_reel.pitch_scale = 1.0 + (0.35 * tension if state == S.FIGHT else 0.15)
		_reel.volume_db = -9.0 + linear_to_db(Music.sfx_level)


# ------------------------------------------------------------------ vara
## Para onde a vara vai em cada momento.
func _rod_goal() -> Dictionary:
	var shoulder := {"pos": Vector3(-0.19, 0.80, 0.15), "pitch": -0.62, "roll": 0.26, "bend": 0.05, "rate": 9.0, "left": 0.0}
	var front := {"pos": Vector3(-0.05, 0.80, 0.19), "pitch": 0.92, "roll": 0.0, "bend": 0.10, "rate": 9.0, "left": 1.0}
	match state:
		S.AWAY, S.RISING, S.SITTING:
			return {"pos": Vector3(-0.18, 0.84, 0.02), "pitch": -0.9, "roll": 0.5, "bend": 0.0, "rate": 9.0, "left": 0.0}
		S.READY:
			return shoulder
		S.CHARGE:
			return {"pos": Vector3(-0.20, 0.98, 0.07), "pitch": -1.18, "roll": 0.30, "bend": 0.08 + 0.02 * sin(_t * 14.0), "rate": 10.0, "left": 0.0}
		S.CAST:
			if _t < 0.10:
				return {"pos": Vector3(-0.20, 1.00, 0.03), "pitch": -1.45, "roll": 0.28, "bend": 0.2, "rate": 22.0, "left": 0.0}
			if _t < 0.42:
				return {"pos": Vector3(-0.09, 0.90, 0.25), "pitch": 1.22, "roll": 0.0, "bend": 0.2, "rate": 20.0, "left": 0.0}
			front.rate = 7.0
		S.WAIT:
			front.pitch += 0.03 * sin(_t * 2.1) + _dip * 0.8
			front.bend += _dip * 2.5
		S.BITE:
			front.pitch = 1.08 + 0.04 * sin(_t * 34.0)
			front.bend = 0.55
			front.rate = 16.0
		S.FIGHT:
			front.pos = Vector3(-0.05, 0.83, 0.18)
			front.pitch = 0.30 + 0.10 * sin(_t * 5.7) if _t > 0.35 else -0.05
			front.roll = 0.16 * sin(_t * 1.7)
			front.bend = 0.3 + 0.65 * tension + (0.07 * sin(_t * 40.0) if tension >= RED else 0.0)
			front.rate = 14.0
		S.LAND:
			return {"pos": Vector3(-0.14, 0.88, 0.15), "pitch": -0.15, "roll": 0.18, "bend": 0.5 * maxf(0.0, 1.0 - _t * 2.5), "rate": 13.0, "left": 1.0 if _t > 0.4 else 0.0}
		S.SHOW:
			shoulder.left = 1.0
			return shoulder
		S.LOST:
			front.pitch = 1.05
			front.left = 0.0 if _t > 0.5 else 1.0
		S.REEL:
			front.pitch = 0.65
			front.bend = 0.25
	return front


func _move_rod(delta: float) -> void:
	_shown = move_toward(_shown, 0.0 if state in [S.AWAY, S.RISING, S.SITTING] else 1.0, delta / 0.28)
	_rod.visible = _shown > 0.0
	_grip.active = _shown > 0.0
	if _shown <= 0.0:
		return
	var goal := _rod_goal()
	var k := 1.0 - exp(-goal.rate * delta)
	var before := _pitch
	_pos = _pos.lerp(goal.pos, k)
	_pitch = lerpf(_pitch, goal.pitch, k)
	_roll = lerpf(_roll, goal.roll, k)
	_left = move_toward(_left, goal.left, delta * 5.0)
	# a ponta tem inercia: verga para tras no arranque e chicoteia quando para
	var whip := -(_pitch - before) / maxf(delta, 0.001) * 0.045
	var dt := minf(delta, 0.033) * 0.5
	for i in 2:
		_bend_v += ((goal.bend + whip - _bend) * 420.0 - _bend_v * 17.0) * dt
		_bend += _bend_v * dt
	_bend = clampf(_bend, -0.6, 1.15)
	_rod.set_blend_shape_value(0, _bend)
	if state == S.FIGHT and _t > 0.5:
		_spin += (13.0 if _holding else -6.0) * delta
	elif state in [S.REEL, S.LOST]:
		_spin += 16.0 * delta
	_crank.rotation.x = _spin


## Quanto o tronco saiu da pose de repouso: a vara acompanha.
func _chest() -> Transform3D:
	var sk := player.look.skeleton
	var i := sk.find_bone("chest")
	return sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()


## Chamado pelo RowGrip depois da animacao: prende a vara ao tronco e diz onde cada mao segura.
func _hold() -> Dictionary:
	var sk := player.look.skeleton
	var moved := _chest()
	var grow := smoothstep(0.0, 1.0, _shown)
	var up := smoothstep(0.0, RAISE, _t) if state == S.SHOW else 0.0      # erguendo o peixe com as duas maos: a vara some
	_rod.transform = Transform3D((Basis(Vector3.BACK, _roll) * Basis(Vector3.RIGHT, _pitch)).scaled(Vector3.ONE * maxf(grow * (1.0 - up), 0.01)), moved * _pos)
	if state == S.SHOW:
		var sk_at := sk.global_transform
		var both := {}
		for hand: String in ["R", "L"]:
			var side := -1.0 if hand == "R" else 1.0
			var low := moved * (_pos if hand == "R" else _fish_hand())
			both[hand] = {"point": sk_at * low.lerp(Vector3(side * 0.36, 1.42, 0.12), up), "axis": sk_at.basis.x.normalized(), "weight": grow, "fingers": sk_at.basis * Vector3(-side * 0.25, 1, 0.15)}
		return both
	var t := _rod.global_transform
	var face := sk.global_transform.basis.orthonormalized()
	var shaft := t.basis.y.normalized()
	var out := {"R": {"point": t.origin, "axis": shaft, "weight": grow, "thumb": true, "fingers": shaft.cross(-face.x)}}
	if _left > 0.0:
		if state in [S.LAND, S.SHOW]:
			out["L"] = {"point": sk.global_transform * (moved * _fish_hand()), "axis": sk.global_transform.basis.z.normalized(), "weight": _left * grow}
		else:
			var c := _crank.global_transform
			out["L"] = {"point": c * KNOB, "axis": -c.basis.x.normalized(), "weight": _left * grow, "thumb": true, "fingers": face.z}
	return out


func _fish_hand() -> Vector3:  # onde a mao esquerda ergue o peixe
	return Vector3(0.25, 1.02 + 0.015 * sin(_t * 9.0), 0.20)


## Um ponto do personagem onde ele esta sendo desenhado (entre dois tiques de fisica).
func _seen(p: Vector3) -> Vector3:
	var look := player.look
	return look.get_global_transform_interpolated() * (look.global_transform.affine_inverse() * p)


# ------------------------------------------------------------------ boia, peixe e linha
func _tip() -> Vector3:
	return _seen(_rod.global_transform * TIP.lerp(TIP_BENT, _bend))


func _move_bobber(delta: float) -> void:
	var was := _bob.visible
	_bob.visible = _shown > 0.5 and state not in [S.LAND, S.SHOW]
	if not _bob.visible:
		return
	var tip := _tip()
	var hang := tip + Vector3.DOWN * DANGLE
	if not _thrown and (not was or _bob_at.distance_to(tip) > 2.0):
		_bob_at = hang
		_bob_v = Vector3.ZERO
	var tilt := Vector3.UP
	if not _thrown:  # pendulo na ponta da vara
		var dt := clampf(delta, 0.001, 0.033)
		_bob_v = (_bob_v + Vector3.DOWN * 9.0 * dt) * exp(-1.8 * dt)
		var next := _bob_at + _bob_v * dt
		if next.distance_to(tip) > DANGLE:
			next = tip + (next - tip).normalized() * DANGLE
		_bob_v = ((next - _bob_at) / dt).limit_length(9.0)
		_bob_at = next
		if tip.distance_to(_bob_at) > 0.02:
			tilt = (tip - _bob_at).normalized()
	elif state == S.CAST:
		tilt = Vector3(sin(_flying * 14.0), cos(_flying * 14.0), 0.3).normalized()
	elif state in [S.REEL, S.LOST]:  # volta deslizando na agua e sobe para a ponta
		var k := smoothstep(0.0, 1.0, _t / 0.85)
		_bob_at = _from.lerp(hang, k)
		var low := maxf(sea_level.call(_bob_at.x, _bob_at.z), ground.call(_bob_at.x, _bob_at.z) + 0.05)
		_bob_at.y = lerpf(low, hang.y, smoothstep(0.45, 1.0, k))
		if k >= 1.0:
			_thrown = false
			_bob_v = Vector3.ZERO
	else:
		_jig = maxf(0.0, _jig - delta * 2.2)
		_bob_at.y = sea_level.call(_bob_at.x, _bob_at.z) - _dip + 0.02 * sin(_t * 2.6) + 0.03 * _jig * sin(_t * 41.0)
		var pull := Vector3(tip.x - _bob_at.x, 0, tip.z - _bob_at.z).normalized()
		var shake := Vector3(sin(_t * 37.0), 0, cos(_t * 29.0)) * 0.55 * _jig
		tilt = (Vector3.UP + pull * (0.5 if state == S.FIGHT else 0.10) + Vector3(sin(_t * 1.7), 0, cos(_t * 1.3)) * 0.14 + shake).normalized()
	_bob.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, tilt)), _bob_at)


func _move_fish() -> void:
	if not _fish_mesh:
		return
	var hand := _seen(player.look.skeleton.global_transform * (_chest() * _fish_hand()))
	var face := player.look.get_global_transform_interpolated().basis.orthonormalized()
	# pendurado: cabeca para cima, um lado virado para a frente, balancando
	var swing := (0.28 * exp(-_t * 0.9) if state == S.SHOW else 0.2) * sin(_t * 8.0)
	var hung := face * Basis(Vector3.BACK, swing) * Basis(Vector3.UP, 0.12 * sin(_t * 3.0))
	if state == S.LAND:
		var k := clampf(_t / 0.8, 0.0, 1.0)
		var arc := func(u: float) -> Vector3: return _from.lerp(hand, u) + Vector3.UP * 4.4 * u * (1.0 - u)
		var p: Vector3 = arc.call(k)
		var dir: Vector3 = (arc.call(k + 0.03) - p).normalized()
		var turn := swim_basis(dir).get_rotation_quaternion().slerp(hung.get_rotation_quaternion(), smoothstep(0.55, 1.0, k))
		_fish_mesh.global_transform = Transform3D(Basis(turn), p)
	else:       # da mao para cima da cabeca, deitado de lado para a camera, passando um pouco e assentando
		var k := clampf(_t / RAISE, 0.0, 1.0)
		var over := 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)
		var lying := face * swim_basis(Vector3(-1, 0.06 + 0.04 * sin(_t * 2.2), 0).normalized())
		var turn := hung.get_rotation_quaternion().slerp(lying.get_rotation_quaternion(), smoothstep(0.0, 0.8, k))
		var size := lerpf(1.0, lerpf(1.15, 1.55, _catch.get("big", 0.4)), k)
		var middle := _fish_mesh.get_aabb().get_center()
		_fish_mesh.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * size), hand.lerp(_prize_at() + Vector3.UP * 0.012 * sin(_t * 2.4), over)) * Transform3D(Basis.IDENTITY, -middle * k)
	_fish_mesh.set_blend_shape_value(0, sin(_t * 24.0) * (0.9 if state == S.LAND else 0.12 + 0.6 * maxf(0.0, sin(_t * 2.6) - 0.5)))


func _draw_line() -> void:
	var im: ImmediateMesh = _line.mesh
	im.clear_surfaces()
	if _shown < 0.5 or state == S.SHOW:
		return
	var a := _tip()
	var b := _fish_mesh.global_position if _fish_mesh else _bob_at + _bob.global_basis.y * 0.10
	# frouxa: barriga para baixo (deita na agua perto da boia) e para o lado, com o vento; puxando, estica reta
	var slack := 0.0
	match state:
		S.WAIT: slack = clampf(1.0 - _dip * 5.0, 0.0, 1.0)
		S.BITE: slack = 0.15
		S.FIGHT: slack = 0.05 if _holding else 0.65 * (1.0 - tension)
		S.REEL, S.LOST: slack = 0.35
	var flying := state == S.CAST and _thrown
	# a cor avisa: clara, laranja, vermelha
	var tight := tension if state == S.FIGHT else 0.0
	var color := Color("#e9dfc4").lerp(Color("#ffa531"), smoothstep(0.35, 0.65, tight))
	_line_mat.albedo_color = color.lerp(Color("#f0291c"), smoothstep(RED - 0.07, RED, tight))
	var thick := 1.0 + 1.1 * smoothstep(0.4, RED, tight)
	var eye := camera.global_position
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run := flat.length()
	var side := Vector3(-flat.y, 0, flat.x).normalized() if run > 0.01 else Vector3.ZERO
	var gust := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.0007)
	for i in 29:
		var k := i / 28.0
		var hump := 4.0 * k * (1.0 - k)
		var p := a.lerp(b, k)
		if flying:
			p += Vector3.UP * 0.10 * a.distance_to(b) * hump
		else:
			p += Vector3.DOWN * slack * (0.18 * run + 0.3) * hump + side * slack * 0.07 * run * sin(PI * k) * gust
			if _thrown and k > 0.0:  # a parte que encosta na agua fica por cima dela
				p.y = maxf(p.y, maxf(sea_level.call(p.x, p.z), ground.call(p.x, p.z) + 0.02) + 0.01)
		var wide := (b - a).cross(eye - p).normalized() * 0.0007 * thick * maxf(6.0, eye.distance_to(p))
		im.surface_add_vertex(p - wide)
		im.surface_add_vertex(p + wide)
	im.surface_end()


func _wave_at(p: Vector3) -> void:
	_ripple_n = 1 - _ripple_n
	_ripple[_ripple_n] = 0.0
	_ripple_at[_ripple_n] = Vector2(p.x, p.z)


func _update_rings(delta: float) -> void:
	rings[0] = Vector4.ZERO
	if state in [S.READY, S.CHARGE]:  # mira: onde a boia vai cair
		var full := 1.0 if state == S.CHARGE else 0.7
		rings[0] = Vector4(_target.x, _target.z, 0.24 + 0.03 * sin(_t * (12.0 if state == S.CHARGE else 4.0)), full)
	elif state in [S.WAIT, S.BITE, S.FIGHT]:
		rings[0] = Vector4(_bob_at.x, _bob_at.z, 0.10, 0.55)
	for i in 2:
		_ripple[i] += delta
		rings[i + 1] = Vector4(_ripple_at[i].x, _ripple_at[i].y, 0.10 + 0.55 * _ripple[i], maxf(0.0, 1.0 - _ripple[i] / 1.1))
