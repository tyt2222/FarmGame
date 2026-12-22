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
	var last: Dictionary = demo.hero.get_config()
	demo._play()
	check(await until(func() -> bool: return get_tree().current_scene and get_tree().current_scene.get_instance_id() != id and get_tree().current_scene.get("player") != null), "Jogar volta para a ilha")
	world = get_tree().current_scene
	check(JSON.stringify(world.player.look.get_config()) == JSON.stringify(last), "o visual salvo aparece na ilha")
