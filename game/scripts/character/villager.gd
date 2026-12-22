class_name Villager
extends Node3D
## Um morador na ilha: anda pelo caminho que o Villagers da, faz o que o lugar pede e cumprimenta quem chega perto.

const TOOLS := ["martelar", "mexer", "costurar", "rodo", "pescar"]     # trabalhos feitos com as maos (RowGrip), por cima da animacao parada
const PACE := 1.25          # m/s
const NEAR := 2.3           # cumprimenta daqui
const FAR := 45.0           # mais longe que isto da camera, a animacao para
const CELL := 0.25          # de um ponto do caminho ao outro
const SIT := 0.7            # tempo para sentar ou levantar

var crowd: Villagers
var id := ""
var look := ModularCharacter.new()
var spot := {}              # o lugar onde esta ou para onde vai (Villagers.spot)
var from := {}              # de onde saiu
var path := PackedVector3Array()
var s := 0.0                # quanto ja andou do caminho (m)
var walking := false
var sitting := 0.0          # 0 de pe na frente do assento, 1 sentado
var pace := PACE
var tall := 1.0
var _body := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _grip := RowGrip.new()
var _tools := {}            # trabalho -> objeto na mao
var _knock := AudioStreamPlayer3D.new()
var _t := 0.0
var _act := ""
var _greeting := 0.0        # tempo que falta do aceno
var _met := false
var _stuck := 0.0
var _opened := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(look)
	look.apply_config(Residents.ALL[id])
	tall = float(look.shape.altura)
	_t = float(id.hash() % 100) * 0.1
	_grip.grips = _hands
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


## Ja esta la (o jogo comecou, a hora pulou ou chegou andando).
func settle(at: Dictionary) -> void:
	spot = at
	from = {}
	walking = false
	_opened = false
	_met = false
	_greeting = 0.0
	_use("")
	sitting = 1.0 if spot.has("seat") and spot.inside else sitting if spot.has("seat") else 0.0
	_place(spot.pos, spot.yaw, 1.0)


## Sai andando; already: quanto do caminho ja ficou para tras.
func go(to: Dictionary, way: PackedVector3Array, already := 0.0) -> void:
	from = spot
	spot = to
	path = way
	s = already
	walking = true
	_opened = false
	_met = false
	_greeting = 0.0
	if already > 0.0:
		sitting = 0.0
		_place(_along(s), _heading(), 1.0)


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
	if spot.hidden and not walking or spot.work and not walking:
		return false
	return crowd.world.houses.inside == (spot.home if spot.inside and not walking else "")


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
		_stay(delta, away)


func _walk(delta: float) -> void:
	_use("")
	if sitting > 0.0:      # levanta antes de sair
		sitting = maxf(0.0, sitting - delta / SIT)
		look.play("parado")
		position = from.pos.lerp(from.seat, smoothstep(0.0, 1.0, sitting))
		return
	if s <= 0.0 and from.get("door", "") != "" and shown():
		crowd.world.houses.let_through(from.door)
	# o jogador no caminho: espera um pouco e depois passa por ele
	var to: Vector3 = crowd.world.player.global_position - position
	var close := Vector2(to.x, to.z).length()
	if visible and close < 0.85 and absf(to.y) < 1.0 and to.dot(_along(s + 0.5) - position) > 0.0:
		_stuck += delta
		if _stuck < 3.0:
			look.play("parado")
			look.rotation.y = lerp_angle(look.rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))
			return
	elif close > 1.1:
		_stuck = 0.0
	s += pace * delta
	var left := length() - s
	if left < 1.1 and spot.door != "" and not _opened:
		_opened = true
		if visible:
			crowd.world.houses.let_through(spot.door)
	if left <= 0.0:
		_stuck = 0.0
		var yaw := look.rotation.y
		settle(spot)
		if not spot.inside:
			look.rotation.y = yaw
		crowd.start_work(self)
		return
	_place(_along(s), _heading(), 1.0 - exp(-9.0 * delta))
	look.play("andar", pace / 1.12 / tall)


