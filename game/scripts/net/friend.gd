class_name Friend
extends Node3D
## Um amigo no mesmo mundo: o corpo, a traineira e a vara dele, levados pelo que ele conta (Net), com LATE segundos de atraso
## para o movimento sair liso.

const LATE := 0.1
const SILENCE := 1.5           # sem noticia (carregando, na tela de personagem): some o corpo, fica o barco
const JUMP := 4.0              # mais longe que isso de uma noticia para outra: aparece la, sem deslizar

var world
var id := 0
var who := ""
var look := ModularCharacter.new()
var ship := Trawler.new()
var _coat := -1               # Refit.code() que o barco dele mostra
var _goods := PackedFloat32Array()     # os moveis no conves dele (Furniture.tell_deck)
var _deck := []               # {node, shape}
var rowing := false            # o barco a remo esta com ele
var sailed := false            # ja disse onde esta a traineira
var here := false              # no mesmo lugar que eu, a vista
var _told: Array[Dictionary] = []
var _offset := INF             # do relogio dele para o meu
var _heard := -INF
var _frame := 0
var _plank := PackedFloat32Array()
var _playing := ""
var _aboard := false           # o corpo e filho do barco a remo
var _oars := false
var _grip: RowGrip
var _seat := ""
var _tag := Label3D.new()
var _angler := Player.new()    # so para a pesca achar o corpo; nunca entra na cena
var _rod: Fishing
var _held := HeldFish.new()


func _ready() -> void:
	process_physics_priority = -5      # depois dos barcos
	add_child(look)
	look.visible = false
	ship.led = {"pos": Vector2(0, 500), "yaw": 0.0, "speed": 0.0}
	ship.position = Vector3(0, 0, 500)
	ship.rider = world.player
	ship.sea_level = world.sea.level
	ship.rough = world.ship.rough
	ship.visible = false
	add_child(ship)
	_tag.text = who
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = 56
	_tag.outline_size = 18
	_tag.pixel_size = 0.0032
	_tag.no_depth_test = true      # para achar o amigo atras de um telhado
	_tag.modulate = Color("#f6ead2")
	_tag.outline_modulate = Color("#241a1e")
	_tag.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_tag)
	_angler.look = look
	_rod = Fishing.new()
	_rod.puppet = true
	_rod.player = _angler
	_rod.camera = world.camera
	_rod.sea_level = world.sea.level
	_rod.ground = world.terrain.bottom
	add_child(_rod)
	_held.look = look
	add_child(_held)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_angler.look = null
		_angler.free()


## O visual vem da rede: so passa o que tem o formato certo.
func dress(text: String) -> void:
	var json := JSON.new()
	var raw: Dictionary = json.data if text.length() < 8000 and json.parse(text) == OK and json.data is Dictionary else CharacterPresets.ALL["Campo"]
	var cfg := {"parts": {}, "colors": {}, "face": {}, "shape": {}}
	for group: String in ["colors", "face", "shape"]:
		var from: Dictionary = raw[group] if raw.get(group) is Dictionary else {}
		for k: String in look.get(group):
			if group == "shape" and (from.get(k) is float or from.get(k) is int):
				cfg.shape[k] = clampf(from[k], 0.0, 2.0)
			elif group == "colors" and from.get(k) is String and Color.html_is_valid(from[k]):
				cfg.colors[k] = from[k]
			elif group == "face" and from.get(k) is String and from[k] in ModularCharacter.options(k):
				cfg.face[k] = from[k]
	var parts: Dictionary = raw.parts if raw.get("parts") is Dictionary else {}
	for slot: String in ModularCharacter.SLOTS:
		if parts.get(slot) is Dictionary and parts[slot].get("id") is String:
			var dyes: Array = parts[slot].colors if parts[slot].get("colors") is Array else []
			cfg.parts[slot] = {"id": parts[slot].id, "colors": dyes.filter(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))}
	look.apply_config(CharacterPresets.fit(cfg))


