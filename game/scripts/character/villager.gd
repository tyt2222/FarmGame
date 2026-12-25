class_name Villager
extends Node3D
## Um morador na ilha: anda pelo caminho que o Villagers da e faz o que o lugar pede.

const TOOLS := ["martelar", "mexer", "costurar", "rodo", "pescar"]     # trabalhos feitos com as maos (RowGrip), por cima da animacao parada
const SWEEP := 2.1          # ritmo do rodo (rad/s)
const PACE := 1.25          # m/s
const HURRY := 2.4          # mais depressa que isto, corre
const FAR := 45.0           # mais longe que isto da camera, a animacao para
const CELL := 0.25          # de um ponto do caminho ao outro

var crowd: Villagers
var id := ""
var look := ModularCharacter.new()
var spot := {}              # o lugar onde esta ou para onde vai (Villagers.spot)
var from := {}              # de onde saiu
var legs: Array = []        # trechos do caminho: {way: pontos, home: casa em que e por dentro, ou ""}
var leg := 0
var path := PackedVector3Array()      # o trecho de agora
var s := 0.0                # quanto ja andou dele (m)
var walking := false
var seated := false
var pace := PACE
var tall := 1.0
var heed: Node3D            # conversando com esta pessoa: para de andar e olha para ela
var leash := 0.0           # guiando o jogador: para e espera quando ele fica mais longe que isto
var _body := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _grip := RowGrip.new()
var _tools := {}            # trabalho -> objeto na mao
var _knock := AudioStreamPlayer3D.new()
var _t := 0.0
var _act := ""
var _stuck := 0.0
var _opened := false
var _waiting := false       # parado ate o jogador chegar perto
var aside := false              # fora da cena especial de outra pessoa (HeartScenes): nao aparece


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(look)
	look.apply_config(Residents.ALL[id])
	tall = float(look.shape.altura)
	_t = float(id.hash() % 100) * 0.1
	_grip.grips = _hands
	_grip.body = _bend
	_grip.active = false
	look.skeleton.add_child(_grip)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.4
	_shape.shape = cap
	_shape.position.y = 0.7
	_body.add_child(_shape)
	_body.sync_to_physics = false
	_body.collision_layer = Villagers.LAYER
	_body.collision_mask = 0
	add_child(_body)


## Ja esta la (o jogo comecou ou a hora pulou; came: chegou andando).
func settle(at: Dictionary, came := false) -> void:
	spot = at
	from = {}
	walking = false
	_opened = false
	_use("")
	_place(spot.pos, spot.yaw, 0.0 if came else 1.0)
	seated = false
	if spot.has("seat"):
		_sit()


## Sai andando; already: quanto do caminho ja ficou para tras.
func go(to: Dictionary, route: Array, already := 0.0) -> void:
	from = spot
	spot = to
	legs = route
	leg = 0
	s = already
	path = legs[0].way
	while s > length() and leg < legs.size() - 1:
		s -= length()
		leg += 1
		path = legs[leg].way
	walking = true
	_opened = false
	if already > 0.0:
		seated = false
		_place(_along(s), _heading(), 1.0)


## O ponto em que esta, para mudar de rumo no meio do caminho.
func here() -> Dictionary:
	if not walking or leg == 0 and s <= 0.0:
		return spot if not walking else from
	var home: String = legs[leg].home
	var at := {"key": "", "pos": position, "stem": [position], "door": "", "home": "", "inside": false, "work": null, "hidden": false}
	if home != "":
		at.merge({"stem": from.stem if from.get("home", "") == home else spot.stem, "door": home, "home": home, "inside": true}, true)
	return at


func length() -> float:
	return (path.size() - 1) * CELL


func _along(d: float) -> Vector3:
	var k := clampf(d / CELL, 0.0, path.size() - 1.0)
	var i := mini(int(k), path.size() - 2)
	return path[i].lerp(path[i + 1], k - i)


func _heading() -> float:
	var d := _along(s + 0.35) - _along(s - 0.15)
	return atan2(d.x, d.z)


func _place(p: Vector3, yaw: float, turn: float) -> void:
	position = p
	look.rotation.y = lerp_angle(look.rotation.y, yaw, turn)


## Aparece? Dentro de casa, so para quem esta na mesma sala.
func shown() -> bool:
	if aside or spot.hidden and not walking or spot.work and not walking:
		return false
	return crowd.world.houses.inside == (legs[leg].home if walking else spot.home if spot.inside else "")


