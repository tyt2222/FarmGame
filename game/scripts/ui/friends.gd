class_name Friends
extends Control
## A aba Amizades da mochila (Backpack): um cartao por morador, com o rosto e os coracoes, e ao lado o que se sabe de quem foi
## escolhido. Quem ainda nao se conhece e so uma silhueta.

const SIZE := Vector2(742, 440)
const COLUMNS := 5
const CARD := Vector2(88, 99)
const FACE := 128
const WHERE := {"estaleiro": "No estaleiro", "ajudar_no_estaleiro": "No estaleiro", "peixaria": "Na peixaria", "fregues": "Na peixaria", "forja": "Na forja", "fregues_da_forja": "Na forja",
	"defumadouro": "No defumadouro", "salinas": "Nas salinas", "balcao_da_taverna": "Na taverna", "mesa": "Na taverna", "balcao": "Na taverna", "tenda": "Na tenda da praia",
	"fregues_da_tenda": "Na tenda da praia", "consultorio": "No consultório", "prefeitura": "Na prefeitura", "altar": "Na capela", "missa": "Na capela", "varrer_a_capela": "Na capela",
	"farol": "No farol", "costura": "Costurando em casa", "renda": "Na varanda de casa", "consertar_a_ponte": "Na ponte", "banco": "Na praça", "fonte": "Na praça", "brincar": "Brincando por aí",
	"conversa": "Pela vila", "horta": "Na horta", "horta_da_cecily": "Na horta", "varal": "No varal", "pesca_no_pier": "No píer", "pesca_no_pier_2": "No píer", "ver_o_mar": "No píer",
	"pesca_na_praia": "Na praia", "conchas": "Na praia", "praia_do_oeste": "Na praia do oeste", "praia_do_leste": "Na praia do leste", "mirante": "No mirante", "casa": "Em casa",
	"cama": "Dormindo", "barco_dele": "Fora da ilha"}

var world
var chosen := ""
var _faces := {}               # nome -> retrato
var _over := -1
var _names: Array = Residents.ALL.keys()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	size = SIZE


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	for name: String in _names:      # um retrato por quadro, na primeira vez que se abre
		if not _faces.has(name):
			_faces[name] = _portrait(name)
			break
	if chosen == "":
		for name: String in _names:
			if Affection.knows(name) and (chosen == "" or Affection.points(name) > Affection.points(chosen)):
				chosen = name
	queue_redraw()


func _portrait(name: String) -> ViewportTexture:
	var look := ModularCharacter.new()
	var root := Node3D.new()
	root.add_child(look)
	look.rotation.y = 0.35
	var tall: float = Residents.ALL[name].shape.get("altura", 1.0)
	var shot: ViewportTexture = world.backpack._shoot(root, 0.68 * tall, Vector3(0, 1.24 * tall, 0), Vector3(0, 0.06, 1.0), FACE)
	look.apply_config(Residents.ALL[name])
	look.play("parado", 1.0, 0.0)
	var stage := root.get_parent() as SubViewport
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().create_timer(0.4).timeout.connect(func() -> void:      # ja assentou na pose: a figura fica, o corpo vai embora
		stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.queue_free())
	return shot


func _card(i: int) -> Rect2:
	return Rect2(Vector2(16, 14) + Vector2(i % COLUMNS, i / COLUMNS) * (CARD + Vector2(4, 4)), CARD)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = -1
		for i in _names.size():
			if _card(i).has_point(e.position):
				_over = i
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _over >= 0 and Affection.knows(_names[_over]):
		chosen = _names[_over]
		Sfx.play(self, "escolha", 0.5)
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_over = -1


