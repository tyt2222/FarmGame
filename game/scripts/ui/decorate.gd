class_name Decorate
extends Control
## Modo de arrumar o quarto do barco e o conves (B, depois da reforma do quarto). O mouse pega e solta os moveis (Furniture), o scroll gira e X guarda.
## Na bandeja de baixo ficam os guardados. Encosta sozinho nas paredes e fica vermelho onde nao cabe.

const WELL := 62.0
const GAP := 8.0
const HELP := [["Clique", "pega e solta"], ["Scroll / R", "gira"], ["X", "guarda"], ["B", "pronto"]]

var world
var on := false
var deck := false              # arrumando o conves, e nao o quarto
var held := {}                 # o movel na mao: a entrada de Furniture.placed
var _nodes := []               # {data, node, shape}
var _back := {}                # de onde ele saiu: {pos, yaw}, ou vazio se veio da bandeja
var _grab := Vector2.ZERO
var _press := Vector2.ZERO
var _over := {}
var _tray := -1
var _was := {}
var _t := 0.0
var _good := _glaze(Color(0.75, 1.0, 0.7, 0.16))
var _bad := _glaze(Color(1.0, 0.22, 0.14, 0.5))
var _shine := _glaze(Color(1.0, 0.95, 0.75, 0.16))


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	for id: String in Furniture.GOODS:
		var tall: float = Furniture.KINDS[id].tall
		var from := Vector3(0.7, 0.55, 1.0).normalized()
		var flat: Vector2 = Furniture.KINDS[id].size
		var side := Vector2(from.x, from.z).normalized()      # o movel inteiro no quadro, visto de quina
		var wide := maxf(flat.x * side.y + flat.y * side.x, tall * Vector2(from.x, from.z).length() + (flat.x * side.x + flat.y * side.y) * from.y)
		Items.icons[id] = world.backpack._shoot(Furniture.make(id, world.houses), wide * 1.12, Vector3(0, tall * 0.5, 0), from, 128)


static func _glaze(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


# ------------------------------------------------------------------ o quarto
## Poe os moveis no quarto (Skipper), que acabou de ser montado, e no conves.
func build() -> void:
	for e: Dictionary in _nodes:
		if is_instance_valid(e.node) and Furniture.on_deck(e.data):
			e.node.free()
			e.shape.free()
	_nodes = []
	held = {}
	_over = {}
	for p: Dictionary in Furniture.placed:
		_add(p)


func _add(p: Dictionary) -> void:
	if Furniture.on_deck(p):
		_nodes.append(Furniture.aboard(world.ship, p, world.houses).merged({"data": p}))
		return
	var kind: Dictionary = Furniture.KINDS[p.id]
	var node := Furniture.make(p.id, world.houses)
	var body := StaticBody3D.new()
	HouseBuilder.block(body, Transform3D(Basis.IDENTITY, Vector3(0, kind.tall * 0.5, 0)), Vector3(kind.size.x, kind.tall, kind.size.y))
	node.add_child(body)
	(world.houses.rooms[Skipper.ROOM] as Node3D).add_child(node)
	_nodes.append({"data": p, "node": node, "shape": body.get_child(0)})
	_settle(p)


func _entry(p: Dictionary) -> Dictionary:
	for e: Dictionary in _nodes:
		if is_same(e.data, p):
			return e
	return {}


func _settle(p: Dictionary) -> void:
	var e := _entry(p)
	Furniture.settle(e.node, p)
	if Furniture.on_deck(p):
		var at: Transform3D = e.node.transform
		(e.shape as CollisionShape3D).transform = Transform3D(at.basis, at.origin + Vector3(0, Furniture.KINDS[p.id].tall * 0.5, 0))


func _tint(p: Dictionary, with: Material) -> void:
	var e := _entry(p)
	if not e.is_empty():
		for m: MeshInstance3D in (e.node as Node3D).find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = with


func _solid(p: Dictionary, yes: bool) -> void:
	(_entry(p).shape as CollisionShape3D).set_deferred("disabled", not yes)


# ------------------------------------------------------------------ entrar e sair
func start(outside := false) -> void:
	deck = outside
	world.ship.open_up = deck      # sem teto na frente
	var p: Player = world.player
	world.fishing.stow()
	on = true
	visible = true
	world.hotbar.visible = false
	world.backpack.open = false
	world.backpack.visible = false
	p.rooted = true
	p.quiet = true
	p.look.play("parado")
	var c: OrbitCamera = world.camera
	_was = {"distance": c.distance, "pitch": c.pitch}
	c.distance = 8.8
	c.pitch = c.pitch_max
	_aim()
	Sfx.play(self, "escolha", 0.6)


## A camera olha para o meio do lugar; o barco pode estar andando com as ondas.
func _aim() -> void:
	world.camera.lead = _place() * (Vector3(0, 0, -1.4) if deck else Vector3(0, 0, -1.6)) - world.player.global_position


## O piso que se arruma: origem no meio dele, ou do barco.
func _place() -> Transform3D:
	return world.ship.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, Trawler.DECK, 0)) if deck else Transform3D(Basis.IDENTITY, Skipper.ROOM_AT)


