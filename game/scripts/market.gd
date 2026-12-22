class_name Market
extends Node3D
## Mercado de peixe ao ar livre: uma praca de lajotas gastas com tres bancas em volta, abertas para a trilha. Na peixaria o peixeiro (Fishmonger) limpa peixe. O modelo vem de tools/build_market.py.

const CENTER := Vector2(7.5, 28.0)   # meio da praca: plano, seco, longe dos coqueiros e encostado na trilha
const FLAT := Vector2(4.6, 6.6)      # o chao fica plano ate aqui e volta ao natural ate aqui
const RING := 3.35                   # do meio do tanque a frente de cada banca
const SPREAD := 62.0                 # graus entre as bancas
const TOP := 0.72                    # altura do balcao (ver build_market.py)

var ground := func(_x: float, _z: float) -> float: return 0.0
var trail := func(_x: float, _z: float) -> float: return 0.0
var level := 0.0                     # altura do chao da praca
var gate := Vector2.ZERO             # onde a trilha chega
var toward := Vector2.DOWN           # do tanque para a trilha
var stalls: Array[Transform3D] = []  # frente de cada banca, olhando para o tanque (+Z)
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
	var back := -toward
	for k in 3:
		var d := back.rotated(deg_to_rad(SPREAD * (k - 1)))
		var front := CENTER + d * RING
		stalls.append(Transform3D(Basis.looking_at(Vector3(d.x, 0, d.y)), Vector3(front.x, level, front.y)))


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
	var tints := [Color(0.98, 0.90, 0.80), Color(0.86, 0.80, 0.74), Color(1.08, 0.98, 0.86)]
	for k in 3:
		var at := stalls[k]
		_part(model, "banca", _weathered("driftwood", 0.0, tints[k]), at)
		_part(model, "banca_toldo_%d" % k, _weathered("props", 0.0, Color(1, 1, 1)), at)
		_part(model, ["banca_peixaria", "banca_gelo", "banca_seca"][k], _weathered("props" if k == 1 else "driftwood", 0.0, Color(1, 1, 1)), at)
	_part(model, "mercado_placa", _weathered("driftwood", 0.0, Color(0.80, 0.72, 0.66)), stalls[0])
	_part(model, "mercado_placa_texto", _weathered("props", 0.0, Color(1, 1, 1)), stalls[0])
	_fish_on_ice()
	_collide()
	fishmonger = Fishmonger.new()
	fishmonger.stall = stalls[0]
	fishmonger.knife = (model.find_child("faca") as MeshInstance3D).mesh
	fishmonger.knife_mat = _weathered("props", 0.0, Color(1, 1, 1))
	fishmonger.fish_mesh = _fish("pargo")
	fishmonger.fish_mat = _fish_mat(Color(1, 1, 1))
	add_child(fishmonger)
	model.free()


## Peixes deitados no gelo da banca do meio, pendurados na de peixe seco e no caixote da peixaria
func _fish_on_ice() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var kinds := ["sardinha", "pargo", "robalo", "atum"]
	for c in [-0.58, 0.0, 0.58]:
		var kind: String = kinds[rng.randi() % kinds.size()]
		for j in 3:
			var size := 0.48 if kind == "atum" else 0.72
			var spot := Vector3(c + rng.randf_range(-0.04, 0.04), TOP + 0.115 + j * 0.012, -0.26 + (j - 1) * 0.10)
			_lying(stalls[1], kind, spot, rng.randf_range(-0.35, 0.35) + (PI if j % 2 == 1 else 0.0), size, Color(1, 1, 1))
	for j in 2:
		_lying(stalls[0], "pargo", Vector3(0.38 + (j - 0.5) * 0.04, TOP + 0.11, -0.36 + (j - 0.5) * 0.09), PI * 0.5 + rng.randf_range(-0.2, 0.2), 0.62, Color(1, 1, 1))
	# peixe seco: pendurado pela boca no varal da frente, mais escuro e torto
	for i in 7:
		var x := -0.80 + i * 0.27
		var hang := Vector3(x, 1.57 - 0.16 - 0.03 * (1.0 - absf(x) / 0.95) - 0.01, 0.02)
		var f := MeshInstance3D.new()
		f.mesh = _fish(["sardinha", "pargo", "sardinha", "robalo"][i % 4])
		f.material_override = _fish_mat(Color(0.78, 0.62, 0.46))
		f.transform = stalls[2] * Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.5, 0.5)).scaled(Vector3(0.75, 0.75, 0.75)), hang)  # o peixe ja tem o corpo para baixo
		add_child(f)


## Peixe deitado de lado com o meio em spot. No modelo o corpo vai da boca para -Y e o dorso para +X.
func _lying(at: Transform3D, kind: String, spot: Vector3, yaw: float, size: float, tint: Color) -> void:
	var f := MeshInstance3D.new()
	f.mesh = _fish(kind)
	f.material_override = _fish_mat(tint)
	var turn := Basis(Vector3.UP, yaw)
	var b := turn * Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).scaled(Vector3.ONE * size)
	var length := f.mesh.get_aabb().size.y * size
	f.transform = at * Transform3D(b, spot - turn * Vector3(length * 0.5, 0, 0))
	add_child(f)


func _collide() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	for k in 3:
		for b: Array in [[Vector3(0, 0.36, -0.25), Vector3(1.96, 0.8, 0.52)],   # balcao
				[Vector3(-0.95, 0.9, -1.15), Vector3(0.12, 1.8, 0.12)], [Vector3(0.95, 0.9, -1.15), Vector3(0.12, 1.8, 0.12)]]:
			_box(body, stalls[k] * Transform3D(Basis.IDENTITY, b[0]), b[1])
	_box(body, stalls[2] * Transform3D(Basis.IDENTITY, Vector3(1.26, 0.25, -0.38)), Vector3(0.45, 0.5, 0.95))  # barris
	_box(body, stalls[0] * Transform3D(Basis.IDENTITY, Vector3(0.70, 0.12, -0.88)), Vector3(0.3, 0.25, 0.3))   # balde


func _box(body: StaticBody3D, where: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	c.transform = where
	body.add_child(c)


## A praca toda: a praia e a grama nao poem nada aqui.
## Para o chao em volta: cada banca, de [meio e meias medidas, eixo da largura].
func blots() -> Array:
	var out := []
	for s in stalls:
		var mid := s * Vector3(0, 0, -0.55)
		out.append([Vector4(mid.x, mid.z, 1.05, 0.75), Vector2(s.basis.x.x, s.basis.x.z).normalized()])
	return out


func covers(p: Vector2, margin := 0.6) -> bool:
	return p.distance_to(CENTER) < RING + 1.6 + margin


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
