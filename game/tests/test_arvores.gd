extends "res://tests/test.gd"
## Arvores da ilha (Flora.TREES): cada uma longe da trilha e dos predios, e o tronco segura quem anda. Com --fotos, cada uma no lugar dela, de longe
## e do alto. "arvores/especies": as quatro especies (com o pinheiro, guardado para depois) numa praia aberta, de perto, por baixo e a versao de longe.


func run() -> void:
	if not args.is_empty() and args[0] == "especies":
		await _kinds()
		return
	for i in Flora.TREES.size():
		var d: Array = Flora.TREES[i]
		var p: Vector2 = d[0]
		var free := 99.0
		for r: float in [0.0, 0.6, 1.2, 1.8, 2.4]:
			for k in 16:
				var q := p + Vector2.from_angle(k * TAU / 16.0) * r
				if world.flora.keep_out.call(q) or (r < 1.3 and world.flora.trail.call(q.x, q.y) > 0.05):
					free = minf(free, r)
		check(free > 2.4, "%s %d em %s: livre em volta (%.1f)" % [d[1], i, p, free])
		var y: float = world.height(p.x, p.y)
		await photo("%02d_%s_a" % [i, d[1]], Vector3(p.x - 4.0, y + 6.5, p.y + 8.5), Vector3(p.x, y + 1.7, p.y), 45.0)
	var t: Vector2 = Flora.TREES[4][0]
	await put(Vector3(t.x, world.height(t.x, t.y + 2.0) + 0.1, t.y + 2.0))
	await walk(Vector3(t.x, 0, t.y - 2.0), Callable(), 2.0)
	check(Vector2(player.position.x, player.position.z).distance_to(t) > 0.45, "o tronco segura quem anda")
	await photo("ilha_norte", Vector3(1, 24, -52), Vector3(1, 0, -16), 50.0)
	await photo("ilha_sul", Vector3(-2, 26, 46), Vector3(1, 0, 6), 50.0)


func _kinds() -> void:
	var model: Node3D = load("res://assets/trees.glb").instantiate()
	var out_ := Vector2.from_angle(deg_to_rad(19.0))
	var spot: Vector2 = out_ * (world.shore.beach(out_) - 6.5)
	var at := Vector3(spot.x, world.height(spot.x, spot.y), spot.y)
	var b := Basis(Vector3.UP, atan2(-out_.x, -out_.y))      # +Z para dentro da ilha, de onde se fotografa
	await put(at + b * Vector3(1.5, 0.2, 1.6))
	for kind: String in ["amendoeira", "flamboyant", "mangueira", "pinheiro"]:
		var m := MeshInstance3D.new()
		m.mesh = (model.find_child(kind) as MeshInstance3D).mesh
		m.material_override = world.flora._material("arvore_" + kind, 0.14, 1.0)
		m.position = at
		world.add_child(m)
		check(m.mesh.get_aabb().size.y > 3.0, "%s existe" % kind)
		await photo(kind + "_a", at + b * Vector3(-3.4, 2.7, 9.0), at + Vector3.UP * 2.45, 40.0)
		await photo(kind + "_b", at + b * Vector3(-7.0, 7.5, 7.5), at + Vector3.UP * 1.9, 38.0)
		await photo(kind + "_c", at + b * Vector3(-1.6, 1.3, 3.6), at + Vector3.UP * 2.7, 50.0)
		m.mesh = (model.find_child(kind + "_longe") as MeshInstance3D).mesh
		await photo(kind + "_d", at + b * Vector3(-7.0, 7.5, 7.5), at + Vector3.UP * 1.9, 38.0)
		m.queue_free()
	model.free()
