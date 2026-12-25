class_name Refit
extends RefCounted
## O conserto e a pintura da traineira, por fora e no quarto, com o Ben no estaleiro (Chat). O casco e o quarto ele conserta de noite, com o barco atracado no
## pier, enquanto o jogador dorme (Skipper). Com os dois prontos da para comprar pinturas, que trocam na hora; as compradas ficam:
## conjuntos de cores, estampas do casco, latas de tinta (uma vale para qualquer peca), e no quarto cores e papeis de parede.
## Vale sempre a ultima escolha: um conjunto cobre as cores das pecas, uma estampa traz a cor de casco que combina com ela.

const WORKS := {"casco": 250, "quarto": 180}
const WOOD := {"casco": 20, "quarto": 12}      # madeira, alem das moedas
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

const TIN := 40                # uma lata de tinta
## A ordem vai pela rede (Net), ate 15 latas.
const TINS := {
	"branco": ["Branco", Color("#ece4d3")], "creme": ["Creme", Color("#e0c998")], "amarelo": ["Amarelo", Color("#e8b63a")], "laranja": ["Laranja", Color("#d9743a")],
	"vermelho": ["Vermelho", Color("#b23a30")], "rosa": ["Rosa", Color("#e795ad")], "roxo": ["Roxo", Color("#75599c")], "rali": ["Azul-rali", Color("#2456ac")],
	"ceu": ["Azul-céu", Color("#7fb2cc")], "menta": ["Menta", Color("#74b8ac")], "verde": ["Verde", Color("#3f7350")], "cinza": ["Cinza", Color("#6d828e")], "marrom": ["Marrom", Color("#6e4632")], "preto": ["Preto", Color("#2d3239")],
}
## As pecas de fora que se pintam em separado, e o que cada uma pega de Trawler.PAINTS.
const PARTS := {"casco": ["casco"], "cabine": ["cabine"], "teto": ["teto"], "detalhes": ["detalhe", "chamine"], "borda": ["borda"]}
## Estampas do casco (tools/make_prints.py). parts: as cores que vem com ela; mark: o pedaco que serve de icone. Ate 15.
const PRINTS := {
	"": {"name": "Sem estampa", "price": 0},
	"rali": {"name": "Rali estelar", "price": 220, "parts": {"casco": "rali"}, "mark": Rect2(304, 34, 82, 74)},
	"magica": {"name": "Garota mágica", "price": 260, "parts": {"casco": "rosa"}, "mark": Rect2(163, 34, 100, 78)},
	"chamas": {"name": "Chamas", "price": 200, "parts": {"casco": "preto"}, "mark": Rect2(190, 28, 120, 80)},
	"ondas": {"name": "Ondas", "price": 180, "parts": {"casco": "branco"}, "mark": Rect2(236, 22, 90, 90)},
	"tubarao": {"name": "Tubarão", "price": 220, "parts": {"casco": "cinza"}, "mark": Rect2(60, 28, 118, 84)},
	"polvo": {"name": "Polvo", "price": 220, "parts": {"casco": "menta"}, "mark": Rect2(172, 32, 88, 80)},
	"flores": {"name": "Hibiscos", "price": 180, "parts": {"casco": "branco"}, "mark": Rect2(260, 24, 88, 88)},
	"retro": {"name": "Faixas retrô", "price": 160, "parts": {"casco": "creme"}, "mark": Rect2(278, 32, 80, 80)},
}
## O quarto por dentro. panel: o lambri; wall: as tabuas de cima; wood deixa a madeira a mostra; paper cobre com papel de parede.
const ROOMS := {
	"ceu": {"name": "Madeira e azul", "price": 0, "panel": Color("#86b4cc"), "wall": Color(1.04, 1.0, 0.94), "wood": true},
	"menta": {"name": "Menta", "price": 80, "panel": Color("#84b397"), "wall": Color("#f6efdd")},
	"terracota": {"name": "Terracota", "price": 80, "panel": Color("#c4745a"), "wall": Color("#f3dfc0")},
	"mostarda": {"name": "Mostarda", "price": 100, "panel": Color("#d9a94c"), "wall": Color("#e6e6d6")},
	"rosa": {"name": "Rosa-chá", "price": 100, "panel": Color("#cf9490"), "wall": Color("#f6e6dc")},
	"noite": {"name": "Azul-noite", "price": 120, "panel": Color("#3f5873"), "wall": Color("#a9bccb")},
	"p_estrelas": {"name": "Estrelas de rali", "price": 150, "panel": Color("#e8c23f"), "paper": "estrelas"},
	"p_magica": {"name": "Garota mágica", "price": 170, "panel": Color("#b79ada"), "paper": "magica"},
	"p_ondas": {"name": "Ondas", "price": 140, "panel": Color("#ece4d3"), "paper": "ondas"},
	"p_peixes": {"name": "Peixinhos", "price": 140, "panel": Color("#5f94ac"), "paper": "peixes"},
	"p_folhas": {"name": "Selva", "price": 150, "panel": Color("#e0c998"), "paper": "folhas"},
	"p_gatos": {"name": "Gatos", "price": 170, "panel": Color("#7a4c36"), "paper": "gatos"},
	"p_estrelado": {"name": "Constelações", "price": 170, "panel": Color("#6474a6"), "paper": "estrelado"},
	"p_limoes": {"name": "Limões", "price": 140, "panel": Color("#f0d264"), "paper": "limoes"},
}
## O que se escolhe no mostruario -> onde fica guardado o que ja e do jogador.
const SHELVES := {"conjunto": "conjunto", "estampa": "estampa", "casco": "tinta", "cabine": "tinta", "teto": "tinta", "detalhes": "tinta", "borda": "tinta",
	"parede": "parede", "papel": "parede", "lambri": "tinta"}