func hear(s: Dictionary) -> void:
	var now := Time.get_ticks_msec() * 0.001
	_offset = minf(_offset + 0.0004, now - float(s.t))
	_heard = now
	if not _told.is_empty() and s.t <= _told[-1].t:
		return
	_told.append(s)
	if _told.size() > 30:
		_told.pop_front()


## Deu noticia ha pouco?
func awake() -> bool:
	return Time.get_ticks_msec() * 0.001 - _heard < SILENCE


## Onde esta no mundo: no quarto do barco, e o lugar do barco (como Weather.place).
func place() -> Vector2:
	var below: bool = not _told.is_empty() and str(_told[-1].at).begins_with(Skipper.ROOM)
	var p := ship.global_position if below else look.global_position
	return Vector2(p.x, p.z)


## O cardume em que a boia dele esta; 0 = nenhum.
func shoal() -> int:
	return _told[-1].o if awake() and not _told.is_empty() else 0


func _physics_process(_delta: float) -> void:
	if _told.is_empty():
		return
	var now := Time.get_ticks_msec() * 0.001
	var t := now - _offset - LATE
	while _told.size() > 2 and _told[1].t <= t:
		_told.pop_front()
	var a := _told[0]
	var b: Dictionary = _told[1] if _told.size() > 1 else a
	var k := clampf((t - a.t) / maxf(b.t - a.t, 0.001), 0.0, 1.0)
	_sail(a, b, k)
	_row(a, b, k)
	_body(a, b, k, now - _heard < SILENCE)
	_sit(b)


func _sail(a: Dictionary, b: Dictionary, k: float) -> void:
	var from := Vector2(a.s[0], a.s[1])
	var to := Vector2(b.s[0], b.s[1])
	var far := from.distance_to(to) > JUMP
	var pos := to if far else from.lerp(to, k)
	var jump := not sailed or pos.distance_to(Vector2(ship.position.x, ship.position.z)) > JUMP
	ship.led = {"pos": pos, "yaw": b.s[2] if far else lerp_angle(a.s[2], b.s[2], k), "speed": b.s[3]}
	ship.steer(Vector2(clampf(b.s[5], -1.0, 1.0), 0))
	ship.lamps = world.day.lamps
	if b.w != _coat:
		_coat = b.w
		Refit.wear_code(ship, _coat)
	if b.m != _goods:
		_goods = b.m
		_furnish()
	if jump:
		sailed = true
		ship.visible = true
		ship.position = Vector3(pos.x, ship.position.y, pos.y)
		ship.rotation.y = ship.led.yaw
		ship.reset_physics_interpolation()
	if b.k != _plank and (b.k.is_empty() or pos.distance_to(to) < 0.02):
		_plank = b.k
		if _plank.is_empty():
			ship.moor({})
		else:
			ship.position = Vector3(to.x, ship.position.y, to.y)
			ship.rotation.y = b.s[2]
			ship.moor({"side": signf(_plank[0]), "end": Vector3(_plank[1], _plank[2], _plank[3])})
	var helm: bool = b.s[4] > 0.5
	if helm != ship.steering:
		ship.steering = helm
		if helm:
			_grip = RowGrip.new()
			_grip.grips = ship.grips
			look.skeleton.add_child(_grip)
		else:
			_grip.queue_free()


func _furnish() -> void:
	for e: Dictionary in _deck:
		e.node.queue_free()
		e.shape.queue_free()
	_deck = []
	for i in range(0, _goods.size(), 4):
		var p := {"id": Furniture.SALE[clampi(int(_goods[i]), 0, Furniture.SALE.size() - 1)], "pos": Vector2(clampf(_goods[i + 1], -2.0, 2.0), clampf(_goods[i + 2], -3.0, 3.0)), "yaw": _goods[i + 3], "deck": true}
		_deck.append(Furniture.aboard(ship, p, world.houses).merged({"id": p.id}))


