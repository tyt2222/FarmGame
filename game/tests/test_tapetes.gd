extends "res://tests/test.gd"
## Pacote de tapetes (Rugs): todos montam. Com --fotos, o mostruario num chao liso, de cima e de perto.


func run() -> void:
	DayNight.hour = 13.0
	world.villagers.process_mode = PROCESS_MODE_DISABLED
	var base := Vector3(0, 60, 0)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_.mesh = plane
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.70, 0.62, 0.53)
	wood.roughness = 1.0
	wood.metallic_specular = 0.0
	floor_.material_override = wood
	floor_.position = base
	world.add_child(floor_)
	var where := {}
	var all := Rugs.names()
	for i in all.size():
		var rug := Rugs.make(all[i])
		check(rug != null, all[i])
		where[all[i]] = base + Vector3((i % 4 - 1.5) * 2.75, 0.002, (i / 4 - 1) * 2.15)
		rug.position = where[all[i]]
		world.add_child(rug)
		var tag := Label3D.new()
		tag.text = all[i]
		tag.font_size = 44
		tag.pixel_size = 0.004
		tag.outline_size = 12
		tag.position = where[all[i]] + Vector3(0, 0.03, 0.95)
		tag.rotation.x = -PI / 2
		world.add_child(tag)
	await photo("todos", base + Vector3(0, 8.6, 5.0), base + Vector3(0, 0, 0.12), 38.0)
	for n: String in ["persa", "ovelha", "alvo", "nuvem", "uva", "listrado", "losangos", "trancado", "medalhao"]:
		await photo("perto_" + n, where[n] + Vector3(0.35, 1.05, 1.45), where[n] + Vector3(0, 0, 0.08), 52.0)
