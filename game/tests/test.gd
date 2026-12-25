extends Node
## Base dos testes. Cada test_<nome>.gd estende este arquivo e escreve run(). O jogo responde as mesmas teclas de quem joga
## e o tempo e simulado (60 quadros por segundo, tao rapido quanto o computador deixar).

var world                      # a ilha (world.gd), ja fora do menu
var player
var out := ""                  # onde as fotos sao gravadas
var args: PackedStringArray
var passed := 0
var failed := 0
var skip_menu := true
var step := "livre"            # em que ponto da historia comeca (Story.STEPS)
var tools: Array = ["vara", "gancho"]      # as ferramentas que o jogador ja tem
var taught := true             # ja teve a aula do Jonah
var _cam: Camera3D


func run() -> void:
	pass


func start() -> void:
	seed(7)
	load("res://scripts/story/save_game.gd").on = false
	load("res://scripts/story/story.gd").step = step
	Bag.tools = tools
	Chat.taught = taught
	load("res://scripts/world.gd").started = skip_menu
	CharacterPresets._fresh = false
	get_tree().change_scene_to_file("res://world.tscn")
	while not get_tree().current_scene or not get_tree().current_scene.get("player"):
		await get_tree().process_frame
	world = get_tree().current_scene
	player = world.player
	await wait(0.5)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("%s %s" % ["OK" if ok else "FALHOU", what])


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Espera a condicao valer; devolve se valeu antes do limite.
func until(condition: Callable, limit := 5.0) -> bool:
	var frames := int(limit * 60.0)
	while frames > 0 and not condition.call():
		frames -= 1
		await get_tree().process_frame
	return condition.call()


func hold(action: String, pressed := true, strength := 1.0) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	e.strength = strength
	Input.parse_input_event(e)


func press(action: String) -> void:
	hold(action)
	await wait(0.05)
	hold(action, false)
	await wait(0.05)


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.05)


func put(p: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await wait(0.4)


## Vai ate o ponto com as teclas de andar; stop diz quando parar antes. Devolve se chegou.
func walk(goal: Vector3, stop := Callable(), limit := 6.0) -> bool:
	var there := func() -> bool:
		return Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length() < 0.2
	var frames := int(limit * 60.0)
	while frames > 0 and not there.call() and not (stop.is_valid() and stop.call()):
		frames -= 1
		var to: Vector3 = goal - player.global_position
		to.y = 0.0
		var x: float = to.normalized().dot(world.camera.ground_direction(Vector2.RIGHT))
		var y: float = to.normalized().dot(world.camera.ground_direction(Vector2.DOWN))
		_steer(x, y)
		await get_tree().physics_frame
	_steer(0.0, 0.0)
	await get_tree().physics_frame
	return there.call() or (stop.is_valid() and stop.call())


func _steer(x: float, y: float) -> void:
	for a: Array in [["direita", x], ["esquerda", -x], ["baixo", y], ["cima", -y]]:
		if a[1] > 0.0:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])


## Foto de um ponto para outro; sem pontos, a camera do jogo com a interface.
func photo(name: String, from := Vector3.INF, to := Vector3.ZERO, fov := 45.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var free := from != Vector3.INF
	if free:
		if not _cam:
			_cam = Camera3D.new()
			add_child(_cam)
		_cam.fov = fov
		_cam.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD)
		_cam.make_current()
	var shown: Array = world.get_children().filter(func(n: Node) -> bool: return free and n is CanvasLayer and n.visible)
	for layer in shown:
		layer.visible = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	for layer in shown:
		layer.visible = true
	if free and is_instance_valid(world.camera):
		world.camera.make_current()
