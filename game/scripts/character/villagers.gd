class_name Villagers
extends Node3D
## Poe os moradores na ilha e os manda para onde a agenda (Routines) diz. Os caminhos saem de uma grade de meio metro que prefere as
## ruas e desvia de tudo o que tem colisao; nas casas, no pier e nos bancos o fim do caminho e marcado a mao.

const LAYER := 2                    # camada de colisao dos moradores: so o jogador esbarra neles
const STEP := 0.5
const AREA := Rect2i(-100, -100, 200, 214)      # celulas de STEP
const WIDE := 0.40                  # folga em volta de quem anda
const OFF_ROAD := 2.6               # quanto custa andar fora da trilha
const BATCH := 3000                 # celulas por quadro, para o jogo nao engasgar ao abrir
const KEEP_RIGHT := 0.2             # quem vai passa ao lado de quem vem

var world                           # world.gd
var all := {}                       # nome -> Villager
var ready_to_walk := false
var lost: PackedStringArray = []    # caminhos que nao deram certo, para os testes
var grid := AStarGrid2D.new()
var _heights := PackedFloat32Array()
var _roads := PackedFloat32Array()
var _side := 0
var _next := 0                      # proxima celula da grade a conferir
var _taken := {}                    # "banco" -> {lugar: nome}
var _corners := {}                  # casa -> lugares livres na sala
var _ways := {}                     # "de>para" -> caminho
var _clock := -INF
var _ask := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.player.collision_mask |= LAYER
	world.shipyard.carpenter.set_working(false)
	world.market.fishmonger.set_working(false)
	_read_ground()
	grid.region = AREA
	grid.cell_size = Vector2.ONE * STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(AREA, true)
	var cap := CapsuleShape3D.new()
	cap.radius = WIDE
	cap.height = 1.3
	_ask.shape = cap
	_ask.collision_mask = 1
	for name: String in Routines.ALL:
		var v := Villager.new()
		v.crowd = self
		v.id = name
		v.name = name.replace(".", "")
		v.pace = Villager.PACE * float(Routines.ALL[name].get("passo", 1.0))
		v.visible = false
		add_child(v)
		all[name] = v


## Altura e trilhas saem da malha do terreno, que ja as calculou.
func _read_ground() -> void:
	var a: Array = world.ground_mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var half: int = world.SIZE / 2
	_side = world.SIZE + 1
	_heights.resize(_side * _side)
	_roads.resize(_side * _side)
	for i in points.size():
		var k := (roundi(points[i].x) + half) * _side + roundi(points[i].z) + half
		_heights[k] = points[i].y
		_roads[k] = maxf(colors[i].g, colors[i].b)


func _blend(of: PackedFloat32Array, x: float, z: float) -> float:
	x = clampf(x + (_side - 1) * 0.5, 0.0, _side - 1.001)
	z = clampf(z + (_side - 1) * 0.5, 0.0, _side - 1.001)
	var i := int(x)
	var j := int(z)
	var k := i * _side + j
	return lerpf(lerpf(of[k], of[k + 1], z - j), lerpf(of[k + _side], of[k + _side + 1], z - j), x - i)


## O chao em que se pisa: terreno, pier ou ponte.
func floor_at(x: float, z: float) -> float:
	return maxf(_blend(_heights, x, z), maxf(world.shore.deck(x, z), world.shore.bridge.deck(x, z)))


func _physics_process(_delta: float) -> void:
	if ready_to_walk:
		return
	_ask.exclude = [world.player.get_rid()]
	var space := get_world_3d().direct_space_state
	var n := AREA.size.x * AREA.size.y
	for i in BATCH:
		if _next >= n:
			ready_to_walk = true
			return
		var c := AREA.position + Vector2i(_next % AREA.size.x, _next / AREA.size.x)
		_next += 1
		var x := c.x * STEP
		var z := c.y * STEP
		var y := floor_at(x, z)
		if y < -0.12:
			continue
		_ask.transform = Transform3D(Basis.IDENTITY, Vector3(x, y + 0.88, z))
		if space.intersect_shape(_ask, 1).is_empty():
			grid.set_point_solid(c, false)
			grid.set_point_weight_scale(c, 1.0 if _blend(_roads, x, z) > 0.4 or world.shore.deck(x, z) > -1.0 or world.shore.bridge.deck(x, z) > -1.0 else OFF_ROAD)


