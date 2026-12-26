class_name Skipper
extends Node
## A vida do jogador na traineira: pegar e largar o leme, atracar, descer pelo alcapao, dormir na cama e subir de volta.

const ROOM := "quarto"
const ROOM_AT := Vector3(30, 60, 62)       # o quarto e outra dimensao, como as salas das casas
const NEAR_PIER := 14.0                    # de onde ja da para atracar no pier e na praia (m)
const NEAR_BEACH := 16.0
const ALONG: Array[float] = [0.0, 1.5, -1.5, 3.0, -3.0]     # quanto para o lado procurar na praia
const WAKE := 7.0                          # hora de acordar
## No formato de Homes.ALL; as medidas sao RW, RD e RH de build_trawler.py.
const HOLD := {"room": Vector3(1.9, 3.4, 2.3), "trophy": null,
	"inner": ["driftwood", Color(0.86, 0.80, 0.76)],
	"lights": [[Vector3(0.45, 2.1, -2.3), 1.3, 5.0], [Vector3(-0.5, 1.6, -1.0), 0.45, 3.6]],
	"inside": [[Vector3(-1.5, 0.5, -0.65), Vector3(0.62, 1.0, 1.12)], [Vector3(-1.13, 0.4, -2.345), Vector3(1.3, 0.8, 2.0)], [Vector3(0.55, 1.0, -3.2), Vector3(0.6, 2.0, 0.6)]]}
## Depois da reforma (Refit): mais claro, e os moveis sao os do jogador (Furniture, Decorate).
const HOLD_NEW := {"inner": ["driftwood", Color(1.04, 1.0, 0.94)], "lights": [[Vector3(0.45, 2.1, -2.3), 1.3, 5.0], [Vector3(1.2, 1.6, -1.0), 0.8, 4.2]],
	"inside": [[Vector3(0.55, 1.0, -3.2), Vector3(0.6, 2.0, 0.6)]]}
const LADDER := Vector3(0.55, 0.05, -2.45)
const TRUNK := Vector3(1.40, 0, -2.25)     # o bau do antigo pescador, no quarto velho
const BED := Vector3(-0.2, 0, -2.4)        # ao lado da cama

var world
var ship: Trawler
var hint := ""
var spare := ""                            # no conves, com moveis para por: a dica do B, quando nao ha outra
var berth := {}                            # a vaga do pier: {pos, yaw}
var start := {}                            # do save: {pos, yaw, moored}
var _spot := {}                            # onde da para atracar agora: {pos, yaw, plank, place}; vazio = nenhum lugar
var _spot_t := 0.0
var _look := 0                             # qual de ALONG olhar agora, e quantos seguidos falharam
var _missed := 0
var _grip: RowGrip
var trunk: Trunk                           # no quarto velho; no novo e um movel (Furniture)
var _busy := false
var _view := 1.0
var _walls: MeshInstance3D
var _paint: ShaderMaterial                 # tabuas lisas
var _paper: ShaderMaterial                 # papel de parede
var _panel: ShaderMaterial


func _ready() -> void:
	_furnish()
	Refit.apply(ship)
	var at := start if not start.is_empty() else {"pos": berth.pos, "yaw": berth.yaw, "moored": true}
	ship.position = Vector3(at.pos.x, 0, at.pos.y)
	ship.rotation.y = at.yaw
	ship.moor(ship.plank_from(at.pos, at.yaw, false) if at.moored else {})


