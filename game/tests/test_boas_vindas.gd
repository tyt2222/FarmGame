extends "res://tests/test.gd"
## A primeira vez: Jogar abre a criacao de personagem e o Pronto leva para a ilha. Depois, Jogar vai direto.


func _init() -> void:
	skip_menu = false


func run() -> void:
	var file := ProjectSettings.globalize_path(CharacterPresets.CHOSEN)
	if FileAccess.file_exists(CharacterPresets.CHOSEN):
		DirAccess.remove_absolute(file)
	CharacterPresets._fresh = true
	await press("ui_down")
	await press("ui_accept")
	check(await until(func() -> bool: return get_tree().current_scene and "hero" in get_tree().current_scene, 20.0), "na primeira vez Jogar abre a criacao de personagem")
	var maker = get_tree().current_scene
	await wait(0.4)
	world = maker
	await photo("a_criar")
	maker._load_config(CharacterPresets.ALL["Praiana"])
	var look := JSON.stringify(CharacterPresets.fit(maker.hero.get_config()))
	(maker.find_child("Pronto", true, false) as Button).pressed.emit()
	await wait(0.3)
	check(Loading.visible, "a tela de carregar cobre a troca")
	await photo("b_carregando")
	check(await until(func() -> bool: return get_tree().current_scene and get_tree().current_scene.get("player") != null, 20.0), "o Pronto leva para a ilha")
	world = get_tree().current_scene
	player = world.player
	check(world.menu == null and not CharacterPresets.fresh() and FileAccess.file_exists(CharacterPresets.CHOSEN), "e a criacao nao aparece mais sozinha")
	check(JSON.stringify(player.look.get_config()) == look, "com o personagem criado")
	check(await until(func() -> bool: return not Loading.visible, 3.0) and not get_tree().paused, "a tela de carregar sai e o jogo anda")
	Music.open_menu(true)
	await photo("c_menu")
	Music.open_menu(false)
	var coins: int = Bag.coins
	var hour: float = DayNight.hour
	await key(KEY_F7)
	check(Bag.coins == coins + 500, "F7 da 500 moedas")
	await key(KEY_F4)
	check(DayNight.hour > hour + 0.9, "F4 passa 1 hora")
	await key(KEY_F6)
	check(world.weather.storm_forced == 1.0, "F6 chama a tempestade")
	await key(KEY_F5)
	check(world.weather.forced == 1.0, "F5 faz chover")
