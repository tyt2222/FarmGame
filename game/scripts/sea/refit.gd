class_name Refit
extends RefCounted
## O conserto e a pintura da traineira, por fora e no quarto, com o Ben no estaleiro (Chat). O casco e o quarto ele conserta de noite, com o barco atracado no
## pier, enquanto o jogador dorme (Skipper). Com os dois prontos da para comprar pinturas, que trocam na hora; as compradas ficam.

const WORKS := {"casco": 450, "quarto": 300}
const TOWN := 8.0              # ate esta distancia da vaga do pier o Ben acha o barco
## A primeira e a de sempre. colors: o que muda em Trawler.PAINTS; a ordem vai pela rede (Net).
const COATS := {
	"vinho": {"name": "Vinho", "price": 0, "colors": {}},
	"marinho": {"name": "Azul-marinho", "price": 120, "colors": {"casco": Color("#27486b"), "teto": Color("#2f6086"), "detalhe": Color("#c4823a"), "chamine": Color("#c4823a"), "fundo": Color("#6b2f2c")}},
	"musgo": {"name": "Verde-musgo", "price": 120, "colors": {"casco": Color("#31573f"), "teto": Color("#4a7350"), "detalhe": Color("#c9a24c"), "chamine": Color("#d6cdbb"), "fundo": Color("#5a3a2c")}},
	"coral": {"name": "Coral", "price": 160, "colors": {"casco": Color("#cf6a55"), "teto": Color("#3c7d84"), "detalhe": Color("#3c7d84"), "chamine": Color("#e2b45c")}},
	"girassol": {"name": "Girassol", "price": 160, "colors": {"casco": Color("#d79a30"), "teto": Color("#34566e"), "detalhe": Color("#34566e"), "chamine": Color("#b8483c")}},
	"lavanda": {"name": "Lavanda", "price": 200, "colors": {"casco": Color("#75659c"), "teto": Color("#544877"), "detalhe": Color("#d7a55a"), "chamine": Color("#9cc0b4")}},
	"carvao": {"name": "Carvão", "price": 200, "colors": {"casco": Color("#2d3239"), "teto": Color("#a33d31"), "detalhe": Color("#a33d31"), "chamine": Color("#d6cdbb"), "cabine": Color("#e4ddd0")}},
}

## O quarto por dentro: lambri e a cor das tabuas de cima; wood deixa a madeira a mostra.
const ROOMS := {
	"ceu": {"name": "Madeira e azul", "price": 0, "panel": Color("#86b4cc"), "wall": Color(1.04, 1.0, 0.94), "wood": true},
	"menta": {"name": "Menta", "price": 80, "panel": Color("#84b397"), "wall": Color("#f6efdd")},
	"terracota": {"name": "Terracota", "price": 80, "panel": Color("#c4745a"), "wall": Color("#f3dfc0")},
	"mostarda": {"name": "Mostarda", "price": 100, "panel": Color("#d9a94c"), "wall": Color("#e6e6d6")},
	"rosa": {"name": "Rosa-chá", "price": 100, "panel": Color("#cf9490"), "wall": Color("#f6e6dc")},
	"noite": {"name": "Azul-noite", "price": 120, "panel": Color("#3f5873"), "wall": Color("#a9bccb")},
}

static var done := {}          # casco, quarto -> true
static var orders := []        # pagos, esperando a noite
static var owned := ["vinho"]
static var coat := "vinho"
static var owned_rooms := ["ceu"]
static var room := "ceu"
static var fresh := false      # ficou pronto e o jogador ainda nao falou com o Ben


static func finished() -> bool:
	return WORKS.keys().all(func(k: String) -> bool: return done.has(k))


static func order(work: String) -> bool:
	if done.has(work) or work in orders or Bag.coins < WORKS[work]:
		return false
	Bag.coins -= WORKS[work]
	orders.append(work)
	return true


## A noite passou. Com o barco na cidade, o que foi pago fica pronto; devolve o que ficou.
static func overnight(in_town: bool) -> Array:
	if not in_town or orders.is_empty():
		return []
	var ready := orders
	orders = []
	for k: String in ready:
		done[k] = true
	fresh = true
	return ready


## Compra, se ainda nao e do jogador, e passa a usar.
static func paint(id: String) -> bool:
	if not finished():
		return false
	if not id in owned:
		if Bag.coins < COATS[id].price:
			return false
		Bag.coins -= COATS[id].price
		owned.append(id)
	coat = id
	return true


static func paint_room(id: String) -> bool:
	if not finished():
		return false
	if not id in owned_rooms:
		if Bag.coins < ROOMS[id].price:
			return false
		Bag.coins -= ROOMS[id].price
		owned_rooms.append(id)
	room = id
	return true


static func apply(ship: Trawler) -> void:
	wear(ship, done.has("casco"), coat)


static func wear(ship: Trawler, hull: bool, id: String) -> void:
	ship.rust = 0.0 if hull else 1.0
	ship.paints = Trawler.PAINTS.merged(COATS[id].colors, true)
	ship.refresh()


## O estado do casco num numero so, para os amigos verem.
static func code() -> int:
	return COATS.keys().find(coat) * 2 + (1 if done.has("casco") else 0)


static func wear_code(ship: Trawler, n: int) -> void:
	wear(ship, n & 1 == 1, COATS.keys()[clampi(n >> 1, 0, COATS.size() - 1)])


# ------------------------------------------------------------------ save
static func store() -> Dictionary:
	return {"feito": done.keys(), "pedido": orders, "pinturas": owned, "pintura": coat, "pinturas_quarto": owned_rooms, "pintura_quarto": room, "novidade": fresh}


static func restore(from: Dictionary) -> void:
	done = {}
	for k: Variant in from.get("feito", []):
		if WORKS.has(k):
			done[k] = true
	orders = (from.get("pedido", []) as Array).filter(func(k: Variant) -> bool: return WORKS.has(k) and not done.has(k))
	owned = (from.get("pinturas", []) as Array).filter(func(k: Variant) -> bool: return COATS.has(k) and k != "vinho")
	owned.push_front("vinho")
	var worn := str(from.get("pintura", "vinho"))
	coat = worn if worn in owned else "vinho"
	owned_rooms = (from.get("pinturas_quarto", []) as Array).filter(func(k: Variant) -> bool: return ROOMS.has(k) and k != "ceu")
	owned_rooms.push_front("ceu")
	var walls := str(from.get("pintura_quarto", "ceu"))
	room = walls if walls in owned_rooms else "ceu"
	fresh = bool(from.get("novidade", false))