func stop() -> void:
	drop_back()
	_mark({})
	on = false
	visible = false
	world.hotbar.visible = true
	world.backpack.visible = true
	var p: Player = world.player
	var c: OrbitCamera = world.camera
	c.distance = _was.distance
	c.pitch = _was.pitch
	c.lead = Vector3.ZERO
	p.rooted = false
	world.ship.open_up = false
	var at := _place().affine_inverse() * p.global_position
	if Furniture.there(deck).any(func(q: Dictionary) -> bool: return Furniture.distance(q, Vector2(at.x, at.z)) < 0.24):     # ficou em cima dele
		p.global_position = world.ship.global_transform * (Trawler.HATCH + Vector3(-0.72, 0.03, 0.05)) if deck else Skipper.ROOM_AT + Skipper.LADDER
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
	SaveGame.store(world)


# ------------------------------------------------------------------ mover
func lift(p: Dictionary, grab := Vector2.ZERO) -> void:
	_mark({})
	held = p
	_back = {"pos": p.pos, "yaw": p.yaw}
	_grab = grab
	_solid(p, false)
	Sfx.play(self, "madeira", 0.4)
	_show()


## Tira da bandeja um movel guardado.
func bring(id: String, at: Vector2) -> void:
	if int(Furniture.stored.get(id, 0)) < 1 or deck and Furniture.there(true).size() >= Furniture.MOST:
		return
	drop_back()
	Furniture.stored[id] -= 1
	var p := {"id": id, "pos": at, "yaw": PI if deck else 0.0, "deck": deck}
	Furniture.placed.append(p)
	_add(p)
	lift(p)
	_back = {}


func carry(at: Vector2) -> void:
	held.pos = at + _grab
	held.pos = Furniture.inside(held)
	_settle(held)
	_show()


func turn(by: float) -> void:
	held.yaw = wrapf(held.yaw + by, -PI, PI)
	carry(held.pos - _grab)


func _show() -> void:
	_tint(held, _good if Furniture.fits(held) else _bad)


func put_down() -> bool:
	held.pos = Furniture.inside(held)
	if not Furniture.fits(held):
		return false
	_settle(held)
	_tint(held, null)
	_solid(held, true)
	Sfx.play(self, "madeira", 0.8)
	held = {}
	return true


## Desiste: volta para onde estava, ou para a bandeja.
func drop_back() -> void:
	if held.is_empty():
		return
	if _back.is_empty():
		stow(held)
		return
	held.merge(_back, true)
	_settle(held)
	_tint(held, null)
	_solid(held, true)
	held = {}


func stow(p: Dictionary) -> void:
	if p.id in ["cama", "bau"]:
		return
	var e := _entry(p)
	(e.node as Node3D).queue_free()
	if Furniture.on_deck(p):
		(e.shape as Node).queue_free()
	_nodes.erase(e)
	for i in Furniture.placed.size():
		if is_same(Furniture.placed[i], p):
			Furniture.placed.remove_at(i)
			break
	Furniture.stored[p.id] = int(Furniture.stored.get(p.id, 0)) + 1
	held = {}
	_over = {}
	Sfx.play(self, "escolha", 0.5)


# ------------------------------------------------------------------ mouse e teclas
## O ponto do piso debaixo do mouse.
func _floor(mouse: Vector2) -> Vector2:
	var c := get_viewport().get_camera_3d()
	var back := _place().affine_inverse()
	var from := back * c.project_ray_origin(mouse)
	var way := back.basis * c.project_ray_normal(mouse)
	var p := from + way * (-from.y / minf(way.y, -0.05))
	return Vector2(p.x, p.z)


func _under(mouse: Vector2) -> Dictionary:
	var c := get_viewport().get_camera_3d()
	var from := c.project_ray_origin(mouse)
	var best := {}
	var least := INF
	for e: Dictionary in _nodes:
		if Furniture.on_deck(e.data) != deck:
			continue
		var kind: Dictionary = Furniture.KINDS[e.data.id]
		var back := (e.node as Node3D).global_transform.affine_inverse()
		var box := AABB(Vector3(-kind.size.x * 0.5, 0, -kind.size.y * 0.5), Vector3(kind.size.x, kind.tall, kind.size.y))
		var hit: Variant = box.intersects_ray(back * from, back.basis * c.project_ray_normal(mouse))
		if hit != null and (back * from).distance_to(hit) < least:
			least = (back * from).distance_to(hit)
			best = e.data
	return best


