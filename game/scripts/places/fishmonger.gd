class_name Fishmonger
extends Node3D
## A peixeira, no balcao de dentro da loja dela: raspa as escamas do peixe na tabua, corta a cabeca e empurra o peixe limpo para a bacia;
## depois descansa apoiada no balcao e recomeca. Tudo no espaco da banca (stall): balcao em -Z, freguesia em +Z.

const TOP := 0.72
const STAND := Vector3(-0.12, 0, -0.93)    # de pe atras do balcao
const BOARD := Vector3(-0.15, TOP + 0.037, -0.38)
const CRATE := Vector3(0.38, TOP + 0.09, -0.36)
const BASIN := Vector3(-0.66, TOP + 0.075, -0.36)
const LEAN := 5.0                          # graus para a frente, debrucada no balcao
const BLADE := 0.20                        # do punho ao meio da lamina
## fases: nome e duracao (s)
const STEPS := [["raspar", 3.0], ["cortar", 1.2], ["empurrar", 1.1], ["descanso", 2.2]]
const STROKES := 7
const CHOPS := 2

var stall := Transform3D.IDENTITY
var knife: Mesh
var knife_mat: Material
var fish_mesh: Mesh
var fish_mat: Material
var look: ModularCharacter
var listening := false    # conversando: acaba o peixe e fica apoiada no balcao
var on := false           # no expediente; so aparece para quem esta na loja (show_shop)
var _knife := MeshInstance3D.new()
var _fish := MeshInstance3D.new()
var _grip := RowGrip.new()
var _sound := AudioStreamPlayer3D.new()
var _streams := {}
var _step := 0
var _t := 0.0
var _hands := {}
var _length := 0.42
var _was := []            # onde a faca e a mao esquerda estavam quando a fase comecou: passam de uma a outra sem pular
var _now := []
var _mix := 1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	look = ModularCharacter.new()
	add_child(look)
	look.apply_config(Residents.ALL["Lorraine Pike"])
	look.play("parado")
	look.transform = stall * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(LEAN)), STAND)
	_knife.mesh = knife
	_knife.material_override = knife_mat
	add_child(_knife)
	_fish.mesh = fish_mesh
	_fish.material_override = fish_mat
	_length = fish_mesh.get_aabb().size.y
	add_child(_fish)
	_grip.grips = func() -> Dictionary: return _hands
	look.skeleton.add_child(_grip)
	for kind: String in {"escama": 2, "corte": 2}:
		var r := AudioStreamRandomizer.new()
		for i in 2:
			r.add_stream(-1, load("res://assets/sfx/%s%d.ogg" % [kind, i]))
		r.random_pitch = 1.1
		_streams[kind] = r
	_sound.unit_size = 3.0
	_sound.max_distance = 30.0
	add_child(_sound)
	var body := StaticBody3D.new()
	body.collision_layer = Villagers.LAYER
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	(c.shape as CapsuleShape3D).radius = 0.26
	(c.shape as CapsuleShape3D).height = 1.4
	c.position = Vector3(look.position.x, stall.origin.y + 0.7, look.position.z)
	body.add_child(c)
	add_child(body)
	_pose()


## Fora do expediente ela, a faca e o peixe somem: quem anda pela ilha e a moradora (Villagers).
func set_working(now: bool) -> void:
	on = now
	if not on:
		show_shop(false)


func show_shop(inside: bool) -> void:
	visible = on and inside
	process_mode = PROCESS_MODE_INHERIT if visible else PROCESS_MODE_DISABLED


## Termina o peixe antes de ir embora.
func finish() -> bool:
	return not visible or STEPS[_step][0] == "descanso"


func _process(delta: float) -> void:
	var before := _t
	_t += delta / float(STEPS[_step][1])
	var name: String = STEPS[_step][0]
	if name == "raspar" and fmod(before * STROKES, 1.0) > fmod(_t * STROKES, 1.0) - 0.0001 and _t < 1.0:
		_play("escama", 0.6)
	if name == "cortar" and fmod(before * CHOPS, 1.0) < 0.55 and fmod(_t * CHOPS, 1.0) >= 0.55:
		_play("corte", 1.0)
	if _t >= 1.0 and listening and name == "descanso":
		_t = 0.99
	elif _t >= 1.0:
		_t = 0.0
		_step = (_step + 1) % STEPS.size()
		_was = _now
		_mix = 0.0
	_mix = minf(1.0, _mix + delta / 0.35)
	_pose()


func _play(kind: String, weight: float) -> void:
	if Music.sfx_level <= 0.0:
		return
	_sound.stream = _streams[kind]
	_sound.global_position = stall * BOARD
	_sound.volume_db = -6.0 + linear_to_db(Music.sfx_level * weight)
	_sound.play()


