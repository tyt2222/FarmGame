class_name Furniture
extends RefCounted
## Os moveis do barco, no quarto e no conves: o que o jogador comprou do Ben, o que esta guardado e onde pos cada um (Decorate arruma). Os modelos sao
## de quarters_furniture() em tools/build_trawler.py, com o meio no chao e a frente para +Z.

const HALF := 1.80             # ate onde vai um movel, dos lados
const BACK := 3.36
const FRONT := 0.05
const LADDER := {"pos": Vector2(0.55, -2.83), "yaw": 0.0, "size": Vector2(0.62, 1.12)}     # a escada e o pe dela ficam livres
const TUCK := 0.24             # quanto a cadeira entra debaixo da mesa
const GAP := 0.28              # do movel ate quem esta de pe ao lado
const MOST := 12               # moveis no conves: vao pela rede
const RIM := 0.15              # do costado ate um movel
const STERN := Vector3(2.97, 0.16, 1.295)      # a popa por dentro: onde fica nas quinas, quanto o meio avanca e a meia largura (transom, em build_trawler.py)
## No conves ficam livres a cabine, a frente da porta e os dois portalos.
const DECK_KEEP := [{"pos": Vector2(0, 1.52), "yaw": 0.0, "size": Vector2(2.12, 2.90)}, {"pos": Vector2(-0.39, -0.16), "yaw": 0.0, "size": Vector2(0.74, 0.56)},
	{"pos": Vector2(1.2, -1.75), "yaw": 0.0, "size": Vector2(0.62, 0.8)}, {"pos": Vector2(-1.2, -1.75), "yaw": 0.0, "size": Vector2(0.62, 0.8)}]
## size: largura e fundo; tall: altura. A cama e o bau ja vem com o barco e nao se guardam.
const KINDS := {
	"cama": {"name": "Cama", "price": 0, "size": Vector2(1.30, 1.99), "tall": 0.8},
	"mesa": {"name": "Mesa", "price": 90, "size": Vector2(1.04, 0.84), "tall": 0.77},
	"cadeira": {"name": "Cadeira", "price": 45, "size": Vector2(0.46, 0.48), "tall": 0.9},
	"bau": {"name": "Baú", "price": 0, "size": Vector2(0.74, 0.52), "tall": 0.54},
	"relogio": {"name": "Relógio de chão", "price": 160, "size": Vector2(0.56, 0.42), "tall": 1.9},
	"bancada": {"name": "Mesa de trabalho", "price": 70, "size": Vector2(1.12, 0.62), "tall": 1.0},
	"caixote": {"name": "Caixote", "price": 0, "size": Vector2(0.52, 0.52), "tall": 0.5},
	"barril": {"name": "Barril", "price": 0, "size": Vector2(0.44, 0.44), "tall": 0.54},
}
const SALE := ["mesa", "cadeira", "relogio", "bancada"]           # o Ben vende
const GOODS := ["mesa", "cadeira", "relogio", "bancada", "caixote", "barril"]     # os que se guardam; o numero vai pela rede: novo so no fim
const FACE := Vector3(0, 1.62, 0.196)      # o meio do mostrador
const SWING := Vector3(0, 1.32, 0.150)     # de onde pende o pendulo

static var stored := {}                    # especie -> quantos guardados
static var given := false                  # a mesa de trabalho ja veio com o quarto reformado
static var placed := _start()              # {id, pos, yaw, deck: no conves, com pos no espaco do barco}


static func _start() -> Array:
	return [{"id": "cama", "pos": Vector2(-1.13, -2.345), "yaw": 0.0}]


## O bau do antigo pescador continua no quarto depois da reforma, no primeiro canto livre.
static func keep_trunk() -> void:
	if owned("bau") > 0:
		return
	for at: Vector3 in [Vector3(1.52, -2.98, -PI * 0.5), Vector3(1.52, -2.2, -PI * 0.5), Vector3(1.52, -0.6, -PI * 0.5), Vector3(1.52, -1.4, -PI * 0.5), Vector3(-1.52, -0.6, PI * 0.5), Vector3(1.4, -3.08, 0.0), Vector3(-0.6, -0.4, PI)]:
		var p := {"id": "bau", "pos": Vector2(at.x, at.y), "yaw": at.z}
		p.pos = inside(p)
		if fits(p):
			placed.append(p)
			return


## A mesa de trabalho tambem, uma vez so; sem canto livre, fica guardada.
static func keep_bench() -> void:
	if given:
		return
	given = true
	for at: Vector3 in [Vector3(-1.5, -0.65, PI * 0.5), Vector3(1.5, -0.65, -PI * 0.5), Vector3(1.5, -1.4, -PI * 0.5), Vector3(1.5, -2.2, -PI * 0.5), Vector3(0, -0.3, PI)]:
		var p := {"id": "bancada", "pos": Vector2(at.x, at.y), "yaw": at.z}
		p.pos = inside(p)
		if fits(p):
			placed.append(p)
			return
	keep("bancada")


