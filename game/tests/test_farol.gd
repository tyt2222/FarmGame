extends "res://tests/test.gd"
## Entra no farol, sobe a escada inteira, desce pelo alcapao e sai.


func run() -> void:
	var f = world.lighthouse
	await put(f.at * Vector3(0, f.Z0 + 0.1, f.R0 + 0.6))
	check(await until(func() -> bool: return f.hint == "E  entrar", 1.0), "dica de entrar")
	await press("acenar")
	check(await until(func() -> bool: return f.inside and not f._busy), "entrou")
	var top := func() -> bool: return not f.inside
	for i in range(1, int(f.HI / f.RISE) + 2):
		if top.call() or f._busy:
			break
		await walk(f._room.transform * (f._step(i, 1.6)[0] as Vector3), func() -> bool: return f._busy, 1.5)
	check(await until(func() -> bool: return top.call() and not f._busy, 3.0), "subiu ate a sala da lente")
	check(await until(func() -> bool: return f.hint == "E  descer", 1.0), "dica do alcapao")
	await press("acenar")
	check(await until(func() -> bool: return f.inside and not f._busy), "desceu")
	await put(f._room.transform * Vector3(0, 0.05, f.RI - 0.7))
	check(await until(func() -> bool: return f.hint == "E  sair", 1.0), "dica de sair")
	await press("acenar")
	check(await until(func() -> bool: return not f.inside and not f._busy), "saiu")
	for i in 60:   # apertar E sem parar, entrando e saindo
		await press("acenar")
	check(await until(func() -> bool: return not f._busy and not player.rooted, 4.0), "apertar E sem parar nao trava")
