class_name Fish
extends RefCounted
## As especies, os raros e o bau do tesouro: os dados, o sorteio, o tamanho e o preco. O modelo e com FishModel; a pesca, com Fishing.

## Mesma ordem de tools/fish_shapes.py. open: so em alto-mar; pull: forca na linha; fat: quilos por metro cubico de comprimento;
## price: moedas por peixe e por quilo; tint: a cor do nome.
## way: o jeito de lutar (ver Fishing._temper); lift: grande, erguido acima da cabeca com as duas maos (os outros, pelo rabo com uma so);
## cell: o vulto dele em fish_shade.png (px).
const ALL := [
	{"id": "sardinha", "name": "Sardinha", "cm": [12, 24], "pull": 0.7, "weight": 5.0, "open": false, "fat": 9.5, "price": [5.0, 20.0], "tint": "#a9dcee", "way": "treme", "lift": false, "cell": [0, 0, 40, 20]},
	{"id": "pargo", "name": "Pargo", "cm": [28, 55], "pull": 1.0, "weight": 3.0, "open": false, "fat": 17.5, "price": [14.0, 12.0], "tint": "#ff9478", "way": "mergulha", "lift": false, "cell": [40, 0, 40, 20]},
	{"id": "robalo", "name": "Robalo", "cm": [40, 90], "pull": 1.2, "weight": 2.0, "open": false, "fat": 11.0, "price": [18.0, 10.0], "tint": "#ffd257", "way": "corre", "lift": false, "cell": [0, 20, 40, 20]},
	{"id": "baiacu", "name": "Baiacu", "cm": [15, 32], "pull": 0.9, "weight": 2.0, "open": false, "fat": 27.0, "price": [16.0, 25.0], "tint": "#ffab4a", "way": "incha", "lift": false, "cell": [40, 20, 40, 20]},
	{"id": "atum", "name": "Atum", "cm": [70, 160], "pull": 1.4, "weight": 3.0, "open": true, "fat": 16.0, "price": [45.0, 3.5], "tint": "#8db4ff", "way": "mergulha", "lift": true, "cell": [0, 40, 40, 20]},
	{"id": "palhaco", "name": "Peixe-palhaço", "cm": [7, 13], "pull": 0.6, "weight": 1.5, "open": false, "fat": 20.0, "price": [18.0, 60.0], "tint": "#ff9a4d", "way": "treme", "lift": false, "cell": [40, 40, 40, 20]},
	{"id": "cirurgiao", "name": "Cirurgião-azul", "cm": [14, 28], "pull": 0.85, "weight": 1.5, "open": false, "fat": 22.0, "price": [18.0, 30.0], "tint": "#6fa8ff", "way": "corre", "lift": false, "cell": [0, 60, 40, 20]},
	{"id": "cavala", "name": "Cavala", "cm": [25, 48], "pull": 0.9, "weight": 3.0, "open": false, "fat": 9.0, "price": [9.0, 14.0], "tint": "#7fdccb", "way": "corre", "lift": false, "cell": [40, 60, 40, 20]},
	{"id": "garoupa", "name": "Garoupa", "cm": [40, 110], "pull": 1.35, "weight": 1.2, "open": false, "fat": 17.0, "price": [28.0, 5.0], "tint": "#e0a070", "way": "mergulha", "lift": true, "cell": [0, 80, 40, 20]},
	{"id": "moreia", "name": "Moreia", "cm": [60, 130], "pull": 1.15, "weight": 1.0, "open": false, "fat": 2.5, "price": [24.0, 10.0], "tint": "#e2c469", "way": "treme", "lift": true, "cell": [40, 80, 40, 20]},
	{"id": "dourado", "name": "Dourado", "cm": [60, 130], "pull": 1.25, "weight": 2.5, "open": true, "fat": 7.5, "price": [30.0, 6.0], "tint": "#ffe05a", "way": "corre", "lift": true, "cell": [0, 100, 40, 20]},
	{"id": "espada", "name": "Peixe-espada", "cm": [160, 320], "pull": 1.6, "weight": 0.9, "open": true, "fat": 6.0, "price": [90.0, 1.6], "tint": "#9fb6ff", "way": "mergulha", "lift": true, "cell": [0, 120, 80, 40]},
]
## Os raros: um por cardume, de vez em quando. O id deles e "especie:raro" (info junta os dois), e assim cada um tem o seu
## espaco na mochila e nenhum pedido dos moradores leva um por engano. pull e worth multiplicam os da especie; cm: o
## menor e o maior tamanho, cada um como partes do menor e do maior da especie (todo gigante passa do maior comum);
## shade: o vulto na agua; swim: quao depressa nada; orbit: em que volta do cardume.
const RARE := {
	"gigante": {"name": "gigante", "odds": 0.042, "worth": 2.5, "cm": [0.0, 1.15, 0.0, 1.55], "pull": 1.2, "shade": 1.7, "swim": 0.6, "orbit": 0.30, "hang": 1.4},
	"mini": {"name": "em miniatura", "odds": 0.042, "worth": 2.0, "cm": [0.35, 0.0, 0.70, 0.0], "pull": 0.75, "shade": 0.6, "swim": 2.2, "orbit": 0.30, "hang": 0.5},
	"ouro": {"name": "de ouro", "odds": 0.0145, "worth": 8.0, "cm": [1.0, 0.0, 0.0, 1.0], "pull": 1.2, "shade": 1.0, "swim": 1.0, "orbit": 0.70, "hang": 1.0},
	"gigante_ouro": {"name": "gigante de ouro", "odds": 0.0025, "worth": 15.0, "cm": [0.0, 1.15, 0.0, 1.55], "pull": 1.3, "shade": 1.7, "swim": 0.6, "orbit": 0.30, "hang": 1.4},
}
const GOLD := "#ffc93a"
## O bau do tesouro: nao e peixe, nao vai para a mochila; as moedas saem na hora.
const CHEST := {"id": "bau", "name": "Baú do tesouro", "cm": [60, 60], "pull": 1.2, "tint": "#ffd257", "way": "pesa", "lift": true, "cell": [40, 100, 40, 20]}
const CHEST_ODDS := 0.07
const CHEST_COINS := [[40, 120], [120, 280]]     # perto da praia, em alto-mar

