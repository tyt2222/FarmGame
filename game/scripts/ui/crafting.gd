class_name Crafting
extends Control
## A aba Criar da mochila (Backpack): a grade do que da para fazer, com rolagem, e ao lado a receita escolhida e o botao. Longe da mesa de
## trabalho so aparece o que se faz na mao; perto dela (o E nela abre esta aba), tudo, com o que e so dela primeiro.
## Receita nova: uma entrada em ALL. O que sai e um recurso (Items) ou um movel do barco (Furniture).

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
const COLUMNS := 5
const ROWS := 4                # a vista; o resto rola
const SIDE := 58.0
const GAP := 7.0
const GRID := Vector2(18, 42)
const SIDEBAR := 250.0         # a receita escolhida
const REACH := 0.75            # da mesa ate quem usa (m)
const FIXED := {"pos": Vector2(-1.5, -0.65), "yaw": PI * 0.5}      # a mesa no quarto velho, que ainda nao se arruma
const INK := Color("#f6ead2")

var world
var hint := ""
var near := false
var _at := Vector3.ZERO        # a mesa mais perto
var book: Array = ALL          # as receitas que existem
var list: Array = []           # as que aparecem agora
var chosen := ""               # id da escolhida
var _top := 0                  # a primeira fileira a vista
var _pull := false             # arrastando a barra de rolagem
var _over := -1                # em list
var _hot := false              # o mouse no botao
var _said := ""                # o aviso no lugar da descricao, por um instante
var _said_t := 0.0
var _pop := 0.0                # o pulinho do que acabou de ser feito
var _drawn := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	size = Vector2(GRID.x + COLUMNS * (SIDE + GAP) + 18.0 + SIDEBAR + 18.0, GRID.y + ROWS * (SIDE + GAP) + 14.0)
	_sort()


func _sort() -> void:
	list = book.filter(func(r: Dictionary) -> bool: return near and r.get("bench", false)) + book.filter(func(r: Dictionary) -> bool: return not r.get("bench", false))
	if not list.any(func(r: Dictionary) -> bool: return r.id == chosen):
		chosen = "" if list.is_empty() else str(list[0].id)
		_said_t = 0.0
	_scroll(0)


func _last() -> int:
	return maxi(0, ceili(float(list.size()) / COLUMNS) - ROWS)


func _scroll(by: int) -> void:
	_top = clampi(_top + by, 0, _last())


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


func craft(r: Dictionary) -> void:
	if not can(r):
		_say("Falta material. O gancho pesca madeira, corda e pregos no mar.")
	elif make(r):
		_pop = 1.0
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
	var was := near
	near = _find()
	if near != was:
		_sort()
	hint = "E  criar" if near and Story.step == Story.FREE and Free.now(world) and not world.backpack.open else ""
	_said_t = maxf(0.0, _said_t - delta)
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	if not is_visible_in_tree():
		_said_t = 0.0
		_pull = false
		return
	var state := hash([_over, _hot, _top, chosen, list.size(), near, _said_t > 0.0, _said, _pop, Bag.slots])
	if state != _drawn:
		_drawn = state
		queue_redraw()


# ------------------------------------------------------------------ mouse
## O quadrado do item i de list; so vale para os que estao a vista.
func cell(i: int) -> Rect2:
	return Rect2(GRID + Vector2(i % COLUMNS, i / COLUMNS - _top) * (SIDE + GAP), Vector2(SIDE, SIDE))


func button() -> Rect2:
	return Rect2(size.x - 18.0 - SIDEBAR, size.y - 58.0, SIDEBAR, 38.0)


func _bar() -> Rect2:
	return Rect2(GRID.x + COLUMNS * (SIDE + GAP), GRID.y, 8.0, ROWS * (SIDE + GAP) - GAP)


func _at_cell(at: Vector2) -> int:
	for i in range(_top * COLUMNS, mini(list.size(), (_top + ROWS) * COLUMNS)):
		if cell(i).has_point(at):
			return i
	return -1