## Monta o quarto como ele esta: abandonado ou reformado.
func _furnish() -> void:
	var houses: Houses = world.houses
	if houses.rooms.has(ROOM):
		(houses.rooms[ROOM] as Node3D).free()
	var fixed: bool = Refit.done.has("quarto")
	var model: Node3D = load("res://assets/trawler_room%s.glb" % ("_new" if fixed else "")).instantiate()
	houses.builder.make_room(model, ROOM, HOLD.merged(HOLD_NEW, true) if fixed else HOLD, Color.WHITE, Transform3D(Basis.IDENTITY, ROOM_AT))
	var room: Node3D = houses.rooms[ROOM]
	if not fixed:
		trunk = Trunk.new()
		room.add_child(trunk)
		trunk.position = TRUNK
		trunk.rotation.y = -PI * 0.5
		trunk.solid()
		var table := Furniture.make("bancada", houses)
		room.add_child(table)
		table.position = Vector3(Crafting.FIXED.pos.x, 0, Crafting.FIXED.pos.y)
		table.rotation.y = Crafting.FIXED.yaw
	else:
		Furniture.keep_trunk()
		Furniture.keep_bench()
		_walls = room.get_child(0)      # a parede e a primeira peca de _make_room
		_paint = _walls.material_override
		_paper = ShaderMaterial.new()
		_paper.shader = load("res://shaders/wallpaper.gdshader")
		_paper.set_shader_parameter("boards", load("res://assets/textures/pintadas.png"))
		_panel = HouseBuilder.weathered("pintadas", 0.0, Color.WHITE, -100000.0)
		HouseBuilder.piece(model, ROOM + "_int_lambri", _panel, Transform3D.IDENTITY, room)
		wear_room(Refit.look)
		world.decorate.build()
	model.free()
	room.visible = below()


func wear_room(how: Dictionary) -> void:
	var c: Dictionary = Refit.ROOMS[how.parede]
	_walls.material_override = _paper if c.has("paper") else _paint
	if c.has("paper"):
		_paper.set_shader_parameter("paper", load("res://assets/textures/papel_%s.png" % c.paper))
	else:
		_paint.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % ("driftwood" if c.has("wood") else "pintadas")))
		_paint.set_shader_parameter("tint", _tint(c.wall if c.has("wood") else c.wall.srgb_to_linear()))
	_panel.set_shader_parameter("tint", _tint(Refit.panel(how).srgb_to_linear()))