static func owned(id: String) -> int:
	return int(stored.get(id, 0)) + placed.filter(func(p: Dictionary) -> bool: return p.id == id).size()


static func buy(id: String) -> bool:
	if Bag.coins < KINDS[id].price:
		return false
	Bag.coins -= KINDS[id].price
	keep(id)
	return true


static func keep(id: String) -> void:
	stored[id] = int(stored.get(id, 0)) + 1


# ------------------------------------------------------------------ onde cabe
static func _axes(p: Dictionary) -> Array:
	return [Vector2(cos(p.yaw), -sin(p.yaw)), Vector2(sin(p.yaw), cos(p.yaw))]


static func _size(p: Dictionary) -> Vector2:
	return p.size if p.has("size") else KINDS[p.id].size


## Encosta nas paredes em vez de atravessar.
static func inside(p: Dictionary) -> Vector2:
	var a := _axes(p)
	var h := _size(p) * 0.5
	var r := Vector2(absf(a[0].x) * h.x + absf(a[1].x) * h.y, absf(a[0].y) * h.x + absf(a[1].y) * h.y)
	if on_deck(p):
		var out := minf((absf(p.pos.x) + r.x) / STERN.z, 1.0)
		var z := clampf(p.pos.y, r.y - STERN.x - STERN.y * (1.0 - out * out), 2.70 - r.y)
		var wide := maxf(minf(Trawler.half(z - r.y), Trawler.half(z + r.y)) - RIM - r.x, 0.0)
		return Vector2(clampf(p.pos.x, -wide, wide), z)
	return Vector2(clampf(p.pos.x, r.x - HALF, HALF - r.x), clampf(p.pos.y, r.y - BACK, -FRONT - r.y))


static func _hit(a: Dictionary, b: Dictionary) -> bool:
	var d: Vector2 = b.pos - a.pos
	var trim := TUCK * 2.0 if [a.get("id", ""), b.get("id", "")] in [["mesa", "cadeira"], ["cadeira", "mesa"]] else 0.0
	var ha := _size(a) * 0.5 - Vector2.ONE * (trim * 0.5 if a.get("id", "") == "mesa" else 0.0)
	var hb := _size(b) * 0.5 - Vector2.ONE * (trim * 0.5 if b.get("id", "") == "mesa" else 0.0)
	var xa := _axes(a)
	var xb := _axes(b)
	for n: Vector2 in xa + xb:
		if absf(d.dot(n)) >= absf(xa[0].dot(n)) * ha.x + absf(xa[1].dot(n)) * ha.y + absf(xb[0].dot(n)) * hb.x + absf(xb[1].dot(n)) * hb.y - 0.002:
			return false
	return true


static func fits(p: Dictionary) -> bool:
	var keep := DECK_KEEP if on_deck(p) else [LADDER]
	return not keep.any(func(q: Dictionary) -> bool: return _hit(p, q)) and not there(on_deck(p)).any(func(q: Dictionary) -> bool: return not is_same(q, p) and _hit(p, q))


static func on_deck(p: Dictionary) -> bool:
	return p.get("deck", false)


## Os moveis postos no conves, ou os do quarto.
static func there(deck: bool) -> Array:
	return placed.filter(func(p: Dictionary) -> bool: return on_deck(p) == deck)


## Ha o que arrumar no conves?
static func for_deck() -> bool:
	return stored.values().any(func(n: int) -> bool: return n > 0) or not there(true).is_empty()


## Distancia de um ponto do quarto ate o movel; 0 = em cima dele.
static func distance(p: Dictionary, at: Vector2) -> float:
	var d: Vector2 = at - p.pos
	var a := _axes(p)
	var out := Vector2(absf(d.dot(a[0])), absf(d.dot(a[1]))) - _size(p) * 0.5
	return Vector2(maxf(out.x, 0.0), maxf(out.y, 0.0)).length()


static func clear(at: Vector2) -> bool:
	return absf(at.x) < HALF - 0.1 and at.y < -0.25 and at.y > 0.25 - BACK and there(false).all(func(p: Dictionary) -> bool: return distance(p, at) > GAP - 0.02)


static func bed() -> Dictionary:
	for p: Dictionary in placed:
		if p.id == "cama":
			return p
	return {}


## Onde se acorda: em pe do lado livre da cama ou, sem lugar, no pe da escada.
static func bedside() -> Vector3:
	var b := bed()
	var a := _axes(b)
	for s: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var at: Vector2 = b.pos + a[0] * s.x * (_size(b).x * 0.5 + GAP) + a[1] * s.y * (_size(b).y * 0.5 + GAP)
		if clear(at):
			return Vector3(at.x, 0, at.y)
	return Vector3(Skipper.LADDER.x, 0, Skipper.LADDER.z)