func _process(_delta: float) -> void:
	if not ready_to_walk:
		return
	var clock := DayNight.day * 24.0 + DayNight.hour
	var jumped := absf(clock - _clock) > 0.1
	_clock = clock
	if jumped:
		_taken.clear()
	world.market.fishmonger.show_shop(world.houses.inside == "lorraine")
	var i := 0
	for name: String in all:
		var late := float((i * 7) % 20) / 60.0      # ninguem sai de casa no mesmo minuto
		i += 1
		var hour := DayNight.hour - late
		var day := DayNight.day
		if hour < 0.0:
			hour += 24.0
			day -= 1
		var plan := Routines.now(name, day, hour)
		var v: Villager = all[name]
		if jumped:
			_drop(v, plan)
		elif v.spot.get("plan", "") != plan.place:
			_send(v, plan)


## A hora pulou: poe cada um onde ja teria chegado, no caminho se ainda estivesse andando.
func _drop(v: Villager, plan: Dictionary) -> void:
	var goal := spot(v.id, plan.place)
	var walked: float = plan.since * DayNight.HOUR * v.pace
	v.sitting = 1.0 if goal.has("seat") else 0.0
	if plan.before != plan.place:
		var start := spot(v.id, plan.before, false)
		var path := way(start, goal)
		if path.size() > 1 and walked < (path.size() - 1) * Villager.CELL:
			_leave_work(v)
			v.spot = start
			v.go(goal, path, maxf(walked, 0.01))
			return
	_leave_work(v)
	v.settle(goal)
	start_work(v)


func _send(v: Villager, plan: Dictionary) -> void:
	var at := v.spot
	if at.work and not v.walking and not at.work.finish():
		return
	for base: String in _taken:
		for k: int in (_taken[base] as Dictionary).keys():
			if _taken[base][k] == v.id:
				_taken[base].erase(k)
	var goal := spot(v.id, plan.place)
	if v.walking:       # mudou de ideia no meio do caminho
		at = {"key": "", "pos": v.position, "stem": [v.position], "door": "", "home": "", "inside": false, "work": null, "hidden": false}
	_leave_work(v)
	v.spot = at
	var path := way(at, goal)
	if path.size() < 2:
		v.settle(goal)
		start_work(v)
	else:
		v.go(goal, path)


func _leave_work(v: Villager) -> void:
	if v.spot.get("work"):
		v.spot.work.set_working(false)


## Quem chega ao oficio da o lugar ao boneco que trabalha (Carpenter, Fishmonger).
func start_work(v: Villager) -> void:
	if v.spot.work:
		v.spot.work.set_working(true)


