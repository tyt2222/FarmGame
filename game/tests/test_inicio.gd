extends "res://tests/test.gd"
## Menu principal, comecar o jogo, correr pela ilha, barra, mochila e menu do Esc.


func _init() -> void:
	skip_menu = false


func run() -> void:
	check(world.menu != null, "o menu principal abre")
	check(DayNight.hour == 9.0, "no menu a hora nao anda")
	await press("ui_down")
	await press("ui_down")
	await photo("0_titulo")
	await press("ui_accept")
	check(Net.panel.open() and get_tree().paused, "a placa AMIGOS abre o painel")
	await photo("0_amigos")
	Music.open_friends(false)
	await press("ui_up")
	await press("ui_accept")
	check(await until(func() -> bool: return world.started and world.menu == null, 12.0), "Jogar leva para a ilha")
	var from: Vector3 = player.position
	hold("cima")
	await wait(1.0)
	hold("cima", false)
	check(player.position.distance_to(from) > 1.5, "W anda")
	await wait(0.5)
	await key(KEY_TAB)
	check(world.backpack.open, "TAB abre a mochila")
	await key(KEY_TAB)
	check(not world.backpack.open, "TAB fecha a mochila")
	await key(KEY_3)
	check(world.hotbar.picked == 2, "3 escolhe o terceiro espaco da barra")
	check(world.hint.get_theme_font("font").get_font_name() == "Baloo 2", "a letra do jogo e a Baloo 2 (%s)" % world.hint.get_theme_font("font").get_font_name())
	await photo("a_jogo")
	Music.open_menu(true)
	await photo("b_menu")
	check(Music._stuck.visible, "o menu tem o botao de quem ficou preso")
	Music.open_menu(false)
	await _stuck()


## Preso no leme, no mar, e depois dentro de uma casa: volta para a entrada do pier, com a traineira na vaga, e anda.
func _stuck() -> void:
	load("res://scripts/story/story.gd").step = "livre"
	world.story._lock_ship(false)
	world.skipper.take_helm()
	world.ship.position = Vector3(20, 0, 95)
	await wait(0.3)
	for where: String in ["no mar", "numa casa"]:
		if where == "numa casa":
			world.houses.inside = "marina"
			await put(world.houses._rooms["marina"].global_transform * Vector3(0, 0.1, -1.0))
		var was: int = world.get_instance_id()
		Music.open_menu(true)
		Music._stuck.pressed.emit()
		await until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.get_instance_id() != was and get_tree().current_scene.get("player") != null, 20.0)
		world = get_tree().current_scene
		player = world.player
		await wait(0.6)
		var gate: Vector3 = world.shore._pier * Vector3(0, 0, -6.0)
		check(not get_tree().paused and player.global_position.distance_to(gate) < 1.0 and world.houses.inside == "", "preso %s: volta para a entrada do pier" % where)
		check(world.ship.moored and not world.ship.steering and Vector2(world.ship.position.x, world.ship.position.z).distance_to(world.skipper.berth.pos) < 0.5, "com a traineira na vaga")
		var from: Vector3 = player.global_position
		hold("cima")
		await wait(1.0)
		hold("cima", false)
		check(player.global_position.distance_to(from) > 1.5, "e anda")
