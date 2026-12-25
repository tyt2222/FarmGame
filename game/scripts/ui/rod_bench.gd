class_name RodBench
extends Control
## A bancada do Otto: a vara deitada no couro e, ligado a cada parte dela por um fio, um cartao com as tres pecas daquele lugar.
## Passar o mouse mostra a peca na vara e o que muda nas barras; o clique troca, ou compra (com um segundo clique) a que o Otto vende.

signal closed

const WELL := 84.0
const GAP := 8.0
const LIFT := Vector3(0.36, 0.076, 0.03)       # o punho da vara na bancada
const UP := 100.0                              # bem acima da ilha, onde nao chove (rain.gdshaderinc)
const BARS := ["Arremesso", "Peixe forte", "Recolher", "Resistência", "Mordida", "Sorte"]
const INK := Color("#f6ead2")
const WARM := Color("#ffc46b")

var world
var on := false
var over := Vector2i(-1, -1)      # lugar e peca debaixo do mouse, ou escolhida nas setas
var _sure := Vector2i(-1, -1)     # a que espera o segundo clique
var _stage: SubViewport
var _lens: Camera3D
var _rod: MeshInstance3D
var _shown := []
var _hop := 0.0
var _t := 0.0
var _bars: Array = []
var _icons := {}
var _back := TextureRect.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.texture_filter = TEXTURE_FILTER_NEAREST
	_back.show_behind_parent = true
	add_child(_back)


# ------------------------------------------------------------------ abrir e fechar
## Mostra a bancada e espera fechar. Devolve se a vara mudou.
func work() -> bool:
	var before := RodParts.code()
	RodParts.news = false
	world.fishing.stow()
	_set_up()
	on = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	world.hotbar.visible = false
	over = Vector2i(-1, -1)
	_sure = over
	_t = 0.0
	_bars = _levels(RodParts.worn)
	Sfx.play(self, "madeira", 0.7)
	await closed
	return RodParts.code() != before


func stop() -> void:
	if not on:
		return
	on = false
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	world.hotbar.visible = true
	_back.texture = null
	_stage.queue_free()
	_stage = null
	_rod = null
	_shown = []
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	SaveGame.store(world)
	closed.emit()


func _set_up() -> void:
	if _icons.is_empty():
		for slot in 3:
			for k in 3:
				var wide: float = [0.44, 0.17, 0.125][slot]
				var mid: Vector3 = [Vector3(0, 0.10, 0.02), Fishing.CRANK + Vector3(-0.015, -0.005, 0), Vector3(0, 0.05, 0)][slot]
				var m := RodParts.sample(slot, k)
				var root := Node3D.new()
				root.add_child(m)
				if slot == 0:
					root.basis = Basis(Vector3.BACK, -0.75)
					mid = root.basis * mid
				_icons[Vector2i(slot, k)] = world.backpack._shoot(root, wide, mid, [Vector3(0.5, 0.2, 1.0), Vector3(1.0, 0.35, 0.8), Vector3(0.2, 0.5, 1.0)][slot], 192)
	var root := get_viewport()
	_stage = SubViewport.new()
	_stage.own_world_3d = true
	_stage.size = (root as Window).size if root is Window else Vector2i(size)
	_stage.scaling_3d_scale = root.scaling_3d_scale
	_stage.scaling_3d_mode = root.scaling_3d_mode
	_stage.msaa_3d = root.msaa_3d
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	for sheet: String in ["sucata", "vara", "ferraria"]:
		var m := RodParts.piece("bancada_" + sheet, sheet)
		m.position.y = UP
		_stage.add_child(m)
	_lens = Camera3D.new()
	_lens.fov = 31.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#241813")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c6bfd2")
	env.ambient_light_energy = 0.55
	_lens.environment = env
	_stage.add_child(_lens)
	_lens.look_at_from_position(Vector3(-0.05, UP + 1.95, 0.95), Vector3(-0.05, UP, 0.06))
	var sun := DirectionalLight3D.new()      # a luz da forja, de lado
	sun.rotation_degrees = Vector3(-48, -40, 0)
	sun.light_color = Color("#ffdcae")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	_stage.add_child(sun)
	_back.texture = _stage.get_texture()
	_wear(RodParts.worn)


