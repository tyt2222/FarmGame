extends "res://tests/test.gd"
## A camera deitada ao maximo, em varias horas: o mar tem de chegar ao ceu, sem buraco. E o menu, que usa o mesmo ceu.


func run() -> void:
	await put(world.shore._pier * Vector3(0, 0.6, 9.0))
	world.camera.pitch = world.camera.pitch_min
	world.camera.distance = world.camera.distance_max
	world.camera.yaw = 200.0
	await wait(1.0)
	await photo("a_deitada")
	world.camera.pitch = 8.0      # mais baixo do que o jogador consegue: a altura das cenas da historia
	world.camera.distance = 9.0
	await wait(1.0)
	check(world.day.env.background_mode == Environment.BG_SKY, "o ceu aparece com a camera deitada")
	for h: Array in [["b_dia", 10.0], ["c_tarde", 17.4], ["d_poente", 18.4], ["e_noite", 22.0]]:
		DayNight.hour = h[1]
		await wait(0.2)
		await photo(h[0])
	DayNight.hour = 10.0
	world.camera.pitch = 60.0
	await wait(1.0)
	check(world.day.env.background_mode == Environment.BG_COLOR, "e nao gasta nada com ela de pe")
	load("res://scripts/world.gd").started = false
	get_tree().change_scene_to_file("res://world.tscn")
	await wait(0.2)
	await until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.get("menu") != null)
	world = get_tree().current_scene
	await wait(1.0)
	await photo("f_menu")
