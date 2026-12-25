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
	_parts()
	_broken()
	_visit()
	SaveGame.wipe()
	SaveGame.on = false


func _again() -> void:
	SaveGame.data = {}
	SaveGame._read = false
	SaveGame.read()


## Tudo o que se guarda volta igual, e comecar de novo limpa tudo.
func _parts() -> void:
	SaveGame.on = true
	SaveGame.wipe()
	var clean := JSON.stringify(SaveGame._mine())
	Story.step = "livre"
	Bag.coins = 77
	Bag.tools = ["vara"]
	Chat.bonds = {"Rook": 9.0}
	Refit.done = {"casco": true}
	Quests.taken = ["Rook"]
	Chart.mark = Vector2(3, 4)
	Errands.asked = [Errands.ALL.keys()[0]]
	Errands.done = [Errands.ALL.keys()[1]]
	HeartScenes.later = {"Rook": 1}
	var was := JSON.stringify(JSON.parse_string(JSON.stringify(SaveGame._mine())))
	SaveGame.store(world)
	SaveGame._restore({})
	_again()
	check(JSON.stringify(JSON.parse_string(JSON.stringify(SaveGame._mine()))) == was, "cada parte volta como foi salva")
	SaveGame.wipe()
	check(JSON.stringify(SaveGame._mine()) == clean and Errands.done.is_empty() and HeartScenes.later.is_empty(), "comecar de novo limpa todas as partes, com os favores")
	check(not FileAccess.file_exists(SaveGame.FILE) and not FileAccess.file_exists(SaveGame.BACKUP), "e apaga os arquivos")


## Um arquivo pela metade nao zera o jogo.
func _broken() -> void:
	Story.step = "livre"
	Bag.coins = 40
	SaveGame.store(world)
	Bag.coins = 50
	SaveGame.store(world)
	var f := FileAccess.open(SaveGame.FILE, FileAccess.WRITE)
	f.store_string("{\"versao\": 2, \"mochi")
	f.close()
	Bag.coins = 0
	_again()
	check(Bag.coins == 40 and Story.step == "livre", "com o save estragado, abre a gravacao anterior (%d moedas)" % Bag.coins)
	check(FileAccess.file_exists(SaveGame.BROKEN), "e guarda o estragado")
	SaveGame.store(world)
	check(SaveGame._open(SaveGame.FILE).get("mochila", {}).get("moedas") == 40.0, "e volta a gravar")
	DirAccess.remove_absolute(SaveGame.BROKEN)
	f = FileAccess.open(SaveGame.FILE, FileAccess.WRITE)      # de antes das ferramentas e do favor do Jonah
	f.store_string(JSON.stringify({"versao": 1, "passo": "livre", "mochila": {"moedas": 5}}))
	f.close()
	_again()
	check(Bag.tools == ["vara"] and Chat.paid and Bag.coins == 5, "um save antigo ganha o que faltava")


## Fechar o jogo no mundo de um amigo: o que se ganhou la vem junto; o dia e o lugar de casa ficam.
func _visit() -> void:
	SaveGame.wipe()
	Story.step = "livre"
	DayNight.day = 3
	SaveGame.store(world)
	SaveGame.away = true
	DayNight.day = 20
	Bag.coins = 12
	Chat.bonds = {"Rook": 5.0}
	Errands.done = [Errands.ALL.keys()[0]]
	SaveGame.store(world)
	SaveGame.away = false
	Chat.bonds = {}
	Errands.done = []
	_again()
	check(DayNight.day == 3 and Bag.coins == 12, "da visita vem a mochila, e o dia de casa fica")
	check(Chat.bonds.get("Rook", 0.0) == 5.0 and Errands.done.size() == 1, "e vem tambem a amizade e os favores")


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