## Direto no assento, sem deslizar ate ele.
func _sit() -> void:
	seated = true
	position = Seats.hips(spot.seat.top, tall)
	look.rotation.y = spot.seat.yaw
	look.play(spot.seat.pose, 1.0, 0.0)


func _process(delta: float) -> void:
	if spot.is_empty():
		return
	var seen := shown()
	visible = seen
	_shape.disabled = not seen or _stuck > 3.0
	var away := position.distance_to(crowd.world.player.global_position)
	look.process_mode = PROCESS_MODE_INHERIT if seen and away < FAR else PROCESS_MODE_DISABLED
	_t += delta
	if walking:
		_walk(delta)
	elif seen:
		_stay(delta)


func _walk(delta: float) -> void:
	_use("")
	if seated:
		seated = false
		look.play("andar", pace / 1.12 / tall, 0.0)
	if heed:
		_look_at(heed, delta)
		look.play("parado")
		return
	var indoors: String = legs[leg].home
	if s <= 0.0 and visible:      # sai pela porta, ou acabou de entrar por ela
		if indoors == "" and from.get("door", "") != "":
			crowd.world.houses.let_through(from.door)
		elif indoors != "" and leg > 0:
			crowd.world.houses.let_through(indoors)
	# o jogador no caminho: espera um pouco e depois passa por ele
	var to: Vector3 = crowd.world.player.global_position - position
	var close := Vector2(to.x, to.z).length()
	if visible and close < 0.85 and absf(to.y) < 1.0 and to.dot(_along(s + 0.5) - position) > 0.0:
		_stuck += delta
		if _stuck < 3.0:
			look.play("parado")
			return
	elif close > 1.1:
		_stuck = 0.0
	_waiting = leash > 0.0 and close > leash * (0.6 if _waiting else 1.0)
	if _waiting:
		look.rotation.y = lerp_angle(look.rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))
		look.play("parado")
		return
	s += pace * delta
	var left := length() - s
	var ahead: String = "" if leg == legs.size() - 1 else spot.door if indoors == "" else indoors
	if left < 1.1 and ahead != "" and not _opened:
		_opened = true
		if visible:
			crowd.world.houses.let_through(ahead)
	if left <= 0.0:
		if leg < legs.size() - 1:
			leg += 1
			s = 0.0
			path = legs[leg].way
			_opened = false
			_place(path[0], _heading(), 1.0)
			return
		_stuck = 0.0
		settle(spot, true)
		crowd.start_work(self)
		return
	_place(_along(s), _heading(), 1.0 - exp(-9.0 * delta))
	if pace > HURRY:
		look.play("correr", pace / 3.0 / tall)
	else:
		look.play("andar", pace / 1.12 / tall)


func _stay(delta: float) -> void:
	var yaw: float = spot.yaw
	if spot.has("seat"):
		look.play(spot.seat.pose)
		return
	if spot.act in TOOLS:
		look.play("pescar_espera" if spot.act in ["pescar", "martelar", "rodo"] else "parado")
		look.rotation.y = lerp_angle(look.rotation.y, yaw, 1.0 - exp(-6.0 * delta))
		_use(spot.act if absf(angle_difference(look.rotation.y, yaw)) < 0.4 else "")
		return
	_use("")
	if heed:
		_look_at(heed, delta)
	else:
		look.rotation.y = lerp_angle(look.rotation.y, yaw, 1.0 - exp(-6.0 * delta))
	look.play(str(spot.act))


func _look_at(who: Node3D, delta: float) -> void:
	var to := who.global_position - global_position
	look.rotation.y = lerp_angle(look.rotation.y, atan2(to.x, to.z), 1.0 - exp(-7.0 * delta))


# ------------------------------------------------------------------ trabalho com as maos
func _use(act: String) -> void:
	if act == _act:
		return
	_act = act
	_grip.active = act != ""
	if act != "" and not _tools.has(act):
		_tools[act] = _make_tool(act)
		add_child(_tools[act])
	for k: String in _tools:
		(_tools[k] as Node3D).visible = k == act


