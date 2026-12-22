class_name Sitting
extends Node
## O jogador senta: perto de um assento livre (Seats), E senta; E ou andar levanta.

const REACH := 0.95

var world                  # world.gd
var hint := ""
var seated := false
var _place := ""           # lista de Seats e o lugar nela
var _k := -1
var _from := Vector3.ZERO    # onde estava de pe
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
	return world.menu == null and world.houses.hint == "" and world.lighthouse.hint == "" and world.chat.hint == "" and not world.skipper.hint.contains("E  ") and not world.chat.talking and not (p.busy or p.standing or p.rooted or p.boat or world.fishing.busy())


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
	_from = world.ship.to_local(p.global_position) if _place == Seats.DECK else p.global_position      # o barco anda
	p.busy = true
	p.seated = true
	p.velocity = Vector3.ZERO
	p.look.rotation.y = s.yaw
	p.look.play(s.pose, 1.0, 0.0)
	_put(Seats.hips(s.top, float(p.look.shape.altura)))


## Direto no lugar, sem deslizar ate ele.
func _put(at: Vector3) -> void:
	world.player.global_position = at
	world.player.reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if not seated:
		return
	var p: Player = world.player
	if _up or not Music.busy() and Input.get_vector("esquerda", "direita", "cima", "baixo").length() > 0.3:
		seated = false
		p.busy = false
		p.seated = false
		p.look.play("parado", 1.0, 0.0)
		_put(world.ship.to_global(_from) if _place == Seats.DECK else _from)
		world.villagers.leave_seat()
