extends "res://tests/test.gd"
## Cabe gente? Espalha uma pessoa (raio WIDE, com folga) a partir da porta, por dentro e por fora de cada casa no chao, e confere que
## da para chegar ao lado de cada movel, bancada e tanque. Argumentos: so estas casas.

const WIDE := 0.30
const CELL := 0.1
const REACH := 0.30     # do ombro ate a peca

var _shape := CapsuleShape3D.new()


func run() -> void:
	_shape.radius = WIDE
	_shape.height = 1.3
	await get_tree().physics_frame
	var h = world.houses
	for name: String in Homes.ALL:
		if not args.is_empty() and not name in args:
			continue
		var home: Dictionary = Homes.ALL[name]
		var room: Vector3 = home.room
		_visit(name + " dentro", h.rooms[name].global_transform, Rect2(-room.x, 0, room.x * 2.0, room.y), Vector2(0, 0.6), home.inside, func(_q: Vector3) -> float: return 0.0)
		if home.has("attic"):
			var up: Vector3 = home.attic.room
			var arrive: Vector3 = home.attic.arrive[0]
			_visit(name + " em cima", h.rooms[name + h.UPSTAIRS].global_transform, Rect2(-up.x, 0, up.x * 2.0, up.y), Vector2(arrive.x, -arrive.z), home.attic.inside, func(_q: Vector3) -> float: return 0.0)
		if home.get("kind", "") == "ground":
			var t: Transform3D = h.at[name]
			var deck: Vector2 = home.deck
			var level := func(q: Vector3) -> float:
				if absf(q.x) < deck.x and q.z < 0.0 or home.has("annex") and home.annex.has_point(Vector2(q.x, -q.z)):
					return 0.0
				if absf(q.x) < 0.75 and q.z < 1.4:
					return -home.base * clampf(q.z / 1.28, 0.0, 1.0)
				var p := t * q
				return world.height(p.x, p.z) - t.origin.y
			_visit(name + " fora", t, home.flat.grow(1.6), Vector2(0, -2.2), home.porch, level)


func _visit(what: String, t: Transform3D, area: Rect2, start: Vector2, boxes: Array, level: Callable) -> void:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = _shape
	ask.exclude = [player.get_rid()]
	var free := func(c: Vector2i) -> bool:
		var q := Vector3(c.x * CELL, 0, -c.y * CELL)
		if not area.has_point(Vector2(q.x, -q.z)):
			return false
		var y: float = level.call(q)
		if (t * q).y + y < -0.5:
			return false
		ask.transform = t * Transform3D(Basis.IDENTITY, q + Vector3(0, y + 0.95, 0))   # passa por cima de degrau e soleira
		return space.intersect_shape(ask, 1).is_empty()
	var from := Vector2i((start / CELL).round())
	var seen := {}
	if free.call(from):
		seen[from] = true
	var queue := seen.keys()
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(c + d) and free.call(c + d):
				seen[c + d] = true
				queue.append(c + d)
	var shut := []
	for b: Array in boxes:
		var r := Rect2(b[0].x - b[1].x * 0.5, -b[0].z - b[1].z * 0.5, b[1].x, b[1].z)
		var near := INF
		for c: Vector2i in seen:
			var q := Vector2(c) * CELL
			near = minf(near, q.distance_to(q.clamp(r.position, r.end)))
		if near > WIDE + REACH:
			shut.append("(%.2f, %.2f) %.1f x %.1f a %.2f m" % [b[0].x, -b[0].z, b[1].x, b[1].z, near])
	check(seen.size() > 20 and shut.is_empty(), "%s: %d m2 livres%s" % [what, roundi(seen.size() * CELL * CELL), "" if shut.is_empty() else ", sem acesso: " + "; ".join(shut)])
