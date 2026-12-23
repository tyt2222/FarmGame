extends "res://tests/test.gd"
## Dia e noite: a hora anda, o relogio mostra, e ao escurecer acendem postes e janelas.


func run() -> void:
	if not args.is_empty() and args[0] in ["luz", "nuvem", "areia"]:
		world.villagers.process_mode = PROCESS_MODE_DISABLED
		await call("_" + args[0])
		return
	DayNight.hour = 12.0
	await wait(2.2)
	check(DayNight.clock() == "12:02", "um minuto do jogo por segundo (%s)" % DayNight.clock())
	check(world.clock.is_visible_in_tree() and world.clock._shown.begins_with(DayNight.clock()), "o relogio mostra a hora")
	check(world.day.lamps == 0.0 and not world.village.lamps[0].visible, "de dia os postes ficam apagados")
	var noon: float = world.day.sun.light_energy
	DayNight.hour = 20.9
	await wait(0.2)
	check(world.day.lamps == 1.0 and world.village.lamps[0].light_energy > 0.5, "a noite os postes acendem")
	check(world.houses.lit("barlow") > 0.9, "a noite as janelas acendem")
	check(world.day.sun.light_energy < noon * 0.5, "a lua ilumina menos que o sol")
	await photo("relogio")
	DayNight.hour = 3.0
	await wait(0.2)
	check(world.houses.lit("barlow") == 0.0, "de madrugada os Barlow dormem")
	DayNight.hour = 23.99
	await wait(1.5)
	check(DayNight.hour < 0.1, "depois da meia-noite volta para 00:00")
	world.houses.inside = "jo"      # dentro das casas a luz nao muda com a hora
	var seen := []
	for h: float in [9.0, 18.3, 1.0]:
		DayNight.hour = h
		await wait(0.1)
		seen.append([world.day.sun.light_color, world.day.sun.light_energy, world.day.sun.rotation, world.day.env.ambient_light_color, world.day.env.ambient_light_energy])
	check(seen[0] == seen[1] and seen[0] == seen[2], "dentro de casa a hora nao muda a luz")
	world.houses.inside = ""
	for h: float in [5.6, 7.0, 13.0, 17.4, 18.5, 21.0]:
		DayNight.hour = h
		await wait(0.1)
		await photo("hora_%04.1f" % h, Vector3(2, 9, 25), Vector3(0.5, 0, 2))


## dia/luz --fotos: nascer e por do sol na vila, na camera do jogo e olhando para o sol sobre o mar.
func _luz() -> void:
	for h: float in [5.7, 6.6, 7.6, 13.0, 17.3, 18.0, 18.6]:
		DayNight.hour = h
		await wait(0.3)
		var sun: Vector3 = world.day.sun.global_basis.z
		var flat := Vector3(sun.x, 0, sun.z).normalized()
		await photo("mar_%04.1f" % h, flat * 24.0 + Vector3(0, 7.0, 0), flat * 60.0, 55.0)
		await photo("vila_%04.1f" % h, Vector3(2, 14, 24), Vector3(0.5, 0, 0), 50.0)
	check(world.day.sun.visible, "ainda ha sol as 18h36")
	check(world.day.env.fog_enabled == false or world.day.env.fog_density < 0.5, "a nevoa e leve")


## dia/nuvem --fotos: a mesma vista do alto em quatro momentos; a sombra anda.
func _nuvem() -> void:
	DayNight.hour = 12.0
	for i in 4:
		await photo("alto_%d" % i, Vector3(0, 46, 46), Vector3(0, 0, 4), 50.0)
		await photo("jogo_%d" % i, Vector3(1, 13, 18), Vector3(1, 0, 4), 45.0)
		await wait(5.0)
	check(true, "quatro momentos")


## dia/areia --fotos: a praia de perto durante uma onda inteira (7 s).
func _areia() -> void:
	DayNight.hour = 11.0
	var out_ := Vector2.from_angle(deg_to_rad(19.0))
	var r: float = world.shore.beach(out_)
	var at := Vector3(out_.x * r, 0, out_.y * r)
	for i in 6:
		await photo("onda_%d" % i, at + Vector3(-out_.x * 5.0 + 1.5, 4.2, -out_.y * 5.0 + 1.5), at + Vector3(out_.x, 0, out_.y) * 0.3, 50.0)
		await wait(1.1)
	check(true, "uma onda inteira")
