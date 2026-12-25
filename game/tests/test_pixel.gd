extends "res://tests/test.gd"
## Os filtros da imagem (Filters): trocar com F9, resolucao e traco de cada um. Com --fotos, os mesmos lugares em todos eles;
## pixel/Aquarela: so um.


func run() -> void:
	Music.filter = "Pixel"
	Music._apply_video()
	check(get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_NEAREST and Music._ink.visible, "Pixel: 3D em 50%, nitido e com traco")
	var seen := ["Pixel"]
	for i in Filters.ALL.size():
		await key(KEY_F9)
		seen.append(Music.filter)
	check(seen[0] == seen[-1] and seen.size() == Filters.ALL.size() + 1, "F9 passa por todos: %s" % ", ".join(seen))
	Music.filter = "Nenhum"
	Music._apply_video()
	check(not Music._ink.visible and not Music._filters._sheet.visible and get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "Nenhum: imagem limpa")
	world.villagers.process_mode = PROCESS_MODE_DISABLED
	var spots := {"a_praca": [Vector3(0, 0, 4), 13.0], "b_praia": [Vector3(1.5, 0, 33), 17.6], "c_noite": [Vector3(0, 0, 4), 21.5]}
	for name: String in spots:
		DayNight.hour = spots[name][1]
		var p: Vector3 = spots[name][0]
		await put(Vector3(p.x, maxf(p.y, world.height(p.x, p.z) + 0.05), p.z))
		await wait(1.0)
		await _each(name)
	var t: Transform3D = world.houses.at["toby"].translated(Houses.AWAY)
	await world.houses._travel(world.houses._rooms["toby"].global_transform * Vector3(0, 0.05, -1.4), t.basis * Vector3.FORWARD, "toby")
	await wait(1.0)
	await _each("d_sala")
	Music.filter = Filters.START
	Music._apply_video()


func _each(name: String) -> void:
	for f: String in Filters.ALL:
		if args.is_empty() or args[0] == f:
			Music.filter = f
			Music._apply_video()
			await wait(0.4)
			await photo("%s_%d" % [name, Filters.ALL.keys().find(f)])
