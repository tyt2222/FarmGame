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
	Music.open_menu(false)
