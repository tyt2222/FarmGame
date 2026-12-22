class_name Clock
extends Control
## Relogio eletronico no canto de cima, a direita, com a moldura da barra de itens. Os numeros sao de sete tracos.

const DIGIT := Vector2(12, 21)
const THICK := 3.2
const STEP := 17.0          # de um numero ao outro
const COLON := 9.0          # largura dos dois pontos
const ON := Color("#ffc46b")
const OFF := Color("#ffc46b", 0.07)
## Tracos acesos em cada numero: cima, cima-dir, baixo-dir, baixo, baixo-esq, cima-esq, meio
const LIT := ["1111110", "0110000", "1101101", "1111001", "0110011", "1011011", "1011111", "1110000", "1111111", "1111011"]

var _shown := "00:00"


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(STEP * 4.0 + COLON + 32.0, DIGIT.y + 34.0)
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 14)
	grow_horizontal = GROW_DIRECTION_BEGIN


func _process(_delta: float) -> void:
	var now := DayNight.clock() + ("." if Time.get_ticks_msec() % 2000 < 1000 else "")
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	Hotbar.tray(self, Rect2(Vector2.ZERO, size))
	var p := Vector2((size.x - STEP * 4.0 - COLON + (STEP - DIGIT.x)) * 0.5, (size.y - DIGIT.y) * 0.5 - 1.0)
	for i in 5:
		if i == 2:
			for y: float in [0.3, 0.7]:
				draw_circle(p + Vector2((COLON - (STEP - DIGIT.x)) * 0.5, DIGIT.y * y), 1.9, ON if _shown.ends_with(".") else Color(ON, 0.25), true, -1.0, true)
			p.x += COLON
			continue
		_digit(p, int(_shown[i]))
		p.x += STEP


func _digit(p: Vector2, n: int) -> void:
	var w := DIGIT.x
	var h := DIGIT.y
	var m := h * 0.5
	var ends := [[Vector2(0, 0), Vector2(w, 0)], [Vector2(w, 0), Vector2(w, m)], [Vector2(w, m), Vector2(w, h)], [Vector2(0, h), Vector2(w, h)],
		[Vector2(0, m), Vector2(0, h)], [Vector2(0, 0), Vector2(0, m)], [Vector2(0, m), Vector2(w, m)]]
	for k in 7:
		var a: Vector2 = p + ends[k][0]
		var b: Vector2 = p + ends[k][1]
		var d := (b - a).normalized()
		var s := d.orthogonal() * THICK * 0.5
		a += d * 0.6     # folga nas pontas, como num visor de verdade
		b -= d * 0.6
		var tip := d * THICK * 0.5
		draw_colored_polygon(PackedVector2Array([a, a + tip + s, b - tip + s, b, b - tip - s, a + tip - s]), ON if LIT[n][k] == "1" else OFF)
