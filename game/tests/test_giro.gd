extends "res://tests/test.gd"
## Girar a camera nao muda a chuva, o fogo nem a fumaca: eles ficam no lugar deles no mundo. giro/fogo: so as fotos da forja; giro/gotas: so as da chuva parada;
## giro/mar: a chuva vista do barco, em roda; giro/buraco: respingos em rosa, para ver se falta algum pedaco do chao.


func run() -> void:
	if "mar" in args:
		Weather.forced = 1.0
		DayNight.hour = 23.3
		await put(world.ship.to_global(Vector3(0, 0.6, -1.75)))
		world.camera.distance = 17.0
		await wait(4.5)
		check(world.sea.material.render_priority < 0, "o mar e desenhado antes da chuva")
		for row in 2:
			for k in 4:
				world.camera.yaw = k * 45.0 + row * 180.0 + 10.0
				await wait(0.5)
				await photo("%s_%d" % ["costas" if row else "frente", k])
		Weather.forced = -1.0
		return
	if "buraco" in args:
		await _holes()
		return
	if "gotas" in args:
		Weather.forced = 1.0
		DayNight.hour = 11.0
		player.visible = true
		await wait(5.0)
		check(true, "fotos das gotas")
		Engine.time_scale = 0.002
		for steep in 2:
			for k in 2:
				world.camera.yaw = k * 40.0
				world.camera.pitch = 75.0 if steep else 32.0
				world.camera.distance = 5.0
				world.camera._yaw_now = world.camera.yaw
				world.camera._pitch_now = world.camera.pitch
				world.camera._distance_now = 5.0
				await photo("%s_%d" % ["cima" if steep else "lado", k])
		Engine.time_scale = 1.0
		Weather.forced = -1.0
		return
	if "fogo" in args:
		check(true, "fotos da forja")
		await _forge()
		return
	DayNight.hour = 11.0
	Weather.forced = 1.0
	await wait(5.0)
	var sky: Weather = world.weather
	var at: Vector3 = sky._drops.global_position
	var map: Vector3 = sky._heights.global_position
	var still := true
	for k in 24:
		world.camera.yaw += 60.0
		world.camera.pitch = 32.0 if k % 2 else 78.0
		await wait(0.08)
		still = still and sky._drops.global_position.distance_to(at) < 0.05 and sky._heights.global_position == map
	check(still, "girar a camera nao mexe na chuva")
	world.camera.pitch = 40.0
	for k in 4:
		world.camera.yaw = k * 90.0
		await wait(0.6)
		await photo("chuva_%d" % k)
	Weather.forced = 0.0
	DayNight.hour = 13.0
	await wait(5.0)
	var plume: MeshInstance3D
	for m: MeshInstance3D in world.houses.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		if mat and mat.shader and mat.shader.resource_path.ends_with("smoke.gdshader"):
			plume = m
			break
	check(plume != null, "achou uma chamine")
	Engine.time_scale = 0.01      # tudo quase parado: so a camera muda
	await _around("fumaca", plume.global_position + Vector3.UP * 2.0, 11.0, 4.0)
	await _around("alto", plume.global_position + Vector3.UP * 2.0, 5.0, 12.0)
	await _forge()
	Engine.time_scale = 1.0
	Weather.forced = -1.0


func _forge() -> void:
	var mid: Vector3 = world.houses.at["otto"] * Ambience.FORGE + Vector3.UP * 0.35
	for k in 4:
		var way: Vector3 = (world.houses.at["otto"] as Transform3D).basis * Vector3(sin(k * 0.45 - 0.3), 0.55, cos(k * 0.45 - 0.3))
		await photo("forja_%d" % k, mid + way * 1.9, mid)


func _around(what: String, mid: Vector3, far: float, up: float) -> void:
	for k in 4:
		var turn := k * PI * 0.25
		await photo("%s_%d" % [what, k], mid + Vector3(sin(turn) * far, up, cos(turn) * far), mid)


func _holes() -> void:
	Weather.forced = 1.0
	DayNight.hour = 11.0
	var sky: Weather = world.weather
	var dot_ := BoxMesh.new()
	dot_.size = Vector3.ONE * 0.22
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color.MAGENTA
	pink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_.material = pink
	sky._splash.draw_pass_1 = dot_
	sky._splash.amount = 16000
	sky._splash.lifetime = 1.6
	sky._drops.draw_pass_1 = null
	world.camera.distance = 22.0
	world.camera.pitch = 32.0
	check(true, "fotos dos respingos")
	var spots := {"praca": Vector3(1, 1, 6), "pier": Vector3(1.2, 1, 50), "norte": Vector3(-14, 1.5, -12)}
	await wait(3.5)
	for name: String in spots:
		await put(spots[name])
		for k in 4:
			world.camera.yaw = k * 90.0 + 20.0
			await wait(1.8 if k == 0 else 0.7)
			await photo("%s_%d" % [name, k])
	Weather.forced = -1.0
