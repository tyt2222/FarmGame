class_name RodParts
extends RefCounted
## A vara montada: canico, molinete e linha. As tres do antigo pescador (as de numero 0) nunca se perdem; as outras se compram do
## Otto, vem nos baus pescados (find) ou de uma missao (Errands), e e ele quem troca (RodBench). Modelos: rod.glb (tools/build_rod.py).

const SLOTS := ["canico", "molinete", "linha"]
const TITLES := ["Caniço", "Molinete", "Linha"]
## Cada bonus multiplica o que a pesca (Fishing) ja usa; o que falta vale 1. cast: ate onde arremessa; heavy: quanto a forca do peixe
## estica a linha; reel: quao depressa recolhe; tight: quanto a linha estica ao puxar; snap: quanto aguenta no vermelho; wait: a demora
## para morder; luck: raros e baus. price: o Otto vende; from: de onde vem, se nao; find: peso no bau, perto da praia e em alto-mar.
const ALL := {
	"canico": [
		{"name": "Caniço do pescador", "note": "Madeira gasta e pano. Faz de tudo um pouco."},
		{"name": "Caniço de bambu", "note": "Leve: joga longe, mas sofre com peixe forte.", "price": 150, "cast": 1.35, "heavy": 1.35},
		{"name": "Caniço de alto-mar", "note": "Reforçado: cansa peixe forte, mas joga perto.", "from": "o vovô Jonah tem um guardado", "cast": 0.80, "heavy": 0.50}],
	"molinete": [
		{"name": "Molinete de madeira", "note": "Range um pouco. Faz de tudo um pouco."},
		{"name": "Molinete de latão", "note": "Recolhe depressa, mas estica mais a linha.", "price": 180, "reel": 1.40, "tight": 1.20},
		{"name": "Molinete de tambor", "note": "Recolhe devagar e quase não estica a linha.", "from": "nos baús do fundo do mar", "find": [1.0, 1.0], "reel": 0.85, "tight": 0.72}],
	"linha": [
		{"name": "Linha de algodão", "note": "Simples e honesta. Faz de tudo um pouco."},
		{"name": "Linha trançada", "note": "Difícil de arrebentar, mas o peixe desconfia.", "from": "nos baús do fundo do mar", "find": [1.0, 1.0], "snap": 2.2, "wait": 1.35},
		{"name": "Linha dourada", "note": "Atrai raros e baús, mas arrebenta fácil.", "from": "nos baús de alto-mar, bem rara", "find": [0.0, 0.45], "snap": 0.6, "luck": 1.8}],
}
const ODDS := [0.35, 0.50]       # quanto bau traz uma peca que falta: perto da praia, em alto-mar
const COLORS := ["#e9dfc4", "#7cc489", "#ffdc7a"]      # cada linha, no ar
const KNOBS := [Vector3(0.040, -0.052, 0), Vector3(0.030, -0.058, 0), Vector3(0.058, -0.060, 0)]      # o punho de cada manivela

static var worn: Array = [0, 0, 0]
static var owned: Array = []       # "canico_1"...
static var news := false           # achou uma peca e ainda nao foi ao Otto
static var _meshes := {}
static var _skins := {}


# ------------------------------------------------------------------ o que tem
static func info(id: String) -> Dictionary:
	return ALL[id.get_slice("_", 0)][int(id.get_slice("_", 1))]


static func real(id: String) -> bool:
	return id.count("_") == 1 and ALL.has(id.get_slice("_", 0)) and id.get_slice("_", 1) in ["1", "2"]


static func has(slot: int, k: int) -> bool:
	return k == 0 or "%s_%d" % [SLOTS[slot], k] in owned


## Ganhou uma peca, que ainda e preciso levar ao Otto.
static func gain(id: String) -> void:
	if not id in owned:
		owned.append(id)
		news = true


static func buy(slot: int, k: int) -> bool:
	var price: int = ALL[SLOTS[slot]][k].get("price", -1)
	if has(slot, k) or price < 0 or Bag.coins < price:
		return false
	Bag.coins -= price
	owned.append("%s_%d" % [SLOTS[slot], k])
	return true


## A peca que vem num bau, ou "": so das que faltam.
static func find(deep: bool) -> String:
	if randf() > ODDS[int(deep)]:
		return ""
	var sum := 0.0
	var left := {}
	for slot in 3:
		for k in 3:
			var w: float = ALL[SLOTS[slot]][k].get("find", [0.0, 0.0])[int(deep)]
			if w > 0.0 and not has(slot, k):
				left["%s_%d" % [SLOTS[slot], k]] = w
				sum += w
	var x := randf() * sum
	for id: String in left:
		x -= left[id]
		if x <= 0.0:
			return id
	return ""


## Os tres bonus juntos.
static func bonus(what: String, k := worn) -> float:
	var out := 1.0
	for i in 3:
		out *= float(ALL[SLOTS[i]][k[i]].get(what, 1.0))
	return out


## Num numero so, para mandar aos amigos.
static func code() -> int:
	return worn[0] * 9 + worn[1] * 3 + worn[2]


static func from_code(n: int) -> Array:
	n = clampi(n, 0, 26)
	return [n / 9, n / 3 % 3, n % 3]


static func store() -> Dictionary:
	return {"usa": worn, "tem": owned, "nova": news}


static func restore(from: Dictionary) -> void:
	owned = Array(from.get("tem", [])).filter(func(id: Variant) -> bool: return id is String and real(id))
	news = bool(from.get("nova", false))
	worn = [0, 0, 0]
	var use: Array = from.get("usa", [])
	for i in mini(use.size(), 3):
		var k := clampi(int(use[i]), 0, 2)
		worn[i] = k if has(i, k) else 0


# ------------------------------------------------------------------ o modelo
static func piece(part: String, sheet := "vara") -> MeshInstance3D:
	if _meshes.is_empty():
		var model: Node3D = load("res://assets/rod.glb").instantiate()
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(m.name)] = m.mesh
		model.free()
	if not _skins.has(sheet):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/part.gdshader")
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % sheet))
		_skins[sheet] = mat
	var out := MeshInstance3D.new()
	out.mesh = _meshes[part]
	out.material_override = _skins[sheet]
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return out


## A vara com estas partes: o canico, e nele o resto. A manivela gira em X.
static func make(k: Array = [0, 0, 0]) -> MeshInstance3D:
	var rod := piece("canico_%d" % k[0])
	rod.name = "vara"
	for part: Array in [["molinete", "molinete_%d" % k[1]], ["carretel", "carretel_%d_%d" % [k[1], k[2]]], ["fio", "fio_%d_%d" % [k[0], k[2]]], ["manivela", "manivela_%d" % k[1]]]:
		var m := piece(part[1])
		m.name = part[0]
		rod.add_child(m)
	(rod.get_node("manivela") as Node3D).position = Fishing.CRANK
	return rod


static func bend(rod: MeshInstance3D, v: float) -> void:
	rod.set_blend_shape_value(0, v)
	(rod.get_node("fio") as MeshInstance3D).set_blend_shape_value(0, v)


## So uma parte, para o icone.
static func sample(slot: int, k: int) -> MeshInstance3D:
	if slot == 0:
		return piece("cabo_%d" % k)
	if slot == 2:
		return piece("rolo_%d" % k)
	var m := piece("molinete_%d" % k)
	m.add_child(piece("carretel_%d_0" % k))
	var crank := piece("manivela_%d" % k)
	crank.position = Fishing.CRANK
	m.add_child(crank)
	return m