# ------------------------------------------------------------------ desenho
func _draw() -> void:
	var font := get_theme_default_font()
	var ink := Color("#f6ead2")
	Hotbar.tray(self, Rect2(Vector2.ZERO, SIZE))
	for i in _names.size():
		var name: String = _names[i]
		var r := _card(i)
		var known := Affection.knows(name)
		Hotbar.well(self, r, i, i == _over or name == chosen)
		if name == chosen:
			Hotbar.blob(self, r.grow(-2), Vector4(8, 10, 13, 11), Color("#5a4334"), 0.4, i)
		if _faces.has(name):
			draw_texture_rect(_faces[name], Rect2(r.position + Vector2(13, 2), Vector2(62, 62)), false, Color.WHITE if known else Color(0.05, 0.03, 0.03, 0.75))
		draw_string(font, r.position + Vector2(3, 78), _short(name) if known else "???", HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 6, 13, ink if known else Color(ink, 0.4))
		if known:
			var step := 7.7 if Affection.weds(name) else 9.2
			var wide := (Affection.most(name) - 1) * step + (step * 0.6 if Affection.weds(name) else 0.0)
			Affection.row(self, Vector2(r.get_center().x - wide * 0.5, r.end.y - 11), 7.0 if Affection.weds(name) else 8.4, step, name)
	_detail(Rect2(484, 14, SIZE.x - 502, SIZE.y - 32), font, ink)


static func _short(name: String) -> String:
	return str(Lines.ALL[name].nome).trim_prefix("Prefeito ").trim_prefix("Padre ")


func _detail(r: Rect2, font: Font, ink: Color) -> void:
	if chosen == "":
		draw_multiline_string(font, r.position + Vector2(8, 30), "Você ainda não conhece ninguém. Chegue perto de um morador e aperte E.", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16, 16, -1, ink)
		return
	var d: Dictionary = Lines.ALL[chosen]
	var x := r.position.x + 8.0
	var y := r.position.y
	if _faces.has(chosen):
		draw_texture_rect(_faces[chosen], Rect2(r.get_center().x - 52, y - 4, 104, 104), false)
	draw_string(font, Vector2(r.position.x, y + 122), d.nome, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color("#ffc46b"))
	draw_multiline_string(font, Vector2(r.position.x + 4, y + 142), Residents.ALL[chosen].quem, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, 14, 2, Color(ink, 0.75))
	var step := 21.0
	var wide := (Affection.most(chosen) - 1) * step + (step * 0.6 if Affection.weds(chosen) else 0.0)
	Affection.row(self, Vector2(r.get_center().x - wide * 0.5, y + 186), 18.0, step, chosen)
	y += 220.0
	var today := [["Conversa de hoje", int(Chat.met.get(chosen, -1)) == DayNight.day], ["Presente de hoje", int(Chat.gifts.get(chosen, -1)) == DayNight.day]]
	for t: Array in today:
		draw_string(font, Vector2(x, y), t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 1.0 if t[1] else 0.7))
		Affection.heart(self, Vector2(r.end.x - 18, y - 5), 14.0, 1.0 if t[1] else 0.0, Color("#8fbf6a"))
		y += 25.0
	draw_string(font, Vector2(x, y + 2), "Agora", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 0.7))
	draw_string(font, Vector2(x + 60, y + 2), _where(chosen), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 78, 15, ink)
	y += 32.0
	draw_string(font, Vector2(x, y), "Adora ganhar", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 0.7))
	if Affection.hearts(chosen) >= Affection.TASTES:
		var k := 0
		for id: String in Affection.LOVES[chosen][0]:
			var at := Vector2(x + k * 112.0, y + 8)
			draw_texture_rect(Bag.icons[id], Rect2(at, Vector2(34, 34)), false)
			var fish := str(Bag.kind(id).name).trim_prefix("Peixe-").capitalize().get_slice(" ", 0)
			draw_string(font, at + Vector2(37, 23), fish, HORIZONTAL_ALIGNMENT_LEFT, 74, 14, ink)
			k += 1
	else:
		draw_string(font, Vector2(x, y + 26), "Descubra com 1 coração", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(ink, 0.5))
	var scene := HeartScenes.waiting(chosen)
	var tip := "Para dar um presente, segure um peixe da barra e converse."
	if not scene.is_empty():
		tip = "Quer te mostrar uma coisa! Converse fora de casa, sem chuva, das %dh às %dh." % [scene.from, ceili(scene.to)]
	draw_multiline_string(font, Vector2(x, y + 62), tip, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14, 13, 2, Color(ink, 0.5) if scene.is_empty() else Affection.PINK)


func _where(name: String) -> String:
	var v: Villager = world.villagers.all[name]
	if v.walking:
		return "Andando pela vila"
	return WHERE.get(str(v.spot.get("plan", "")).get_slice(":", 0), "Pela vila")
