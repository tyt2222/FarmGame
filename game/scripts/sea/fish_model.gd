class_name FishModel
extends RefCounted
## O peixe em 3D: as pecas de fishing.glb, o tamanho e o lugar em que aparece depois de pescado.

const FLOAT := 1.66             # altura da barriga do peixe mostrado, por cima do cabelo e do chapeu
const HINGE := Vector3(0, 0.24, -0.17)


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


## O tamanho do peixe mostrado: o comprimento de verdade (cm) e mais um pouco, para impressionar. Os miudos crescem, para nao sumirem, e acima de
## 1,60 m cresce so a metade, para caber na tela.
static func show_size(id: String, cm: float) -> float:
	var long := maxf(cm * 0.0115, 0.38 * float(Fish.RARE.get(Fish.rare(id), {}).get("hang", 1.0)))
	return minf((long if long < 1.6 else 1.6 + (long - 1.6) * 0.5) / _long(id), 3.0)


## O comprimento do modelo (m).
static func _long(id: String) -> float:
	var box := AABB(_tris(id)[0], Vector3.ZERO)
	for p in _tris(id):
		box = box.expand(p)
	return box.size.y


static func _tris(id: String) -> PackedVector3Array:
	id = Fish.base(id)
	if not _faces.has(id):
		var m := make_part("peixe_" + id)
		_faces[id] = m.mesh.get_faces()
		m.free()
	return _faces[id]


static var _faces := {}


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


## Acima da cabeca, sem ninguem segurar: o meio dele, no espaco do personagem.
static func float_at(id: String, size: float) -> Vector3:
	if id == Fish.CHEST.id:
		return Vector3(0, FLOAT, 0.10)
	var low := INF
	var high := -INF
	for p in _tris(id):
		low = minf(low, p.x)
		high = maxf(high, p.x)
	return Vector3(0, FLOAT + (high - low) * 0.5 * size, 0.10)
