extends "res://tests/test.gd"
## Quanto custa desenhar cada parte do jogo: python tools/dev.py testar fps/praca --fotos (ou taverna, praia, noite)
## Desliga uma coisa por vez e mostra o tempo da placa e do processador por quadro, em ms (16,6 ms = 60 FPS).


func run() -> void:
	await start()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_window().size = Vector2i(1920, 1080)
	for a in args:
		if a.begins_with("ssao="):
			RenderingServer.environment_set_ssao_quality(int(a.right(1)), true, 0.5, 2, 50.0, 300.0)
	world.day.hour = 14.0
	await wait(0.5)
	if "taverna" in args:
		await put(world.houses.at["jo"] * Vector3(0, 0.1, -0.6))
		world.houses._enter("jo")
		await until(func() -> bool: return world.houses.inside == "jo" and not world.houses.moving, 10.0)
		await wait(0.5)
	if "praia" in args:
		await put(world.shore._pier * Vector3(0, 0.6, 0))
	if "noite" in args:
		world.day.hour = 21.0
		await wait(1.0)
	var place := args[0] if args else "praca"
	print("MEMORIA total %d MB, texturas %d MB, malhas %d MB, tela %s, nos %d" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6, get_viewport().get_visible_rect().size, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if "scripts" in args:
		await _scripts(place)
		check(true, "mediu")
		return
	await _round(place)
	check(true, "mediu")


func _round(place: String) -> void:
	var base := await _cost(place, "tudo ligado")
	var env: Environment = world.day.env
	var sun: DirectionalLight3D = world.day.sun
	env.ssao_enabled = false
	await _cost(place, "sem ssao", base)
	env.ssao_enabled = true
	sun.shadow_enabled = false
	await _cost(place, "sem sombra do sol", base)
	sun.shadow_enabled = true
	get_viewport().scaling_3d_scale = 0.5
	await _cost(place, "3D em meia resolucao", base)
	get_viewport().scaling_3d_scale = 1.0
	for n: Node in world.get_children():
		if n is Node3D and n != world.player and not n is Light3D and not n is Camera3D and (n as Node3D).visible:
			var meshes := n.find_children("*", "GeometryInstance3D", true, false)
			if n is GeometryInstance3D:
				meshes.append(n)
			if meshes.is_empty():
				continue
			var what := "%s (%d)" % [n.get_script().resource_path.get_file() if n.get_script() else str(n.name), meshes.size()]
			var cast := meshes.filter(func(m: GeometryInstance3D) -> bool: return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			for m: GeometryInstance3D in cast:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			await _cost(place, "sem a sombra de " + what, base)
			for m: GeometryInstance3D in cast:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			await _without(place, "sem " + what, [n], base)
	await _cost(place, "tudo ligado de novo", base)


func _without(place: String, what: String, nodes: Array, base: Array) -> void:
	var shown := nodes.filter(func(n: Node3D) -> bool: return n.visible)
	for n: Node3D in shown:
		n.visible = false
	await _cost(place, what, base)
	for n: Node3D in shown:
		n.visible = true


func _cost(place: String, what: String, base := []) -> Array:
	var view := get_viewport().get_viewport_rid()
	for i in 4:
		await get_tree().process_frame
	var gpu := []
	var cpu := []
	var logic := []
	var began := Time.get_ticks_usec()
	for i in 11:
		await get_tree().process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu())
		logic.append((Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
	var whole := (Time.get_ticks_usec() - began) / 11000.0
	for a: Array in [gpu, cpu, logic]:
		a.sort()
	var r := [gpu[5], cpu[5], logic[5]]
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	print("CUSTO %-8s %-42s quadro %5.1f  placa %5.1f ms (%+5.1f)  desenho %4.1f  logica %4.1f  chamadas %5d  triangulos %4d mil" % [place, what, whole, r[0], r[0] - base[0] if base else 0.0, r[1], r[2], calls, tris / 1000])
	return r


## O que os scripts gastam: para um no de cada vez, com o 3D bem pequeno para a placa nao atrapalhar.
func _scripts(place: String) -> void:
	get_viewport().scaling_3d_scale = 0.25
	world.day.sun.shadow_enabled = false
	var all: Array = world.get_children().filter(func(n: Node) -> bool: return not n is MeshInstance3D)
	all.append(get_node("/root/Music"))
	var base := await _pace(world.get_children())
	print("SCRIPT %-8s %-28s quadro %5.2f ms" % [place, "tudo ligado", base])
	for n: Node in all:
		n.process_mode = Node.PROCESS_MODE_DISABLED
		var took := await _pace([])
		n.process_mode = Node.PROCESS_MODE_INHERIT
		if absf(took - base) > 0.12:
			print("SCRIPT %-8s sem %-24s quadro %5.2f ms (%+.2f)" % [place, n.get_script().resource_path.get_file() if n.get_script() else str(n.name), took, took - base])
	world.set_process(false)
	print("SCRIPT %-8s sem %-24s quadro %5.2f ms" % [place, "world.gd", await _pace([])])
	world.set_process(true)
	print("SCRIPT %-8s %-28s quadro %5.2f ms" % [place, "tudo ligado de novo", await _pace([])])


func _pace(_n: Array) -> float:
	for i in 4:
		await get_tree().process_frame
	var took := []
	for i in 41:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		took.append((Time.get_ticks_usec() - t) / 1000.0)
	took.sort()
	return took[20]
