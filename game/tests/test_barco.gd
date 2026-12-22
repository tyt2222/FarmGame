extends "res://tests/test.gd"
## Embarca no pier, desce, embarca de novo e rema.


func run() -> void:
	var b = world.boat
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


func _board() -> void:
	await press("barco")
	check(await until(func() -> bool: return player.boat != null and not player.busy, 10.0), "embarcou")
	await wait(0.5)


func check_spot() -> bool:
	check(not world._spot.is_empty(), "da para descer onde o barco fica")
	return not world._spot.is_empty()
