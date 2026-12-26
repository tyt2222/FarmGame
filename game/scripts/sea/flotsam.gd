class_name Flotsam
extends Node3D
## Madeira e caixas boiando em volta de quem esta no mar, a deriva; de terra nao se ve nenhuma. O gancho (Hook) as puxa; aqui fica o sorteio, a boia e o que cada uma da.
## Cada jogador ve as suas: ainda nao passam pela rede. Modelos: salvage.glb (tools/build_salvage.py).

## wood, coins, corda e pregos: de quanto a quanto; high: quanto o meio fica acima da agua; heavy: quanto pesa na corda; odds: peso no sorteio.
const KINDS := {
	"tabuas": {"wood": [1, 1], "coins": [0, 0], "pregos": [0, 1], "high": 0.02, "heavy": 0.5, "odds": 5.0},
	"tora": {"wood": [2, 3], "coins": [0, 0], "high": 0.0, "heavy": 1.2, "odds": 3.0},
	"feixe": {"wood": [3, 5], "coins": [0, 0], "corda": [1, 1], "high": 0.02, "heavy": 1.3, "odds": 1.5},
	"caixote": {"wood": [1, 2], "coins": [5, 15], "pregos": [2, 4], "high": 0.08, "heavy": 1.5, "odds": 1.6},
	"caixote_azul": {"wood": [1, 2], "coins": [10, 25], "pregos": [2, 4], "corda": [0, 1], "high": 0.08, "heavy": 1.5, "odds": 0.8},
	"barril": {"wood": [1, 1], "coins": [5, 20], "pregos": [0, 2], "corda": [1, 2], "high": 0.04, "heavy": 1.4, "odds": 1.2},
	"ursinho": {"wood": [0, 0], "coins": [0, 0], "high": 0.02, "heavy": 0.6, "odds": 0.0, "gives": "ursinho"},      # so numa missao (Errands)
}
const COUNT := 5
const OUT_AT := 26.0       # so ha com o jogador a mais disso da beira (m): mais longe que o pier e o barco atracado
const AWAY := 30.0         # nada boia a menos disso da beira (m): e coisa de quem sai de barco
const FORGET := 60.0       # longe do jogador, some e nasce outro perto
const SHALLOW := -0.60     # nao boia em agua mais rasa (m)
const APART := 14.0
const DRIFT := 0.10        # m/s

var sea_level := func(_x: float, _z: float) -> float: return 0.0
var ground := func(_x: float, _z: float) -> float: return -2.0
var to_shore := func(_x: float, _z: float) -> float: return 99.0   # metros ate a beira
var shove := func(_p: Vector2) -> Vector2: return Vector2.ZERO      # para onde um casco empurra o que esta neste ponto
var player: Node3D
var items: Array[Dictionary] = []   # {node, kind, pos, yaw, go: rumo da deriva, seed, show, life, wait, held}
var _t := 0.0


func _ready() -> void:
	for i in COUNT:
		items.append({"node": null, "kind": "", "pos": Vector2.ZERO, "yaw": 0.0, "go": 0.0, "seed": randf() * 9.0, "show": 0.0, "life": 0.0, "wait": i * 0.15, "held": false})


static func make_part(part: String) -> MeshInstance3D:
	if part == "ursinho":      # sentado numa tabua
		var raft := make_part("tabuas")
		var bear := make_bear()
		bear.transform = Transform3D(Basis(Vector3.UP, 0.15).scaled(Vector3.ONE * 2.0), Vector3(-0.05, 0.05, 0))
		raft.add_child(bear)
		return raft
	return _cut(part, skin())


static func make_bear() -> MeshInstance3D:
	return make_piece("ursinho", "pelucia")


## So a peca, sem a tabua de quem boia sentado; tex: a textura dela, se nao for a sucata.
static func make_piece(part: String, tex := "") -> MeshInstance3D:
	if tex == "":
		return _cut(part, skin())
	if not _others.has(tex):
		_others[tex] = skin().duplicate()
		_others[tex].set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	return _cut(part, _others[tex])


static func _cut(part: String, mat: ShaderMaterial) -> MeshInstance3D:
	var model: Node3D = load("res://assets/salvage.glb").instantiate()
	var m: MeshInstance3D = model.find_child(part)
	m.owner = null
	m.get_parent().remove_child(m)
	model.free()
	m.transform = Transform3D.IDENTITY
	m.material_override = mat
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return m


static var _skin: ShaderMaterial
static var _others := {}               # textura -> material


static func skin() -> ShaderMaterial:
	if not _skin:
		_skin = ShaderMaterial.new()
		_skin.shader = load("res://shaders/part.gdshader")
		_skin.set_shader_parameter("albedo_tex", load("res://assets/textures/sucata.png"))
	return _skin


static func draw() -> String:
	var total := 0.0
	for k: String in KINDS:
		total += KINDS[k].odds
	var x := randf() * total
	for k: String in KINDS:
		x -= KINDS[k].odds
		if x < 0.0:
			return k
	return "tabuas"