## Poe na bancada a vara com estas partes.
func _wear(k: Array) -> void:
	if k == _shown:
		return
	_shown = k.duplicate()
	if _rod:
		_rod.queue_free()
	_rod = RodParts.make(k)
	_stage.add_child(_rod)
	_place()


## Deitada: a ponta para a esquerda, o molinete para quem olha e a manivela para cima.
func _place() -> void:
	_rod.transform = Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), LIFT + Vector3(0, UP + 0.05 * sin(_hop * PI), 0))


# ------------------------------------------------------------------ trocar
func _with(at: Vector2i) -> Array:
	var k := RodParts.worn.duplicate()
	if at.x >= 0:
		k[at.x] = at.y
	return k


func use(at: Vector2i) -> void:
	if RodParts.has(at.x, at.y):
		if RodParts.worn[at.x] != at.y:
			_fit(at)
		return
	var price: int = RodParts.ALL[RodParts.SLOTS[at.x]][at.y].get("price", -1)
	if price < 0 or price > Bag.coins:
		Sfx.play(self, "rangido", 0.5)
	elif _sure != at:
		_sure = at
		Sfx.play(self, "escolha", 0.6)
	elif RodParts.buy(at.x, at.y):
		_sure = Vector2i(-1, -1)
		Sfx.play(self, "moeda")
		_fit(at)


func _fit(at: Vector2i) -> void:
	RodParts.worn = _with(at)
	_hop = 1.0
	_wear(RodParts.worn)
	Sfx.play(self, "martelo", 0.5)
	SaveGame.store(world)


func _look(at: Vector2i) -> void:
	if at == over:
		return
	over = at
	_sure = Vector2i(-1, -1)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if at.x >= 0 else Input.CURSOR_ARROW)
	_wear(_with(at))


func _input(e: InputEvent) -> void:
	if not on or Music.busy():
		return
	if e is InputEventMouseMotion:
		var at := Vector2i(-1, -1)
		for slot in 3:
			for k in 3:
				if _well(slot, k).has_point(e.position):
					at = Vector2i(slot, k)
		_look(at)
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _t > 0.2:
			if _done().has_point(e.position):
				stop()
			elif over.x >= 0:
				use(over)
	elif e is InputEventKey and e.physical_keycode != KEY_F11:
		if e.pressed and not e.echo and _t > 0.2:
			if e.is_action_pressed("ui_cancel"):
				stop()
			elif e.is_action_pressed("acenar") or e.is_action_pressed("ui_accept"):
				if over.x >= 0:
					use(over)
			else:
				var from := over if over.x >= 0 else Vector2i(0, RodParts.worn[0])
				match e.physical_keycode:
					KEY_LEFT, KEY_A: _look(Vector2i(from.x, posmod(from.y - 1, 3)))
					KEY_RIGHT, KEY_D: _look(Vector2i(from.x, posmod(from.y + 1, 3)))
					KEY_UP, KEY_W: _look(Vector2i(posmod(from.x - 1, 3), from.y))
					KEY_DOWN, KEY_S: _look(Vector2i(posmod(from.x + 1, 3), from.y))
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not on:
		return
	if not world.chat.talking:      # a conversa acabou por outro motivo
		stop()
		return
	_t += delta
	_hop = move_toward(_hop, 0.0, delta * 4.0)
	_place()
	var goal := _levels(_with(over))
	for i in BARS.size():
		_bars[i] = lerpf(_bars[i], goal[i], 1.0 - exp(-14.0 * delta))
	queue_redraw()


