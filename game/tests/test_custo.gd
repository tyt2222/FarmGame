extends "res://tests/test.gd"
## Quanto custa cada parte do desenho, em ms na placa e no processador, em 1920 x 1080. So roda pedido pelo nome:
## testar custo --fotos (os totais de cada lugar); custo/partes (desliga uma parte por vez, em cada lugar).
## A placa e dividida com o que estiver aberto: compare numeros da mesma rodada.

const PLACES := {
	"vila": [Vector3(0, 0, 4), 13.0, 0.0, 45.0, 0.0, 0.0],      # onde, hora, giro, inclinacao, chuva, tempestade
	"vila_chuva": [Vector3(0, 0, 4), 13.0, 0.0, 45.0, 1.0, 0.0],
	"vila_noite": [Vector3(0, 0, 4), 22.0, 180.0, 32.0, 0.0, 0.0],
	"gramado": [Vector3(1, 0, -22), 13.0, 180.0, 40.0, 0.0, 0.0],
	"praia": [Vector3(0, 0, 32), 13.0, 180.0, 32.0, 0.0, 0.0],
	"porto_noite": [Vector3(5, 0, 41), 21.0, 160.0, 36.0, 0.0, 0.0],
	"mar": [Vector3(0, 0, 190), 13.0, 0.0, 32.0, 0.0, 0.0],
	"mar_poente": [Vector3(0, 0, 190), 18.0, 90.0, 20.0, 0.0, 0.0],
	"tempestade": [Vector3(0, 0, 190), 13.0, 0.0, 32.0, 1.0, 1.0],
}


func run() -> void:
	get_window().size = Vector2i(1920, 1080)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	player.set_physics_process(false)
	world.day.running = false
	for place: String in PLACES:
		if args.size() > 1 and not place in args:
			continue
		var p: Array = PLACES[place]
		var at: Vector3 = p[0]
		if p[0].z < 100.0:
			at.y = world.height(at.x, at.z)
		player.global_position = at
		player.reset_physics_interpolation()
		DayNight.hour = p[1]
		Weather.forced = p[4]
		Weather.storm_forced = p[5]
		world.weather.step(1000.0)
		world.day.running = true
		world.day.refresh()
		world.camera.yaw = p[2]
		world.camera.pitch = p[3]
		world.camera.distance = world.camera.distance_max
		await wait(1.5)
		await photo(place)
		var all: Array = await _cost(view)
		print("MEDIDA %-11s placa %5.2f  processador %5.2f + jogo %5.2f  desenhos %d  triangulos %dk" % [place, all[0], all[1], all[2],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
		if "partes" in args:
			await _parts(view, all)
	if "quadro" in args:
		await _frame(view)
	check(true, "medido em %s" % get_viewport().get_visible_rect().size)


## O quadro inteiro, tirando uma coisa e deixando tirada: mostra o que sobra fora da placa.
func _frame(view: RID) -> void:
	var steps := {
		"tudo": func() -> void: pass,
		"3D em 25%": func() -> void: get_viewport().scaling_3d_scale = 0.25,
		"sem sombra e ssao": func() -> void: world.day.sun.shadow_enabled = false; world.day.env.ssao_enabled = false,
		"sem animacoes": func() -> void:
			for n: Node in world.find_children("*", "AnimationMixer", true, false):
				n.process_mode = PROCESS_MODE_DISABLED,
		"scripts parados": func() -> void: world.process_mode = PROCESS_MODE_DISABLED,
		"sem interface": func() -> void: _hide_layers(),
		"sem nada em 3D": func() -> void:
			for n: Node in world.get_children():
				if n is Node3D and not n is Camera3D:
					n.visible = false,
		"fisica parada": func() -> void: PhysicsServer3D.set_active(false),
	}
	for what: String in steps:
		(steps[what] as Callable).call()
		var all: Array = await _cost(view)
		var began := Time.get_ticks_usec()
		for i in 60:
			await get_tree().process_frame
		print("QUADRO %-20s %5.2f ms  placa %5.2f  desenho %5.2f" % [what, (Time.get_ticks_usec() - began) / 60000.0, all[0], all[1]])


func _hide_layers() -> void:
	for n: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		n.visible = false


func _parts(view: RID, all: Array) -> void:
	var sun: DirectionalLight3D = world.day.sun
	var env: Environment = world.day.env
	var switches := {
		"ssao mais leve": func(on: bool) -> void: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if on else RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50.0, 300.0),
		"ssao minimo": func(on: bool) -> void: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if on else RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 2, 50.0, 300.0),
		"sombra filtro leve": func(on: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if on else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW),
		"lampioes": func(on: bool) -> void: _show(world.village.lamps, on),
		"ssao leve e curto": func(on: bool) -> void: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if on else RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2 if on else 1, 50.0, 300.0),
		"sombra do sol": func(on: bool) -> void: sun.shadow_enabled = on,
		"ssao": func(on: bool) -> void: env.ssao_enabled = on,
		"ajuste de cor": func(on: bool) -> void: env.adjustment_enabled = on,
		"suavizar bordas": func(on: bool) -> void: get_viewport().msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED,
		"mar": func(on: bool) -> void: _show(world.sea.planes, on),
		"chao": func(on: bool) -> void: world.terrain.ground.visible = on,
		"plantas": func(on: bool) -> void: world.flora.visible = on,
		"arvores": func(on: bool) -> void: _show(world.flora._crowns.slice(Flora.PALMS.size()), on),
		"casas": func(on: bool) -> void: world.houses.visible = on,
		"vila": func(on: bool) -> void: world.village.visible = on,
		"moradores": func(on: bool) -> void: world.villagers.visible = on,
		"chuva": func(on: bool) -> void: world.weather.visible = on,
		"traineira": func(on: bool) -> void: world.ship.visible = on,
	}
	for what: String in switches:
		(switches[what] as Callable).call(false)
		var less: Array = await _cost(view)
		if "fotos" in args:
			await photo(what.replace(" ", "_"))
		(switches[what] as Callable).call(true)
		print("   %-16s placa %5.2f  processador %5.2f" % [what, all[0] - less[0], all[1] - less[1]])


func _show(list: Array, on: bool) -> void:
	for n: Node3D in list:
		n.visible = on


## A mediana de 40 quadros, depois de assentar.
func _cost(view: RID) -> Array:
	for i in 12:
		await get_tree().process_frame
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var game: Array[float] = []
	for i in 40:
		await get_tree().process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu())
		game.append(1000.0 * Performance.get_monitor(Performance.TIME_PROCESS))
	for l: Array in [gpu, cpu, game]:
		l.sort()
	return [gpu[12], cpu[20], game[20]]