static func _tint(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## Mostra o quarto para a camera, com o jogador em outro lugar (o mostruario do Ben).
func peek(on: bool) -> void:
	world.houses.peek = on
	(world.houses.rooms[ROOM] as Node3D).visible = on or below()


## Ao lado da cama, onde ela estiver.
func bedside() -> Vector3:
	return Furniture.bedside() if Refit.done.has("quarto") else BED


func _by_bed(q: Vector3) -> bool:
	return Furniture.distance(Furniture.bed(), Vector2(q.x, q.z)) < 0.6 if Refit.done.has("quarto") else _flat(q, BED) < 0.75


## Atracada no pier da cidade?
func in_town() -> bool:
	return ship.moored and Vector2(ship.position.x, ship.position.z).distance_to(berth.pos) < Refit.TOWN


func aboard() -> bool:
	return ship.steering or below() or ship.holds(world.player.global_position)


func below() -> bool:
	return world.houses.inside == ROOM


func _free() -> bool:
	return Free.now(world)


func _process(delta: float) -> void:
	var p: Player = world.player
	ship.lamps = world.day.lamps
	hint = ""
	spare = ""
	if not ship.moored and not ship.gliding():
		_spot_t -= delta
		if _spot_t <= 0.0:
			# sem lugar a vista, procura um pouco de cada vez: tudo de uma vez daria um tranco
			var found := _find_spot([ALONG[_look]])
			if not found.is_empty():
				_spot = found
				_missed = 0
			else:
				_look = (_look + 1) % ALONG.size()
				_missed += 1
				if _missed >= ALONG.size():
					_spot = {}
			_spot_t = 0.1 if found.is_empty() else 0.4
	if ship.steering:
		if not ship.gliding() and not _busy:
			hint = "F  atracar %s     E  largar o leme" % _spot.place if not _spot.is_empty() else "F  largar o leme"
	elif _free():
		if below():
			var q := p.global_position - ROOM_AT
			if _flat(q, LADDER) < (0.6 if Refit.done.has("quarto") else 0.75):
				hint = "E  subir"
			elif _by_bed(q):
				hint = "E  dormir" if not Net.visiting() else "Só quem abriu o mundo pode passar a noite"
			if Story.step != Story.FREE:      # o Ben ainda esta entregando o barco: so descer e subir
				hint = "E  subir" if hint == "E  subir" and world.story.hint == "" else ""
			if Refit.done.has("quarto"):
				hint = "B  arrumar" + ("     " + hint if hint != "" else "")
		elif ship.in_cabin(p.global_position):
			var q := ship.to_local(p.global_position)
			hint = "F  pegar o leme"
			if _flat(q, Trawler.HATCH) < 0.85:
				hint += "     E  descer"
			if Story.step != Story.FREE:
				hint = "E  descer" if hint.ends_with("descer") else ""
		elif Refit.done.has("quarto") and not ship.gliding() and ship.aboard(p.global_position) and Furniture.for_deck():
			spare = "B  arrumar"
	var pace := ship.speed / Trawler.SPEED      # quanto mais depressa, mais longe se ve, e mais para a frente
	if ship.steering and not _busy:
		world.camera.lead = Vector3(sin(ship.rotation.y), 0, cos(ship.rotation.y)) * 5.5 * pace
	var view := 1.45 + 0.45 * clampf(pace, 0.0, 1.0) if ship.steering else 0.7 if ship.in_cabin(p.global_position) and not p.boat else 1.0
	if view != _view:
		_view = view
		if world.houses.inside == "":
			world.camera.closeness = view


## Onde esta o que o E faz agora: o alcapao, a escada ou a cama.
func place() -> Vector3:
	if not below():
		return ship.to_global(Trawler.HATCH)
	return ROOM_AT + (LADDER if hint.ends_with("subir") else bedside())


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" and spare == "":
		return
	if e.is_action_pressed("barco") and hint.contains("F  "):
		if not ship.steering:
			take_helm()
		elif not _spot.is_empty():
			_spot = _find_spot()      # o barco andou, ou um amigo chegou antes
			if not _spot.is_empty():
				_tie_up(_spot)
		else:
			leave_helm()
	elif e.is_action_pressed("acenar") and hint.contains("E  "):
		if ship.steering:
			leave_helm()
		elif hint.ends_with("descer"):
			go_below()
		elif hint.ends_with("subir"):
			go_up()
		else:
			sleep()
	elif e.is_action_pressed("arrumar") and (hint.begins_with("B  ") or spare != ""):
		world.decorate.start(spare != "")
	else:
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ leme
func take_helm() -> void:
	var p: Player = world.player
	world.fishing.stow()
	p.busy = true
	p.ship = ship
	p.velocity = Vector3.ZERO
	ship.moor({})
	_spot = {}
	ship.steering = true
	Sfx.play(ship, "rangido", 1.0)
	p.look.play("parado")
	_grip = RowGrip.new()
	_grip.grips = ship.grips
	_grip.influence = 0.0
	p.look.skeleton.add_child(_grip)
	create_tween().tween_property(_grip, "influence", 1.0, 0.25)


func leave_helm() -> void:
	var p: Player = world.player
	ship.steer(Vector2.ZERO)
	ship.steering = false
	ship.gear = 0
	world.camera.lead = Vector3.ZERO
	p.busy = false
	p.ship = null
	p.velocity = Vector3.ZERO
	var grip := _grip
	_grip = null
	var t := grip.create_tween()
	t.tween_property(grip, "influence", 0.0, 0.2)
	t.tween_callback(grip.queue_free)


## Onde encostar: na ponta do pier, se estiver perto, com o costado que ja esta virado para ele; aqui mesmo, se a prancha ja alcanca; ou de lado para a praia mais proxima.
func _find_spot(tries := ALONG) -> Dictionary:
	var here := Vector2(ship.position.x, ship.position.z)
	var yaw := ship.rotation.y
	if here.distance_to(berth.pos) < NEAR_PIER:
		var ways := [berth, {"pos": berth.pos + Vector2((Trawler.GATE.x + Trawler.GATE.y), 0), "yaw": berth.yaw - PI}]      # o portalo fica na passarela
		if absf(angle_difference(yaw, ways[1].yaw)) < PI * 0.5:
			ways.reverse()
		for w: Dictionary in ways:
			if ship.fits(w.pos, w.yaw):
				return {"pos": w.pos, "yaw": w.yaw, "plank": ship.plank_from(w.pos, w.yaw, false), "place": "no píer"}
	var plank := ship.plank_from(here, yaw)
	if not plank.is_empty():
		return {"pos": here, "yaw": yaw, "plank": plank, "place": "no píer" if world.shore.deck(plank.end.x, plank.end.z) > -1.0 else "na praia"}
	var off: float = -world.terrain.shore(here.x, here.y)
	if off > NEAR_BEACH:
		return {}
	var skip := maxf(off - 8.0, -2.5)      # longe da areia nem procura
	var land := Vector2(world.terrain.shore(here.x + 1.0, here.y) - world.terrain.shore(here.x - 1.0, here.y), world.terrain.shore(here.x, here.y + 1.0) - world.terrain.shore(here.x, here.y - 1.0)).normalized()
	var turn := atan2(-land.y, land.x)     # a terra do lado +X
	if absf(angle_difference(yaw, turn)) > PI * 0.5:
		turn += PI
	for along: float in tries:
		var best := Vector2.INF
		var from := here + land.orthogonal() * along
		var last := 0
		while last < 17 and ship.free_water.call(from + land * ((last + 1) * 0.5 + skip + Trawler.W), Trawler.EDGE_DEPTH):
			last += 1
		for k in range(last, maxi(last - 5, -1), -1):      # do mais perto da terra para fora
			if ship.fits(from + land * (k * 0.5 + skip), turn):
				best = from + land * (k * 0.5 + skip)
				break
		if best != Vector2.INF:
			plank = ship.plank_from(best, turn)
			if not plank.is_empty():
				return {"pos": best, "yaw": turn, "plank": plank, "place": "na praia"}
	return {}


## Escurece um instante e o barco ja esta encostado, com a prancha posta.
func _tie_up(spot: Dictionary) -> void:
	_busy = true
	var fade: ColorRect = world.houses.fade
	ship.steer(Vector2.ZERO)
	await create_tween().tween_property(fade, "color:a", 1.0, 0.2).finished
	ship.place(spot.pos, spot.yaw, spot.plank)
	Sfx.play(ship, "madeira", 1.0)
	leave_helm()
	await get_tree().create_timer(0.12).timeout
	_busy = false
	create_tween().tween_property(fade, "color:a", 0.0, 0.25)


# ------------------------------------------------------------------ quarto
func go_below() -> void:
	_busy = true
	world.houses.hold()
	Sfx.play(self, "porta_abre")
	await ship.swing_lid(true).finished
	await world.houses.travel(ROOM_AT + LADDER, Vector3.LEFT, ROOM)
	ship.swing_lid(false)
	_busy = false


func go_up() -> void:
	_busy = true
	world.houses.hold()
	Sfx.play(self, "porta_abre")
	ship.swing_lid(true)
	var spot := Trawler.HATCH + Vector3(-0.72, 0.03, 0.05)
	await world.houses.travel(ship.global_transform * spot, ship.global_basis * Vector3.LEFT, "")
	ship.swing_lid(false)
	Sfx.play(self, "porta_fecha")
	_busy = false


## Escurece, as horas passam e acorda de manha ao lado da cama. Se o barco esta no pier, o Ben fez de noite o que foi pago.
func sleep() -> void:
	_busy = true
	var houses: Houses = world.houses
	houses.hold()
	await create_tween().tween_property(houses.fade, "color:a", 1.0, 0.8).finished
	var hours := fposmod(WAKE - DayNight.hour, 24.0)
	DayNight.advance(hours if hours > 1.0 else hours + 24.0)
	var waiting := not Refit.orders.is_empty()
	var ready := Refit.overnight(in_town())
	if not ready.is_empty():
		Refit.apply(ship)
		_furnish()
		SaveGame.store(world)
	world.player.global_position = ROOM_AT + bedside() + Vector3.UP * 0.05
	world.player.look.rotation.y = PI * 0.5
	world.player.reset_physics_interpolation()
	await get_tree().create_timer(0.8).timeout
	await create_tween().tween_property(houses.fade, "color:a", 0.0, 0.8).finished
	world.player.rooted = false
	houses.moving = false
	_busy = false
	if waiting:
		_wonder("O Ben não veio... O barco precisa passar a noite *no píer da cidade*." if ready.is_empty()
			else "Nossa, o *quarto* ficou outro! E o *casco* deve estar brilhando lá fora." if ready.size() > 1
			else "Nossa, o *quarto* ficou outro!" if "quarto" in ready else "O Ben passou por aqui! O *casco* deve estar brilhando lá fora.")


func _wonder(text: String) -> void:
	var look: ModularCharacter = world.player.look
	world.story.speech.say(func() -> Vector3: return world.story._head(look), "Você", text, Story.TINTS["Você"], 6.0, look)
