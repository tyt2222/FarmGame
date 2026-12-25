class_name Village
extends Node3D
## O que faz a vila parecer vila: a fonte da praca, o portal com o nome, postes, bancos, floreiras, cercas dos quintais, muretas e
## bandeirinhas. Os modelos vem de tools/build_village.py; tudo do mesmo material vira uma malha so.

## Material da peca, pelo fim do nome (<peca>_<fim>); t_<textura> usa a textura do nome.
const KINDS := {"estrutura": ["driftwood", Color(0.80, 0.74, 0.70)], "pedra": ["stone", Color(1.0, 0.96, 0.9)], "objetos": ["props", Color(1, 1, 1)],
	"placa_1": ["driftwood", Color(0.95, 0.88, 0.80)], "placa_2": ["driftwood", Color(0.95, 0.88, 0.80)],
	"placa_1_texto": ["props", Color(1, 1, 1)], "placa_2_texto": ["props", Color(1, 1, 1)]}
## peca: [caixas que barram: meio, medidas]
const SOLID := {
	"fonte": [[Vector3(0, 0.3, 0), Vector3(2.9, 0.9, 1.25)], [Vector3(0, 0.3, 0), Vector3(1.25, 0.9, 2.9)], [Vector3(0, 0.3, 0), Vector3(2.2, 0.9, 2.2)]],
	"poste": [[Vector3(0, 1.2, 0), Vector3(0.3, 2.6, 0.3)]], "banco": [[Vector3(0, 0.45, -0.02), Vector3(1.56, 0.9, 0.55)]],
	"canteiro": [[Vector3(0, 0.3, 0), Vector3(1.6, 0.9, 0.8)]], "cerca": [[Vector3(0, 0.5, 0), Vector3(1.0, 1.2, 0.14)]], "mourao": [],
	"mureta": [[Vector3(0, 0.3, 0), Vector3(1.0, 0.9, 0.4)]], "pilar": [[Vector3(0, 0.5, 0), Vector3(0.5, 1.2, 0.5)]],
	"portal": [[Vector3(-1.85, 1.2, 0), Vector3(0.6, 2.8, 0.6)], [Vector3(1.85, 1.2, 0), Vector3(0.6, 2.8, 0.6)]],
	"seta": [[Vector3(0, 1.0, 0), Vector3(0.2, 2.2, 0.2)]], "bandeirinhas": [], "carroca": [[Vector3(0.1, 0.6, 0), Vector3(2.0, 1.2, 1.3)]],
	"varal": [[Vector3(-1.7, 0.8, 0), Vector3(0.14, 2.0, 0.6)], [Vector3(1.7, 0.8, 0), Vector3(0.14, 2.0, 0.6)]], "horta": [[Vector3(0, 0.1, 0), Vector3(2.1, 0.5, 1.0)]],
}
const GATE := Vector2(-0.8, 22.6)      # portal, em cima da trilha que vem do pier
const SIGN := Vector2(3.0, 19.35)     # placa de direcoes, na esquina da rua da ponte
const CLEAR := [Vector3(-0.7, -5.6, 1.2), Vector3(3.6, -5.4, 1.2), Vector3(4.3, 7.6, 0.3)]      # cantos sem planta: x, z, raio
const POSTS := [Vector2(5.9, 2.1), Vector2(-3.5, 2.1), Vector2(5.9, -2.1), Vector2(-3.5, -2.1)]   # os da praca, com as bandeirinhas
const DOOR_POSTS := [Vector2(-0.45, -7.6), Vector2(2.85, -7.6)]      # dos lados da escada do casarao
## [peca, lugar, giro em graus (0 = de frente para o sul)]
const PLACES := [
	["fonte", Vector2(1.2, 0.0), 0.0], ["portal", GATE, 0.0], ["seta", SIGN, 0.0], ["carroca", Vector2(10.6, 4.9), 200.0],
	["poste", Vector2(1.0, 8.5), 0.0], ["poste", Vector2(4.6, 11.5), 0.0], ["poste", Vector2(-1.4, 15.0), 0.0], ["poste", Vector2(1.9, 18.6), 0.0],
	["poste", Vector2(-6.9, -9.9), 0.0], ["poste", Vector2(-15.0, -9.0), 0.0], ["poste", Vector2(10.6, -6.4), 0.0], ["poste", Vector2(18.6, -6.9), 0.0],
	["poste", Vector2(8.6, 20.2), 0.0], ["poste", Vector2(16.8, 21.9), 0.0], ["poste", Vector2(-13.0, 23.0), 0.0], ["poste", Vector2(-17.9, 4.0), 0.0],
	["poste", Vector2(20.4, 4.6), 0.0],
	["canteiro", Vector2(-3.6, 23.35), 0.0], ["canteiro", Vector2(2.0, 23.35), 0.0],
	["horta", Vector2(-5.2, 11.6), 0.0], ["horta", Vector2(-5.2, 13.3), 0.0], ["varal", Vector2(-5.2, 16.6), 90.0],
	["horta", Vector2(10.4, 9.0), 0.0], ["horta", Vector2(12.9, 9.0), 0.0],
]
const BENCHES := [48.0, 104.0, 128.0]  # em volta da praca, olhando para a fonte: direcao em graus
## Cercas brancas dos quintais e muretas: pontos no mundo; null abre um portao.
const FENCES := [
	[Vector2(-8.4, 21.2), Vector2(-3.4, 21.2), Vector2(-3.4, 10.2), Vector2(-12.7, 10.2), Vector2(-12.7, 21.2), Vector2(-10.6, 21.2)],   # Barlow
	[Vector2(11.3, 19.1), Vector2(8.0, 19.1), Vector2(8.0, 7.4), Vector2(16.3, 7.4), Vector2(16.3, 19.1), Vector2(13.3, 19.1)],         # Cecily: sai do arco de rosas e volta nele
]
const WALLS := [
	[Vector2(-2.9, 22.7), Vector2(-6.9, 22.7)], [Vector2(1.3, 22.7), Vector2(4.3, 22.9)],      # dos lados do portal
	[Vector2(-15.6, -8.3), Vector2(-14.3, -9.6)], [Vector2(-11.8, -12.2), Vector2(-10.6, -13.4), Vector2(-11.6, -16.4)],    # adro da capela
]

