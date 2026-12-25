class_name Friends
extends Control
## A aba Amizades da mochila (Backpack): um cartao por morador, com o rosto e os coracoes, e ao lado o que se sabe de quem foi
## escolhido. Quem ainda nao se conhece e so uma silhueta.

const SIZE := Vector2(742, 440)
const COLUMNS := 5
const CARD := Vector2(88, 99)
const FACE := 256
const FACES := preload("res://assets/ui/moradores.png")      # na ordem de Residents.ALL; quem fotografa e o teste amizade/retratos
const WHERE := {"estaleiro": "No estaleiro", "ajudar_no_estaleiro": "No estaleiro", "peixaria": "Na peixaria", "fregues": "Na peixaria", "forja": "Na forja", "fregues_da_forja": "Na forja",
	"defumadouro": "No defumadouro", "salinas": "Nas salinas", "balcao_da_taverna": "Na taverna", "mesa": "Na taverna", "balcao": "Na taverna", "tenda": "Na tenda da praia",
	"fregues_da_tenda": "Na tenda da praia", "consultorio": "No consultório", "prefeitura": "Na prefeitura", "altar": "Na capela", "missa": "Na capela", "varrer_a_capela": "Na capela",
	"farol": "No farol", "costura": "Costurando em casa", "renda": "Na varanda de casa", "consertar_a_ponte": "Na ponte", "banco": "Na praça", "fonte": "Na praça", "brincar": "Brincando por aí",
	"conversa": "Pela vila", "horta": "Na horta", "horta_da_cecily": "Na horta", "varal": "No varal", "pesca_no_pier": "No píer", "pesca_no_pier_2": "No píer", "ver_o_mar": "No píer",
	"pesca_na_praia": "Na praia", "conchas": "Na praia", "praia_do_oeste": "Na praia do oeste", "praia_do_leste": "Na praia do leste", "mirante": "No mirante", "casa": "Em casa",
	"cama": "Dormindo", "barco_dele": "Fora da ilha"}

var world
var chosen := ""
var _drawn := 0                # o que esta desenhado: so refaz quando muda
var _over := -1
var _names: Array = Residents.ALL.keys()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	size = SIZE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if chosen == "":
		for name: String in _names:
			if Affection.knows(name) and (chosen == "" or Affection.points(name) > Affection.points(chosen)):
				chosen = name
	var now := hash([chosen, _over, Chat.bonds, Chat.met, Chat.gifts, Chat.scenes, DayNight.day, Story.step, _where(chosen) if chosen != "" else ""])
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _face(name: String, r: Rect2, tint := Color.WHITE) -> void:
	var i := _names.find(name)
	draw_texture_rect_region(FACES, r, Rect2(Vector2(i % COLUMNS, i / COLUMNS) * FACE, Vector2(FACE, FACE)), tint)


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
		_face(name, Rect2(r.position + Vector2(13, 2), Vector2(62, 62)), Color.WHITE if known else Color(0.05, 0.03, 0.03, 0.75))
		draw_string(font, r.position + Vector2(3, 78), _short(name) if known else "???", HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 6, 13, ink if known else Color(ink, 0.4))
		if known:
			Affection.row(self, Vector2(r.get_center().x, r.end.y - 11), 13.0, name)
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
	_face(chosen, Rect2(r.get_center().x - 52, y - 4, 104, 104))
	draw_string(font, Vector2(r.position.x, y + 122), d.nome, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color("#ffc46b"))
	draw_multiline_string(font, Vector2(r.position.x + 4, y + 142), Residents.ALL[chosen].quem, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, 14, 2, Color(ink, 0.75))
	Affection.row(self, Vector2(r.get_center().x, y + 184), 30.0, chosen)
	y += 220.0
	var today := [["Conversa de hoje", int(Chat.met.get(chosen, -1)) == DayNight.day], ["Presente de hoje", int(Chat.gifts.get(chosen, -1)) == DayNight.day]]
	for t: Array in today:
		draw_string(font, Vector2(x, y), t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 1.0 if t[1] else 0.7))
		Affection.heart(self, Vector2(r.end.x - 18, y - 5), 17.0, 1.0 if t[1] else 0.0, Color("#8fbf6a"))
		y += 25.0
	draw_string(font, Vector2(x, y + 2), "Agora", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 0.7))
	draw_string(font, Vector2(x + 60, y + 2), _where(chosen), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 78, 15, ink)
	y += 32.0
	draw_string(font, Vector2(x, y), "Adora ganhar", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, 0.7))
	if Affection.hearts(chosen) >= Affection.TASTES:
		var k := 0
		for id: String in Affection.LOVES[chosen][0]:
			var at := Vector2(x + k * 112.0, y + 8)
			draw_texture_rect(Items.icons[id], Rect2(at, Vector2(34, 34)), false)
			var fish := str(Fish.info(id).name).trim_prefix("Peixe-").capitalize().get_slice(" ", 0)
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