static var _rares := {}                # "especie:raro" -> os dados dos dois juntos


## Os dados de um peixe, comum ou raro; vazio se nao existe.
static func info(id: String) -> Dictionary:
	for f: Dictionary in ALL:
		if f.id == id:
			return f
	if _rares.has(id):
		return _rares[id]
	var r: Dictionary = RARE.get(rare(id), {})
	var plain := {} if r.is_empty() else info(base(id))
	if plain.is_empty() or id.count(":") != 1:
		return {}
	var f := plain.duplicate(true)
	f.id = id
	f.name = "%s %s" % [plain.name, r.name]
	f.cm = [plain.cm[0] * r.cm[0] + plain.cm[1] * r.cm[1], plain.cm[0] * r.cm[2] + plain.cm[1] * r.cm[3]]
	f.scale = (f.cm[0] + f.cm[1]) / (plain.cm[0] + plain.cm[1])      # quantas vezes o comprimento de um comum
	f.pull = minf(plain.pull * r.pull, 1.95)
	f.price = [plain.price[0] * r.worth, plain.price[1] * r.worth / pow(f.scale, 3.0)]      # o que um comum vale, vezes worth
	f.lift = plain.lift and rare(id) != "mini" or rare(id).begins_with("gigante") and f.cm[0] > 60.0      # os gigantes, com as duas maos
	if golden(id):
		f.tint = GOLD
	_rares[id] = f
	return f


## O mesmo, ou os do bau.
static func kind(id: String) -> Dictionary:
	if id == CHEST.id:
		return CHEST
	return info(id)


## Recorte do vulto em fish_shade.png (0 a 1).
static func shade_cell(id: String) -> Vector4:
	var c: Array = kind(id).cell
	return Vector4(c[0] / 80.0, c[1] / 160.0, c[2] / 80.0, c[3] / 160.0)


## "robalo:ouro" -> "robalo"
static func base(id: String) -> String:
	return id.get_slice(":", 0)


## "robalo:ouro" -> "ouro"; vazio se e um peixe comum.
static func rare(id: String) -> String:
	return id.get_slice(":", 1) if ":" in id else ""


static func golden(id: String) -> bool:
	return rare(id).ends_with("ouro")


## Que raro nada num cardume novo; quase sempre nenhum.
static func draw_rare() -> String:
	var x := randf() / RodParts.bonus("luck")
	for r: String in RARE:
		x -= RARE[r].odds
		if x < 0.0:
			return r
	return ""


static func weigh(kg: float) -> String:
	if kg < 1.0:
		return "%d g" % roundi(kg * 1000.0)
	return ("%.1f kg" % kg).replace(".", ",") if kg < 10.0 else "%d kg" % roundi(kg)


static func price(id: String, kg: float) -> int:
	var f := kind(id)
	return roundi(f.price[0] + f.price[1] * kg)


## Comprimento do vulto na agua (m).
static func shade_long(cm: float) -> float:
	return 0.40 + cm * 0.0050


## O de um peixe qualquer da especie, para o cardume.
static func school_long(id: String) -> float:
	var f := kind(base(id))
	return minf(clampf(shade_long((f.cm[0] + f.cm[1]) * 0.5), 0.48, 1.3) * float(RARE.get(rare(id), {}).get("shade", 1.0)), 3.0)


## Sorteia uma especie: deep, cardume de alto-mar; perto da praia so os da costa.
static func draw(deep: bool) -> String:
	var total := 0.0
	var odds := ALL.map(func(f: Dictionary) -> float: return f.weight * ((3.0 if f.open else 0.5) if deep else (0.0 if f.open else 1.0)))
	for w: float in odds:
		total += w
	var x := randf() * total
	for i in ALL.size():
		x -= odds[i]
		if x < 0.0:
			return ALL[i].id
	return ALL[0].id


## Quantos centimetros tem um peixe deste peso.
static func length_of(id: String, kg: float) -> float:
	var f := kind(id)
	return pow(kg / f.fat, 1.0 / 3.0) * 100.0 if kg > 0.0 else (f.cm[0] + f.cm[1]) * 0.5
