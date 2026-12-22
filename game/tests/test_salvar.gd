extends "res://tests/test.gd"
## Sair do jogo e voltar: o personagem aparece em cima do piso em que parou, e nao enterrado debaixo dele.


func run() -> void:
	var pier := Vector3(1.19, 0, 51.31)
	await _back("pier", pier + Vector3.UP * 0.7)
	await _back("pier, com um save antigo", pier + Vector3.UP * 0.7, true)
	var b: Bridge = world.shore.bridge
	await _back("ponte", Vector3(b.at.origin.x, b.deck(b.at.origin.x, b.at.origin.z) + 0.1, b.at.origin.z))
	await _back("varanda", world.houses.at["barlow"] * Vector3(1.0, 0.3, 0.8))
	SaveGame.wipe()
	SaveGame.on = false


func _back(what: String, at: Vector3, old := false) -> void:
	await put(at)
	await wait(0.6)
	var was: Vector3 = player.global_position
	SaveGame.on = true
	SaveGame.store(world)
	if old:      # antes a altura nao ia para o arquivo
		SaveGame.data.lugar.resize(2)
		var f := FileAccess.open(SaveGame.FILE, FileAccess.WRITE)
		f.store_string(JSON.stringify(SaveGame.data))
		f.close()
	SaveGame.on = false       # ao fechar a cena o jogo grava de novo
	world.get_script().last_position = Vector3(0, 0, 4)
	get_tree().reload_current_scene()
	SaveGame.data = {}
	SaveGame._read = false
	SaveGame.on = true
	await wait(0.1)
	await until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.get("player") != null)
	world = get_tree().current_scene
	player = world.player
	await wait(0.6)
	SaveGame.on = false
	check(player.global_position.distance_to(was) < 0.15 and player.is_on_floor(), "volta em cima: %s (%.2f, antes %.2f)" % [what, player.global_position.y, was.y])