func _mark(p: Dictionary) -> void:
	if is_same(p, _over):
		return
	if not _over.is_empty():
		_tint(_over, null)
	_over = p
	if not p.is_empty():
		_tint(p, _shine)


func _input(e: InputEvent) -> void:
	if not on or Music.busy():
		return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			return
		_tray = _well_at(e.position)
		if not held.is_empty():
			carry(_floor(e.position))
		else:
			_mark({} if _panel().has_point(e.position) else _under(e.position))
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_click(e)
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not held.is_empty():
			if e.pressed:
				turn(deg_to_rad(7.5 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -7.5))
		else:
			return        # o botao direito e o scroll de maos vazias sao da camera
	elif e is InputEventKey and e.physical_keycode != KEY_F11:
		if e.pressed and not e.echo:
			match e.physical_keycode:
				KEY_B:
					stop()
				KEY_ESCAPE:
					if held.is_empty():
						stop()
					else:
						drop_back()
				KEY_R:
					if not held.is_empty():
						turn(PI * 0.25)
				KEY_X, KEY_DELETE:
					var p := held if not held.is_empty() else _over
					if not p.is_empty():
						stow(p)
	else:
		return
	get_viewport().set_input_as_handled()


func _click(e: InputEventMouseButton) -> void:
	if e.pressed:
		_press = e.position
		var k := _well_at(e.position)
		if k >= 0:
			bring(Furniture.GOODS[k], _floor(e.position))
		elif _panel().has_point(e.position):
			if not held.is_empty():
				if held.id in ["cama", "bau"]:
					drop_back()
				else:
					stow(held)
		elif not held.is_empty():
			put_down()
		else:
			var p := _under(e.position)
			if not p.is_empty():
				lift(p, p.pos - _floor(e.position))
	elif not held.is_empty() and e.position.distance_to(_press) > 14.0 and not _panel().has_point(e.position):      # arrastou: soltar o botao tambem poe
		put_down()


# ------------------------------------------------------------------ bandeja
func _panel() -> Rect2:
	var s := Vector2(Furniture.GOODS.size() * (WELL + GAP) - GAP + 34.0, WELL + 32.0)
	return Rect2(Vector2((size.x - s.x) * 0.5, size.y - s.y - 16.0), s)


func _well(i: int) -> Rect2:
	return Rect2(_panel().position + Vector2(17.0 + i * (WELL + GAP), 14.0), Vector2(WELL, WELL))


func _well_at(p: Vector2) -> int:
	for i in Furniture.GOODS.size():
		if _well(i).has_point(p):
			return i
	return -1


func _process(delta: float) -> void:
	_t += delta
	for e: Dictionary in _nodes:
		if e.data.id == "relogio" and world.houses.inside == ("" if Furniture.on_deck(e.data) else Skipper.ROOM):
			Furniture.tick(e.node, _t)
	if on:
		_aim()
		if world.houses.inside != ("" if deck else Skipper.ROOM) or deck and not world.ship.holds(world.player.global_position):
			stop()
			return
		world.player.quiet = true
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	Hotbar.tray(self, _panel())
	for i in Furniture.GOODS.size():
		var id: String = Furniture.GOODS[i]
		var n := int(Furniture.stored.get(id, 0))
		var r := _well(i)
		Hotbar.well(self, r, i, i == _tray and n > 0)
		draw_texture_rect(Items.icons[id], r.grow(-3.0), false, Color(1, 1, 1, 1.0 if n > 0 else 0.25))
		if n > 0:
			draw_string_outline(font, r.position + Vector2(0, WELL - 6), str(n), HORIZONTAL_ALIGNMENT_RIGHT, WELL - 7, 18, 6, Color("#241813"))
			draw_string(font, r.position + Vector2(0, WELL - 6), str(n), HORIZONTAL_ALIGNMENT_RIGHT, WELL - 7, 18, Color("#ffe08a"))
	# as teclas
	var wide := 0.0
	for h: Array in HELP:
		wide += font.get_string_size(h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + font.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 32.0
	var x := (size.x - wide + 24.0) * 0.5
	var y := _panel().position.y - 24.0
	Hotbar.blob(self, Rect2(x - 16.0, y - 20.0, wide + 8.0, 30.0), Vector4(9, 10, 12, 10), Color("#241a1e", 0.8), 0.4)
	for h: Array in HELP:
		draw_string(font, Vector2(x, y), h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffc46b"))
		x += font.get_string_size(h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 8.0
		draw_string(font, Vector2(x, y), h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f6ead2"))
		x += font.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24.0
	if _tray >= 0:
		var id: String = Furniture.GOODS[_tray]
		Hotbar.tip(self, _well(_tray), Furniture.KINDS[id].name if int(Furniture.stored.get(id, 0)) > 0 else ("%s: o Ben vende" if id in Furniture.SALE else "%s: crie na mochila") % Furniture.KINDS[id].name)
