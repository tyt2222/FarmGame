class_name Letter
extends CanvasLayer
## A carta de quem recebe a demo: a dedicatoria, os comandos com o desenho de cada tecla e os atalhos. Aparece na primeira vez,
## depois de criar o personagem (demo.gd), e volta pelo menu do Esc (music.gd).

signal closed

const FILE := "user://carta_lida"
const PAGE := Vector2(1140, 660)
const INK := Color("#4a2f22")
const SOFT := Color("#7a5a44")
const RED := Color("#b8483c")
const TITLE := "Para Sarah e Heloisa"
const TEXT := ["Fiz esta versão de Saltwick especialmente para vocês. Sejam muito bem-vindas à ilha!",
	"Ela ainda é uma demo. Por enquanto dá para andar pela ilha, conhecer os moradores, pilotar o barco e fazer uma pesca básica.",
	"A história começa na chegada: sigam o balãozinho na tela. O barco fica com vocês depois da primeira noite."]
const SIGN := "Com carinho, Fabio"
## Teclas de cada comando; rato_... sao desenhos do mouse
const PLAY := [[["W", "A", "S", "D"], "andar e navegar"], [["Shift"], "caminhar devagar"], [["rato_direito"], "segure e arraste: girar a câmera"], [["rato_roda"], "aproximar e afastar"],
	[["E"], "conversar, entrar e sentar"], [["F"], "pegar o leme e atracar"], [["Q"], "pegar e guardar a vara"], [["rato_esquerdo"], "jogar a boia, fisgar e puxar"],
	[["Tab"], "abrir a mochila"], [["M"], "abrir o mapa"], [["C"], "mudar o personagem"], [["Esc"], "menu, som e esta carta"]]
const TRICKS := [["F7", "ganhar 500 moedas"], ["F4", "passar 1 hora"], ["F6", "chamar ou parar a tempestade (no alto-mar)"], ["F5", "fazer chover ou parar a chuva"]]

static var fresh := not FileAccess.file_exists(FILE)      # ainda nao leu

var closing := "Fechar"
var _art := Control.new()
var _t := 0.0
var _over := false


## Lida: nao aparece mais sozinha.
static func keep() -> void:
	fresh = false
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string("1")


func _ready() -> void:
	layer = 12
	process_mode = PROCESS_MODE_ALWAYS      # tambem com o jogo parado no menu
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.draw.connect(_paint)
	add_child(_art)
	Sfx.play(self, "placa")


func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()


func _page() -> Rect2:
	return Rect2((_art.size - PAGE) * 0.5, PAGE)


func _button() -> Rect2:
	return Rect2(_page().end - Vector2(268, 74), Vector2(226, 48))


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_over = _button().has_point(e.position)
		_art.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _over else Control.CURSOR_ARROW
		return
	get_viewport().set_input_as_handled()
	if _t < 0.4 or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT and _button().has_point(e.position):
			close()
	elif e.is_action("ui_accept") or e.is_action("ui_cancel"):
		close()


func close() -> void:
	Sfx.play(get_parent(), "escolha")
	closed.emit()
	queue_free()


# ------------------------------------------------------------------ desenho
func _paint() -> void:
	var k := smoothstep(0.0, 0.3, _t)
	_art.draw_rect(Rect2(Vector2.ZERO, _art.size), Color(0.07, 0.04, 0.05, 0.6 * k))
	var page := _page()
	page.position.y += (1.0 - k) * 40.0
	var shape := Vector4(22, 30, 24, 34)
	Hotbar.blob(_art, Rect2(page.position + Vector2(0, 6), page.size).grow(4.0), shape, Color(0, 0, 0, 0.25), 2.0, 2.0)
	Hotbar.blob(_art, page.grow(3.0), shape, INK, 2.0, 2.0)
	Hotbar.blob(_art, page, shape, Color("#e9d5a9"), 2.0, 2.0)
	Hotbar.blob(_art, page.grow(-9.0), shape - Vector4.ONE * 6.0, Speech.PAPER, 1.6, 2.0)
	var x := page.position.x + 46.0
	var y := page.position.y + 68.0
	_write(Vector2(x, y), TITLE, 36, RED)
	y += 20.0
	var font := _art.get_theme_default_font()
	for t: String in TEXT:
		y += font.get_ascent(19)
		_art.draw_multiline_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, 470, 19, -1, INK)
		y += font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, 470, 19).y - font.get_ascent(19) + 10.0
	y += 42.0
	_write(Vector2(x, y), SIGN, 23, RED)
	_seal(Vector2(x + 430, y - 8.0))
	# atalhos, num bilhete colado embaixo
	var note := Rect2(x - 14.0, page.end.y - 254.0, 500, 222)
	Hotbar.blob(_art, note, Vector4(16, 20, 15, 22), Color("#f0dcae"), 1.2, 5.0)
	_write(note.position + Vector2(18, 33), "Atalhos secretos da demo", 22, RED)
	for i in TRICKS.size():
		var row := note.position + Vector2(18, 46 + i * 36.0)
		_cap(Rect2(row, Vector2(46, 28)), TRICKS[i][0])
		_write(row + Vector2(60, 21), TRICKS[i][1], 18, INK)
	_write(note.position + Vector2(18, 210), "No notebook, talvez precise segurar a tecla Fn junto.", 15, SOFT)
	# comandos
	x = page.position.x + 584.0
	y = page.position.y + 68.0
	_art.draw_line(Vector2(x - 26, page.position.y + 42), Vector2(x - 26, page.end.y - 42), Color(INK, 0.18), 2.0, true)
	_write(Vector2(x, y), "Como jogar", 28, RED)
	y += 18.0
	for line: Array in PLAY:
		var at := x
		for key: String in line[0]:
			if key.begins_with("rato_"):
				_mouse(Vector2(x + 19, y + 17), key.trim_prefix("rato_"))
				continue
			var wide := 32.0 if key.length() == 1 else 54.0
			_cap(Rect2(at, y + 2, wide, 30), key)
			at += wide + 4.0
		_write(Vector2(x + 158, y + 24), line[1], 19, INK)
		y += 40.5
	var b := _button()
	if _over:
		b = b.grow(2.0)
	Hotbar.blob(_art, Rect2(b.position + Vector2(0, 4), b.size), Vector4(16, 19, 21, 18), Color("#7d2c25"), 0.8, 3.0)
	Hotbar.blob(_art, b, Vector4(16, 19, 21, 18), RED.lightened(0.12) if _over else RED, 0.8, 3.0)
	_art.draw_string(font, b.position + Vector2(0, 32), closing, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 22, Speech.PAPER)


