class_name Speech
extends CanvasLayer
## Balao de fala em cima da cabeca de quem fala. As letras pulam uma a uma, com uma vozinha que nao diz nada (tools/make_voices.py) e a
## boca mexendo. Texto entre *asteriscos* sai destacado. E, Espaco, Enter ou clique completa e depois avanca.

signal done

const LETTERS := 34.0      # por segundo
const PAUSES := {",": 0.12, ":": 0.16, ".": 0.22, "!": 0.22, "?": 0.22}
const VOWELS := {"a": "aáàâã", "e": "eéê", "i": "ií", "o": "oóôõ", "u": "uú"}
const BEAT := 0.085        # de uma silaba a outra, no minimo (s)
const LOUD := -13.0        # dB
const STRONG := "#b8483c"  # palavra destacada
## Tom de cada um: grave abaixo de 1.
const VOICES := {"Prefeito Abel": 0.74, "Ben": 0.62, "Carteiro": 0.84, "Jo": 1.16, "Jake": 1.04, "Lorraine": 1.12, "Toby": 0.92, "Marina": 1.22, "Vovô Jonah": 0.66,
	"Nina": 1.52, "Ross": 0.80, "Clara": 1.20, "Gaspard": 0.88, "Padre Ignatius": 0.72, "Tess": 1.10, "Otto": 0.58, "Dra. Helen": 1.14, "Vovó Cecily": 1.30,
	"Rook": 0.78, "Lia": 1.26, "Bea": 1.18}
const PAPER := Color("#fbf1dc")
const LINE := Color("#4a2f22")

var _bubble: Bubble
var _voice := AudioStreamPlayer.new()
var _sounds := {}


func _ready() -> void:
	layer = 25             # por cima da tela escura das portas
	_voice.max_polyphony = 3
	add_child(_voice)
	for v: String in VOWELS:
		_sounds[v] = [load("res://assets/sfx/voz_%s0.ogg" % v), load("res://assets/sfx/voz_%s1.ogg" % v)]


## Uma silaba, com a vogal da letra. rising: fim de pergunta.
func _babble(letter: String, who: String, body: ModularCharacter, rising: bool) -> void:
	if Music.sfx_level <= 0.0:
		return
	for v: String in VOWELS:
		if letter in VOWELS[v]:
			_voice.stream = (_sounds[v] as Array).pick_random()
	var tone: float = VOICES.get(who, 1.0)
	if who == "Você" and body:
		tone = lerpf(0.86, 1.22, float(body.shape.feminino))
	_voice.pitch_scale = tone * randf_range(0.93, 1.08) * (1.18 if rising else 1.0)
	_voice.volume_db = LOUD + linear_to_db(Music.sfx_level)
	_voice.play()


## head: devolve o ponto do mundo de onde sai o balao. body: quem mexe a boca. seconds > 0: some sozinho e nao segura o jogador.
func say(head: Callable, who: String, text: String, tint: Color, seconds := 0.0, body: ModularCharacter = null) -> void:
	close()
	var b := Bubble.new()
	b.head = head
	b.who = who
	b.raw = text
	b.text = text.replace("*", "")
	b.body = body
	b.babble = _babble
	b.tint = tint
	b.waits = seconds <= 0.0
	_bubble = b
	add_child(b)
	if seconds > 0.0:
		var t := b.create_tween()
		t.tween_interval(seconds)
		t.tween_callback(func() -> void:
			if _bubble == b:
				close())
		return
	await done


func close() -> void:
	if _bubble:
		_bubble.hush()
		_bubble.queue_free()
		_bubble = null


func talking() -> bool:
	return _bubble != null and _bubble.waits


func _input(e: InputEvent) -> void:
	if not talking() or e.is_echo():
		return
	if e.is_action_pressed("acenar") or e.is_action_pressed("pescar") or e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _bubble.shown < _bubble.text.length():
			_bubble.shown = _bubble.text.length()
			_bubble.hush()
		elif _bubble.age > 0.15:
			close()
			done.emit()


