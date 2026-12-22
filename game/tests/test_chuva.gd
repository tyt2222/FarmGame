extends "res://tests/test.gd"
## Chuva: os dias em que cai, o ceu fechado, tudo molhado, nada dentro de casa.


func run() -> void:
	var sky: Weather = world.weather
	check(Weather.plan(0).is_empty() and Weather.plan(1).is_empty(), "nao chove no comeco da historia")
	var days := range(2, 102).filter(func(d: int) -> bool: return not Weather.plan(d).is_empty())
	check(days.size() > 28 and days.size() < 55, "chove em alguns dias (%d de 100)" % days.size())
	check(days.all(func(d: int) -> bool: return Weather.plan(d) == Weather.plan(d)), "o mesmo dia tem sempre a mesma chuva")
	DayNight.day = 0
	DayNight.hour = 11.0
	await wait(0.3)
	check(sky.rain == 0.0 and not sky._drops.emitting, "com sol nao cai nada")
	var sunny: float = world.day.sun.light_energy
	await _all("sol")
	var p: Array = Weather.plan(days[0])
	DayNight.day = days[0]
	DayNight.hour = fposmod((p[0] + p[1]) * 0.5, 24.0)
	DayNight.day += int((p[0] + p[1]) * 0.5 / 24.0)
	await wait(0.4)
	check(sky.rain > 0.5 and sky.wet > 0.8 and sky._drops.emitting, "na hora marcada chove (%.2f)" % sky.rain)
	Weather.forced = 1.0
	DayNight.day = 0
	DayNight.hour = 11.0
	await wait(0.4)
	check(world.day.sun.light_energy < sunny * 0.6, "o sol fica atras das nuvens")
	check(world.ambience.goal.chuva > 0.9, "ouve-se a chuva")
	await wait(1.5)
	await _all("chuva")
	DayNight.hour = 21.0
	await wait(1.5)
	await _all("noite")
	world.houses.inside = "jo"
	await wait(0.2)
	check(not sky._drops.visible, "dentro de casa nao chove")
	var dim: float = world.day.sun.light_energy
	Weather.forced = 0.0
	DayNight.hour = 11.0
	await wait(0.3)
	check(absf(world.day.sun.light_energy - dim) < 0.001, "nem muda a luz")
	world.houses.inside = ""
	Weather.forced = 1.0
	await wait(4.5)
	Weather.forced = 0.0
	await wait(5.0)
	check(sky.rain == 0.0 and sky.wet > 0.2, "passa a chuva e o chao segue molhado (%.2f)" % sky.wet)
	Weather.forced = -1.0


func _all(when: String) -> void:
	await photo(when + "_a_praca", Vector3(1.5, 8.5, 13.0), Vector3(0.8, 0, 3))
	await photo(when + "_b_rua", Vector3(3.0, 2.2, 11.0), Vector3(0.0, 0.7, 2))
	await photo(when + "_c_pier", Vector3(9, 5.0, 64), Vector3(2, 0, 53))
	await photo(when + "_d_casas", Vector3(-3.5, 6.0, 30.0), Vector3(-9, 0.8, 19))