func _row(a: Dictionary, b: Dictionary, k: float) -> void:
	rowing = not b.b.is_empty()
	var boat: Boat = world.boat
	if not rowing or world.player.boat or world.player._going:
		_take_oars(false)
		return
	var from: PackedFloat32Array = a.b if not a.b.is_empty() else b.b
	boat.led = {"pos": Vector2(from[0], from[1]).lerp(Vector2(b.b[0], b.b[1]), k), "yaw": lerp_angle(from[2], b.b[2], k), "speed": b.b[3]}
	boat.stow = clampf(lerpf(from[4], b.b[4], k), 0.0, 1.0)
	_take_oars(b.b[5] > 0.5)
	if _oars:
		boat.row(Vector2(b.b[6], b.b[7]).limit_length(1.0))


func _take_oars(on: bool) -> void:
	if on == _oars:
		return
	_oars = on
	if on:
		world.boat.board(look)
	elif world.boat.rower == look:
		world.boat.leave()
		_playing = ""


func _body(a: Dictionary, b: Dictionary, k: float, awake: bool) -> void:
	var near: Dictionary = b if k >= 0.5 else a
	var deck: Trawler = Net.ship_of(near.f) if near.f > 0 else null
	here = awake and near.at == _my_place() and (near.f <= 0 or deck != null)
	look.visible = here
	var aboard: bool = near.f == -1
	if aboard != _aboard:
		_aboard = aboard
		look.reparent(world.boat if aboard else self)
	var p: Vector3 = near.p
	var yaw: float = near.y
	if a.f == b.f and a.at == b.at and (a.p as Vector3).distance_to(b.p) < JUMP:
		p = (a.p as Vector3).lerp(b.p, k)
		yaw = lerp_angle(a.y, b.y, k)
	if deck:
		p = deck.to_global(p)
		yaw += deck.rotation.y
	var jump: bool = near.f != _frame or look.position.distance_to(p) > JUMP * 0.5
	_frame = near.f
	look.position = p
	look.rotation = Vector3(0, yaw, 0)
	if jump:
		look.reset_physics_interpolation()
	_act(near)
	_rod.follow(near.r if here else PackedFloat32Array(), near.h)
	_held.hold(near.h if here and near.r.is_empty() and not Fish.info(near.h).is_empty() else "")


func _act(s: Dictionary) -> void:
	if _oars:            # o corpo de quem rema e do Boat
		return
	var speed := clampf(s.v, -3.0, 3.0)
	if s.a == _playing and (not _gait(s.a) or absf(speed - look.anim.get_playing_speed()) < 0.06):
		return
	if look.anim.has_animation(s.a) or look.anim.has_animation(s.a + "_m"):
		_playing = s.a
		look.play(s.a, speed if absf(speed) > 0.05 else 1.0)


static func _gait(a: String) -> bool:
	return a in ["andar", "correr"]


func _sit(s: Dictionary) -> void:
	var seat := "%s#%d" % [s.c, s.n] if s.c != "" else ""
	if seat == _seat:
		return
	_seat = seat
	world.villagers.leave_seat("amigo%d" % id)
	if seat != "":
		world.villagers.hold_seat(s.c, s.n, "amigo%d" % id)


func _my_place() -> String:
	if world.lighthouse.inside:
		return "farol"
	return world.houses.inside


func _process(_delta: float) -> void:
	for e: Dictionary in _deck:
		if e.id == "relogio":
			Furniture.tick(e.node, Time.get_ticks_msec() * 0.001)
	_tag.visible = here
	if here:
		_tag.global_position = look.get_global_transform_interpolated().origin + Vector3.UP * (1.42 * float(look.shape.altura) + 0.22)


## Foi embora: devolve o barco a remo e o assento, e nao deixa ninguem no mar.
func farewell() -> void:
	_take_oars(false)
	if _aboard:
		look.queue_free()
	world.villagers.leave_seat("amigo%d" % id)
	var p: Player = world.player
	if sailed and not p.boat and world.houses.inside == "" and not world.ship.steering and not world.ship.holds(p.global_position) and ship.holds(p.global_position):
		p.global_position = Vector3(world.last_position.x, world.terrain.footing(world.last_position.x, world.last_position.z) + 0.05, world.last_position.z)
		p.reset_physics_interpolation()
