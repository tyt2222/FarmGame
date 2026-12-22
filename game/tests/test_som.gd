extends "res://tests/test.gd"
## Som do lugar: vento e grilos la fora, tudo abafado dentro de casa, fogo e conversa na taverna.


func run() -> void:
	var a: Ambience = world.ambience
	var bus := AudioServer.get_bus_index(Ambience.OUTSIDE)
	check(world.sea_sound.bus == Ambience.OUTSIDE, "o mar toca pelo canal de fora")
	DayNight.hour = 12.0
	await wait(2.0)
	check(a.level.vento > 0.2 and a.level.grilos < 0.01, "de dia ha vento e nenhum grilo")
	check(AudioServer.get_bus_volume_db(bus) > -0.1, "ao ar livre nada fica abafado")
	DayNight.hour = 22.0
	await wait(2.0)
	check(a.level.grilos > 0.9 and a._players.grilos.playing, "a noite cantam os grilos")
	# a noite de mais movimento da semana
	DayNight.hour = 19.7
	var guests := 0
	var best := DayNight.day
	var full := []
	for d in range(DayNight.day, DayNight.day + 7):
		DayNight.day = d
		await wait(0.3)
		full.append(a.company())
		if full[-1] > guests:
			guests = full[-1]
			best = d
	print("taverna por noite: ", full)
	DayNight.day = best
	await wait(0.3)
	check(guests > 1, "a taverna tem gente a noite (%d)" % guests)
	for name: String in Ambience.HEARTHS:
		var room: Node3D = world.houses._rooms[name]
		var size: Vector3 = Houses.HOMES[name].room
		var q: Vector3 = Ambience.HEARTHS[name][0]
		check(absf(q.x) < size.x and q.z < 0.0 and q.z > -size.y, "o fogo de %s fica dentro da sala" % name)
		world.houses.inside = name
		put(room.transform * Vector3(0, 0.05, -0.8))
		await wait(0.1)
		check(a.goal.fogo > 0.05, "ouve-se o fogo em %s" % name)
	world.houses.inside = "jo"
	put((world.houses._rooms["jo"] as Node3D).transform * Vector3(0, 0.05, -0.8))
	await wait(2.0)
	check(a.level.murmurio > 0.2 and a._players.murmurio.playing, "na taverna cheia ha conversa")
	check(AudioServer.get_bus_volume_db(bus) < -6.0 and a._filter.cutoff_hz < 700.0, "dentro o som de fora fica abafado")
	world.houses.inside = "marina"
	await wait(2.5)
	check(a.level.murmurio < 0.01 and a.level.chaleira > 0.0, "na Marina ha chaleira e nenhuma conversa")
	world.houses.inside = ""
	await wait(1.0)
	check(AudioServer.get_bus_volume_db(bus) > -0.1, "ao sair volta o som aberto")
