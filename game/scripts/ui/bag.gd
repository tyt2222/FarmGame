class_name Bag
extends RefCounted
## O que o jogador carrega: moedas, peixes e recursos. Os oito primeiros espacos sao a barra (o 0 e o da vara, o 1 o do gancho) e os
## outros a mochila. Peixes da mesma especie dividem o espaco, cada um com o seu peso; os recursos (Items) so tem a conta.

const BAR := 8
const SLOTS := BAR + 24
const TOOLS := 2                       # os primeiros da barra, que nao guardam nada
const TOOL := ["vara", "gancho"]     # o que vai em cada um deles, depois de ganhar

static var coins := 0
static var tools: Array = []           # as ferramentas que ja ganhou (TOOL)
static var slots: Array = _empty()     # {}, {id, kgs: pesos} ou {id, n}
static var hand := -1                  # espaco do peixe escolhido na barra (para vender ou dar), ou -1
static var records := {}               # especie -> maior peso


static func _empty() -> Array:
	var all := []
	for i in SLOTS:
		all.append({})
	return all


# ------------------------------------------------------------------ peixes
## Guarda e devolve se foi o maior da especie. Sem lugar (so com raros de quase todas), vira moedas.
static func add(id: String, kg: float) -> bool:
	var best: bool = kg > float(records.get(id, 0.0))
	records[id] = maxf(kg, float(records.get(id, 0.0)))
	var free := -1
	for i in range(TOOLS, SLOTS):
		if slots[i].get("id", "") == id:
			slots[i].kgs.append(kg)
			return best
		if free < 0 and slots[i].is_empty():
			free = i
	if free > 0:
		slots[free] = {"id": id, "kgs": [kg]}
	else:
		coins += Fish.price(id, kg)
	return best


static func count(id := "") -> int:
	var n := 0
	for s: Dictionary in slots:
		if s.has("kgs") and (id == "" or s.id == id):
			n += s.kgs.size()
	return n


static func worth(i: int) -> int:
	var sum := 0
	for kg: float in slots[i].get("kgs", []):
		sum += Fish.price(slots[i].id, kg)
	return sum


static func is_rare(i: int) -> bool:
	return ":" in str(slots[i].get("id", ""))


static func rares() -> int:
	var n := 0
	for i in SLOTS:
		n += slots[i].kgs.size() if is_rare(i) else 0
	return n


# ------------------------------------------------------------------ recursos
## Quantos ha neste espaco, de peixe ou de recurso.
static func held(i: int) -> int:
	return int(slots[i].get("n", slots[i].get("kgs", []).size()))


static func stuff(id: String) -> int:
	var n := 0
	for s: Dictionary in slots:
		n += int(s.get("n", 0)) if s.get("id", "") == id else 0
	return n


## Cabe este recurso na mochila?
static func room(id: String) -> bool:
	return stuff(id) > 0 or slots.slice(TOOLS).any(func(s: Dictionary) -> bool: return s.is_empty())


## Guarda n deste recurso, na mochila se ainda nao houver. Devolve se coube.
static func stow(id: String, n: int) -> bool:
	for s: Dictionary in slots:
		if s.get("id", "") == id:
			s.n += n
			return true
	for i: int in range(BAR, SLOTS) + range(TOOLS, BAR):
		if slots[i].is_empty():
			slots[i] = {"id": id, "n": n}
			return true
	return false


## Gasta n deste recurso; sem o bastante, nao gasta nada.
static func spend(id: String, n: int) -> bool:
	for i in SLOTS:
		if slots[i].get("id", "") == id and int(slots[i].get("n", 0)) >= n:
			slots[i].n -= n
			if slots[i].n <= 0:
				slots[i] = {}
			return true
	return false


## Todos os comuns.
static func worth_all() -> int:
	var sum := 0
	for i in SLOTS:
		sum += 0 if is_rare(i) else worth(i)
	return sum


## Vende o que esta no espaco; -1 vende todos os comuns: um raro so se vende escolhido. Devolve as moedas.
static func sell(i := -1) -> int:
	var paid := 0
	for k in SLOTS:
		if slots[k].has("kgs") and (i < 0 and not is_rare(k) or k == i):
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
			if slots[i].kgs.is_empty():
				slots[i] = {}
			return Fish.price(id, kg)
	return 0


## Da barra para a mochila e de volta, no primeiro espaco livre do outro lado.
static func move(i: int) -> void:
	if i < TOOLS or slots[i].is_empty():
		return
	for k in (range(BAR, SLOTS) if i < BAR else range(TOOLS, BAR)):
		if slots[k].is_empty():
			slots[k] = slots[i]
			slots[i] = {}
			return


## Arrastado de um espaco para outro; se la ja tem algo, os dois trocam de lugar.
static func swap(from: int, to: int) -> void:
	if from == to or mini(from, to) < TOOLS or slots[from].is_empty():
		return
	var was: Dictionary = slots[to]
	slots[to] = slots[from]
	slots[from] = was


static func label(i: int) -> String:
	var s: Dictionary = slots[i]
	if s.is_empty():
		return ""
	if s.has("n"):
		return "%s  ×%d" % [Items.name_of(s.id), s.n] if s.n > 1 or Items.ALL[s.id].get("counted", false) else Items.name_of(s.id)
	var sum := 0.0
	for kg: float in s.kgs:
		sum += kg
	return "%s%s   %s" % [Items.name_of(s.id), "  ×%d" % s.kgs.size() if s.kgs.size() > 1 else "", Fish.weigh(sum)]


# ------------------------------------------------------------------ save
static func store() -> Dictionary:
	return {"moedas": coins, "ferramentas": tools, "espacos": slots, "recordes": records, "vara": RodParts.store()}


static func restore(from: Dictionary) -> void:
	coins = int(from.get("moedas", 0))
	tools = TOOL.filter(func(t: String) -> bool: return t in from.get("ferramentas", []))
	RodParts.restore(from.get("vara", {}))
	slots = _empty()
	records = from.get("recordes", {})
	var all: Array = from.get("espacos", [])
	for i in mini(all.size(), SLOTS):
		if Items.is_fish(str(all[i].get("id", ""))) and all[i].get("kgs") is Array and not all[i].kgs.is_empty():
			slots[i] = {"id": all[i].id, "kgs": all[i].kgs}
		elif Items.is_stuff(str(all[i].get("id", ""))) and int(all[i].get("n", 0)) > 0:
			slots[i] = {"id": all[i].id, "n": int(all[i].n)}
	for i in TOOLS:      # save de antes do gancho: o que estava no lugar dele muda de espaco
		for k in range(TOOLS, SLOTS):
			if not slots[i].is_empty() and slots[k].is_empty():
				slots[k] = slots[i]
				slots[i] = {}