# ------------------------------------------------------------------ lugares
## O lugar da agenda resolvido no mundo: {plan, key, pos, yaw, act, stem (do lugar ate o chao aberto), door e home (casa), inside,
## seat?, work?, hidden}. take: reserva um dos lugares da lista.
func spot(who: String, plan: String, take := true) -> Dictionary:
	var base := plan.get_slice(":", 0)
	var lives: String = Routines.ALL[who].mora
	var out := {"plan": plan, "key": plan, "act": "parado", "door": "", "home": "", "inside": false, "work": null, "hidden": false}
	if base == "barco_dele":
		var p: Vector3 = world.shore._pier * Vector3(-2.4, 0.52, 9.9)
		out.merge({"hidden": true, "pos": p, "yaw": 0.0, "stem": [p]}, true)
		return out
	if base == "casa" or base == "cama":
		_indoors(out, lives, {}, who, take)
		out.hidden = base == "cama"
		out.key = "casa " + lives
		return out
	var d: Dictionary = Routines.PLACES[base]
	if d.has("dentro"):
		_indoors(out, d.dentro, d, who, take, base, plan)
		out.key = "casa " + d.dentro
		return out
	out.act = d.get("act", "parado")
	if d.has("oficio"):
		_worker(out, d.oficio)
		return out
	var t := Transform3D.IDENTITY
	var choices: Array = []
	if d.has("bancos"):
		for a: float in Village.BENCHES:
			var q: Vector2 = world.village._bench(a)
			var yaw := atan2(-cos(deg_to_rad(a)), -sin(deg_to_rad(a)))
			for side: float in [-0.38, 0.38]:
				choices.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(q.x, world.market.level, q.y)) * Transform3D(Basis.IDENTITY, Vector3(side, 0, 0)))
	elif d.has("casa"):
		t = world.houses.at[d.casa]
		choices = d.at if d.at is Array else [d.at]
	elif d.has("pier"):
		t = world.shore._pier
		choices = d.pier if d.pier is Array else [d.pier]
	elif d.has("obra"):
		t = world.shipyard.yard
		choices = [d.obra]
	else:
		for q: Vector2 in d.get("list", [d.get("pos")]):
			choices.append(Vector3(q.x, 0, q.y))
	var k := _claim(who, base, plan, choices.size(), take)
	out.key = "%s:%d" % [base, k]
	if d.has("bancos"):
		var bench: Transform3D = choices[k]
		var front := bench * Vector3(0, 0, 0.62)
		front.y = floor_at(front.x, front.z)
		out.merge({"pos": front, "yaw": bench.basis.get_euler().y, "stem": [front], "seat": _seat(who, bench * Vector3(0, d.seat, -0.02))}, true)
		return out
	var here: Vector3 = choices[k]
	var p: Vector3 = t * here
	var to: Vector3
	if d.has("pares"):          # de dois em dois, um de frente para o outro
		to = choices[k + 1 if k % 2 == 0 else k - 1]
	elif d.look is Vector2:
		to = Vector3(d.look.x, 0, d.look.y)
	else:
		to = t * (d.look as Vector3)
	var porch: bool = d.has("casa") and not d.has("chao")
	if not porch:
		p.y = floor_at(p.x, p.z)
	out.merge({"pos": p, "yaw": atan2(to.x - p.x, to.z - p.z), "stem": [p] + _porch(d.casa) if porch else [p]}, true)
	return out


## Da varanda ate o chao: o meio dela, o alto e o pe da escada.
func _porch(home: String) -> Array:
	var h: Dictionary = Houses.HOMES[home]
	var t: Transform3D = world.houses.at[home]
	var points: Array
	if h.get("kind", "") == "ground":
		points = [Vector3(0, 0, -minf(0.6, h.body.y * 0.5)), Vector3(0, 0, 0.03), Vector3(0, -h.base, 1.31), Vector3(0, -h.base, 1.8)]
	else:
		var foot := Houses.STAIR.z * Houses.STEP.x
		points = [Vector3(0, 0, -0.575), Vector3(h.deck.x, 0, -0.575), Vector3(h.deck.x + foot, -Houses.STAIR.z * Houses.STEP.y, -0.575), Vector3(h.deck.x + foot + 0.5, -9.0, -0.575)]
	return points.map(func(q: Vector3) -> Vector3:
		var p := t * q
		return Vector3(p.x, maxf(p.y, floor_at(p.x, p.z)), p.z))


