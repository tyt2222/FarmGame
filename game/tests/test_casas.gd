extends "res://tests/test.gd"
## Entra e sai de todas as casas; onde ha segundo andar, sobe e desce a escada. Argumentos: so estas casas.


func run() -> void:
	var h = world.houses
	for name: String in Homes.ALL:
		if not args.is_empty() and not name in args:
			continue
		var t: Transform3D = h.at[name]
		var door: Array = h.doors[name]
		if Homes.ALL[name].get("kind", "") == "ground":   # chega andando pelo caminho e pelos degraus
			await put(t * Vector3(0, 0.3, 3.4))
			check(await walk(t * Vector3(0, 0, -0.9)), name + ": da para andar ate a porta")
		else:
			await put(t * Vector3(0, 0.1, -0.7))
		check(await until(func() -> bool: return h.hint == "E  entrar", 1.0), name + ": dica de entrar")
		await press("acenar")
		await wait(0.2)
		check(not (door[0].transform as Transform3D).is_equal_approx(door[1]), name + ": a porta abre")
		check(await until(func() -> bool: return h.inside == name and not h.moving), name + ": entrou")
		if Homes.ALL[name].has("attic"):
			await _stairs(h, name)
		var inner: Array = h.inner_doors[name]
		var shut := func() -> bool: return (inner[0].transform as Transform3D).is_equal_approx(inner[1])
		check(await until(shut, 2.0), name + ": a porta de dentro fecha")
		var room: Transform3D = h.rooms[name].global_transform
		await walk(room * Vector3(0, 0, -0.6))
		check(await until(func() -> bool: return h.hint == "E  sair", 1.0), name + ": dica de sair")
		await press("acenar")
		await wait(0.12)
		check(not shut.call(), name + ": a porta de dentro abre")
		await photo(name + "_de_fora", room * Vector3(1.8, 3.2, 4.0), room * Vector3(0, 0.8, -0.6))
		await photo(name + "_saindo", room * Vector3(1.5, 1.9, -3.6), room * Vector3(-0.1, 0.9, 0))
		check(await until(func() -> bool: return h.inside == "" and not h.moving), name + ": saiu")
		check(await until(func() -> bool: return (door[0].transform as Transform3D).is_equal_approx(door[1]), 2.0), name + ": a porta fecha")
		await _mash(h, name)


func _stairs(h, name: String) -> void:
	var up: String = name + h.UPSTAIRS
	var room: Transform3D = h.rooms[name].global_transform
	var arrived := func() -> bool: return h.inside == up
	# da porta ao pe da escada, que desce para +X
	var top: Vector3 = Homes.ALL[name].ramp[0]
	var foot: float = top.x + Homes.ALL[name].ramp[1]
	for p: Vector3 in [Vector3(0.6, 0, -2.5), Vector3(foot + 0.45, 0, top.z + 0.9), Vector3(foot + 0.45, 0, top.z)]:
		await walk(room * p)
	await walk(room * top, arrived)
	check(await until(func() -> bool: return arrived.call() and not h.moving), name + ": subiu a escada")
	var attic: Transform3D = h.rooms[up].global_transform
	var start: Vector3 = Homes.ALL[name].attic.ramp[0]
	check(player.global_position.distance_to(attic * (Homes.ALL[name].attic.arrive[0] as Vector3)) < 0.6, name + ": esta no piso de cima")
	await wait(0.5)   # a tela termina de clarear
	await photo(name + "_vao", attic * Vector3(-3.6, 4.6, -1.6), attic * Vector3(-0.2, -0.4, -3.8))
	await photo(name + "_vao_topo", attic * Vector3(-0.4, 5.0, -3.0), attic * Vector3(-0.2, -0.4, -3.8))
	await walk(attic * (start + Vector3(0.7, 0, 0)))
	await photo(name + "_descendo", attic * Vector3(-3.0, 3.4, -2.0), attic * Vector3(-0.5, 0, -3.8))
	await walk(attic * (start + Vector3(2.0, 0, 0)), func() -> bool: return h.inside == name)
	check(await until(func() -> bool: return h.inside == name and not h.moving), name + ": desceu a escada")
	for p: Vector3 in [Vector3(foot + 0.45, 0, top.z), Vector3(foot + 0.45, 0, top.z + 0.9), Vector3(0.6, 0, -2.5)]:
		await walk(room * p)


## Apertar E sem parar, entrando e saindo: ninguem pode ficar preso.
func _mash(h, name: String) -> void:
	for i in 60:
		await press("acenar")
	check(await until(func() -> bool: return not h.moving and not player.rooted, 4.0), name + ": apertar E sem parar nao trava")
	await wait(1.0)
	if h.inside != "":
		await press("acenar")
		await until(func() -> bool: return h.inside == "" and not h.moving)
		await wait(0.8)
