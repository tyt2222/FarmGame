extends "res://tests/test.gd"
## Varias coisas ao alcance do E: a lista, a que vem marcada, a troca com R e com a roda, e o clique que ja faz.


func run() -> void:
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	DayNight.hour = 11.0
	await wait(0.5)
	var n: Nearby = world.nearby
	var c: Chat = world.chat
	# duas pessoas lado a lado, perto de um banco da praca
	var seats: Array = Seats.all(world).get("vila", [])
	if seats.is_empty():
		for k: String in Seats.all(world):
			if k != "mundo" and k != Seats.DECK and not k.begins_with("sala "):
				seats = Seats.all(world)[k]
				break
	var top: Vector3 = seats[0].top
	var out := Vector3(sin(seats[0].yaw), 0, cos(seats[0].yaw))
	var me := Vector3(top.x, 0, top.z) + out * 0.75
	me.y = world.height(me.x, me.z) + 0.1
	var side := out.cross(Vector3.UP)
	var st: Story = world.story
	for who: Array in [["Jake Fenwick", 0.7], ["Nina Reyes" if world.villagers.all.has("Nina Reyes") else world.villagers.all.keys()[3], -0.7]]:
		var p: Vector3 = me + out * 1.2 + side * who[1]
		st._call(who[0], Vector3(p.x, me.y - 0.1, p.z), atan2(-out.x, -out.z))
		world.villagers.held.erase(who[0])
		world.villagers.all[who[0]].set_process(false)
		world.villagers.plans[who[0]] = world.villagers.all[who[0]].spot.get("plan", "")
	world.villagers.set_process(false)
	await put(me)
	player.look.rotation.y = atan2(out.x, out.z)
	await wait(0.4)
	check(n.all.size() == 3, "tres opcoes: " + ", ".join(n.all.map(func(o: Dictionary) -> String: return o.text)))
	check(n._now.begins_with("fala:"), "vem marcada uma pessoa a frente (%s)" % n._now)
	await photo("a_lista")
	var got := {}
	for i in 3:
		got[n._now] = true
		var hints := [c.hint, world.sitting.hint, world.houses.hint].filter(func(h: String) -> bool: return h != "")
		check(hints.size() == 1, "so a marcada ouve o E (%s)" % hints)
		await key(KEY_R)
		await wait(0.1)
	check(got.size() == 3, "R passa por todas")
	var was := n._now
	var far: float = world.camera.distance
	await _mouse(MOUSE_BUTTON_WHEEL_DOWN, Vector2(300, 300))
	check(n._now != was and world.camera.distance == far, "a roda troca, sem mexer no zoom")
	while n._now != "assento":
		await key(KEY_R)
		await wait(0.05)
	await wait(0.5)
	check(n._now == "assento", "a escolhida fica")
	await photo("b_banco")
	for i in n.all.size():
		if n.all[i].key == "fala:Jake Fenwick":
			await _mouse(MOUSE_BUTTON_LEFT, n._row(i).get_center())
			break
	await wait(0.2)
	check(c.talking and c.who == "Jake Fenwick" and not player.seated, "clicar na linha ja conversa com ele")
	check(n.all.is_empty(), "e a lista some")
	c._end()
	await wait(0.3)
	while n._now != "assento":
		await key(KEY_R)
		await wait(0.05)
	await press("acenar")
	await wait(0.3)
	check(player.seated, "e com o banco marcado, o E senta")
	check(not Free.now(world), "sentado, o jogador nao esta livre")
	player.set_physics_process(true)
	Input.action_press("cima")
	await until(func() -> bool: return not player.seated and not player.busy, 4.0)
	Input.action_release("cima")
	await _new_thing()


## Uma coisa que o jogo ainda nao conhece: basta ter hint e entrar com join().
func _new_thing() -> void:
	var n: Nearby = world.nearby
	var thing := NewThing.new()
	add_child(thing)
	n.join("novidade", thing, func() -> Vector3: return player.global_position + Vector3(0, 0, 0.1), -50.0)
	await wait(0.2)
	check(n._now == "novidade" and n.hint() == "E  usar a novidade", "coisa nova entra na lista so com o join (%s)" % n.hint())
	check(n.all.size() > 1 or world.hint.text.contains("usar a novidade"), "e aparece na tela")
	await press("acenar")
	check(thing.used == 1, "e ouve o E")
	world.board.reading = true
	check(not Free.now(world) and not world.chart.can_open(), "lendo o quadro, nem o mapa abre")
	world.board.reading = false
	thing.queue_free()
	n._joined.pop_back()


class NewThing extends Node:
	var hint := ""
	var used := 0

	func _process(_delta: float) -> void:
		hint = "E  usar a novidade"

	func _unhandled_input(e: InputEvent) -> void:
		if hint != "" and e.is_action_pressed("acenar"):
			used += 1


func _mouse(button: MouseButton, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait(0.1)
