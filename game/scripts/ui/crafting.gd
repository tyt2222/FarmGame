class_name Crafting
extends Control
## A aba Criar da mochila (Backpack): a esquerda o que se faz na mao, a direita o que so se faz perto de uma mesa de trabalho (o E nela
## abre esta aba). Receita nova: uma entrada em ALL. O que sai e um recurso (Items) ou um movel do barco (Furniture).

## needs: o que gasta, recurso ou peixe; n: quantos saem de uma vez; bench: so na mesa.
const ALL := [
	{"id": "isca", "n": 3, "needs": {"sardinha": 1}, "about": "O peixe morde bem mais depressa. Gasta uma por arremesso."},
	{"id": "caixote", "needs": {"madeira": 3, "pregos": 2}, "about": "Para enfeitar o quarto ou o convés."},
	{"id": "bancada", "needs": {"madeira": 8, "pregos": 4}, "about": "Para criar também no convés. O Ben vende pronta."},
	{"id": "cadeira", "bench": true, "needs": {"madeira": 5, "pregos": 2}, "about": "Para sentar no quarto ou no convés."},
	{"id": "mesa", "bench": true, "needs": {"madeira": 8, "pregos": 4}, "about": "Uma mesa para o quarto ou o convés."},
	{"id": "barril", "bench": true, "needs": {"madeira": 6, "corda": 2}, "about": "Para enfeitar o quarto ou o convés."},
	{"id": "relogio", "bench": true, "needs": {"madeira": 14, "pregos": 8, "corda": 1}, "about": "Marca a hora de verdade, com pêndulo e tudo."},
]
const CARD := Vector2(300, 64)
const GAP := 6.0
const HEAD := 40.0
const FOOT := 34.0
const REACH := 0.75            # da mesa ate quem usa (m)
const FIXED := {"pos": Vector2(-1.5, -0.65), "yaw": PI * 0.5}      # a mesa no quarto velho, que ainda nao se arruma
const INK := Color("#f6ead2")

var world
var hint := ""
var near := false
var _at := Vector3.ZERO        # a mesa mais perto
var _over := -1
var _said := ""                # o aviso no rodape, por um instante
var _said_t := 0.0
var _pop := {}                 # receita -> o pulinho do cartao
var _drawn := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var rows := maxi(_side(false).size(), _side(true).size())
	size = Vector2(CARD.x * 2.0 + 44.0, HEAD + rows * (CARD.y + GAP) + FOOT + 12.0)


static func _side(bench: bool) -> Array:
	return range(ALL.size()).filter(func(i: int) -> bool: return ALL[i].get("bench", false) == bench)


# ------------------------------------------------------------------ as receitas
static func has(id: String) -> int:
	return Bag.count(id) if Items.is_fish(id) else Bag.stuff(id)


static func affords(r: Dictionary) -> bool:
	return r.needs.keys().all(func(id: String) -> bool: return has(id) >= r.needs[id])


static func title(id: String) -> String:
	return str(Furniture.KINDS[id].name) if Furniture.KINDS.has(id) else Items.name_of(id)


## Gasta o material e entrega. Devolve se deu; sem lugar na mochila, nao gasta nada.
static func make(r: Dictionary) -> bool:
	if not affords(r) or not Furniture.KINDS.has(r.id) and not Bag.room(r.id):
		return false
	for id: String in r.needs:
		if Items.is_fish(id):
			for k in int(r.needs[id]):
				Bag.give(id)
		else:
			Bag.spend(id, r.needs[id])
	if Furniture.KINDS.has(r.id):
		Furniture.keep(r.id)
	else:
		Bag.stow(r.id, r.get("n", 1))
	return true


func can(r: Dictionary) -> bool:
	return affords(r) and (near or not r.get("bench", false))


func craft(i: int) -> void:
	var r: Dictionary = ALL[i]
	if r.get("bench", false) and not near:
		_say("Isso só se faz perto de uma mesa de trabalho.")
	elif not affords(r):
		_say("Falta material. O gancho pesca madeira, corda e pregos no mar.")
	elif make(r):
		_pop[i] = 1.0
		Sfx.play(self, "madeira", 0.9)
		if Furniture.KINDS.has(r.id):
			_say("Pronto! Está no barco: aperte B lá para arrumar." if Refit.done.has("quarto") else "Pronto! Fica guardado até a reforma do quarto do barco.")
		else:
			_say("Pronto! Foi para a mochila.")
		SaveGame.store(world)
	else:
		_say("A mochila está cheia.")


func _say(text: String) -> void:
	_said = text
	_said_t = 4.0


