class_name Sitting
extends Node
## O jogador senta: perto de um assento livre (Seats), E senta; E ou andar levanta e volta para onde estava.

const REACH := 0.95
const TIME := 0.45

var world                  # world.gd
var hint := ""
var seated := false
var _place := ""           # lista de Seats e o lugar nela
var _k := -1
var _from := Vector3.ZERO
var _seat := Vector3.ZERO
var _yaw := 0.0
var _pose := ""
var _down := 0.0           # 0 de pe, 1 sentado
var _up := false           # levantando


func _process(_delta: float) -> void:
	hint = ""
	if seated:
		hint = "" if _up else "E  levantar"
		return
	if _free():
		_find()
		if _k >= 0:
			hint = "E  sentar"


func _free() -> bool:
	var p: Player = world.player
	return world.menu == null and world.houses.hint == "" and world.lighthouse.hint == "" and not (p.busy or p.standing or p.rooted or p.boat or world.fishing.busy())


func _find() -> void:
	_k = -1
	var p: Vector3 = world.player.global_position
	var best := REACH
	var inside: String = world.houses.inside
	var all := Seats.all(world)
	for place: String in all:
		if place == "mundo" or place.begins_with("sala ") != (inside != "") or inside != "" and place != "sala " + inside:
			continue
		for i in (all[place] as Array).size():
			var top: Vector3 = all[place][i].top
			var d := Vector2(top.x - p.x, top.z - p.z).length()
			if d < best and absf(top.y - p.y - 0.4) < 0.6 and world.villagers.seat_free(place, i):
				best = d
				_place = place
				_k = i


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed("acenar"):
		return
	if seated:
		_up = true
	elif hint != "" and _free():
		sit()
	else:
		return
	get_viewport().set_input_as_handled()


func sit() -> void:
	var p: Player = world.player
	if world.fishing.state == Fishing.S.READY:
		world.fishing.put_away()
	var s: Dictionary = Seats.of(world, _place)[_k]
	world.villagers.hold_seat(_place, _k)
	seated = true
	hint = ""
	_up = false
	_down = 0.0
	_from = p.global_position
	_seat = Seats.hips(s.top, float(p.look.shape.altura))
	_yaw = s.yaw
	_pose = s.pose
	p.busy = true
	p.seated = true
	p.velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if not seated:
		return
	var p: Player = world.player
	if _down >= 1.0 and Input.get_vector("esquerda", "direita", "cima", "baixo").length() > 0.3:
		_up = true
	_down = clampf(_down + (-delta if _up else delta) / TIME, 0.0, 1.0)
	p.global_position = _from.lerp(_seat, smoothstep(0.0, 1.0, _down))
	p.look.rotation.y = lerp_angle(p.look.rotation.y, _yaw, 1.0 - exp(-12.0 * delta))
	p.look.play("parado" if _up else _pose)
	if _up and _down <= 0.0:
		seated = false
		p.busy = false
		p.seated = false
		world.villagers.leave_seat()
