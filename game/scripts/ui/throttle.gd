class_name Throttle
extends Control
## A alavanca do motor, no canto da tela enquanto se esta ao leme: W sobe uma marcha, S desce.

const NAMES := {2: "A toda", 1: "Devagar", 0: "Parado", -1: "Ré"}
const STEP := 31.0

var ship: Trawler
var _t := 0.0
var _knob := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_left = 22
	offset_right = 170
	offset_top = -180
	offset_bottom = -22


func _process(delta: float) -> void:
	_t = move_toward(_t, 1.0 if ship.steering and ship.led.is_empty() else 0.0, delta * 5.0)
	_knob = lerpf(_knob, ship.gear, 1.0 - exp(-14.0 * delta))
	visible = _t > 0.0
	if visible:
		queue_redraw()


func _y(g: float) -> float:
	return 32.0 + (2.0 - g) * STEP


func _draw() -> void:
	var font := get_theme_default_font()
	draw_set_transform(Vector2(-14.0 * (1.0 - _t), 0))
	Hotbar.tray(self, Rect2(Vector2.ZERO, size), _t)
	Hotbar.blob(self, Rect2(26, _y(2) - 8, 10, STEP * 3 + 16), Vector4(5, 5, 5, 5), Color(Color("#17100d"), _t))
	for g: int in NAMES:
		var on: bool = g == ship.gear
		draw_line(Vector2(20, _y(g)), Vector2(42, _y(g)), Color(Color("#8d6a37"), _t), 2.0)
		draw_string(font, Vector2(54, _y(g) + 6), NAMES[g], HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if on else 16, Color(Color("#ffc46b") if on else Color("#f6ead2", 0.55), (1.0 if on else 0.55) * _t))
	var at := Vector2(31, _y(_knob))
	draw_circle(at + Vector2(0, 2), 11.5, Color(0, 0, 0, 0.35 * _t), true, -1.0, true)
	draw_circle(at, 11.0, Color(Color("#4a1f1a"), _t), true, -1.0, true)
	draw_circle(at, 9.0, Color(Color("#b8483c"), _t), true, -1.0, true)
	draw_circle(at + Vector2(-2.5, -3), 2.8, Color(Color("#f0a08c"), 0.8 * _t), true, -1.0, true)
	for key: Array in [["W", 0.0], ["S", 1.0]]:
		var r := Rect2(size.x - 32, _y(2) - 11 + key[1] * (STEP * 3 + 1), 21, 21)
		Hotbar.blob(self, r, Vector4(5, 5, 7, 7), Color(Color("#f1e2bd"), _t), 0.4)
		draw_string(font, r.position + Vector2(0, 15.5), key[0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Color(Color("#4a2f1c"), _t))
