class_name NoticeBoard
extends Node3D
## O quadro de pedidos na frente do casarao do prefeito: um papel por pedido do dia (Lines.asks), que some quando e entregue.
## E mostra a lista; o pedido marcado vira o objetivo no canto da tela e, com os peixes na mochila, o balaozinho aponta quem pediu.

const HOME := "abel"
const AT := Vector3(3.0, -0.45, 1.95)          # o pe do quadro, no espaco da casa (notice_board em tools/houses/abel.py)
const PINS := [[Vector2(-0.43, 1.07), 0.05], [Vector2(0.01, 1.03), -0.04], [Vector2(0.44, 1.08), 0.03]]     # meio e giro de cada papel
const PAPER := Vector2(0.37, 0.50)

static var marked := ""        # quem fez o pedido que o jogador esta seguindo

var world
var hint := ""
var reading := false
var _papers := {}              # nome -> papel
var _day := -1
var _guiding := false


func _ready() -> void:
	transform = world.houses.at[HOME] * Transform3D(Basis.IDENTITY, AT)
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF


func _process(_delta: float) -> void:
	if _day != DayNight.day:
		_pin()
	for name: String in _papers:
		_papers[name].visible = not Chat.done(name)
	visible = world.houses.inside == "" and not world.lighthouse.inside
	hint = "E  ver os pedidos" if _free() and _near() else ""
	if reading or hint != "":
		world.player.quiet = true
	_guide()


func _free() -> bool:
	return visible and not reading and Story.step == Story.FREE and not world.story.scene and not world.chat.talking and world.chat.hint == "" and world.story._can_talk()


func _near() -> bool:
	var p: Player = world.player
	var q: Vector3 = global_transform.affine_inverse() * p.global_position
	var front := Vector3(sin(p.look.global_rotation.y), 0, cos(p.look.global_rotation.y))
	return q.z > 0.1 and q.z < 1.7 and absf(q.x) < 1.1 and front.dot(-global_basis.z) > 0.2


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" or reading or not e.is_action_pressed("acenar") or e.is_echo():
		return
	get_viewport().set_input_as_handled()
	read()


# ------------------------------------------------------------------ os papeis
func _pin() -> void:
	_day = DayNight.day
	for name: String in _papers:
		_papers[name].queue_free()
	_papers.clear()
	var asks := Lines.asks(_day)
	for name: String in asks:
		var pin: Array = PINS[_papers.size()]
		var sheet := _box(Vector3(PAPER.x, PAPER.y, 0.012), Color("#f1e4c3"))
		sheet.position = Vector3(pin[0].x, pin[0].y, 0.036)
		sheet.rotation.z = pin[1]
		add_child(sheet)
		var nail := _box(Vector3(0.036, 0.036, 0.03), Color(str(Lines.ALL[name].tint)))
		nail.position = Vector3(0, PAPER.y * 0.5 - 0.035, 0.015)
		sheet.add_child(nail)
		var fish := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.29
		var mat := _paint(Color.WHITE)
		mat.albedo_texture = Bag.icons[asks[name].id]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fish.mesh = quad
		fish.material_override = mat
		fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fish.position = Vector3(0, 0.0, 0.011)
		sheet.add_child(fish)
		_write(sheet, Lines.ALL[name].nome, 0.148, 30)
		_write(sheet, "× %d" % asks[name].n, -0.185, 44)
		_papers[name] = sheet


func _paint(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	return mat


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.material_override = _paint(color)
	return m


func _write(sheet: Node3D, text: String, y: float, size: int) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = minf(0.0018, PAPER.x * 0.88 / ThemeDB.get_default_theme().default_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	l.modulate = Color("#4a2f1c")
	l.outline_size = 0
	l.shaded = true
	l.position = Vector3(0, y, 0.012)
	sheet.add_child(l)


# ------------------------------------------------------------------ a lista
func read() -> void:
	reading = true
	hint = ""
	var p: Player = world.player
	var choices: Choices = world.chat.choices
	p.rooted = true
	p.look.play("parado")
	p.look.rotation.y += angle_difference(p.look.global_rotation.y, global_rotation.y + PI)
	var eye := global_transform * Vector3(-0.50, 1.22, 2.6)
	var aim := global_transform * Vector3(-0.72, 1.06, 0.0)      # o quadro fica a direita da lista
	world.story.film(func() -> Vector3: return eye, func() -> Vector3: return aim, 0.6)
	get_tree().create_timer(0.3).timeout.connect(func() -> void: p.look.visible = not reading)      # ele esta entre a camera e o quadro
	choices.aside = true
	var asks := Lines.asks(DayNight.day)
	var options := []
	for name: String in asks:
		var ask: Dictionary = asks[name]
		var over := Chat.done(name)
		var note := "entregue" if over else "tem %d de %d" % [mini(Bag.count(ask.id), ask.n), ask.n]
		options.append({"text": "%s quer %s" % [Lines.ALL[name].nome, Lines.wish(ask)], "icon": Bag.icons[ask.id], "on": not over,
			"note": "marcado,  " + note if name == marked and not over else note, "coins": Lines.reward(ask)})
	options.append({"text": "Voltar"})
	var k := await choices.ask(options)
	if k >= 0 and k < asks.size():
		marked = "" if marked == asks.keys()[k] else str(asks.keys()[k])
	choices.aside = false
	reading = false
	p.look.visible = true
	p.rooted = false
	world.story.unfilm()


# ------------------------------------------------------------------ o pedido marcado
func _guide() -> void:
	var asks := Lines.asks(DayNight.day) if marked != "" else {}
	if marked != "" and (not asks.has(marked) or Chat.done(marked)):
		marked = ""
	var guide: Guide = world.story.guide
	if marked == "":
		var errand := Chat.errand()
		if not errand.is_empty() and (_guiding or guide.goal == ""):
			_guiding = true
			guide.goal = errand.goal
			guide.target = func() -> Vector3: return errand.get("at", _person(errand.who))
		elif _guiding:
			guide.goal = ""
			_guiding = false
		return
	var ask: Dictionary = asks[marked]
	var have := Bag.count(ask.id)
	_guiding = true
	guide.goal = "%s %s para %s" % ["Leve" if have >= ask.n else "Pesque", Lines.wish(ask), Lines.ALL[marked].com] + (" (%d de %d)" % [have, ask.n] if have < ask.n else "")
	guide.target = _where


func _where() -> Vector3:
	if marked == "" or Bag.count(Lines.asks(DayNight.day)[marked].id) < Lines.asks(DayNight.day)[marked].n:
		return Vector3.INF
	return _person(marked)


## Em cima da pessoa ou, se ela esta numa casa, da porta.
func _person(name: String) -> Vector3:
	var v: Villager = world.villagers.all[name]
	if v.spot.is_empty():
		return Vector3.INF
	var body: ModularCharacter = world.story._body(name)
	if body.is_visible_in_tree():
		return world.story._head(body)
	var home: String = v.legs[v.leg].home if v.walking else v.spot.home
	if world.houses.inside != "" or home == "" or v.spot.hidden and not v.walking:      # dormindo ou fora da ilha
		return Vector3.INF
	return world.houses.at[home] * Vector3(0, 2.5, 0.2)
