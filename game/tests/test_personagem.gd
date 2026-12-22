extends "res://tests/test.gd"
## Tela de personagem: abre com C, veste todos os visuais prontos e volta para a ilha com o visual salvo.


func run() -> void:
	await press("personalizar")
	check(await until(func() -> bool: return get_tree().current_scene and "hero" in get_tree().current_scene), "C abre a tela de personagem")
	var demo = get_tree().current_scene
	var id: int = demo.get_instance_id()
	await wait(0.3)
	var looks: Dictionary = load("res://scripts/character/presets.gd").ALL
	for name: String in looks:
		demo._load_config(looks[name])
		await wait(0.05)
	var missing := []
	for i in Residents.ALL.size():
		demo._show_resident(i)
		await wait(0.05)
		var who: Dictionary = Residents.ALL.values()[i]
		if i in [3, 13]:
			world = demo
			await photo("tela_%02d" % i)
		if demo.hero.parts.size() != who.parts.size():
			missing.append(Residents.ALL.keys()[i])
	check(Residents.ALL.size() == 20 and missing.is_empty(), "os 20 moradores aparecem com todas as pecas %s" % [missing])
	var last: Dictionary = CharacterPresets.fit(demo.hero.get_config())
	demo._play()
	check(await until(func() -> bool: return get_tree().current_scene and get_tree().current_scene.get_instance_id() != id and get_tree().current_scene.get("player") != null), "Jogar volta para a ilha")
	world = get_tree().current_scene
	check(JSON.stringify(world.player.look.get_config()) == JSON.stringify(last), "o visual salvo aparece na ilha, com o corpo do jogador")
