extends "res://tests/test.gd"
## Quanto o jogo demora: abrir ate o menu, e cada clique na tela de personagem. Tempo de relogio, em ms.


func _init() -> void:
	skip_menu = false


func start() -> void:
	var t := Time.get_ticks_usec()
	print("TEMPO motor ate aqui %d ms" % Time.get_ticks_msec())
	await super.start()
	print("TEMPO ilha pronta no menu %.0f ms (com 0,5 s de folga simulada)" % ((Time.get_ticks_usec() - t) / 1000.0))


## A ilha continua a mesma depois de mexer nas contas dela: um numero para comparar com o de antes.
func _island() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sums := PackedFloat64Array([0, 0, 0, 0, 0])
	for i in 6000:
		var x := rng.randf_range(-70, 70)
		var z := rng.randf_range(-70, 70)
		var got := [world.height(x, z), world.terrain.road(x, z), world.terrain.beach_trail(x, z), world.terrain.grass(x, z), world.terrain.forecourt(x, z)]
		for k in 5:
			sums[k] += absf(float(got[k])) * (1.0 + 0.001 * (i % 97))
	var plants := Vector3.ZERO
	var many := 0
	for m: MultiMeshInstance3D in world.flora.find_children("*", "MultiMeshInstance3D", true, false):
		for i in m.multimesh.instance_count:
			plants += m.multimesh.get_instance_transform(i).origin
			many += 1
	var mesh: Array = world.terrain.mesh.surface_get_arrays(0)
	var high := 0.0
	for v: Vector3 in mesh[Mesh.ARRAY_VERTEX]:
		high += v.y
	print("ILHA %s plantas %d %s chao %d %.4f %d" % [sums, many, plants, mesh[Mesh.ARRAY_VERTEX].size(), high, mesh[Mesh.ARRAY_INDEX].size()])


func run() -> void:
	if not args.is_empty() and args[0] == "menu":       # o menu em varias horas, para escolher a luz
		for h: float in [17.0, 17.3, 17.6]:
			world.day.shown = h
			world.day.refresh()
			world.menu._env.fog_light_color = world.day.horizon
			await photo("menu_%d" % int(h * 100))
		return
	if not args.is_empty() and args[0] == "pintura":    # grava a figura da tela de carregar: o menu sem as placas
		var size := Vector2i(1920, 1080)
		get_window().content_scale_size = size
		get_window().size = size
		for n: Node3D in world.menu._boards:
			n.hide()
		for k in 40:
			await get_tree().process_frame
		await photo("pintura")
		return
	_island()
	var t := Time.get_ticks_usec()
	for k in 5:
		var q := Time.get_ticks_usec()
		await get_tree().process_frame
		print("TEMPO quadro %d: %.0f ms" % [k, (Time.get_ticks_usec() - q) / 1000.0])
	t = Time.get_ticks_usec()
	get_tree().change_scene_to_file(world.EDITOR)
	await until(func() -> bool: return get_tree().current_scene and "hero" in get_tree().current_scene, 20.0)
	await get_tree().process_frame
	print("TEMPO menu -> personagem %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var maker = get_tree().current_scene
	var worst := 0.0
	var sum := 0.0
	for k in 12:
		t = Time.get_ticks_usec()
		maker._load_config(CharacterPresets.random())
		var made := (Time.get_ticks_usec() - t) / 1000.0
		await get_tree().process_frame
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		print("TEMPO aleatorio %d: %.0f ms (%.0f so no clique)" % [k, ms, made])
		sum += ms
		worst = maxf(worst, ms)
	print("TEMPO aleatorio: media %.0f, pior %.0f" % [sum / 12.0, worst])
	t = Time.get_ticks_usec()
	load("res://scripts/world.gd").started = true
	get_tree().change_scene_to_file("res://world.tscn")
	await until(func() -> bool: return get_tree().current_scene and get_tree().current_scene.get("player") != null, 30.0)
	await get_tree().process_frame
	print("TEMPO personagem -> ilha %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	check(worst < 400.0, "trocar o personagem responde na hora (%.0f ms)" % worst)
