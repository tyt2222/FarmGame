class_name Compass
extends Control
## Bussola no alto da tela: uma faixa que corre com a camera, com os pontos cardeais, os graus e, no mar, onde fica o pier de casa; a bandeirinha posta no mapa (Chart) aparece sempre.

const WIDE := 440.0
const HIGH := 34.0
const SPAN := 130.0            # graus que cabem na faixa
const NAMES := {0: "N", 45: "NE", 90: "L", 135: "SE", 180: "S", 225: "SO", 270: "O", 315: "NO"}
const INK := Color("#f6ead2")

var world
var heading := 0.0             # graus: 0 norte, 90 leste
var home := 0.0                # rumo do pier de casa
var _far := 0.0                # distancia ate ele
var _sea := 0.0                # 0 em terra, 1 no mar: o sinal de casa aparece


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, HIGH + 26.0)
	set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_MINSIZE, 10)
	grow_horizontal = GROW_DIRECTION_BOTH


func _process(delta: float) -> void:
	visible = world.houses.inside == "" and not world.houses.peek and not world.lighthouse.inside
	var eye := get_viewport().get_camera_3d()
	if not visible or not eye:
		return
	var d := -eye.global_basis.z
	heading = fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)
	var p: Vector3 = world.player.global_position
	var to: Vector2 = world.skipper.berth.pos - Vector2(p.x, p.z)
	_far = to.length()
	home = fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0)
	_sea = move_toward(_sea, 1.0 if world.terrain.shore(p.x, p.z) < -4.0 and _far > 12.0 else 0.0, delta * 2.0)
	queue_redraw()


## Lugar na faixa de um rumo, a partir do meio.
func _x(deg: float) -> float:
	return wrapf(deg - heading, -180.0, 180.0) / SPAN * WIDE


func _fade(x: float) -> float:
	return 1.0 - smoothstep(WIDE * 0.30, WIDE * 0.49, absf(x))


func _draw() -> void:
	var mid := WIDE * 0.5
	var font := get_theme_default_font()
	# a faixa some para os lados
	var dark := Color("#241a1e", 0.74)
	var none := Color(dark, 0.0)
	for side: float in [-1.0, 1.0]:
		var a := mid
		var b := mid + side * WIDE * 0.24
		var c := mid + side * WIDE * 0.5
		draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, HIGH), Vector2(a, HIGH)], [dark, dark, dark, dark])
		draw_polygon([Vector2(b, 0), Vector2(c, 0), Vector2(c, HIGH), Vector2(b, HIGH)], [dark, none, none, dark])
	for deg in range(0, 360, 5):
		var x := _x(deg)
		var a := _fade(x)
		if a <= 0.0:
			continue
		var at := roundf(mid + x)
		if NAMES.has(deg):
			var big := deg % 90 == 0
			draw_string(font, Vector2(at - 20, 24 if big else 22), NAMES[deg], HORIZONTAL_ALIGNMENT_CENTER, 40, 21 if big else 16, Color(Color("#ffc46b") if deg == 0 else INK, a))
		elif deg % 15 == 0:
			draw_line(Vector2(at, 3), Vector2(at, 9), Color(INK, 0.75 * a), 1.5)
			draw_string(font, Vector2(at - 16, 23), str(deg), HORIZONTAL_ALIGNMENT_CENTER, 32, 12, Color(INK, 0.85 * a))
		else:
			draw_line(Vector2(at, 3), Vector2(at, 6), Color(INK, 0.55 * a), 1.0)
	# o rumo de agora
	draw_colored_polygon(PackedVector2Array([Vector2(mid - 5, HIGH), Vector2(mid + 5, HIGH), Vector2(mid, HIGH - 6)]), Color("#ffc46b"))
	var tag := Rect2(mid - 21, HIGH, 42, 19)
	Hotbar.blob(self, tag, Vector4(5, 5, 8, 8), Color("#241a1e", 0.78))
	draw_string(font, Vector2(tag.position.x, HIGH + 15), "%d°" % (roundi(heading) % 360), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 14, INK)
	if _sea > 0.0:
		_draw_home(mid, font)
	if Chart.mark.is_finite():
		_draw_flag(mid, font)


func _draw_flag(mid: float, font: Font) -> void:
	var p: Vector3 = world.player.global_position
	var to := Chart.mark - Vector2(p.x, p.z)
	if to.length() < 5.0:
		return
	var x := _x(fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0))
	var edge := WIDE * 0.5 - 22.0
	var at := Vector2(mid + clampf(x, -edge, edge), HIGH * 0.5)
	var house := mid + clampf(_x(home), -edge, edge)
	if _sea > 0.0 and absf(at.x - house) < 28.0:      # ao lado da casinha, nao em cima
		at.x = house + (28.0 if house < mid else -28.0)
	draw_circle(at, 13.5, Speech.LINE, true, -1.0, true)
	if absf(x) > edge:
		var s := signf(x)
		draw_colored_polygon(PackedVector2Array([at + Vector2(s * 9.0, -9.5), at + Vector2(s * 20.0, 0), at + Vector2(s * 9.0, 9.5)]), Speech.LINE)
	draw_circle(at, 11.5, Speech.PAPER, true, -1.0, true)
	Chart.flag(self, at + Vector2(-3.5, 8), 1.0, 1.0)
	var under := Vector2(clampf(at.x, 30.0, WIDE - 30.0), HIGH + 15.0)
	if absf(under.x - mid) < 52.0:
		under.x = mid + (52.0 if under.x >= mid else -52.0)
	if _sea > 0.0 and absf(under.x - house) < 60.0:      # nao escreve em cima da distancia de casa
		under.y += 16.0
	draw_string_outline(font, under - Vector2(30, 0), "%d m" % roundi(to.length()), HORIZONTAL_ALIGNMENT_CENTER, 60, 14, 5, Color("#241a1e", 0.8))
	draw_string(font, under - Vector2(30, 0), "%d m" % roundi(to.length()), HORIZONTAL_ALIGNMENT_CENTER, 60, 14, Color("#ff9d86"))


## A casinha, no rumo do pier. Fora da faixa, encosta na ponta e aponta para o lado certo.
func _draw_home(mid: float, font: Font) -> void:
	var x := _x(home)
	var edge := WIDE * 0.5 - 22.0
	var out := absf(x) > edge
	var at := Vector2(mid + clampf(x, -edge, edge), HIGH * 0.5)
	var line := Color(Speech.LINE, _sea)
	draw_circle(at, 13.5, line, true, -1.0, true)
	if out:
		var s := signf(x)
		draw_colored_polygon(PackedVector2Array([at + Vector2(s * 9.0, -9.5), at + Vector2(s * 20.0, 0), at + Vector2(s * 9.0, 9.5)]), line)
	draw_circle(at, 11.5, Color(Speech.PAPER, _sea), true, -1.0, true)
	var red := Color(Color("#b8483c"), _sea)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 0), at + Vector2(0, -7.5), at + Vector2(8, 0)]), red)
	draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 6)), red)
	draw_rect(Rect2(at + Vector2(-1.5, 2), Vector2(3, 4)), Color(Speech.PAPER, _sea))
	var text := "%d m" % roundi(_far)
	var under := Vector2(clampf(at.x, 30.0, WIDE - 30.0), HIGH + 15.0)
	if absf(under.x - mid) < 52.0:       # nao cobre o rumo
		under.x = mid + (52.0 if under.x >= mid else -52.0)
	draw_string_outline(font, under - Vector2(30, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, 5, Color(Color("#241a1e"), 0.8 * _sea))
	draw_string(font, under - Vector2(30, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, Color(INK, _sea))