# ------------------------------------------------------------------ as barras
## De 0 a 1, 0.5 e a vara do pescador; para cima e sempre melhor.
static func _levels(k: Array) -> Array:
	var b := func(what: String) -> float: return RodParts.bonus(what, k)
	return [b.call("cast"), 1.0 / b.call("heavy"), b.call("reel"), sqrt(b.call("snap")) / b.call("tight"), 1.0 / b.call("wait"), b.call("luck")].map(
		func(v: float) -> float: return clampf(0.5 + 0.5 * log(v) / log(2.0), 0.06, 1.0))


# ------------------------------------------------------------------ desenho
func _card(slot: int) -> Rect2:
	var s := Vector2(WELL * 3 + GAP * 2 + 36.0, WELL + 76.0)
	return Rect2([Vector2(28, 28), Vector2(size.x - s.x - 28, size.y - s.y - 28), Vector2(28, size.y - s.y - 28)][slot], s)


func _well(slot: int, k: int) -> Rect2:
	return Rect2(_card(slot).position + Vector2(18 + k * (WELL + GAP), 56), Vector2(WELL, WELL))


func _done() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 - 62.0, size.y - 66.0), Vector2(124, 38))


## Onde o fio do cartao encosta na vara.
func _joint(slot: int) -> Vector2:
	var p: Vector3 = [Vector3(0, 0.62, 0.045), Fishing.CRANK + Vector3(0, 0, 0.05), Vector3(0, 0.86, 0.13)][slot]
	return _lens.unproject_position(_rod.global_transform * p) * size / Vector2(_stage.size)


func _draw() -> void:
	if not on:
		return
	var font := get_theme_default_font()
	for slot in 3:
		var card := _card(slot)
		var to := _joint(slot)
		var from := Vector2(clampf(to.x, card.position.x + 40.0, card.end.x - 40.0), card.end.y if slot == 0 else card.position.y)
		var lit := over.x == slot
		for wide: float in [5.0, 2.0]:
			var c := Color("#2a1a18", 0.75) if wide > 3.0 else WARM if lit else Color("#e8d6ae")
			draw_line(from, to, c, wide, true)
			draw_circle(to, wide + 3.0, c, true, -1.0, true)
		Hotbar.tray(self, card)
		var title: String = RodParts.TITLES[slot]
		draw_string(font, card.position + Vector2(20, 39), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, WARM)
		var name: String = RodParts.ALL[RodParts.SLOTS[slot]][RodParts.worn[slot]].name
		draw_string(font, card.position + Vector2(20, 39), name.trim_prefix(title + " "), HORIZONTAL_ALIGNMENT_RIGHT, card.size.x - 42.0, 16, Color(INK, 0.75))
		for k in 3:
			_draw_well(font, slot, k)
	_draw_bars(font)
	var b := _done()
	Hotbar.blob(self, b.grow(2.0), Vector4(12, 13, 15, 13), Color("#3a2416"), 0.6)
	Hotbar.blob(self, b, Vector4(11, 12, 14, 12), Color("#f1e2bd"), 0.6)
	draw_string(font, b.position + Vector2(0, 26), "Esc  pronto", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 18, Color("#4a2f1c"))
	if over.x >= 0:
		_draw_note(font)


func _draw_well(font: Font, slot: int, k: int) -> void:
	var r := _well(slot, k)
	var at := Vector2i(slot, k)
	var mine := RodParts.has(slot, k)
	var worn: bool = RodParts.worn[slot] == k
	if worn:
		Hotbar.blob(self, r.grow(3.0), Vector4(11, 12, 16, 14), WARM, 0.5, k)
	Hotbar.well(self, r, slot * 3 + k, at == over)
	draw_texture_rect(_icons[at], r.grow(-5.0), false, Color.WHITE if mine else Color(0.62, 0.58, 0.60, 0.75))
	if mine:
		return
	var price: int = RodParts.ALL[RodParts.SLOTS[slot]][k].get("price", -1)
	var text := str(price) if price >= 0 else "?"
	var foot := r.position + Vector2(0, WELL - 9.0)
	if price >= 0:
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		Purse.coin(self, foot + Vector2(WELL - wide - 20.0, -6.0), 6.5)
	draw_string_outline(font, foot, text, HORIZONTAL_ALIGNMENT_RIGHT, WELL - 8.0, 17, 6, Color("#241813"))
	draw_string(font, foot, text, HORIZONTAL_ALIGNMENT_RIGHT, WELL - 8.0, 17, INK if price > Bag.coins else Color("#ffe08a"))


