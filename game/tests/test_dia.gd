extends "res://tests/test.gd"
## Dia e noite: a hora anda, o relogio mostra, e ao escurecer acendem postes e janelas.


func run() -> void:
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