func _write(at: Vector2, text: String, big: int, color: Color) -> void:
	_art.draw_string(_art.get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _cap(r: Rect2, text: String) -> void:
	Hotbar.blob(_art, Rect2(r.position + Vector2(0, 3), r.size), Vector4(8, 8, 10, 10), Color("#3a2416"), 0.4)
	Hotbar.blob(_art, r, Vector4(8, 8, 10, 10), Color("#3a2416"), 0.4)
	Hotbar.blob(_art, r.grow(-2.0), Vector4(6, 6, 8, 8), Color("#fffaf0"), 0.4)
	_art.draw_string(_art.get_theme_default_font(), r.position + Vector2(0, r.size.y * 0.5 + 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, INK)


## O mouse, com o botao (ou a roda) do comando em vermelho.
func _mouse(mid: Vector2, part: String) -> void:
	var r := Rect2(mid - Vector2(12, 17), Vector2(24, 34))
	Hotbar.blob(_art, r, Vector4(12, 12, 12, 12), INK)
	var top := Rect2(r.position + Vector2(2, 2), Vector2(9.2, 12))
	Hotbar.blob(_art, top, Vector4(9, 1, 1, 1), RED if part == "esquerdo" else Color("#fffaf0"))
	Hotbar.blob(_art, Rect2(top.position + Vector2(10.8, 0), top.size), Vector4(1, 9, 1, 1), RED if part == "direito" else Color("#fffaf0"))
	Hotbar.blob(_art, Rect2(r.position + Vector2(2, 16), Vector2(20, 16)), Vector4(1, 1, 10, 10), Color("#fffaf0"))
	Hotbar.blob(_art, Rect2(mid + Vector2(-3.5, -13), Vector2(7, 11)), Vector4(3, 3, 3, 3), INK)
	Hotbar.blob(_art, Rect2(mid + Vector2(-2, -11.5), Vector2(4, 8)), Vector4(2, 2, 2, 2), RED if part == "roda" else Color("#e9d5a9"))
	if part == "direito":      # segurar e arrastar
		for s: float in [-1.0, 1.0]:
			var tip := mid + Vector2(s * 15.0 + 0.0, 4)
			_art.draw_colored_polygon(PackedVector2Array([tip + Vector2(s * 7, 0), tip + Vector2(0, -5), tip + Vector2(0, 5)]), RED)
	elif part == "roda":
		for s: float in [-1.0, 1.0]:
			var tip := mid + Vector2(21, s * 5.0)
			_art.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, s * 7), tip + Vector2(-5, 0), tip + Vector2(5, 0)]), RED)


## Lacre de cera com um coracao.
func _seal(at: Vector2) -> void:
	Hotbar.blob(_art, Rect2(at - Vector2(23, 21), Vector2(46, 45)), Vector4(22, 19, 23, 20), Color("#8f3229"), 1.5, 2.0)
	Hotbar.blob(_art, Rect2(at - Vector2(21, 21), Vector2(42, 41)), Vector4(20, 18, 21, 19), RED, 1.5, 2.0)
	var heart := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		heart.append(at + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * 0.75)
	_art.draw_colored_polygon(heart, Color("#f3c9b4"))