# ------------------------------------------------------------------ a mesa
func _find() -> bool:
	var here: Vector3 = world.player.global_position
	if world.skipper.below():
		var q := here - Skipper.ROOM_AT
		for p: Dictionary in (Furniture.there(false) if Refit.done.has("quarto") else [FIXED.merged({"id": "bancada"})]):
			if p.id == "bancada" and Furniture.distance(p, Vector2(q.x, q.z)) < REACH:
				_at = Skipper.ROOM_AT + Vector3(p.pos.x, 0, p.pos.y)
				return true
	elif world.houses.inside == "" and world.ship.holds(here):
		var q: Vector3 = world.ship.to_local(here)
		for p: Dictionary in Furniture.there(true):
			if p.id == "bancada" and Furniture.distance(p, Vector2(q.x, q.z)) < REACH:
				_at = world.ship.to_global(Vector3(p.pos.x, Trawler.DECK, p.pos.y))
				return true
	return false


## Onde esta a mesa, para o Nearby.
func place() -> Vector3:
	return _at


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("acenar") and not e.is_echo() and hint != "":
		get_viewport().set_input_as_handled()
		world.backpack.show_page(Backpack.CRAFT)
		Sfx.play(self, "madeira", 0.6)


func _process(delta: float) -> void:
	near = _find()
	hint = "E  criar" if near and Story.step == Story.FREE and Free.now(world) and not world.backpack.open else ""
	_said_t = maxf(0.0, _said_t - delta)
	for i: int in _pop:
		_pop[i] = move_toward(_pop[i], 0.0, delta * 4.0)
	if not is_visible_in_tree():
		_said_t = 0.0
		return
	var state := hash([_over, near, _said_t > 0.0, _said, _pop, Bag.slots, Furniture.stored])
	if state != _drawn:
		_drawn = state
		queue_redraw()


# ------------------------------------------------------------------ mouse e desenho
func card(i: int) -> Rect2:
	var bench: bool = ALL[i].get("bench", false)
	return Rect2(Vector2(17.0 + (CARD.x + 10.0) * float(bench), HEAD + _side(bench).find(i) * (CARD.y + GAP)), CARD)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = -1
		for i in ALL.size():
			if card(i).has_point(e.position):
				_over = i
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _over >= 0:
		craft(_over)
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_over = -1


func _draw() -> void:
	var font := get_theme_default_font()
	Hotbar.tray(self, Rect2(Vector2.ZERO, size))
	draw_string(font, Vector2(24, 29), "Na mão", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffc46b"))
	var x := 24.0 + CARD.x + 10.0
	draw_string(font, Vector2(x, 29), "Na mesa de trabalho", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffc46b") if near else Color(INK, 0.6))
	if not near:
		draw_string(font, Vector2(x, 29), "chegue perto dela", HORIZONTAL_ALIGNMENT_RIGHT, CARD.x - 14.0, 13, Color(INK, 0.5))
	for i in ALL.size():
		_draw_card(i, font)
	var foot := _said if _said_t > 0.0 else str(ALL[_over].about) if _over >= 0 else "Clique no que quiser criar."
	draw_string(font, Vector2(24, size.y - 20), foot, HORIZONTAL_ALIGNMENT_LEFT, size.x - 48.0, 15, Color("#ffe08a") if _said_t > 0.0 else Color(INK, 0.75))


func _draw_card(i: int, font: Font) -> void:
	var r: Dictionary = ALL[i]
	var box := card(i)
	var ready := can(r)
	var a := 1.0 if ready else 0.55 if near or not r.get("bench", false) else 0.38
	Hotbar.blob(self, box, Vector4(11, 13, 16, 14), Color("#5a4334") if i == _over else Color("#3d2c25"), 0.5, i)
	var well := Rect2(box.position + Vector2(7, 7), Vector2(50, 50))
	Hotbar.well(self, well, i, i == _over)
	if Items.icons.has(r.id):
		draw_texture_rect(Items.icons[r.id], well.grow(1.0 + 7.0 * sin(float(_pop.get(i, 0.0)) * PI)), false, Color(1, 1, 1, a))
	var n: int = r.get("n", 1)
	draw_string(font, box.position + Vector2(68, 24), title(r.id) + ("  ×%d" % n if n > 1 else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, a))
	var x := box.position.x + 66.0
	for id: String in r.needs:
		var have := has(id)
		var enough: bool = have >= r.needs[id]
		if Items.icons.has(id):
			draw_texture_rect(Items.icons[id], Rect2(x, box.position.y + 31, 26, 26), false, Color(1, 1, 1, maxf(a, 0.6)))
		var text := "%d/%d" % [have, r.needs[id]]
		draw_string(font, Vector2(x + 28, box.position.y + 50), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b9d98a" if enough else "#e58a72", maxf(a, 0.6)))
		x += 36.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