## Os assentos do quarto, para o Seats: cada cadeira.
static func seats() -> Array:
	return there(false).filter(func(p: Dictionary) -> bool: return p.id == "cadeira").map(func(p: Dictionary) -> Dictionary:
		return {"top": Skipper.ROOM_AT + Vector3(p.pos.x, 0.47, p.pos.y), "yaw": p.yaw, "pose": "sentado_cadeira"})


## E os do conves, que andam com o barco.
static func deck_seats(ship: Trawler) -> Array:
	return there(true).filter(func(p: Dictionary) -> bool: return p.id == "cadeira").map(func(p: Dictionary) -> Dictionary:
		return {"top": ship.global_transform * Vector3(p.pos.x, Trawler.DECK + 0.47, p.pos.y), "yaw": ship.rotation.y + p.yaw, "pose": "sentado_cadeira"})


## Os do conves em numeros, para os amigos: especie, x, z e giro.
static func tell_deck() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: Dictionary in there(true).slice(0, MOST):
		out.append_array([GOODS.find(p.id), p.pos.x, p.pos.y, p.yaw])
	return out


# ------------------------------------------------------------------ modelo
## Poe o movel no conves desta traineira; a colisao e do proprio barco. Devolve {node, shape}.
static func aboard(ship: Trawler, p: Dictionary, houses: Houses) -> Dictionary:
	var kind: Dictionary = KINDS[p.id]
	var node := make(p.id, houses)
	ship.add_child(node)
	Weather.afloat(node)
	settle(node, p)
	return {"node": node, "shape": ship._box(node.position + Vector3(0, kind.tall * 0.5, 0), Vector3(kind.size.x, kind.tall, kind.size.y), node.basis)}


static func settle(node: Node3D, p: Dictionary) -> void:
	node.transform = Transform3D(Basis(Vector3.UP, p.yaw), Vector3(p.pos.x, Trawler.DECK if on_deck(p) else 0.0, p.pos.y))


static func make(id: String, houses: Houses) -> Node3D:
	if id == "bau":
		return Trunk.new()
	var out := Node3D.new()
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if id in ["caixote", "barril"]:      # os mesmos que boiam no mar
		var m := Flotsam.make_piece(id)
		m.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.236, 0)) if id == "caixote" else Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.27, 0))
		out.add_child(m)
		return out
	var model: Node3D = load("res://assets/cabin_furniture.glb").instantiate()
	_dress(model, id, houses, out)
	if id == "relogio":
		for part: String in ["pendulo", "hora", "minuto"]:
			var pivot := Node3D.new()
			pivot.name = part
			pivot.position = SWING if part == "pendulo" else FACE
			out.add_child(pivot)
			_dress(model, part, houses, pivot)
	model.free()
	return out


static func _dress(model: Node3D, id: String, houses: Houses, to: Node3D) -> void:
	for part: Array in [["_int_moveis", "driftwood", Color(1.08, 0.96, 0.84)], ["_int_pano", "props", Color.WHITE]]:
		if model.find_child(id + part[0]):
			HouseBuilder.piece(model, id + part[0], HouseBuilder.weathered(part[1], 0.0, part[2], -100000.0), Transform3D.IDENTITY, to)
	houses.builder.surfaces(model, id + "_int_t_", -100000.0, Transform3D.IDENTITY, to)


## Os ponteiros marcam a hora do jogo e o pendulo balanca.
static func tick(clock: Node3D, t: float) -> void:
	(clock.get_node("hora") as Node3D).rotation.z = -fposmod(DayNight.hour, 12.0) / 12.0 * TAU
	(clock.get_node("minuto") as Node3D).rotation.z = -fposmod(DayNight.hour, 1.0) * TAU
	(clock.get_node("pendulo") as Node3D).rotation.z = 0.085 * sin(t * PI)


# ------------------------------------------------------------------ save
static func store() -> Dictionary:
	return {"guardados": stored, "bancada": given, "postos": placed.map(func(p: Dictionary) -> Array: return [p.id, p.pos.x, p.pos.y, p.yaw, on_deck(p)])}


static func restore(from: Dictionary) -> void:
	stored = {}
	placed = []
	given = from.get("bancada", false) == true
	var kept: Dictionary = from.get("guardados", {})
	for id: String in GOODS:
		if int(kept.get(id, 0)) > 0:
			stored[id] = int(kept[id])
	for p: Variant in from.get("postos", []):
		if p is Array and p.size() >= 4 and KINDS.has(p[0]) and not (p[0] == "cama" and not bed().is_empty()):
			placed.append({"id": str(p[0]), "pos": Vector2(p[1], p[2]), "yaw": float(p[3]), "deck": p.size() > 4 and p[4] == true and not p[0] in ["cama", "bau"]})
	for p: Dictionary in there(true):      # o que estava na proa antes de a cabine crescer volta para o guardado
		if DECK_KEEP.any(func(q: Dictionary) -> bool: return _hit(p, q)):
			placed.erase(p)
			stored[p.id] = int(stored.get(p.id, 0)) + 1
	if bed().is_empty():
		placed = _start() + placed
