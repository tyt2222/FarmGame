class_name Chart
extends Control
## O mapa pendurado na parede de fora da cabine. Comeca em branco e se desenha por onde o jogador passa; um clique poe ou tira a
## bandeirinha, que aparece na bussola. O desenho e uma imagem so, usada aqui e no quadro da traineira.

const ACROSS := Vector2(320, 240)      # o pedaco de mundo que cabe nele (m), com a ilha no meio
const PIXELS := Vector2i(320, 240)
const CELL := 5.0                      # o que foi visto se guarda em quadrados deste lado (m)
const GRID := Vector2i(64, 48)
const AFOOT := 15.0                    # ate onde se enxerga a pe e navegando (m)
const AFLOAT := 27.0
const INK := Color("#4a2f22")
const PAPER := Color("#e8d5a8")
const FLAG := Color("#c8432f")

static var seen := PackedByteArray()
static var mark := Vector2.INF         # a bandeirinha: x, z
static var _land: Image                # a ilha inteira
static var _shown: Image               # so o que ja foi visto
static var _texture: ImageTexture
static var _rows := 0                  # quantas linhas de _land ja foram pintadas

var world
var open := false
var _t := 0.0
var _look_t := 0.0
var _over := Vector2.INF


static func texture() -> ImageTexture:
	if not _texture:
		_land = Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
		_shown = Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
		_shown.fill(PAPER)
		_texture = ImageTexture.create_from_image(_shown)
	return _texture


static func store() -> Dictionary:
	return {"visto": Marshalls.raw_to_base64(seen), "marca": [mark.x, mark.y] if mark.is_finite() else []}


static func restore(from: Dictionary) -> void:
	seen = Marshalls.base64_to_raw(str(from.get("visto", ""))) if from.has("visto") else PackedByteArray()
	if seen.size() != GRID.x * GRID.y:
		seen = PackedByteArray()
		seen.resize(GRID.x * GRID.y)
	var m: Array = from.get("marca", [])
	mark = Vector2(m[0], m[1]) if m.size() == 2 else Vector2.INF
	if _rows >= PIXELS.y:
		_uncover(Rect2i(Vector2i.ZERO, PIXELS))


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	texture()
	if seen.is_empty():
		restore({})


# ------------------------------------------------------------------ o desenho
static func to_pixel(p: Vector2) -> Vector2:
	return (p / ACROSS + Vector2(0.5, 0.5)) * Vector2(PIXELS)


static func to_place(q: Vector2) -> Vector2:
	return (q / Vector2(PIXELS) - Vector2(0.5, 0.5)) * ACROSS


static func _grain(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)


## Uma linha da ilha por vez, para o jogo nao parar.
func _paint_row(y: int) -> void:
	for x in PIXELS.x:
		var p := to_place(Vector2(x + 0.5, y + 0.5))
		var c := Color("#b5ccc4")
		var s: float = world._shore(p.x, p.y) if p.length() < 85.0 else -40.0
		if s > 0.0:
			c = Color("#ecd8a0") if s < 6.5 else Color("#b4bd7c") if _grain(x / 2, y / 2) > 0.22 else Color("#a6b16f")
			if s > 1.5 and world._path(p.x, p.y) > 0.35:
				c = Color("#d9b987")
			if s < 1.0:
				c = INK
		elif s > -4.0:
			c = Color("#cfdcc4")
		elif s < -9.0 and x % 22 in [4, 5, 6, 7] and y % 14 == 5 + int(x % 22 in [5, 6]) and _grain(x / 22, y / 14) > 0.55:
			c = Color("#8fb0ab")      # ondinhas
		if world.shore.deck(p.x, p.y) > -1.0:
			c = Color("#8a5a36")
		_land.set_pixel(x, y, c)


## Casinhas, farol e ponte, por cima da ilha.
func _paint_places() -> void:
	var b: Transform3D = world.shore.bridge.at
	var half: float = world.shore.bridge.LONG * 0.5
	for i in 40:
		var p := b * Vector3(lerpf(-half, half, i / 39.0), 0, 0)
		_dot(to_pixel(Vector2(p.x, p.z)), [[0, 0], [0, 1]], Color("#8a5a36"))
	for t: Transform3D in world.houses.at.values() + [world.shipyard.at]:
		var at := to_pixel(Vector2(t.origin.x, t.origin.z) - Vector2(t.basis.z.x, t.basis.z.z) * 2.5)
		for y in 7:
			for x in range(-4, 5):
				var roof := y < 4 and absi(x) <= y + 1
				if roof or y >= 4 and absi(x) <= 3:
					var edge := y == 6 or y < 4 and absi(x) == y + 1 or y >= 4 and absi(x) == 3
					_dot(at, [[x, y - 4]], INK if edge or y == 0 else Color("#c25a40") if roof else Color("#f6e8c8"))
	var tower: Vector3 = world.lighthouse.at.origin
	var foot := to_pixel(Vector2(tower.x, tower.z))
	for y in 13:
		for x in range(-3, 4):
			if absi(x) <= (2 if y < 10 else 3):
				_dot(foot, [[x, y - 11]], INK if absi(x) >= 2 or y in [0, 12] else Color("#ffcf62") if y < 3 else Color("#c25a40") if y / 2 % 2 == 0 else Color("#f6e8c8"))