func _make_tool(act: String) -> Node3D:
	var root := Node3D.new()
	root.top_level = true
	match act:
		"martelar":
			var c: Carpenter = crowd.world.shipyard.carpenter
			var m := MeshInstance3D.new()
			m.mesh = c.hammer
			m.material_override = c.hammer_mat
			root.add_child(m)
			if id == "Ross Barlow":
				_sawhorse(root)
			var r := AudioStreamRandomizer.new()
			for i in 3:
				r.add_stream(-1, load("res://assets/sfx/martelo%d.ogg" % i))
			r.random_pitch = 1.08
			_knock.stream = r
			_knock.pitch_scale = 1.5 if id == "Otto Brandt" else 1.0    # ferro soa mais agudo que madeira
			_knock.unit_size = 3.0
			_knock.max_distance = 28.0
			add_child(_knock)
		"mexer":
			_stick(root, Vector3(0, 0, 0), Vector3(0.03, 0.56, 0.03), Color("#a9744a"))
		"rodo":
			_stick(root, Vector3(0, 0.5, 0), Vector3(0.036, 1.0, 0.036), Color("#a9744a"))
			_stick(root, Vector3.ZERO, Vector3(0.40, 0.07, 0.06), Color("#7a5232"))
		"pescar":
			var rod := Fishing.make_part("vara")
			rod.name = "vara"
			var crank := Fishing.make_part("manivela")
			crank.position = Fishing.CRANK
			rod.add_child(crank)
			rod.set_blend_shape_value(0, 0.10)
			root.add_child(rod)
			var bob := Fishing.make_part("boia")
			bob.name = "boia"
			root.add_child(bob)
			_stick(root, Vector3.ZERO, Vector3(0.006, 1.0, 0.006), Color("#e8e2d0"))
			root.get_child(2).name = "linha"
	return root


## O cavalete com a tabua que ele conserta: vem e vai com o martelo. O tampo fica onde o martelo bate.
func _sawhorse(root: Node3D) -> void:
	var stand := Node3D.new()
	stand.top_level = true
	root.add_child(stand)
	stand.global_transform = Transform3D(Basis(Vector3.UP, spot.yaw), position + Basis(Vector3.UP, spot.yaw) * Vector3(-0.08, 0, 0.74))
	_stick(stand, Vector3(0, 0.765, 0), Vector3(1.10, 0.05, 0.20), Color("#c08a55"))
	for side: float in [-0.34, 0.34]:
		_stick(stand, Vector3(side, 0.70, 0), Vector3(0.09, 0.08, 0.26), Color("#7a5232"))
		for lean: float in [-1.0, 1.0]:
			_stick(stand, Vector3(side, 0.335, 0.13 * lean), Vector3(0.065, 0.70, 0.055), Color("#8a5f3a"))
			(stand.get_child(-1) as Node3D).rotation.x = -0.20 * lean


