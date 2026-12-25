extends "res://tests/test.gd"
## Entra no farol, sobe a escada inteira, desce pelo alcapao e sai.


func run() -> void:
	var f = world.lighthouse
	await put(f.at * Vector3(0, f.Z0 + 0.1, f.R0 + 0.6))
	check(await until(func() -> bool: return f.hint == "E  entrar", 1.0), "dica de entrar")
	await press("acenar")
	check(await until(func() -> bool: return f.inside and not f.moving), "entrou")
	var top := func() -> bool: return not f.inside
	for i in range(1, int(f.HI / f.RISE) + 2):
		if top.call() or f.moving:
			break
		await walk(f._room.transform * (f._step(i, 1.6)[0] as Vector3), func() -> bool: return f.moving, 1.5)
	check(await until(func() -> bool: return top.call() and not f.moving, 3.0), "subiu ate a sala da lente")
	check(await until(func() -> bool: return f.hint == "E  descer", 1.0), "dica do alcapao")
	check(not f._roof.visible, "na sala da lente o telhado some")
	await photo("sala")
	for side: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]:
		await put(f.at * (side * 2.1 + Vector3(0, f.ZT + 0.05, 0)))
		check(f._roof.visible and player.global_position.y > f.at.origin.y + f.ZT - 0.3, "na varanda a ponta do farol aparece")
		await photo("varanda_%d_%d" % [side.x, side.z])
	await put(f.at * (f.HATCH + Vector3(0, 0.05, 0)))
	check(not f._roof.visible and await until(func() -> bool: return f.hint == "E  descer", 1.0), "e some ao voltar para dentro")
	await press("acenar")
	check(await until(func() -> bool: return f.inside and not f.moving), "desceu")
	await put(f._room.transform * Vector3(0, 0.05, f.RI - 0.7))
	check(await until(func() -> bool: return f.hint == "E  sair", 1.0), "dica de sair")
	await press("acenar")
	check(await until(func() -> bool: return not f.inside and not f.moving), "saiu")
	for i in 60:   # apertar E sem parar, entrando e saindo
		await press("acenar")
	check(await until(func() -> bool: return not f.moving and not player.rooted, 4.0), "apertar E sem parar nao trava")