func _indoors(out: Dictionary, home: String, d: Dictionary, who: String, take: bool, base := "", plan := "") -> void:
	var room: Transform3D = (world.houses._rooms[home] as Node3D).global_transform
	var spots: Array = d.at if d.has("at") else corners(home)
	var k := _claim(who, base if d.has("at") else "sala " + home, plan if d.has("at") else "", spots.size(), take)
	var q: Vector3 = spots[k]
	var to: Vector3 = d.get("look", Vector3(0, 0, -float(Houses.HOMES[home].room.y) * 0.5))
	var dir := room.basis * (to - q)
	var body: Vector3 = Houses.HOMES[home].body
	var behind: Vector3 = world.houses.at[home] * Vector3(0, 0, -body.y - 0.5)
	out.merge({"inside": true, "home": home, "door": home, "act": d.get("act", "parado"), "pos": room * q, "yaw": atan2(dir.x, dir.z), "stem": [behind] + _porch(home)}, true)
	if d.has("seat"):
		out["seat"] = _seat(who, room * (q + Vector3(0, d.seat, 0)))


func _worker(out: Dictionary, job: String) -> void:
	var w: Node3D
	var stem: Array
	var body: Node3D
	if job == "carpinteiro":
		w = world.shipyard.carpenter
		if not w.visible:
			w._go(0, true)
		var yard: Transform3D = world.shipyard.yard
		var side := signf((yard.affine_inverse() * w.look.position).x)
		stem = [w.look.position, yard * Vector3(side * Carpenter.LANE, 0, 0.25), yard * Vector3(side * Carpenter.LANE, 0, Carpenter.LENGTH * 0.5 + 1.0)]
		for i in stem.size():
			stem[i].y = floor_at(stem[i].x, stem[i].z)
	else:       # atras do balcao, dentro da loja
		var shop: Fishmonger = world.market.fishmonger
		var p: Vector3 = shop.look.position
		var f_: Vector3 = shop.look.transform.basis.z
		out.merge({"key": "casa lorraine", "work": shop, "inside": true, "home": "lorraine", "door": "lorraine", "pos": p, "yaw": atan2(f_.x, f_.z),
			"stem": [world.houses.at["lorraine"] * Vector3(0, 0, -Houses.HOMES["lorraine"].body.y - 0.5)] + _porch("lorraine")}, true)
		return
	body = w.look
	var f := body.transform.basis.z
	out.merge({"work": w, "pos": stem[0], "yaw": atan2(f.x, f.z), "stem": stem}, true)


## Quadril no assento, como no banco do barco.
func _seat(who: String, top: Vector3) -> Vector3:
	return top + Vector3.UP * (Boat.HIP - 0.386 * float(Residents.ALL[who].shape.altura))


func _claim(who: String, base: String, plan: String, count: int, take: bool) -> int:
	var used: Dictionary = _taken.get_or_add(base, {})
	var k := int(plan.get_slice(":", 1)) if ":" in plan else 0
	for i in count:
		var j := (k + i) % count
		if not used.has(j) or used[j] == who:
			k = j
			break
	if take:
		used[k] = who
	return k


## Lugares livres na sala de uma casa: chega-se a eles da porta, sao longe dela e longe uns dos outros.
func corners(home: String) -> Array:
	if _corners.has(home):
		return _corners[home]
	const FINE := 0.2
	var size: Vector3 = Houses.HOMES[home].room
	var room: Transform3D = (world.houses._rooms[home] as Node3D).global_transform
	var space := get_world_3d().direct_space_state
	var ask := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.3
	ask.shape = cap
	ask.collision_mask = 1
	ask.exclude = [world.player.get_rid()]
	var start := Vector2i(0, 3)
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var e := c + d
			var q := Vector3(e.x * FINE, 0, -e.y * FINE)
			if seen.has(e) or absf(q.x) > size.x - 0.4 or q.z > -0.4 or q.z < -size.y + 0.4:
				continue
			ask.transform = room * Transform3D(Basis.IDENTITY, q + Vector3(0, 0.95, 0))
			if space.intersect_shape(ask, 1).is_empty():
				seen[e] = true
				queue.append(e)
	var out: Array = []
	var chosen := [Vector3(0, 0, -0.8)]       # quem entra aparece aqui
	while out.size() < 9:
		var best := Vector3.ZERO
		var far := 0.55
		for c: Vector2i in seen:
			var q := Vector3(c.x * FINE, 0, -c.y * FINE)
			var near := INF
			for o: Vector3 in chosen:
				near = minf(near, q.distance_to(o))
			if near > far:
				far = near
				best = q
		if best == Vector3.ZERO:
			break
		chosen.append(best)
		out.append(best)
	if out.is_empty():
		out.append(Vector3(0, 0, -1.6))
	_corners[home] = out
	return out