func _process(delta: float) -> void:
	_t += delta
	var me := Vector2(player.global_position.x, player.global_position.z)
	var at_sea: bool = to_shore.call(me.x, me.y) > OUT_AT
	for i in COUNT:
		var s := items[i]
		if not s.node:
			s.wait -= delta
			if s.wait <= 0.0 and at_sea and not _place(s, me):
				s.wait = 1.0
			continue
		if s.held:
			continue
		s.life -= delta
		if not at_sea or s.pos.distance_to(me) > FORGET:
			s.life = 0.0
		s.show = move_toward(s.show, 1.0 if s.life > 0.0 else 0.0, delta / 1.6)
		if s.show <= 0.0:
			remove(s, randf_range(1.0, 4.0))
			continue
		_float(s, delta)
	for i in range(COUNT, items.size()):      # o das missoes balanca no lugar
		var s := items[i]
		if not s.held:
			s.show = move_toward(s.show, 1.0, delta / 1.6)
			lay(s)


func _float(s: Dictionary, delta: float) -> void:
	var step := Vector2.from_angle(s.go) * DRIFT * delta
	var ahead: Vector2 = s.pos + Vector2.from_angle(s.go) * 0.8
	if ground.call(ahead.x, ahead.y) > SHALLOW or to_shore.call(ahead.x, ahead.y) < AWAY:      # beira, pier ou casco na frente: volta
		s.go += 2.0 * delta
		step = Vector2.ZERO
	var push: Vector2 = shove.call(s.pos)
	s.pos += step + push * minf(1.0, delta * 8.0)
	s.yaw += (0.05 * sin(_t * 0.21 + s.seed) + push.length() * 0.6) * delta
	lay(s)


## Poe a peca na agua, balancando com ela.
func lay(s: Dictionary, sway := 1.0) -> void:
	var y: float = sea_level.call(s.pos.x, s.pos.y)
	var tilt := Basis(Vector3.RIGHT, 0.10 * sway * sin(_t * 1.3 + s.seed)) * Basis(Vector3.BACK, 0.08 * sway * sin(_t * 1.7 + s.seed * 2.0))
	var sunk := 0.7 * (1.0 - smoothstep(0.0, 1.0, s.show))
	s.node.global_transform = Transform3D(tilt * Basis(Vector3.UP, s.yaw), Vector3(s.pos.x, y + KINDS[s.kind].high + 0.015 * sin(_t * 2.1 + s.seed) - sunk, s.pos.y))


func _place(s: Dictionary, me: Vector2) -> bool:
	for attempt in 10:
		var p := me + Vector2.from_angle(randf() * TAU) * randf_range(14.0, 45.0)
		if _free(p, s):
			spawn(s, draw(), p)
			return true
	return false


func _free(p: Vector2, s: Dictionary) -> bool:
	if to_shore.call(p.x, p.y) < AWAY:
		return false
	for i in 9:      # no meio e em volta
		var q := p + (Vector2.from_angle(TAU * i / 8.0) * 1.4 if i < 8 else Vector2.ZERO)
		if ground.call(q.x, q.y) > SHALLOW or shove.call(q) != Vector2.ZERO:
			return false
	return items.all(func(o: Dictionary) -> bool: return is_same(o, s) or not o.node or o.pos.distance_to(p) > APART)


func spawn(s: Dictionary, kind: String, p: Vector2) -> void:
	if s.node:
		s.node.queue_free()
	s.node = make_part(kind)
	add_child(s.node)
	s.merge({"kind": kind, "pos": p, "yaw": randf() * TAU, "go": randf() * TAU, "show": 0.0, "life": randf_range(120.0, 240.0), "held": false}, true)
	lay(s)


## Uma coisa que nao vai embora: a que alguem pediu para achar.
func pin(kind: String, p: Vector2, yaw := 0.0) -> void:
	var s := {"node": null, "seed": randf() * 9.0, "wait": 0.0}
	items.append(s)
	spawn(s, kind, p)
	s.yaw = yaw


func pinned(kind: String) -> Dictionary:
	for i in range(COUNT, items.size()):
		if items[i].kind == kind:
			return items[i]
	return {}


func unpin(s: Dictionary) -> void:
	s.node.queue_free()
	for i in range(COUNT, items.size()):
		if is_same(items[i], s):
			items.remove_at(i)
			return


func remove(s: Dictionary, wait: float) -> void:
	if not items.slice(0, COUNT).any(func(o: Dictionary) -> bool: return is_same(o, s)):
		unpin(s)
		return
	if s.node:
		s.node.queue_free()
	s.merge({"node": null, "held": false, "wait": wait, "show": 0.0}, true)


## O que ainda esta solto a menos de reach deste ponto.
func near(p: Vector2, reach: float) -> Array[Dictionary]:
	return items.filter(func(s: Dictionary) -> bool: return s.node != null and not s.held and s.show > 0.4 and s.life > 0.0 and s.pos.distance_to(p) < reach)


## O que vem dentro: {wood, coins}.
static func loot(kind: String) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	return {"wood": randi_range(k.wood[0], k.wood[1]), "coins": randi_range(k.coins[0], k.coins[1]), "corda": _some(k, "corda"), "pregos": _some(k, "pregos")}


static func _some(k: Dictionary, what: String) -> int:
	return randi_range(k[what][0], k[what][1]) if k.has(what) else 0