## Peixe deitado de lado ao longo de X: boca para -X (a direita dela), rabo para +X (a esquerda, onde a mao segura)
func _lying(mouth: Vector3) -> Transform3D:
	# no modelo o corpo vai da boca para -Y e o dorso para +X: deitado de lado, dorso para ela
	return Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), mouth)


func _pose() -> void:
	var name: String = STEPS[_step][0]
	var t := _t
	var on_board := BOARD + Vector3(-_length * 0.5, 0.025, 0)          # boca do peixe na tabua
	var fish := _lying(on_board)
	var rest_knife := [BOARD + Vector3(-0.30, 0.0, -0.06), Vector3(0.9, -0.12, 0.6).normalized(), Vector3.UP]  # ponta, direcao, costas
	var knife_at: Array = rest_knife
	var left := {}
	_fish.visible = true
	match name:
		"raspar":
			var s := fmod(t * STROKES, 1.0)
			var push := s < 0.6
			var k := smoothstep(0.0, 0.6, s) if push else 1.0 - smoothstep(0.6, 1.0, s)
			var x := lerpf(0.02, -0.26, k)
			var contact := BOARD + Vector3(x, 0.06 + (0.0 if push else 0.035), 0)
			var d := Vector3(0.9, -0.40, 0.7).normalized()
			knife_at = [contact, d, Vector3(0.6, 0.8, 0).slide(d).normalized()]
		"cortar":
			var s := fmod(t * CHOPS, 1.0)
			var lift := 0.16 * (smoothstep(0.0, 0.4, s) - smoothstep(0.42, 0.55, s)) if s < 0.55 else 0.0
			var contact := on_board + Vector3(0.06, 0.03 + lift, 0)
			var d := Vector3(0.8, -0.15, 0.8).normalized()
			knife_at = [contact, d, Vector3.UP.slide(d).normalized()]
		"empurrar":
			var k := smoothstep(0.0, 0.7, t)
			var p := on_board.lerp(BASIN + Vector3(-_length * 0.35, 0.02, 0), k)
			if t > 0.7:
				p.y -= 0.08 * smoothstep(0.7, 1.0, t)
			fish = _lying(p)
			_fish.visible = t < 0.95
			var tail := p + Vector3(_length * 0.95, 0.03, 0)
			var d := Vector3(0.9, -0.20, 0.6).normalized()
			knife_at = [tail, d, Vector3.UP.slide(d).normalized()]
		"descanso":  # apoiada no balcao, a faca deitada na tabua
			_fish.visible = false
			knife_at = [BOARD + Vector3(-0.26, 0.0, -0.07), Vector3(0.9, -0.12, 0.6).normalized(), Vector3.UP]
	_fish.transform = stall * fish
	# mao esquerda: no rabo do peixe enquanto ele esta na tabua ou indo para ela; senao, apoiada no balcao
	var tail_grip := fish.origin + Vector3(_length * 0.85, 0.04, 0)
	if name in ["raspar", "cortar"]:
		left = {"point": stall * tail_grip, "axis": stall.basis * Vector3(-1, 0, 0), "shrug": 0.05, "stretch": 0.08, "thumb": true, "grasp": 0.6, "bend": 0.9, "fingers": stall.basis * Vector3(0, 0, 1)}
	else:
		left = {"point": stall * Vector3(0.16, TOP + 0.05, -0.47), "axis": stall.basis * Vector3(-1, 0, 0), "shrug": 0.05, "stretch": 0.08, "thumb": true, "grasp": 0.3, "bend": 0.9, "fingers": stall.basis * Vector3(0, 0, 1)}
	var soft := smoothstep(0.0, 1.0, _mix)
	if soft < 1.0 and _was:
		knife_at = [(_was[0] as Vector3).lerp(knife_at[0], soft) + Vector3.UP * 0.04 * sin(PI * soft), (_was[1] as Vector3).slerp(knife_at[1], soft).normalized(), (_was[2] as Vector3).slerp(knife_at[2], soft).normalized()]
		left.point = (_was[3] as Vector3).lerp(left.point, soft)
	_now = [knife_at[0], knife_at[1], knife_at[2], left.point]
	# faca: a lamina encosta no ponto; o punho fica atras dela
	var d: Vector3 = stall.basis * (knife_at[1] as Vector3)
	var spine: Vector3 = (stall.basis * (knife_at[2] as Vector3)).slide(d).normalized()
	var grip: Vector3 = stall * (knife_at[0] as Vector3) - d * BLADE
	_knife.transform = Transform3D(Basis(spine.cross(-d).normalized(), spine, -d), grip)
	_hands = {"R": {"point": grip, "axis": d, "shrug": 0.05, "stretch": 0.08, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": stall.basis * Vector3(0.6, 0, 1)}, "L": left}
