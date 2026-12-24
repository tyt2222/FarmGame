extends "res://tests/test.gd"
## A primeira vez: Jogar abre a criacao de personagem, o Pronto mostra a carta e dela se vai para a ilha. Depois, Jogar vai direto,
## a carta volta pelo menu do Esc e os atalhos dela funcionam.


func _init() -> void:
	skip_menu = false


func run() -> void:
	var letter: GDScript = load("res://scripts/ui/letter.gd")
	if FileAccess.file_exists(letter.FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(letter.FILE))
	letter.fresh = true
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
	await wait(0.6)
	var page: Array = maker.get_children().filter(func(n: Node) -> bool: return n is Letter)
	check(page.size() == 1 and letter.fresh, "o Pronto mostra a carta")
	await photo("b_carta")
	await key(KEY_ENTER)
	check(await until(func() -> bool: return get_tree().current_scene and get_tree().current_scene.get("player") != null, 20.0), "da carta se vai para a ilha")
	world = get_tree().current_scene
	player = world.player
	check(world.menu == null and not letter.fresh and FileAccess.file_exists(letter.FILE), "e ela nao aparece mais sozinha")
	check(JSON.stringify(player.look.get_config()) == look, "com o personagem criado")
	await wait(0.5)
	Music.open_menu(true)
	await photo("c_menu")
	var again := Letter.new()
	Music.add_child(again)
	await wait(0.6)
	check(get_tree().paused, "a carta aberta pelo menu nao solta o jogo")
	await key(KEY_ESCAPE)
	await wait(0.1)
	check(not is_instance_valid(again) and Music.busy(), "Esc fecha a carta e volta para o menu")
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
