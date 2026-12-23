class_name Bag
extends RefCounted
## O que o jogador carrega: moedas e peixes. Os oito primeiros espacos sao a barra (o 0 e o da vara) e os outros a mochila.
## Peixes da mesma especie dividem o espaco, cada um com o seu peso.

const BAR := 8
const SLOTS := BAR + 24
const STAR := 0.25             # quanto vale a mais o peixe de uma pescaria perfeita

static var coins := 0
static var slots: Array = _empty()     # {} ou {id, kgs: pesos, stars: quantos vieram perfeitos}
static var hand := -1                  # espaco do peixe que esta na mao, ou -1
static var records := {}               # especie -> maior peso
static var icons := {}                 # especie, ou "vara" -> textura (Backpack)


static func _empty() -> Array:
	var all := []
	for i in SLOTS:
		all.append({})
	return all


static func kind(id: String) -> Dictionary:
	for f: Dictionary in Fishing.FISH:
		if f.id == id:
			return f
	return {}


static func weigh(kg: float) -> String:
	if kg < 1.0:
		return "%d g" % roundi(kg * 1000.0)
	return ("%.1f kg" % kg).replace(".", ",") if kg < 10.0 else "%d kg" % roundi(kg)


static func price(id: String, kg: float) -> int:
	var f := kind(id)
	return roundi(f.price[0] + f.price[1] * kg)


# ------------------------------------------------------------------ peixes
## Guarda e devolve se foi o maior da especie. Sem lugar, o peixe volta para o mar (nao acontece: ha mais espacos que especies).
static func add(id: String, kg: float, star := false) -> bool:
	var best: bool = kg > float(records.get(id, 0.0))
	records[id] = maxf(kg, float(records.get(id, 0.0)))
	var free := -1
	for i in range(1, SLOTS):
		if slots[i].get("id", "") == id:
			slots[i].kgs.append(kg)
			slots[i].stars = int(slots[i].get("stars", 0)) + int(star)
			return best
		if free < 0 and slots[i].is_empty():
			free = i
	if free > 0:
		slots[free] = {"id": id, "kgs": [kg], "stars": int(star)}
	return best


static func count(id := "") -> int:
	var n := 0
	for s: Dictionary in slots:
		if not s.is_empty() and (id == "" or s.id == id):
			n += s.kgs.size()
	return n


static func worth(i: int) -> int:
	var sum := 0
	for kg: float in slots[i].get("kgs", []):
		sum += price(slots[i].id, kg)
	return sum + (roundi(STAR * sum * int(slots[i].get("stars", 0)) / slots[i].kgs.size()) if sum > 0 else 0)


static func worth_all() -> int:
	var sum := 0
	for i in SLOTS:
		sum += worth(i)
	return sum


## Vende o que esta no espaco; -1 vende todos. Devolve as moedas.
static func sell(i := -1) -> int:
	var paid := 0
	for k in SLOTS:
		if i < 0 or k == i:
			paid += worth(k)
			slots[k] = {}
	coins += paid
	return paid


## Entrega o menor peixe desta especie e devolve o preco dele.
static func give(id: String) -> int:
	for i in SLOTS:
		if slots[i].get("id", "") == id:
			var kg: float = slots[i].kgs.min()
			slots[i].kgs.erase(kg)
			slots[i].stars = mini(int(slots[i].get("stars", 0)), slots[i].kgs.size())
			if slots[i].kgs.is_empty():
				slots[i] = {}
			return price(id, kg)
	return 0


## Da barra para a mochila e de volta, no primeiro espaco livre do outro lado.
static func move(i: int) -> void:
	if i <= 0 or slots[i].is_empty():
		return
	for k in (range(BAR, SLOTS) if i < BAR else range(1, BAR)):
		if slots[k].is_empty():
			slots[k] = slots[i]
			slots[i] = {}
			return


static func label(i: int) -> String:
	var s: Dictionary = slots[i]
	if s.is_empty():
		return ""
	var sum := 0.0
	for kg: float in s.kgs:
		sum += kg
	return "%s%s   %s" % [kind(s.id).name, "  ×%d" % s.kgs.size() if s.kgs.size() > 1 else "", weigh(sum)]


# ------------------------------------------------------------------ save
static func store() -> Dictionary:
	return {"moedas": coins, "espacos": slots, "recordes": records}


static func restore(from: Dictionary) -> void:
	coins = int(from.get("moedas", 0))
	slots = _empty()
	records = from.get("recordes", {})
	var all: Array = from.get("espacos", [])
	for i in mini(all.size(), SLOTS):
		if not kind(str(all[i].get("id", ""))).is_empty() and all[i].get("kgs") is Array and not all[i].kgs.is_empty():
			slots[i] = {"id": all[i].id, "kgs": all[i].kgs, "stars": clampi(int(all[i].get("stars", 0)), 0, all[i].kgs.size())}