static func _dot(at: Vector2, cells: Array, c: Color) -> void:
	for q: Array in cells:
		var p := Vector2i(at) + Vector2i(q[0], q[1])
		if Rect2i(Vector2i.ZERO, PIXELS).has_point(p):
			_land.set_pixelv(p, c)


static func _known(x: int, y: int) -> float:
	return seen[clampi(y, 0, GRID.y - 1) * GRID.x + clampi(x, 0, GRID.x - 1)]


## Passa para o papel o que ja foi visto nesta parte, com a borda irregular de um desenho a mao.
static func _uncover(part: Rect2i) -> void:
	part = part.intersection(Rect2i(Vector2i.ZERO, PIXELS))
	var size := Vector2(GRID) / Vector2(PIXELS)
	for y in range(part.position.y, part.end.y):
		for x in range(part.position.x, part.end.x):
			var q := Vector2(x + 0.5, y + 0.5) * size - Vector2(0.5, 0.5)
			var c := Vector2i(q.floor())
			var f := q - q.floor()
			var k := lerpf(lerpf(_known(c.x, c.y), _known(c.x + 1, c.y), f.x), lerpf(_known(c.x, c.y + 1), _known(c.x + 1, c.y + 1), f.x), f.y)
			k += 0.22 * (_grain(x / 3, y / 3) - 0.5)
			var blank := PAPER if _grain(x / 2 + 90, y / 2) > 0.12 else Color("#e2cd9c")
			_shown.set_pixel(x, y, _land.get_pixel(x, y) if k > 0.5 else Color("#c9ab78") if k > 0.40 else blank)
	_texture.update(_shown)


## Marca o que se ve daqui.
func look_around(p: Vector2, far: float) -> void:
	var fresh := Rect2i()
	var mid := Vector2i(((p + ACROSS * 0.5) / CELL).floor())
	var r := ceili(far / CELL)
	for y in range(maxi(mid.y - r, 0), mini(mid.y + r + 1, GRID.y)):
		for x in range(maxi(mid.x - r, 0), mini(mid.x + r + 1, GRID.x)):
			var i := y * GRID.x + x
			if seen[i] == 0 and ((Vector2(x, y) + Vector2(0.5, 0.5)) * CELL - ACROSS * 0.5).distance_to(p) < far:
				seen[i] = 1
				var cell := Rect2i(x, y, 1, 1)
				fresh = fresh.merge(cell) if fresh.has_area() else cell
	if fresh.has_area() and _rows >= PIXELS.y:
		var k := Vector2(PIXELS) / Vector2(GRID)
		_uncover(Rect2i(Vector2i((Vector2(fresh.position) - Vector2.ONE) * k), Vector2i((Vector2(fresh.size) + Vector2(2, 2)) * k) + Vector2i.ONE))


func _process(delta: float) -> void:
	if _rows < PIXELS.y:
		for i in 2:
			_paint_row(_rows)
			_rows += 1
		if _rows >= PIXELS.y:
			_paint_places()
			_uncover(Rect2i(Vector2i.ZERO, PIXELS))
	_look_t -= delta
	if _look_t <= 0.0 and world.menu == null and world.houses.inside == "" and not world.lighthouse.inside:
		_look_t = 0.4
		var p: Vector3 = world.player.global_position
		look_around(Vector2(p.x, p.z), AFLOAT if world.on_ship and not world.ship.moored else AFOOT)
	_t = move_toward(_t, 1.0 if open else 0.0, delta * 6.0)
	if _t > 0.0 or visible:
		visible = _t > 0.0
		queue_redraw()


# ------------------------------------------------------------------ na tela
func unroll() -> void:
	open = true
	_over = Vector2.INF
	var p: Player = world.player
	p.rooted = true
	p.velocity = Vector3.ZERO
	p.look.play("parado")
	p.look.rotation.y = world.ship.rotation.y      # de frente para o quadro
	Sfx.play(self, "escolha")


func roll_up() -> void:
	open = false
	SaveGame.store(world)
	await get_tree().create_timer(0.12).timeout      # o E que fecha nao e um aceno
	world.player.rooted = false


func _paper() -> Rect2:
	var k := maxf(1.0, floorf(minf((size.x - 90.0) / PIXELS.x, (size.y - 120.0) / PIXELS.y)))
	var s := Vector2(PIXELS) * k
	return Rect2(((size - s) * 0.5 - Vector2(0, 14)).round(), s)


func _input(e: InputEvent) -> void:
	if not open or Music.busy():
		return
	if e is InputEventMouse:
		var r := _paper()
		var at: Vector2 = (e.position - r.position) / r.size * Vector2(PIXELS)
		_over = at if r.has_point(e.position) else Vector2.INF
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _over.is_finite():
			mark = Vector2.INF if _on_flag() else to_place(at)
			Sfx.play(self, "escolha")
	elif e is InputEventKey:
		if e.physical_keycode == KEY_F11:
			return
		if e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_F, KEY_ESCAPE, KEY_TAB]:
			roll_up()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_flag() -> bool:
	return mark.is_finite() and _over.is_finite() and to_pixel(mark).distance_to(_over) < 6.0