func _stay(delta: float, away: float) -> void:
	var yaw: float = spot.yaw
	if spot.has("seat"):
		if sitting < 1.0 and absf(angle_difference(look.rotation.y, yaw)) < 0.3:
			sitting = minf(1.0, sitting + delta / SIT)
		position = (spot.pos as Vector3).lerp(spot.seat, smoothstep(0.0, 1.0, sitting))
		look.play("sentado" if sitting > 0.0 else "parado")
		look.rotation.y = lerp_angle(look.rotation.y, yaw, 1.0 - exp(-6.0 * delta))
		return
	if spot.act in TOOLS:
		look.play("pescar_espera" if spot.act == "pescar" else "parado")
		look.rotation.y = lerp_angle(look.rotation.y, yaw, 1.0 - exp(-6.0 * delta))
		_use(spot.act if absf(angle_difference(look.rotation.y, yaw)) < 0.4 else "")
		return
	_use("")
	_greeting -= delta
	if away < NEAR and not _met:
		_met = true
		_greeting = 2.4
	elif away > NEAR + 1.0:
		_met = false
	if _met:
		var to: Vector3 = crowd.world.player.global_position - position
		yaw = atan2(to.x, to.z)
	look.rotation.y = lerp_angle(look.rotation.y, yaw, 1.0 - exp(-6.0 * delta))
	look.play("acenar" if _greeting > 0.0 else "parado" if _met else str(spot.act))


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
			_stick(root, Vector3(0, 0, 0), Vector3(0.036, 1.30, 0.036), Color("#a9744a"))
			_stick(root, Vector3(0, -0.63, 0), Vector3(0.44, 0.07, 0.06), Color("#7a5232"))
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
			var g := _p(Vector3(-0.10 + 0.05 * cos(a), 0.72, 0.31 + 0.04 * sin(a)))
			var axis := (b * Vector3(0.25 * cos(a), 1.0, -0.6)).normalized()
			tool.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), g - axis * 0.17)
			return {"R": {"point": g, "axis": axis}, "L": {"point": _p(Vector3(0.17, 0.68, 0.28)), "axis": b.x, "fingers": b.z}}
		"costurar":     # uma mao segura o pano, a outra puxa a linha
			var pull := 0.5 - 0.5 * cos(_t * 3.0)
			return {"R": {"point": _p(Vector3(-0.05 - 0.10 * pull, 0.68 + 0.09 * pull, 0.29)), "axis": b.x, "fingers": b.z},
				"L": {"point": _p(Vector3(0.08, 0.66, 0.29)), "axis": b.x, "fingers": b.z}}
		"rodo":
			var k := sin(_t * 2.1)
			var foot := _p(Vector3(-0.02, 0.0, 0.62 + 0.17 * k)) + Vector3.UP * 0.03
			var top := _p(Vector3(-0.10, 0.98, 0.13 + 0.05 * k))
			var up := (top - foot).normalized()
			var x := up.cross(-b.z).normalized()
			tool.global_transform = Transform3D(Basis(x, up, x.cross(up)), foot + up * 0.66)
			return {"R": {"point": foot + up * 1.02 * tall, "axis": up}, "L": {"point": foot + up * 0.74 * tall, "axis": up}}
		"martelar":
			return {"R": _swing_hammer(tool, b)}
		"pescar":
			var rod: Node3D = tool.get_node("vara")
			rod.global_transform = Transform3D(b * Basis(Vector3.RIGHT, 0.92 + 0.03 * sin(_t * 2.1)), _p(Vector3(-0.05, 0.80, 0.19))).scaled_local(Vector3.ONE * tall)
			var tip := rod.global_transform * Fishing.TIP.lerp(Fishing.TIP_BENT, 0.10)
			var bob: Vector3 = tip + b.z * 1.5
			bob.y = crowd.world._sea_level(bob.x, bob.z) + 0.02
			(tool.get_node("boia") as Node3D).global_position = bob
			var d := tip - bob
			(tool.get_node("linha") as Node3D).global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (tip + bob) * 0.5)
			var shaft := rod.global_transform.basis.y.normalized()
			var c := rod.global_transform * Transform3D(Basis.IDENTITY, Fishing.CRANK)
			return {"R": {"point": rod.global_position, "axis": shaft, "thumb": true, "fingers": shaft.cross(-b.x)},
				"L": {"point": c * Fishing.KNOB, "axis": -c.basis.x.normalized(), "thumb": true, "fingers": b.z}}
	return {}


## A martelada do carpinteiro, numa bigorna (ou tabua) na altura da cintura.
func _swing_hammer(tool: Node3D, b: Basis) -> Dictionary:
	var before := fposmod(_t - get_process_delta_time(), 1.0)
	var t := fposmod(_t, 1.0)
	if before < 0.82 and t >= 0.82 and Music.sfx_level > 0.0:
		_knock.volume_db = -8.0 + linear_to_db(Music.sfx_level)
		_knock.play()
	var lift := 0.08
	if t < 0.5:
		lift = lerpf(0.08, 1.0, smoothstep(0.0, 0.5, t))
	elif t < 0.62:
		lift = 1.0
	elif t < 0.82:
		lift = 1.0 - pow((t - 0.62) / 0.20, 2.2)
	var sk := look.skeleton
	var up := sk.find_bone("upperarm.R")
	if up < 0:
		up = sk.find_bone("upperarm_R")
	var rest := func(i: int) -> Vector3: return sk.get_bone_global_rest(i).origin
	var arm_length: float = (0.9 * (rest.call(up).distance_to(rest.call(up + 1)) + rest.call(up + 1).distance_to(rest.call(up + 2))) + RowGrip.PALM) * tall
	var shoulder: Vector3 = _p(rest.call(up))
	var low := asin(clampf((position.y + 0.90 - shoulder.y) / arm_length, -0.95, 0.4))
	var a := lerpf(low, deg_to_rad(70.0), lift)
	var h := lerpf(0.0, deg_to_rad(150.0), pow(lift, 0.8))
	var arm := b.z * cos(a) + Vector3.UP * sin(a)
	var handle := b.z * cos(h) + Vector3.UP * sin(h)
	var down := b.z * sin(h) - Vector3.UP * cos(h)
	var grip := shoulder + arm * arm_length
	var z := -handle
	tool.global_transform = Transform3D(Basis(down.cross(z).normalized(), down, z), grip)
	return {"point": grip, "axis": handle, "fingers": arm}