static var done := {}          # casco, quarto -> true
static var orders := []        # pagos, esperando a noite
static var owned := _first()
static var look := _plain()    # o que esta em uso: conjunto, estampa, a lata de cada peca ("" = a do conjunto), parede e lambri
static var fresh := false      # ficou pronto e o jogador ainda nao falou com o Ben


static func finished() -> bool:
	return WORKS.keys().all(func(k: String) -> bool: return done.has(k))


static func order(work: String) -> bool:
	if done.has(work) or work in orders or Bag.coins < WORKS[work] or not Bag.spend("madeira", WOOD[work]):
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


static func _first() -> Dictionary:
	return {"conjunto": ["vinho"], "estampa": [""], "tinta": [""], "parede": ["ceu"]}


static func _plain() -> Dictionary:
	return {"conjunto": "vinho", "estampa": "", "casco": "", "cabine": "", "teto": "", "detalhes": "", "borda": "", "parede": "ceu", "lambri": ""}


# ------------------------------------------------------------------ mostruario
static func shelf(kind: String) -> Array:
	match kind:
		"conjunto":
			return COATS.keys()
		"estampa":
			return PRINTS.keys()
		"parede", "papel":
			return ROOMS.keys().filter(func(k: String) -> bool: return ROOMS[k].has("paper") == (kind == "papel"))
	return [""] + TINS.keys()


static func price(kind: String, id: String) -> int:
	match kind:
		"conjunto":
			return COATS[id].price
		"estampa":
			return PRINTS[id].price
		"parede", "papel":
			return ROOMS[id].price
	return TIN if id != "" else 0


static func has(kind: String, id: String) -> bool:
	return id in owned[SHELVES[kind]]


static func worn(kind: String) -> String:
	return look["parede" if kind == "papel" else kind]


