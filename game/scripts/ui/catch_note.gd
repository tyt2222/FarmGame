class_name CatchNote
extends Control
## Aviso do que foi pescado, em cima da mochila: um papel pequeno que entra pela direita e some. Especie nova, recorde, raro e bau
## (why) vem numa moldura dourada, maior, com raios atras do peixe e estrelas.

const HIGH := 54.0
const HIGH_BIG := 84.0
const TIME := 2.4
const TIME_BIG := 4.2
const MOST := 3
const GOLD := Color("#ffd257")
const TITLES := {"nova": "Espécie nova!", "recorde": "Novo recorde!", "raro": "Raro!", "bau": "Tesouro!"}

var away := func() -> bool: return false      # mochila aberta ou cena: nao aparece
var list: Array[Dictionary] = []      # o mais novo primeiro: {id, name, kg, size, tint, why, coins?, part?, t, y}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func add(what: Dictionary) -> void:
	var s := what.duplicate()
	s.merge({"t": 0.0, "y": 0.0}, true)
	list.push_front(s)
	if list.size() > MOST:
		list.resize(MOST)


func _process(delta: float) -> void:
	visible = not away.call()
	if list.is_empty():
		return
	var y := 0.0
	for s in list:
		s.t += delta
		s.y = y if s.t <= delta else lerpf(s.y, y, 1.0 - exp(-14.0 * delta))
		y += (HIGH_BIG if s.why != "" else HIGH) + 8.0
	list = list.filter(func(s: Dictionary) -> bool: return s.t < (TIME_BIG if s.why != "" else TIME))
	queue_redraw()


func _draw() -> void:
	for i in range(list.size() - 1, -1, -1):
		if list[i].why == "":
			_plain(list[i])
		else:
			_grand(list[i])
			draw_set_transform(Vector2.ZERO)


## Onde fica, ja com a entrada e a saida: escorrega pela direita.
func _place(s: Dictionary, wide: float, high: float, time: float) -> Rect2:
	var into := 1.0 - pow(1.0 - clampf(s.t / 0.28, 0.0, 1.0), 3.0)
	var away := smoothstep(time - 0.25, time, s.t)
	return Rect2(size.x - 18.0 - wide + (1.0 - into + away) * (wide + 40.0), size.y - Backpack.ICON - 34.0 - high - s.y, wide, high)


func _under(s: Dictionary) -> String:
	if s.has("coins"):
		return "e uma peça: %s" % RodParts.info(s.part).name if s.has("part") else "moedas do fundo do mar"
	return "%d cm" % s.size


func _plain(s: Dictionary) -> void:
	var font := get_theme_default_font()
	var text := "%s   %s" % [s.name, Fish.weigh(s.kg)]
	var wide := maxf(150.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 76.0)
	var r := _place(s, wide, HIGH, TIME)
	Hotbar.blob(self, r.grow(2.0), Vector4(13, 11, 15, 12), Color("#3a2416"), 0.6, 3.0)
	Hotbar.blob(self, r, Vector4(12, 10, 14, 11), Speech.PAPER, 0.6, 3.0)
	_icon(s, r.position + Vector2(33, HIGH * 0.5), 46.0)
	draw_string(font, r.position + Vector2(62, 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Speech.LINE)
	draw_string(font, r.position + Vector2(62, 42), _under(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Speech.LINE, 0.65))


func _grand(s: Dictionary) -> void:
	var font := get_theme_default_font()
	var tint := Color(str(s.tint))
	var count := clampf((s.t - 0.25) / 0.6, 0.0, 1.0)      # o peso sobe ate o valor
	var worth := "+%d" % roundi(s.coins * count) if s.has("coins") else Fish.weigh(s.kg * count if count < 1.0 else s.kg)
	var full := "+%d" % s.coins if s.has("coins") else Fish.weigh(s.kg)
	var a := font.get_string_size(s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	var wide := maxf(a + font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 10.0, font.get_string_size(_under(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 122.0
	var r := _place(s, maxf(wide, 250.0), HIGH_BIG, TIME_BIG)
	var pop := 1.0 + 0.10 * sin(clampf((s.t - 0.16) / 0.3, 0.0, 1.0) * PI)
	draw_set_transform(r.get_center(), 0.0, Vector2.ONE * pop)
	r.position = -r.size * 0.5
	var glow := 0.5 + 0.5 * sin(s.t * 5.0)
	for k in 3:
		Hotbar.blob(self, r.grow(12.0 - k * 3.5), Vector4(24, 22, 26, 23), Color(GOLD, 0.07 + 0.05 * glow), 0.8, 2.0)
	Hotbar.blob(self, r.grow(5.0), Vector4(19, 17, 22, 18), Color("#3a2416"), 0.8, 2.0)
	Hotbar.blob(self, r.grow(3.0), Vector4(18, 16, 21, 17), Color("#c67f22").lerp(GOLD, 0.55 + 0.45 * glow), 0.8, 2.0)
	Hotbar.blob(self, r, Vector4(15, 13, 18, 14), Color("#2f211b"), 0.6, 2.0)
	# raios girando atras do peixe, presos ao quadro
	var mid := r.position + Vector2(51, HIGH_BIG * 0.5)
	for k in 9:
		var turn: float = s.t * 0.7 + k * TAU / 9.0
		draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(turn - 0.16) * 38.0, mid + Vector2.from_angle(turn + 0.16) * 38.0]), Color(tint, 0.22))
	draw_circle(mid, 25.0, Color(tint, 0.20), true, -1.0, true)
	_icon(s, mid, 74.0 * (1.0 + 0.35 * exp(-s.t * 5.0) * cos(s.t * 16.0)))
	var x := r.position.x + 100.0
	draw_string(font, Vector2(x, r.position.y + 24), TITLES[s.why], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD.lerp(Color.WHITE, 0.35 * glow))
	for out: bool in [true, false]:
		for part: Array in [[s.name, 0.0, 23, tint.lerp(Color.WHITE, 0.15)], [worth, a + 10.0, 20, Color("#f6ead2")]]:
			if out:
				draw_string_outline(font, Vector2(x + part[1], r.position.y + 49), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], 6, Color("#1b110d"))
			else:
				draw_string(font, Vector2(x + part[1], r.position.y + 49), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], part[3])
	draw_string(font, Vector2(x, r.position.y + 69), _under(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f6ead2", 0.75))
	# estrelas na moldura
	for k in 7:
		var beat := fmod(s.t * 0.9 + k * 0.37, 1.0)
		var at := Vector2(r.position.x + r.size.x * fmod(0.07 + k * 0.29, 1.0), r.position.y if k % 2 else r.end.y)
		FishingUI.spark(self, at + Vector2(0, (6.0 if k % 2 == 0 else -6.0) * beat), 9.0 * sin(beat * PI), Color(GOLD.lerp(Color.WHITE, 0.5), sin(beat * PI)))


func _icon(s: Dictionary, mid: Vector2, wide: float) -> void:
	var id: String = "bau_mar" if s.has("coins") else s.id
	if Items.icons.has(id):      # o de um raro e fotografado quando ele chega (Backpack)
		draw_texture_rect(Items.icons[id], Rect2(mid - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)
