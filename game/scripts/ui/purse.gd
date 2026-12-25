class_name Purse
extends Control
## As moedas, embaixo do relogio e com a mesma moldura. Quando mudam, o numero corre ate o novo valor e o ganho sobe ao lado.

const GOLD := Color("#f2b93f")

var _shown := 0.0
var _last := 0
var _gain := 0
var _pop := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var above := Clock.STEP * 4.0 + Clock.COLON + 32.0      # a largura do relogio
	custom_minimum_size = Vector2(above, 44.0)
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 14)
	var down := Clock.DIGIT.y + 34.0 + Clock.DAY_ROW + Clock.DATE_ROW + 10.0
	offset_top += down
	offset_bottom += down
	grow_horizontal = GROW_DIRECTION_BEGIN
	_last = Bag.coins
	_shown = _last


func _process(delta: float) -> void:
	if Bag.coins != _last:
		_gain = Bag.coins - _last
		_last = Bag.coins
		_pop = 1.0
	if _pop <= 0.0 and _shown == _last:
		return
	_pop = maxf(0.0, _pop - delta / 1.8)
	_shown = move_toward(_shown, _last, maxf(20.0, absf(_last - _shown) * 5.0) * delta)
	queue_redraw()


## F7: 500 moedas, enquanto e teste (na demo tambem).
func _unhandled_key_input(e: InputEvent) -> void:
	if (Weather.TESTING or OS.is_debug_build()) and is_visible_in_tree() and e.pressed and not e.is_echo() and e.physical_keycode == KEY_F7:
		Bag.coins += 500


func _draw() -> void:
	Hotbar.tray(self, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	coin(self, Vector2(25, 21), 8.5 + 2.0 * sin(clampf((_pop - 0.75) * 4.0, 0.0, 1.0) * PI))
	draw_string(font, Vector2(38, 28), str(roundi(_shown)), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 38 - 19, 21, Clock.ON)
	if _pop > 0.0:
		var a := minf(1.0, _pop * 3.0)
		var text := "%+d" % _gain
		var at := Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x - 12.0, 36.0 - 14.0 * (1.0 - _pop))
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 7, Color(Color("#2f211b"), a))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Color("#ffe08a"), a))


static func coin(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_circle(at + Vector2(0, 1.5), r + 0.5, Color("#7a4a17"), true, -1.0, true)
	ci.draw_circle(at, r, Color("#d9922b"), true, -1.0, true)
	ci.draw_circle(at - Vector2(0.6, 0.8), r * 0.82, GOLD, true, -1.0, true)
	ci.draw_arc(at - Vector2(0.4, 0.5), r * 0.52, 0.0, TAU, 20, Color("#c67f22"), 1.6, true)
	ci.draw_arc(at - Vector2(0.6, 0.8), r * 0.72, PI * 1.05, PI * 1.55, 8, Color("#ffe9a6"), 1.6, true)
