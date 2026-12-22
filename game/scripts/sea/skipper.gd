class_name Skipper
extends Node
## A vida do jogador na traineira: pegar e largar o leme, atracar, descer pelo alcapao, dormir na cama e subir de volta.

const ROOM := "quarto"
const ROOM_AT := Vector3(30, 60, 62)       # o quarto e outra dimensao, como as salas das casas
const WAKE := 7.0                          # hora de acordar
## No formato de Houses.HOMES; as medidas sao RW, RD e RH de build_trawler.py.
const HOLD := {"room": Vector3(1.9, 3.4, 2.3), "trophy": null,
	"lights": [[Vector3(1.45, 1.35, -1.6), 1.4, 5.0], [Vector3(-0.7, 1.7, -2.2), 0.55, 3.6]],
	"inside": [[Vector3(-1.13, 0.4, -2.345), Vector3(1.3, 0.8, 2.0)], [Vector3(-1.13, 0.26, -0.98), Vector3(0.84, 0.52, 0.5)],
		[Vector3(1.48, 0.4, -1.5), Vector3(0.62, 0.8, 0.84)], [Vector3(0.92, 0.25, -1.5), Vector3(0.3, 0.5, 0.56)],
		[Vector3(0.55, 1.0, -3.2), Vector3(0.6, 2.0, 0.6)]]}
const LADDER := Vector3(0.55, 0.05, -2.45)
const BED := Vector3(-0.2, 0, -2.4)        # ao lado da cama

var world
var ship: Trawler
var hint := ""
var berth := {}                            # {pos, yaw}
var _grip: RowGrip
var _busy := false
var _view := 1.0


func _ready() -> void:
	var model: Node3D = load("res://assets/trawler_room.glb").instantiate()
	world.houses._make_room(model, ROOM, HOLD, Color.WHITE, Transform3D(Basis.IDENTITY, ROOM_AT))
	model.free()


func aboard() -> bool:
	return ship.steering or below() or ship.holds(world.player.global_position)


func below() -> bool:
	return world.houses.inside == ROOM


func _free() -> bool:
	var p: Player = world.player
	return world.menu == null and not _busy and not world.houses._busy and not (p.busy or p.boat or p.standing or p.seated or p.rooted or world.fishing.busy())


func _process(_delta: float) -> void:
	var p: Player = world.player
	ship.lamps = world.day.lamps
	hint = ""
	if ship.steering:
		if not ship.gliding():
			hint = "F  atracar" if _can_dock() else "F  largar o leme"
	elif _free():
		if below():
			var q := p.global_position - ROOM_AT
			if _flat(q, LADDER) < 0.75:
				hint = "E  subir"
			elif _flat(q, BED) < 0.75:
				hint = "E  dormir"
		elif ship.in_cabin(p.global_position):
			var q := ship.to_local(p.global_position)
			hint = "F  pegar o leme"
			if _flat(q, Trawler.HATCH) < 0.85:
				hint += "     E  descer"
	var view := 1.45 if ship.steering else 0.7 if ship.in_cabin(p.global_position) and not p.boat else 1.0
	if view != _view:
		_view = view
		if world.houses.inside == "":
			world.camera.closeness = view


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _unhandled_input(e: InputEvent) -> void:
	if hint == "":
		return
	if e.is_action_pressed("barco") and hint.contains("F  "):
		if not ship.steering:
			take_helm()
		elif _can_dock():
			ship.steer(Vector2.ZERO)
			ship.dock(berth.pos, berth.yaw)
			_arrive()
		else:
			leave_helm()
	elif e.is_action_pressed("acenar") and hint.contains("E  "):
		if hint.ends_with("descer"):
			go_below()
		elif hint.ends_with("subir"):
			go_up()
		else:
			sleep()
	else:
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ leme
func take_helm() -> void:
	var p: Player = world.player
	if world.fishing.state == Fishing.S.READY:
		world.fishing.put_away()
	p.busy = true
	p.ship = ship
	p.velocity = Vector3.ZERO
	ship.moor(false)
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
	p.busy = false
	p.ship = null
	p.velocity = Vector3.ZERO
	var grip := _grip
	_grip = null
	var t := grip.create_tween()
	t.tween_property(grip, "influence", 0.0, 0.2)
	t.tween_callback(grip.queue_free)


func _can_dock() -> bool:
	var here := Vector2(ship.position.x, ship.position.z)
	return here.distance_to(berth.pos) < 6.0 and here.y > (berth.pos as Vector2).y - 1.2 and ship.fits(berth.pos, berth.yaw)


func _arrive() -> void:
	while ship.gliding():
		await get_tree().physics_frame
	Sfx.play(ship, "madeira", 1.0)
	leave_helm()


# ------------------------------------------------------------------ quarto
func go_below() -> void:
	_busy = true
	world.houses._hold()
	Sfx.play(self, "porta_abre")
	await ship.swing_lid(true).finished
	await world.houses._travel(ROOM_AT + LADDER, Vector3.LEFT, ROOM)
	ship.swing_lid(false)
	_busy = false


func go_up() -> void:
	_busy = true
	world.houses._hold()
	Sfx.play(self, "porta_abre")
	ship.swing_lid(true)
	var spot := Trawler.HATCH + Vector3(-0.72, 0.03, 0.05)
	await world.houses._travel(ship.global_transform * spot, ship.global_basis * Vector3.LEFT, "")
	ship.swing_lid(false)
	Sfx.play(self, "porta_fecha")
	_busy = false


## Escurece, as horas passam e acorda de manha ao lado da cama.
func sleep() -> void:
	_busy = true
	var houses: Houses = world.houses
	houses._hold()
	await create_tween().tween_property(houses._fade, "color:a", 1.0, 0.8).finished
	var hours := fposmod(WAKE - DayNight.hour, 24.0)
	DayNight.advance(hours if hours > 1.0 else hours + 24.0)
	world.player.global_position = ROOM_AT + BED + Vector3.UP * 0.05
	world.player.look.rotation.y = PI * 0.5
	world.player.reset_physics_interpolation()
	await get_tree().create_timer(0.8).timeout
	await create_tween().tween_property(houses._fade, "color:a", 0.0, 0.8).finished
	world.player.rooted = false
	houses._busy = false
	_busy = false
