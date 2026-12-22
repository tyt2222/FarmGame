class_name Market
extends Node3D
## A praca de lajotas gastas na beira da trilha, em frente a loja da Lorraine, e a peixeira (Fishmonger) que limpa peixe no balcao da loja. O modelo vem de tools/build_market.py.

const CENTER := Vector2(7.5, 28.0)   # meio da praca: plano, seco, longe dos coqueiros e encostado na trilha
const FLAT := Vector2(4.6, 6.6)      # o chao fica plano ate aqui e volta ao natural ate aqui
const RING := 3.35                   # do meio a beira das lajotas

var ground := func(_x: float, _z: float) -> float: return 0.0
var trail := func(_x: float, _z: float) -> float: return 0.0
var level := 0.0                     # altura do chao da praca
var gate := Vector2.ZERO             # onde a trilha chega
var toward := Vector2.DOWN           # da praca para a trilha
var counter := Transform3D.IDENTITY  # frente do balcao onde a peixeira trabalha (o da loja da Lorraine)
var fishmonger: Fishmonger
var _flat := false
var _fish_mats := {}


## Antes do terreno: acha a altura da praca e para que lado fica a trilha.
func place() -> void:
	var sum := 0.0
	for i in 13:
		var q := CENTER + (Vector2.from_angle(TAU * i / 12.0) * 3.0 if i > 0 else Vector2.ZERO)
		sum += ground.call(q.x, q.y)
	level = sum / 13.0
	var best := -1.0
	for i in 48:
		var d := Vector2.from_angle(TAU * i / 48.0)
		var q := CENTER + d * 6.5
		var w: float = trail.call(q.x, q.y)
		if w > best:
			best = w
			toward = d
	gate = CENTER + toward * (RING - 0.4)
	_flat = true


## Chao da praca aplainado; usado pelo terreno.
func flatten(x: float, z: float, h: float) -> float:
	if not _flat:
		return h
	var d := Vector2(x, z).distance_to(CENTER)
	return lerpf(level, h, smoothstep(FLAT.x, FLAT.y, d))


func build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model: Node3D = load("res://assets/market.glb").instantiate()
	var middle := Transform3D(Basis(Vector3.UP, toward.angle()), Vector3(CENTER.x, level, CENTER.y))
	for k in 3:  # tres tons de pedra misturados
		var floor := _weathered("stone", 0.35, [Color(1.0, 0.96, 0.90), Color(0.86, 0.83, 0.82), Color(1.04, 0.94, 0.80)][k], 0.9)
		floor.set_shader_parameter("dust", 0.6)
		_part(model, "mercado_chao_%d" % k, floor, middle)
	fishmonger = Fishmonger.new()
	fishmonger.stall = counter
	fishmonger.knife = (model.find_child("faca") as MeshInstance3D).mesh
	fishmonger.knife_mat = _weathered("props", 0.0, Color(1, 1, 1))
	fishmonger.fish_mesh = _fish("pargo")
	fishmonger.fish_mat = _fish_mat(Color(1, 1, 1))
	add_child(fishmonger)
	model.free()


## A praca toda: a praia e a grama nao poem nada aqui.
func covers(p: Vector2, margin := 0.6) -> bool:
	return p.distance_to(CENTER) < RING + margin


## Nas lajotas: passo sem pegada.
func paved(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(CENTER) < 3.0


static var _meshes := {}


static func fish(kind: String) -> Mesh:
	if not _meshes.has(kind):
		var m := Fishing.make_part("peixe_" + kind)
		_meshes[kind] = m.mesh
		m.free()
	return _meshes[kind]


func _fish(kind: String) -> Mesh:
	return Market.fish(kind)


func _fish_mat(tint: Color) -> ShaderMaterial:
	if not _fish_mats.has(tint):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/part.gdshader")
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/fish.png"))
		mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		_fish_mats[tint] = mat
	return _fish_mats[tint]


func _weathered(tex: String, moss: float, tint: Color, patches := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/shore.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	mat.set_shader_parameter("moss_tex", load("res://assets/textures/moss.png"))
	mat.set_shader_parameter("moss", moss)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("patches", patches)
	mat.set_shader_parameter("chunk", 2.0)
	mat.set_shader_parameter("foot", level)
	return mat


func _part(model: Node3D, part: String, mat: Material, at: Transform3D) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.material_override = mat
	m.transform = at * from.transform
	add_child(m)
	return m