## O que a vara faz com a peca debaixo do mouse; verde o que sobe, vermelho o que desce.
func _draw_bars(font: Font) -> void:
	var s := Vector2(312, BARS.size() * 27.0 + 72.0)
	var p := Rect2(Vector2(size.x - s.x - 28.0, 28), s)
	Hotbar.tray(self, p)
	draw_string(font, p.position + Vector2(20, 38), "Bônus", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, WARM)
	var sum := str(Bag.coins)
	var wide := font.get_string_size(sum, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(font, Vector2(p.end.x - 22.0 - wide, p.position.y + 38), sum, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	Purse.coin(self, Vector2(p.end.x - 36.0 - wide, p.position.y + 32), 7.5)
	var now := _levels(RodParts.worn)
	for i in BARS.size():
		var y := p.position.y + 62.0 + i * 27.0
		draw_string(font, Vector2(p.position.x + 20, y + 11), BARS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		var bar := Rect2(p.position.x + 128, y, 160, 11)
		draw_rect(bar.grow(2.0), Color("#1c1210"))
		var a: float = now[i] * bar.size.x
		var b: float = _bars[i] * bar.size.x
		draw_rect(Rect2(bar.position, Vector2(minf(a, b), bar.size.y)), Color("#d8b46a"))
		if absf(a - b) > 0.8:
			draw_rect(Rect2(bar.position + Vector2(minf(a, b), 0), Vector2(absf(a - b), bar.size.y)), Color("#8fce7a") if b > a else Color("#d0563f"))
		draw_rect(Rect2(bar.position + Vector2(bar.size.x * 0.5 - 1.0, -2.0), Vector2(2, bar.size.y + 4.0)), Color("#1c1210", 0.55))


func _draw_note(font: Font) -> void:
	var part: Dictionary = RodParts.ALL[RodParts.SLOTS[over.x]][over.y]
	var price: int = part.get("price", -1)
	var how := "Clique para trocar"
	if RodParts.worn[over.x] == over.y:
		how = "Na vara"
	elif not RodParts.has(over.x, over.y):
		if price < 0:
			how = "Onde achar: " + str(part.from)
		elif price > Bag.coins:
			how = "Faltam %d moedas" % (price - Bag.coins)
		else:
			how = "Clique de novo: %d moedas" % price if _sure == over else "O Otto vende: clique para comprar"
	var lines := [[part.name, 20, Speech.LINE], [part.note, 16, Color(Speech.LINE, 0.8)], [how, 16, Color("#a8482c")]]
	var wide := 0.0
	for l: Array in lines:
		wide = maxf(wide, font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x)
	var card := _card(over.x)
	var s := Vector2(wide + 36.0, 86.0)
	var r := Rect2(Vector2(clampf(_well(over.x, over.y).get_center().x - s.x * 0.5, 14.0, size.x - s.x - 14.0), card.end.y + 12.0 if over.x == 0 else card.position.y - s.y - 12.0), s)
	Hotbar.blob(self, r.grow(2.0), Vector4(13, 15, 18, 15), Color("#3a2416"), 0.6)
	Hotbar.blob(self, r, Vector4(12, 14, 17, 14), Speech.PAPER, 0.6)
	for i in 3:
		draw_string(font, r.position + Vector2(18, 28 + i * 23), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, lines[i][1], lines[i][2])