## Como tudo ficaria com esta escolha.
static func with(kind: String, id: String) -> Dictionary:
	var out := look.duplicate()
	if kind == "papel":
		kind = "parede"
	if kind == "estampa":      # leva embora as cores que vieram com a anterior
		var old: Dictionary = PRINTS[look.estampa].get("parts", {})
		for part: String in old:
			if out[part] == old[part]:
				out[part] = ""
		out.merge(PRINTS[id].get("parts", {}), true)
	elif kind == "conjunto":
		for part: String in PARTS:
			out[part] = ""
	elif kind == "parede":
		out.lambri = ""
	out[kind] = id
	return out


## Compra, se ainda nao e do jogador, e passa a usar.
static func take(kind: String, id: String) -> bool:
	if not finished():
		return false
	if not has(kind, id):
		if Bag.coins < price(kind, id):
			return false
		Bag.coins -= price(kind, id)
		owned[SHELVES[kind]].append(id)
	look = with(kind, id)
	return true


static func colors(how: Dictionary) -> Dictionary:
	var out: Dictionary = Trawler.PAINTS.merged(COATS[how.conjunto].colors, true)
	for part: String in PARTS:
		if how[part] != "":
			for paint: String in PARTS[part]:
				out[paint] = TINS[how[part]][1]
	return out


static func panel(how: Dictionary) -> Color:
	return TINS[how.lambri][1] if how.lambri != "" else ROOMS[how.parede].panel


static func apply(ship: Trawler) -> void:
	wear(ship, done.has("casco"), look)


static func wear(ship: Trawler, hull: bool, how: Dictionary) -> void:
	ship.rust = 0.0 if hull else 1.0
	ship.paints = colors(how)
	ship.print_id = how.estampa if hull else ""
	ship.refresh()


## O casco num numero so, para os amigos verem: conserto, conjunto, estampa e a lata de cada peca, quatro bits cada.
static func code() -> int:
	var n: int = PRINTS.keys().find(look.estampa) * 16 + COATS.keys().find(look.conjunto)
	for part: String in PARTS:
		n = n * 16 + TINS.keys().find(look[part]) + 1
	return n * 2 + (1 if done.has("casco") else 0)


static func wear_code(ship: Trawler, n: int) -> void:
	var how := _plain()
	var bits := n >> 1
	var parts := PARTS.keys()
	parts.reverse()
	for part: String in parts:
		how[part] = ([""] + TINS.keys())[clampi(bits & 15, 0, TINS.size())]
		bits >>= 4
	how.conjunto = COATS.keys()[clampi(bits & 15, 0, COATS.size() - 1)]
	how.estampa = PRINTS.keys()[clampi((bits >> 4) & 15, 0, PRINTS.size() - 1)]
	wear(ship, n & 1 == 1, how)


# ------------------------------------------------------------------ save
static func store() -> Dictionary:
	return {"feito": done.keys(), "pedido": orders, "tem": owned, "usa": look, "novidade": fresh}


static func restore(from: Dictionary) -> void:
	done = {}
	for k: Variant in from.get("feito", []):
		if WORKS.has(k):
			done[k] = true
	orders = (from.get("pedido", []) as Array).filter(func(k: Variant) -> bool: return WORKS.has(k) and not done.has(k))
	# antes das estampas o save so tinha o conjunto e a cor do quarto
	var mine: Dictionary = from.get("tem", {"conjunto": from.get("pinturas", []), "parede": from.get("pinturas_quarto", [])})
	var used: Dictionary = from.get("usa", {"conjunto": from.get("pintura", "vinho"), "parede": from.get("pintura_quarto", "ceu")})
	var all := {"conjunto": COATS, "estampa": PRINTS, "tinta": TINS, "parede": ROOMS}
	owned = _first()
	for stock: String in owned:
		for k: Variant in mine.get(stock, []):
			if all[stock].has(k) and not k in owned[stock]:
				owned[stock].append(str(k))
	look = _plain()
	for kind: String in look:
		var id := str(used.get(kind, look[kind]))
		if id == "" and kind != "conjunto" and kind != "parede" or (all[SHELVES[kind]] as Dictionary).has(id):
			look[kind] = id
	fresh = bool(from.get("novidade", false))
