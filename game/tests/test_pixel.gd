extends "res://tests/test.gd"
## O estilo em pixels (3D em 50%): com --fotos, cada lugar antes (sem o traco) e depois.


func run() -> void:
	Music.scale_3d = Music.PIXELS
	Music._apply_video()
	check(get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_NEAREST and Music._ink.visible, "em 50% o pixel e nitido e tem traco")
	var spots := {"praca": [Vector3(0, 0, 4), 13.0], "praia": [Vector3(1.5, 0, 33), 13.0], "pier": [world.shore._pier * Vector3(0, 0.6, 9), 13.0], "noite": [Vector3(0, 0, 4), 21.5]}
	for name: String in spots:
		DayNight.hour = spots[name][1]
		var p: Vector3 = spots[name][0]
		await put(Vector3(p.x, maxf(p.y, world.height(p.x, p.z) + 0.05), p.z))
		await wait(0.6)
		for on: bool in [false, true]:
			Music._ink.visible = on
			await photo("%s_%s" % [name, "depois" if on else "antes"])
	var t: Transform3D = world.houses.at["marina"].translated(Houses.AWAY)
	await world.houses._travel(t * Vector3(0, 0.05, -0.8), t.basis * Vector3.FORWARD, "marina")
	await wait(0.6)
	await photo("sala_depois")
	Music.scale_3d = 0
	Music._apply_video()
	check(not Music._ink.visible and get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "nas outras resolucoes nao")
	Music.scale_3d = Music.PIXELS
	Music._apply_video()