var ground := func(_x: float, _z: float) -> float: return 0.0
var lamps: Array[OmniLight3D] = []     # um por poste e dois no portal, acesos pelo DayNight
var _halo := ShaderMaterial.new()
var _model: Node3D
var _tools := {}        # material -> SurfaceTool
var _body := StaticBody3D.new()
var _spots: Array[Vector3] = []     # x, z, raio ocupado
var _lines: Array = []              # cercas: [de, ate]


func _init() -> void:
	_spots.append_array(CLEAR)
	for p: Array in PLACES:
		if p[0] == "seta":      # quem tira as plantas dela e o Flora.bare
			continue
		_spots.append(Vector3(p[1].x, p[1].y, {"fonte": 1.6, "portal": 0.0, "poste": 0.3}.get(p[0], 1.2)))
	for s: float in [-1.85, 1.85]:
		_spots.append(Vector3(GATE.x + s, GATE.y, 0.5))
	for p: Vector2 in POSTS:
		_spots.append(Vector3(p.x, p.y, 0.3))
	for a: float in BENCHES:
		var p := _bench(a, 5.3)      # a grama logo atras fica limpa
		_spots.append(Vector3(p.x, p.y, 0.9))
	for run: Array in FENCES + WALLS:
		for i in run.size() - 1:
			_lines.append([run[i], run[i + 1]])


func _bench(angle: float, far := 4.6) -> Vector2:
	return Market.CENTER + Vector2.from_angle(deg_to_rad(angle)) * far


func build(houses: Houses) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_body)
	_halo.shader = load("res://shaders/lamp_halo.gdshader")
	_model = load("res://assets/village.glb").instantiate()
	for p: Array in PLACES:
		_put(p[0], p[1], deg_to_rad(p[2]))
	for a: float in BENCHES:
		_put("banco", _bench(a), atan2(-cos(deg_to_rad(a)), -sin(deg_to_rad(a))))
	for p: Vector2 in POSTS + DOOR_POSTS:
		_put("poste", p, 0.0)
	for i in 2:    # bandeirinhas de poste a poste, dos dois lados da fonte
		var a: Vector2 = POSTS[i * 2]
		var b: Vector2 = POSTS[i * 2 + 1]
		_put("bandeirinhas", (a + b) * 0.5, 0.0, a.distance_to(b) / 9.0)
	for run: Array in FENCES:
		_run("cerca", "mourao", run)
	for run: Array in WALLS:
		_run("mureta", "pilar", run)
	for kind: String in _tools:
		var m := MeshInstance3D.new()
		m.mesh = (_tools[kind] as SurfaceTool).commit()
		if kind == "plantas":
			m.material_override = houses._foliage()
		elif kind == "luz":
			m.material_override = ShaderMaterial.new()
			m.material_override.shader = load("res://shaders/lit.gdshader")
			m.material_override.set_shader_parameter("off", Color("#cdbd98"))
			m.material_override.set_shader_parameter("warm", Color("#ffe0a0"))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif kind in ["agua", "jato"]:
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/fountain.gdshader")
			mat.set_shader_parameter("falling", kind == "jato")
			mat.set_shader_parameter("center", Market.CENTER)
			mat.set_shader_parameter("rim", (ground.call(Market.CENTER.x, Market.CENTER.y) as float) + 0.9)
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var look: Array = KINDS.get(kind, [kind.trim_prefix("t_"), Color(1, 1, 1)])
			m.material_override = houses._weathered(look[0], 0.0, look[1], -100000.0)
		add_child(m)
	_tools.clear()
	_model.free()
	_spray(Vector3(Market.CENTER.x, ground.call(Market.CENTER.x, Market.CENTER.y) + 0.43, Market.CENTER.y))