# ------------------------------------------------------------------ caminhos
func way(a: Dictionary, b: Dictionary) -> PackedVector3Array:
	if a.key == b.key and a.key != "":
		return PackedVector3Array()
	var key: String = a.key + ">" + b.key
	if a.key != "" and not a.work and not b.work and _ways.has(key):
		return _ways[key]
	var points := _shortcut(a.stem, b.stem)
	if points.is_empty():
		points = _across(a, b)
	var out := _even(points)
	_ways[key] = out
	return out


## Os dois na mesma varanda: nao precisa descer para o chao.
func _shortcut(a: Array, b: Array) -> Array:
	for i in a.size():
		for j in b.size():
			if (a[i] as Vector3).distance_to(b[j]) < 0.05:
				var back := b.slice(0, j)
				back.reverse()
				return a.slice(0, i + 1) + back
	return []


func _across(a: Dictionary, b: Dictionary) -> Array:
	var from := nearest(a.stem[-1])
	var to := nearest(b.stem[-1])
	var cells := grid.get_point_path(from, to)
	if cells.is_empty() and from != to:
		lost.append("%s > %s" % [a.key, b.key])
	# arredonda as quinas da grade e anda um pouco para a direita
	var mid: Array[Vector2] = []
	for p in cells:
		mid.append(p)
	for pass_ in 3:
		var was := mid.duplicate()
		for i in range(1, mid.size() - 1):
			var soft: Vector2 = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
			if _clear(soft):
				mid[i] = soft
	var out: Array = a.stem.duplicate()
	for i in range(1, mid.size() - 1):
		var d := (mid[i + 1] - mid[i - 1]).normalized()
		var ends := minf(minf(i, mid.size() - 1 - i) / 4.0, 1.0)
		var p := mid[i] + Vector2(-d.y, d.x) * KEEP_RIGHT * ends
		if not _clear(mid[i] + Vector2(-d.y, d.x) * STEP) or not _clear(p):
			p = mid[i]
		out.append(Vector3(p.x, floor_at(p.x, p.y), p.y))
	var tail: Array = b.stem.duplicate()
	tail.reverse()
	return out + tail


func _clear(p: Vector2) -> bool:
	return not grid.is_point_solid(Vector2i((p / STEP).round()))


## A celula livre mais perto de um ponto.
func nearest(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / STEP), roundi(p.z / STEP))
	var best := c
	var far := INF
	for r in range(0, 9):
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var e := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) != r or not AREA.has_point(e) or grid.is_point_solid(e):
					continue
				var d := Vector2(e.x * STEP - p.x, e.y * STEP - p.z).length()
				if d < far:
					far = d
					best = e
		if far <= (r + 1) * STEP:
			break
	return best


## Pontos a cada CELL, com o chao embaixo de cada um (as varandas ja vem com a altura).
func _even(points: Array) -> PackedVector3Array:
	var out := PackedVector3Array([points[0]])
	var left := Villager.CELL
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var flat := Vector2(b.x - a.x, b.z - a.z).length()
		var d := left
		while d <= flat:
			var p := a.lerp(b, d / flat)
			p.y = maxf(p.y, floor_at(p.x, p.z))
			out.append(p)
			d += Villager.CELL
		left = d - flat
	out.append(points[-1])
	return out
