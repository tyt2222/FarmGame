class_name FishModel
extends RefCounted
## O peixe em 3D: as pecas de fishing.glb, o tamanho na mao, pendurado pelo rabo ou erguido, e onde cada mao segura.

const LIFT := 1.41              # altura das maos com o peixe acima da cabeca
const AHEAD := {"bau": 0.30, "espada": 0.29, "garoupa": 0.27, "atum": 0.23}      # quanto a peca erguida fica para a frente, para nao entrar na cabeca nem no chapeu (as outras: 0.20)
const HANDS := 0.24               # do meio do peixe erguido a cada mao
const HINGE := Vector3(0, 0.24, -0.17)
const TAIL := 0.83                # onde se segura o rabo, da boca para tras


## O bau, com a tampa e as moedas dentro.
static func make_chest() -> MeshInstance3D:
	var box := make_part("bau")
	var lid := make_part("bau_tampa")
	lid.name = "tampa"
	lid.position = HINGE
	box.add_child(lid)
	var gold := make_part("bau_ouro")
	(gold.material_override as ShaderMaterial).set_shader_parameter("tint", Color("#ffb52e"))
	box.add_child(gold)
	return box


static func make_catch(id: String) -> MeshInstance3D:
	return make_chest() if id == Fish.CHEST.id else make_fish(id)


static func make_fish(id: String) -> MeshInstance3D:
	var m := make_part("peixe_" + Fish.base(id))
	if Fish.golden(id):
		(m.material_override as ShaderMaterial).shader = load("res://shaders/gold.gdshader")
	return m


## Pendurado pelo rabo: o comprimento de verdade (cm). Os miudos crescem um pouco, para nao sumirem no punho; most: ate onde vai sem
## arrastar no chao (m).
static func hang_size(id: String, cm: float, most := 0.95) -> float:
	return clampf(cm * 0.01, minf(0.38 * float(Fish.RARE.get(Fish.rare(id), {}).get("hang", 1.0)), most), most) / _long(id)


## Erguido com as duas maos: o comprimento de verdade (cm) e mais um pouco, para impressionar; acima de 1,60 m cresce so a metade, para caber na tela.
static func lift_size(id: String, cm: float) -> float:
	var long := cm * 0.0115
	return clampf((long if long < 1.6 else 1.6 + (long - 1.6) * 0.5) / _long(id), 1.0, 3.0)


## O comprimento do modelo (m).
static func _long(id: String) -> float:
	var box := AABB(_tris(id)[0], Vector3.ZERO)
	for p in _tris(id):
		box = box.expand(p)
	return box.size.y


static func ahead(id: String, size: float) -> float:
	return AHEAD.get(Fish.base(id), 0.20) + 0.13 * maxf(0.0, size - 1.0)


## Pendurado pelo rabo, de cabeca para baixo e de lado para quem olha; hand: onde a mao segura.
static func by_tail(id: String, hand: Vector3, face: Basis, swing: float, size: float) -> Transform3D:
	var b := (face * Basis(Vector3.BACK, swing) * Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD)).scaled(Vector3.ONE * size)
	return Transform3D(b, hand - b * tail_of(id))


## O corpo do peixe cortado em y (a boca em 0, o rabo em -y), sem as barbatanas: x da barriga e das costas.
static func _slice(tris: PackedVector3Array, y: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for i in tris.size():
		var a := tris[i]
		var b := tris[i + 1 if i % 3 < 2 else i - 2]
		if (a.y - y) * (b.y - y) < 0.0:
			var p := a.lerp(b, (y - a.y) / (b.y - a.y))
			if absf(p.z) > 0.012:
				out = Vector2(minf(out.x, p.x), maxf(out.y, p.x))
	return out


static func _tris(id: String) -> PackedVector3Array:
	id = Fish.base(id)
	if not _faces.has(id):
		var m := make_part("peixe_" + id)
		_faces[id] = m.mesh.get_faces()
		m.free()
	return _faces[id]


## O ponto mais fino antes da nadadeira do rabo: e ali que a mao fecha.
static func tail_of(id: String) -> Vector3:
	id = Fish.base(id)
	if not _tails.has(id):
		var tris := _tris(id)
		var end := 0.0
		for p in tris:
			end = minf(end, p.y)
		var best := INF
		_tails[id] = Vector3(0, end * TAIL, 0)
		for i in 21:
			var y := end * lerpf(0.70, 0.90, i / 20.0)
			var cut := _slice(tris, y)
			if cut.x < cut.y and cut.y - cut.x < best:
				best = cut.y - cut.x
				_tails[id] = Vector3((cut.x + cut.y) * 0.5, y, 0)
	return _tails[id]


static var _faces := {}
static var _tails := {}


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


## Erguido acima da cabeca: o meio dele, no espaco do personagem.
static func lift_at(id: String, size: float) -> Vector3:
	return Vector3(0, LIFT - (0.0 if id == Fish.CHEST.id else (_under(id, -1.0, size).x + _under(id, 1.0, size).x) * 0.5 * size), ahead(id, size))


## Deitado de lado para a camera, inclinado o bastante para a barriga encostar nas duas maos.
static func laid(id: String, size: float, wave := 0.0) -> Basis:
	var tilt := (_under(id, -1.0, size).x - _under(id, 1.0, size).x) * size / (2.0 * HANDS)
	return Basis(Vector3.BACK, tilt - wave) * swim_basis(Vector3.LEFT)


## A barriga em cima de cada mao, a partir do meio da peca (x: altura, y: ao longo do corpo, ainda sem o tamanho).
static func _under(id: String, side: float, size: float) -> Vector2:
	var key := "%s %d %.2f" % [id, side, size]
	if not _bellies.has(key):
		var box := AABB(_tris(id)[0], Vector3.ZERO)
		for p in _tris(id):
			box = box.expand(p)
		var mid := box.get_center()
		var along := (swim_basis(Vector3.LEFT).inverse() * Vector3(side * HANDS, 0, 0)).y / size
		var cut := _slice(_tris(id), mid.y + along)
		_bellies[key] = Vector2((cut.x if cut.x < cut.y else box.position.x) - mid.x, along)
	return _bellies[key]


static var _bellies := {}


## As duas maos espalmadas por baixo do que esta erguido; moved: quanto o corpo se mexeu.
static func lift_grips(sk: Skeleton3D, id: String, size: float, moved := Transform3D.IDENTITY) -> Dictionary:
	var t := sk.global_transform * moved
	var b := t.basis.orthonormalized()
	var out := {}
	for hand: String in ["R", "L"]:
		var side := -1.0 if hand == "R" else 1.0
		var p := Vector3(side * (0.27 if id == Fish.CHEST.id else HANDS), LIFT, ahead(id, size))
		out[hand] = {"point": t * p, "axis": b * Vector3(-side, 0, 0), "weight": 1.0, "shrug": 0.05, "stretch": 0.34, "thumb": true, "grasp": 0.3, "bend": 0.95, "fingers": b * Vector3(side * 0.6, 0, -1)}
	return out