func _lamp(at: Vector3) -> void:
	var o := OmniLight3D.new()
	o.light_color = Color("#ffb760")
	o.omni_range = 7.0
	o.omni_attenuation = 1.1
	o.position = at
	o.visible = false
	add_child(o)
	lamps.append(o)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	var m := MeshInstance3D.new()
	m.mesh = quad
	m.material_override = _halo
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.add_child(m)      # some junto com a luz


func light_up(k: float) -> void:
	_halo.set_shader_parameter("flicker", k)
	for o in lamps:
		o.visible = k > 0.01
		o.light_energy = 1.7 * k


## Gotas que pulam onde a cortina de agua bate no tanque.
func _spray(at: Vector3) -> void:
	var drops := CPUParticles3D.new()
	var bead := BoxMesh.new()
	bead.size = Vector3.ONE * 0.022
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.80, 0.93, 0.93)
	bead.material = mat
	drops.mesh = bead
	drops.amount = 46
	drops.lifetime = 0.42
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	drops.emission_ring_axis = Vector3.UP
	drops.emission_ring_radius = 0.90
	drops.emission_ring_inner_radius = 0.86
	drops.emission_ring_height = 0.0
	drops.direction = Vector3.UP
	drops.spread = 32.0
	drops.initial_velocity_min = 0.5
	drops.initial_velocity_max = 1.25
	drops.gravity = Vector3(0, -6.0, 0)
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.position = at
	add_child(drops)


## Trecho a trecho, em modulos de mais ou menos 1 m, com um pilar em cada canto.
func _run(panel: String, post: String, points: Array) -> void:
	for i in points.size():
		_put(post, points[i], 0.0)
		if i == points.size() - 1:
			break
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var n := maxi(1, roundi(a.distance_to(b)))
		for k in n:
			var from := a.lerp(b, float(k) / n)
			var to := a.lerp(b, (k + 1.0) / n)
			_put(panel, (from + to) * 0.5, -(b - a).angle(), a.distance_to(b) / n, [ground.call(from.x, from.y), ground.call(to.x, to.y)])


## ends: altura do chao nas duas pontas; a peca acompanha a ladeira (as ripas continuam de pe) e emenda na vizinha.
func _put(prop: String, at: Vector2, yaw: float, stretch := 1.0, ends := []) -> void:
	var where := Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(stretch, 1, 1)), Vector3(at.x, ground.call(at.x, at.y), at.y))
	var upright := where.orthonormalized()
	if not ends.is_empty():
		where.origin.y = (ends[0] + ends[1]) * 0.5
		where.basis.x.y = ends[1] - ends[0]
	for part: MeshInstance3D in _model.find_children(prop + "_*", "MeshInstance3D"):
		var kind := str(part.name).trim_prefix(prop + "_")
		if not _tools.has(kind):
			_tools[kind] = SurfaceTool.new()
		(_tools[kind] as SurfaceTool).append_from(part.mesh, 0, where * part.transform)
	if prop == "poste":
		_lamp(where * Vector3(0, 3.0, 0))
	elif prop == "portal":
		for s: float in [-2.19, 2.19]:
			_lamp(where * Vector3(s, 2.85, 0))
	for b: Array in SOLID[prop]:
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = (b[1] as Vector3) * Vector3(stretch, 1, 1)
		c.shape = box
		c.transform = upright * Transform3D(Basis.IDENTITY, b[0])
		_body.add_child(c)


## O lugar mais perto em que uma moita de raio r nao atravessa cerca, mureta nem floreira.
func clear_of(p: Vector2, r: float) -> Vector2:
	for i in 3:
		for l: Array in _lines:
			var q := Geometry2D.get_closest_point_to_segment(p, l[0], l[1])
			if p.distance_to(q) < r + 0.15:
				p = q + (p - q).normalized() * (r + 0.16)
		for s in _spots:
			var q := Vector2(s.x, s.y)
			if p.distance_to(q) < s.z * 0.75 + r:
				p = q + (p - q).normalized() * (s.z * 0.75 + r + 0.01)
	return p


func covers(p: Vector2, margin := 0.45) -> bool:
	for s in _spots:
		if Vector2(s.x, s.y).distance_to(p) < s.z + margin:
			return true
	for l: Array in _lines:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[0], l[1])) < margin:
			return true
	return false