func _stick(root: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	m.material_override = mat
	m.position = at
	root.add_child(m)


## Do corpo (altura 1, frente em +Z) para o mundo.
func _p(v: Vector3) -> Vector3:
	return look.global_transform * (v * tall)


func _hands() -> Dictionary:
	if _act == "":
		return {}
	var b := look.global_transform.basis.orthonormalized()
	var tool: Node3D = _tools[_act]
	match _act:
		"mexer":
			var a := _t * 3.6
			var g := _p(Vector3(-0.10 + 0.05 * cos(a), 0.80, 0.27 + 0.04 * sin(a)))
			var axis := (b * Vector3(0.25 * cos(a), 1.0, -0.3)).normalized()
			tool.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), g - axis * 0.21)
			return {"R": {"point": g, "axis": axis, "shrug": 0.04, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": b.z}, "L": {"point": _p(Vector3(0.17, 0.72, 0.24)), "axis": b.x, "fingers": b.z}}
		"costurar":     # uma mao segura o pano, a outra puxa a linha
			var pull := 0.5 - 0.5 * cos(_t * 3.0)
			return {"R": {"point": _p(Vector3(-0.06 - 0.08 * pull, 0.74 + 0.07 * pull, 0.25)), "axis": (b * Vector3(0.7, 1, 0)).normalized(), "shrug": 0.06, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": b.z},
				"L": {"point": _p(Vector3(0.10, 0.72, 0.25)), "axis": (b * Vector3(-0.7, 1, 0)).normalized(), "shrug": 0.06, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": b.z}}
		"rodo":
			# a esquerda em cima, diante do peito; a direita mais embaixo, do lado dela. Empurra rente ao chao e volta erguido
			var k := sin(_t * SWEEP)
			var foot := _p(Vector3(-0.38, 0.0, 0.47 + 0.15 * k)) + Vector3.UP * (0.035 + 0.05 * maxf(0.0, -cos(_t * SWEEP)))
			var top := _p(Vector3(-0.02, 0.84, 0.295 + 0.015 * k))
			var up := (top - foot).normalized()
			var x := up.cross(-b.z).normalized()
			tool.global_transform = Transform3D(Basis(x, up, x.cross(up)).scaled_local(Vector3.ONE * tall), foot)
			(tool.get_child(1) as Node3D).global_basis = b.scaled_local(Vector3.ONE * tall)      # a travessa assenta no chao
			var hold := {"axis": up, "shrug": 0.04, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": b.z}
			return {"L": hold.merged({"point": top}), "R": hold.merged({"point": top - up * 0.155 * tall})}
		"martelar":
			return {"R": _swing_hammer(tool, b)}
		"pescar":
			var rod: Node3D = tool.get_node("vara")
			rod.global_transform = Transform3D(b * Basis(Vector3.RIGHT, 0.70 + 0.03 * sin(_t * 2.1)), _p(Vector3(-0.12, 0.77, 0.24 + 0.05 * float(look.shape.robusto)))).scaled_local(Vector3.ONE * tall)
			var tip := rod.global_transform * Fishing.TIP.lerp(Fishing.TIP_BENT, 0.10)
			var bob: Vector3 = tip + b.z * 1.5
			bob.y = crowd.world._sea_level(bob.x, bob.z) + 0.02
			(tool.get_node("boia") as Node3D).global_position = bob
			var d := tip - bob
			(tool.get_node("linha") as Node3D).global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (tip + bob) * 0.5)
			var shaft := rod.global_transform.basis.y.normalized()
			var c := rod.global_transform * Transform3D(Basis.IDENTITY, Fishing.CRANK)
			return {"R": {"point": rod.global_position, "axis": shaft, "shrug": 0.09, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": shaft.cross(-b.x)},
				"L": {"point": c * Fishing.KNOB, "axis": -c.basis.x.normalized(), "shrug": 0.09, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": b.z}}
	return {}


## Ponto da martelada: uma serie e uma pausa para olhar a peca.
func _beat(t: float) -> float:
	return fposmod(t, 1.0) if fposmod(t, 15.0) < 8.0 else 0.0


## O tronco acompanha as maos (RowGrip.body).
func _bend() -> Dictionary:
	match _act:
		"martelar":
			return Carpenter.swing_bend(Carpenter.lift_at(_beat(_t)))
		"rodo":
			var k := sin(_t * SWEEP)
			return {"spine": Vector2(4.0 + 1.5 * k, 4.0 + 2.5 * k), "chest": Vector2(5.0 + 1.5 * k, 4.0 + 2.5 * k), "head": Vector2(3.0, -14.0 - 3.0 * k)}
	return {}


## A martelada do carpinteiro, numa bigorna (ou tabua) na altura da cintura.
func _swing_hammer(tool: Node3D, b: Basis) -> Dictionary:
	var before := _beat(_t - get_process_delta_time())
	var t := _beat(_t)
	if before < Carpenter.HIT and t >= Carpenter.HIT and Music.sfx_level > 0.0:
		_knock.volume_db = -8.0 + linear_to_db(Music.sfx_level)
		_knock.play()
	var sk := look.skeleton
	var up := sk.find_bone("upperarm.R")
	if up < 0:
		up = sk.find_bone("upperarm_R")
	var rest := func(i: int) -> Vector3: return sk.get_bone_global_rest(i).origin
	var arm_length: float = (0.9 * (rest.call(up).distance_to(rest.call(up + 1)) + rest.call(up + 1).distance_to(rest.call(up + 2))) + RowGrip.PALM) * tall
	var shoulder: Vector3 = _p(rest.call(up))
	var low := asin(clampf((position.y + 0.90 - Carpenter.REACH * sin(Carpenter.TILT) - shoulder.y) / (arm_length * Carpenter.BENT), -0.95, 0.4))
	var p := Carpenter.swing_pose(Carpenter.lift_at(t), shoulder, b, low, arm_length)
	tool.global_transform = Carpenter.hammer_at(p)
	return Carpenter.hammer_grip(p)
