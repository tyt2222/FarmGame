extends "res://tests/test.gd"
## Embarca no pier, desce, embarca de novo e rema.


func run() -> void:
	var b = world.boat
	await put(world.shore._pier * Vector3(0.7, 0.6, 4.1))
	check(not b.visible and world.hint.text != "F  entrar no barco", "guardado, o barco a remo nao aparece")
	world.use_rowboat(true)
	await put(b.side_point(world._boarding_side()) + Vector3.UP * 0.1)
	check(world.hint.text == "F  entrar no barco", "dica de embarcar")
	await _board()
	if check_spot():
		await press("barco")
		check(await until(func() -> bool: return player.boat == null and not player.busy, 10.0), "desceu")
		await _board()
	var from: Vector3 = b.position
	hold("cima")
	await wait(6.0)
	hold("cima", false)
	check(b.position.distance_to(from) > 3.0, "remou %.1f m" % b.position.distance_to(from))
	await photo("barco")
	var t := Transform3D(player.look.global_basis.orthonormalized(), player.look.global_position)
	await photo("remo", t * Vector3(0.9, 1.3, 1.3), t * Vector3(0, 0.75, 0.2), 40.0)
	await photo("remo_2", t * Vector3(-1.0, 1.2, 1.1), t * Vector3(0, 0.75, 0.2), 40.0)


func _board() -> void:
	await press("barco")
	check(await until(func() -> bool: return player.boat != null and not player.busy, 10.0), "embarcou")
	await wait(0.5)


func check_spot() -> bool:
	check(not world._spot.is_empty(), "da para descer onde o barco fica")
	return not world._spot.is_empty()
