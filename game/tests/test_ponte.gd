extends "res://tests/test.gd"
## Atravessa a ponte do farol a pe, ida e volta, confere que o barco passa por baixo do meio e onde ficou cada caixa de correio.


func run() -> void:
	var b = world.shore.bridge
	var near := b.at * Vector3(-b.LONG * 0.5 - 0.8, 0, 0) as Vector3
	var far := b.at * Vector3(b.LONG * 0.5 + 0.8, 0, 0) as Vector3
	await put(near + Vector3.UP * 0.4)
	check(await walk(b.at * Vector3.ZERO, Callable(), 8.0), "andou ate o meio da ponte")
	check(player.global_position.y > b.at.origin.y + b.HIGH - 0.2, "esta em cima dela (%.2f m)" % player.global_position.y)
	await photo("ponte")
	await walk(b.at * Vector3(0, 0, 3.0), Callable(), 1.5)
	check(player.global_position.y > b.at.origin.y + b.HIGH - 0.3, "o corrimao segura")
	check(await walk(far, Callable(), 8.0), "chegou na ilhota")
	check(await walk(near, Callable(), 12.0), "voltou")
	var boat = world.boat
	var yaw: float = b.at.basis.get_euler().y
	var stuck := func(x: float) -> String:   # de um lado ao outro, atravessado em relacao a ponte
		for i in 25:
			var p: Vector3 = b.at * Vector3(x, 0, -2.6 + i * 5.2 / 24.0)
			var hit: float = world.shore.hull_hit(Vector2(p.x, p.z), yaw)
			if hit > 0.0 or not boat._floats(p, yaw):
				return "a %.1f m do meio: batida %.2f, fundo %.2f" % [-2.6 + i * 5.2 / 24.0, hit, world.height(p.x, p.z)]
		return ""
	check(stuck.call(0.0) == "", "o barco passa por baixo do meio " + stuck.call(0.0))
	check(stuck.call(3.6) != "", "e nao passa entre as estacas")
	# de verdade: poe o barco de um lado, embarca e rema ate o outro
	var from: Vector3 = b.at * Vector3(0.6, 0, -2.6)
	boat.position = Vector3(from.x, boat.position.y, from.z)
	boat.rotation.y = yaw   # proa (+Z) para o outro lado
	boat.held = false
	player.boat = boat
	player.look.reparent(boat)
	player.look.transform = boat.seat_transform(player.look)
	boat.board(player.look)
	player.busy = false
	var side := func() -> float: return (b.at.affine_inverse() * boat.global_position).z
	hold("cima")
	await until(func() -> bool: return absf(side.call()) < 0.4, 8.0)
	var bones: Skeleton3D = player.look.skeleton
	var head: float = (bones.global_transform * bones.get_bone_global_pose(bones.find_bone("head")).origin).y + 0.38   # ate o alto do cabelo
	var beam: float = (b.at * Vector3(0, b.HIGH - 0.26, 0)).y
	check(head < beam, "a cabeca passa: %.2f m embaixo de vigas a %.2f m" % [head, beam])
	await photo("por_baixo", b.at * Vector3(4.5, 2.2, 8.0), b.at * Vector3(0, 0.8, 0), 50.0)
	check(await until(func() -> bool: return side.call() > 2.4, 10.0), "remou por baixo da ponte (%.1f m)" % side.call())
	hold("cima", false)
	check(world.mail.at.size() == world.houses.HOMES.size(), "uma caixa por casa")
	for name: String in world.mail.at:
		var o: Vector3 = world.mail.at[name].origin
		var p := Vector2(o.x, o.z)
		check(o.y > 0.1 and world._path(o.x, o.z) < 0.6 and (name == "toby" or not world.houses.covers(p, 0.0)) and not world.market.covers(p, 0.0) and not world.shipyard.covers(p),
				"caixa de %s em (%.1f, %.1f): chao %.2f, caminho %.2f" % [name, p.x, p.y, o.y, world._path(o.x, o.z)])
