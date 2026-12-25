extends "res://tests/test.gd"
## Tempestade: so no alto-mar, com vagas enormes, raios e a agua que salta. tempestade/fotos: so as fotos; tempestade/casco: o costado de perto, navegando.

const FAR_OUT := Vector3(0, 0, 150)


func run() -> void:
	var sky: Weather = world.weather
	DayNight.hour = 13.0
	if args.is_empty():
		check(range(0, 3).all(func(d: int) -> bool: return Weather.storm_plan(d).is_empty()), "sem tempestade no comeco da historia")
		var days := range(3, 103).filter(func(d: int) -> bool: return not Weather.storm_plan(d).is_empty())
		check(days.size() > 12 and days.size() < 40, "ela vem em alguns dias (%d de 100)" % days.size())
		var calm := _range(FAR_OUT)
		key(KEY_F6)
		await wait(8.0)
		check(sky.storm > 0.99, "F6 chama a tempestade")
		check(sky.gale == 0.0 and sky.rain == 0.0 and world.lightning.blasts.is_empty(), "na ilha o tempo segue bom")
		var rough := _range(FAR_OUT)
		check(rough > 3.0 and rough > calm * 1.8, "as vagas crescem la fora (%.1f m, antes %.1f)" % [rough, calm])
		check(absf(world.sea.swell(0, 60, world.sea.open(0, 60))) < 0.5, "e nao perto da ilha")
	else:
		Weather.storm_forced = 1.0
	world.ship.moor({})
	world.ship.position = FAR_OUT
	await wait(0.2)
	await put(world.ship.to_global(Vector3(0, 0.6, -1.4)))
	await wait(7.0)
	if "casco" in args:
		world.camera.distance = 8.5
		world.camera.pitch = 38.0
		world.ship.steering = true
		world.ship.steer(Vector2(0.35, -1.0))
		await wait(3.0)
		for k in 4:
			world.camera.yaw = k * 90.0 + 20.0
			await wait(0.5)
			await photo("casco_%d" % k)
		var ahead: Vector3 = -world.camera.global_basis.z
		world.camera.distance = 15.0
		world.lightning.strike(Vector2(world.ship.position.x, world.ship.position.z) + Vector2(ahead.x, ahead.z).normalized() * 10.0)
		for k in 4:
			await wait(0.5)
			await photo("raio_%d" % k)
		var deck: GPUParticles3D = sky._decks[world.ship.get_instance_id()]
		check(deck.get_parent() == world.ship and deck.local_coords, "os respingos do conves andam com o barco")
		Weather.storm_forced = -1.0
		return
	if not "fotos" in args:
		check(sky.gale > 0.99 and sky.rain > 0.99, "no alto-mar ela pega o barco")
		var most := 0.0
		for i in 200:
			await get_tree().physics_frame
			most = maxf(most, maxf(absf(world.ship.rotation.x), absf(world.ship.rotation.z)))
		check(most > 0.10 and most < 0.7, "o barco joga nas vagas (%.0f graus)" % rad_to_deg(most))
		check(world.ship.aboard(player.global_position), "e ninguem cai do conves")
		check(await until(func() -> bool: return not world.lightning.blasts.is_empty(), 60.0), "de vez em quando cai um raio")
		var b: Dictionary = world.lightning.blasts[-1]
		check((b.at as Vector2).distance_to(Vector2(world.ship.position.x, world.ship.position.z)) > 7.0, "longe do barco")
	world.camera.distance = 16.0
	world.camera.pitch = 36.0
	for when: Array in [["dia", 13.0], ["noite", 23.0]]:
		DayNight.hour = when[1]
		world.camera.yaw = 30.0
		await wait(1.2)
		await photo(when[0] + "_a")
		var ahead: Vector3 = -world.camera.global_basis.z
		var to := Vector2(world.ship.position.x, world.ship.position.z) + Vector2(ahead.x, ahead.z).normalized() * 10.0
		world.lightning.strike(to)
		await photo(when[0] + "_b_raio")
		for shot in 3:
			await wait(0.28 + 0.2 * shot)
			await photo(when[0] + "_%s" % ["c", "d", "e"][shot])
	if not "fotos" in args:
		world.ship.position = Vector3(3.25, 0, 57.65)
		await put(Vector3(0, 1, 8))
		await wait(6.0)
		check(sky.gale == 0.0 and sky.rain < 0.02, "de volta a ilha, tempo bom")
	Weather.storm_forced = -1.0


## Da cava a crista, em volta de um ponto.
func _range(p: Vector3) -> float:
	var low := INF
	var top := -INF
	for x in 30:
		for z in 30:
			var h: float = world.sea.level(p.x + x * 2.0 - 30.0, p.z + z * 2.0 - 10.0)
			low = minf(low, h)
			top = maxf(top, h)
	return top - low