func _recipe() -> Dictionary:
	for r: Dictionary in list:
		if r.id == chosen:
			return r
	return {}


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = _at_cell(e.position)
		_hot = button().has_point(e.position)
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scroll(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			_over = _at_cell(e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_pull = e.pressed and _last() > 0 and _bar().grow(6.0).has_point(e.position)
			if e.pressed and _over >= 0 and str(list[_over].id) != chosen:
				chosen = list[_over].id
				_said_t = 0.0
				Sfx.play(self, "escolha", 0.5)
			elif e.pressed and _hot and not list.is_empty():
				craft(_recipe())
	if _pull and e is InputEventMouse:
		var b := _bar()
		_top = clampi(roundi((e.position.y - b.position.y) / b.size.y * (_last() + ROWS) - ROWS * 0.5), 0, _last())
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_over = -1
		_hot = false


# ------------------------------------------------------------------ desenho
func _draw() -> void:
	var font := get_theme_default_font()
	Hotbar.tray(self, Rect2(Vector2.ZERO, size))
	draw_string(font, Vector2(24, 30), "Na mesa de trabalho" if near else "Na mão", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffc46b"))
	for i in range(_top * COLUMNS, (_top + ROWS) * COLUMNS):
		var box := cell(i)
		var on: bool = i < list.size() and list[i].id == chosen
		if on:
			Hotbar.blob(self, box.grow(2.5), Vector4(11, 12, 16, 13), Color("#ffc46b"), 0.5, i * 1.7)
		Hotbar.well(self, box, i, on or i == _over and i < list.size())
		if i < list.size() and Items.icons.has(list[i].id):
			draw_texture_rect(Items.icons[list[i].id], box.grow(-4.0), false, Color(1, 1, 1, 1.0 if can(list[i]) else 0.4))
	if _last() > 0:
		var b := _bar()
		Hotbar.blob(self, b, Vector4(4, 4, 4, 4), Color("#1c1210"))
		var long := b.size.y * ROWS / (_last() + ROWS)
		Hotbar.blob(self, Rect2(b.position + Vector2(0, (b.size.y - long) * _top / _last()), Vector2(b.size.x, long)), Vector4(4, 4, 4, 4), Color("#ffc46b" if _pull else "#b08a4c"))
	var r := _recipe()
	if not r.is_empty():
		_draw_recipe(r, font)
	if _over >= 0:
		Hotbar.tip(self, cell(_over), title(list[_over].id))


func _draw_recipe(r: Dictionary, font: Font) -> void:
	var x := button().position.x
	var well := Rect2(x, 20, 78, 78)
	Hotbar.well(self, well, 3, false)
	if Items.icons.has(r.id):
		draw_texture_rect(Items.icons[r.id], well.grow(-5.0 + 4.0 * sin(_pop * PI)), false)
	var n: int = r.get("n", 1)
	draw_multiline_string(font, Vector2(x + 90, 50 if n == 1 else 44), title(r.id), HORIZONTAL_ALIGNMENT_LEFT, SIDEBAR - 90.0, 18, 2, INK)
	if n > 1:
		draw_string(font, Vector2(x + 90, 68), "faz %d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(INK, 0.65))
	var said := _said_t > 0.0
	draw_multiline_string(font, Vector2(x, 122), _said if said else str(r.about), HORIZONTAL_ALIGNMENT_LEFT, SIDEBAR, 14, 3, Color("#ffe08a") if said else Color(INK, 0.75))
	var k := 0
	for id: String in r.needs:      # duas colunas
		var have := has(id)
		var at := Vector2(x + (k % 2) * SIDEBAR * 0.5, 176 + (k / 2) * 36)
		if Items.icons.has(id):
			draw_texture_rect(Items.icons[id], Rect2(at, Vector2(32, 32)), false)
		draw_string(font, at + Vector2(38, 14), Items.name_of(id), HORIZONTAL_ALIGNMENT_LEFT, SIDEBAR * 0.5 - 40.0, 13, Color(INK, 0.8))
		draw_string(font, at + Vector2(38, 30), "%d de %d" % [have, r.needs[id]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b9d98a" if have >= r.needs[id] else "#e58a72"))
		k += 1
	var ready := can(r)
	var b := button()
	Hotbar.blob(self, Rect2(b.position + Vector2(0, 2), b.size), Vector4(11, 13, 15, 13), Color("#1c1210"), 0.5)
	Hotbar.blob(self, b, Vector4(11, 13, 15, 13), Color("#7fae5a" if _hot else "#6f9a4e") if ready else Color("#4a382e"), 0.5)
	draw_string(font, b.position + Vector2(0, 26), "Criar" if ready else "Falta material", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 17, Color(INK, 1.0 if ready else 0.55))