class Bubble extends Control:
	const WIDE := 360.0
	const PAD := Vector2(20, 15)
	const SIZE := 22
	const NAME := 16
	var head: Callable
	var who := ""
	var text := ""
	var raw := ""              # com os asteriscos
	var body: ModularCharacter
	var babble: Callable
	var born := PackedFloat32Array()      # quando cada letra apareceu
	var _hold := 0.0           # pausa da pontuacao
	var _beat := 0.0
	var _open := 0.0           # boca aberta por mais este tempo
	var tint := Color.WHITE
	var waits := true
	var shown := 0.0
	var age := 0.0
	var _label := RichTextLabel.new()
	var _paper := StyleBoxFlat.new()
	var _tag := StyleBoxFlat.new()
	var _tip := Vector2.ZERO
	var _name_wide := 0.0

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var font := get_theme_default_font()
		var area := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDE, SIZE)
		_name_wide = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME).x + 24.0 if who != "" else 0.0
		born.resize(text.length())
		born.fill(INF)
		var pop := Letters.new()
		pop.bubble = self
		var bits := raw.split("*")
		var marked := ""
		for i in bits.size():
			marked += bits[i] if i % 2 == 0 else "[color=%s]%s[/color]" % [Speech.STRONG, bits[i]]
		_label.bbcode_enabled = true
		_label.scroll_active = false
		_label.custom_effects = [pop]
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		_label.add_theme_font_size_override("normal_font_size", SIZE)
		_label.add_theme_color_override("default_color", Speech.LINE)
		_label.text = "[fala]%s[/fala]" % marked
		_label.position = PAD
		_label.size = Vector2(minf(area.x + 6.0, WIDE + 6.0), area.y + 6.0)
		_label.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(_label)
		size = Vector2(maxf(_label.size.x, _name_wide) + PAD.x * 2.0, area.y + PAD.y * 2.0 + (10.0 if waits else 0.0))
		_paper.bg_color = Speech.PAPER
		_paper.border_color = Speech.LINE
		_paper.set_border_width_all(3)
		_paper.corner_radius_top_left = 18
		_paper.corner_radius_top_right = 24
		_paper.corner_radius_bottom_right = 19
		_paper.corner_radius_bottom_left = 26
		_paper.shadow_color = Color(0, 0, 0, 0.18)
		_paper.shadow_size = 5
		_paper.shadow_offset = Vector2(0, 3)
		_tag.bg_color = tint
		_tag.border_color = Speech.LINE
		_tag.set_border_width_all(2)
		_tag.set_corner_radius_all(11)
		_tag.corner_radius_bottom_right = 6
		_follow()

	func _process(delta: float) -> void:
		age += delta
		_hold -= delta
		_beat -= delta
		if _open > 0.0:
			_open -= delta
			if _open <= 0.0 and is_instance_valid(body):
				body.speak(false)
		if age > 0.12 and _hold <= 0.0 and shown < text.length():
			var from := int(shown)
			shown = minf(shown + Speech.LETTERS * delta, text.length())
			for i in range(from, int(shown)):
				_spell(i)
		for i in int(shown):
			born[i] = minf(born[i], age)
		_follow()
		queue_redraw()

	func _spell(i: int) -> void:
		var c := text[i].to_lower()
		if i < text.length() - 1 and Speech.PAUSES.has(c) and text[i + 1] == " ":
			_hold = Speech.PAUSES[c]
		if _beat > 0.0:
			return
		for v: String in Speech.VOWELS:
			if c in Speech.VOWELS[v]:
				_beat = Speech.BEAT
				babble.call(c, who, body, text.ends_with("?") and i > text.length() - 7)
				if is_instance_valid(body):
					body.speak(true)
					_open = 0.06

	func hush() -> void:
		_open = 0.0
		if is_instance_valid(body):
			body.speak(false)

	func _follow() -> void:
		var cam := get_viewport().get_camera_3d()
		if not cam:
			return
		var p: Vector3 = head.call()
		var room := get_viewport_rect().size
		var at := cam.unproject_position(p) if not cam.is_position_behind(p) else room * Vector2(0.5, 0.4)
		var pos := Vector2(at.x - size.x * 0.42, at.y - size.y - 24.0)
		position = pos.clamp(Vector2(16, 84), (room - size - Vector2(16, 90)).max(Vector2(16, 84)))
		_tip = at - position
		_tip.x = clampf(_tip.x, 30.0, size.x - 30.0)
		_tip.y = clampf(_tip.y, size.y + 14.0, size.y + 24.0)
		# aparece com um pulinho, a partir do bico
		pivot_offset = _tip
		var k := clampf(age / 0.16, 0.0, 1.0)
		scale = Vector2.ONE * (0.7 + 0.3 * k + 0.06 * sin(k * PI))
		modulate.a = k

	func _draw() -> void:
		draw_style_box(_paper, Rect2(Vector2.ZERO, size))
		var base := clampf(_tip.x, 40.0, size.x - 40.0)
		var a := Vector2(base - 11.0, size.y - 4.0)
		var b := Vector2(base + 11.0, size.y - 4.0)
		draw_colored_polygon(PackedVector2Array([a, b, _tip]), Speech.PAPER)
		draw_polyline(PackedVector2Array([a + Vector2(0, 2.5), _tip, b + Vector2(0, 2.5)]), Speech.LINE, 3.0, true)
		if who != "":
			var tag := Rect2(16, -14, _name_wide, 25)
			draw_style_box(_tag, tag)
			draw_string(get_theme_default_font(), Vector2(28, 4), who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME, Color("#fff8e8"))
		if waits and shown >= text.length():     # pode continuar
			var c := Vector2(size.x - 24.0, size.y - 17.0 + 2.0 * sin(age * 6.0))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -4), c + Vector2(6, -4), c + Vector2(0, 4)]), tint)


## Cada letra salta para o lugar; numa exclamacao, a frase inteira treme de leve no comeco.
class Letters extends RichTextEffect:
	var bbcode := "fala"
	var bubble: Bubble

	func _process_custom_fx(fx: CharFXTransform) -> bool:
		var i := fx.range.x
		var since: float = bubble.age - (bubble.born[i] if i < bubble.born.size() else 0.0)
		if since < 0.0:
			fx.color.a = 0.0
			return true
		var k := clampf(since / 0.16, 0.0, 1.0)
		fx.color.a *= k
		fx.offset.y += 9.0 * (1.0 - k) - 3.5 * sin(k * PI)
		if bubble.text.ends_with("!"):
			fx.offset.y += 1.6 * sin(since * 16.0 + i * 0.7) * exp(-since * 3.0)
		return true