func _draw() -> void:
	if _t <= 0.0:
		return
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.05, 0.55 * _t))
	var r := _paper()
	r.position.y += (1.0 - _t) * 18.0
	Hotbar.blob(self, Rect2(r.position + Vector2(0, 5), r.size).grow(17.0), Vector4(16, 20, 22, 18), Color(0, 0, 0, 0.25 * _t), 1.2, 1.0)
	Hotbar.blob(self, r.grow(16.0), Vector4(15, 19, 21, 17), Color(Color("#3a2416"), _t), 1.4, 1.0)
	Hotbar.blob(self, r.grow(13.0), Vector4(13, 17, 19, 15), Color(Color("#a5713f"), _t), 1.4, 1.0)
	Hotbar.blob(self, r.grow(4.0), Vector4(5, 5, 5, 5), Color(Color("#5e3b22"), _t), 0.6, 2.0)
	draw_texture_rect(texture(), r, false, Color(1, 1, 1, _t))
	if _t < 1.0:
		return
	var k := r.size.x / PIXELS.x
	_rose(r.end - Vector2(62, 66), font)
	for f: Dictionary in Net.friends.values():
		if is_instance_valid(f.node) and f.node.sailed:
			var at := _spot(r, f.node.place())
			draw_circle(at, 7.0, INK, true, -1.0, true)
			draw_circle(at, 4.5, Color("#6fa8ff"), true, -1.0, true)
			_label(font, at + Vector2(0, -12), str(f.name))
	var s: Trawler = world.ship
	var boat := _spot(r, Vector2(s.position.x, s.position.z))
	_hull(boat, Vector2(sin(s.rotation.y), cos(s.rotation.y)), k)      # quem olha o mapa esta a bordo: o barco e o jogador
	_label(font, boat + Vector2(0, -20), "Você")
	if mark.is_finite():
		flag(self, _spot(r, mark), 1.5, 1.0)
		var far := mark.distance_to(Vector2(s.position.x, s.position.z))
		_label(font, _spot(r, mark) + Vector2(0, 20), "%d m" % roundi(far))
	if _over.is_finite() and not _on_flag():
		flag(self, r.position + _over * k, 1.5, 0.45)
	var text := "Clique  %s     E  fechar" % ("tirar a bandeira" if _on_flag() else "marcar um lugar")
	draw_string_outline(font, Vector2(0, r.end.y + 46), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 7, Color("#241a1e"))
	draw_string(font, Vector2(0, r.end.y + 46), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Speech.PAPER)


## Um lugar do mundo na tela; de fora do mapa, na beirada.
func _spot(r: Rect2, p: Vector2) -> Vector2:
	return (r.position + to_pixel(p) / Vector2(PIXELS) * r.size).clamp(r.position + Vector2(8, 8), r.end - Vector2(8, 8))


func _label(font: Font, at: Vector2, text: String) -> void:
	draw_string_outline(font, at - Vector2(70, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 140, 15, 6, Speech.PAPER)
	draw_string(font, at - Vector2(70, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 140, 15, INK)


func _hull(at: Vector2, ahead: Vector2, _k: float) -> void:
	var side := ahead.orthogonal()
	var shape := func(g: float) -> PackedVector2Array:
		return PackedVector2Array([at + ahead * (13 + g), at + ahead * 4 + side * (6 + g), at - ahead * (10 + g) + side * (5 + g), at - ahead * (10 + g) - side * (5 + g), at + ahead * 4 - side * (6 + g)])
	draw_colored_polygon(shape.call(2.5), INK)
	draw_colored_polygon(shape.call(0.0), Color("#b8483c"))
	draw_circle(at - ahead * 2.0, 3.2, Speech.PAPER, true, -1.0, true)


func _rose(at: Vector2, font: Font) -> void:
	for i in 4:
		var d := Vector2.UP.rotated(i * PI * 0.5)
		var long := 27.0 if i == 0 else 20.0
		draw_colored_polygon(PackedVector2Array([at + d * long, at + d.rotated(PI * 0.25) * 6.0, at]), FLAG if i == 0 else INK)
		draw_colored_polygon(PackedVector2Array([at + d * long, at, at + d.rotated(-PI * 0.25) * 6.0]), Color("#a5713f"))
	draw_string(font, at + Vector2(-10, -31), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 17, INK)


## A bandeirinha, com o pe em at.
static func flag(ci: CanvasItem, at: Vector2, k: float, a: float) -> void:
	ci.draw_line(at, at + Vector2(0, -15) * k, Color(INK, a), 2.4 * k, true)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -15.5) * k, at + Vector2(11, -11.5) * k, at + Vector2(1, -7) * k]), Color(FLAG, a))
	ci.draw_circle(at, 2.0 * k, Color(INK, a), true, -1.0, true)
