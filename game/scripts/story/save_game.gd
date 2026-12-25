class_name SaveGame
extends RefCounted
## O jogo salvo: em que ponto da historia esta, dia e hora, onde o jogador parou, onde ficou o barco dele, o que ele carrega (Bag) e
## com quem conversou (Chat) e o conserto do barco (Refit) e os moveis dele (Furniture) e o mapa (Chart).
## Grava sozinho a cada passo da historia, de tempos em tempos e ao sair (world.gd). O visual do personagem tem o proprio arquivo.

const FILE := "user://saltwick.json"

static var on := true          # os testes desligam
static var data := {}
static var away := false       # no mundo de um amigo (Net): nada vai para o arquivo
static var _read := false


static func read() -> void:
	if _read or not on:
		return
	_read = true
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if not saved is Dictionary:
		return
	data = saved
	Story.step = data.get("passo", Story.step)
	if not Story.step in Story.STEPS:
		Story.step = Story.STEPS[0]
	DayNight.day = int(data.get("dia", 0))
	DayNight.hour = float(data.get("hora", 9.0))
	Bag.restore(data.get("mochila", {}))
	if Story.step == Story.FREE and not data.get("mochila", {}).has("ferramentas"):      # save de quando todos ja tinham a vara
		Bag.tools = ["vara"]
	Chat.restore(data.get("conversas", {}))
	if Story.step == Story.FREE and not data.get("conversas", {}).has("aula"):      # e de antes do favor do Jonah
		Chat.paid = true
	Refit.restore(data.get("reforma", {}))
	Furniture.restore(data.get("moveis", {}))
	Chart.restore(data.get("mapa", {}))
	Quests.restore(data.get("missoes", {}))
	Errands.restore(data.get("favores", {}))


static func store(world: Node) -> void:
	if not on or world.menu != null:
		return
	var at: Vector3 = world.last_position
	data = {"versao": 1, "passo": Story.step, "dia": DayNight.day, "hora": DayNight.hour, "lugar": [at.x, at.z, at.y], "mochila": Bag.store(), "conversas": Chat.store(), "reforma": Refit.store(), "moveis": Furniture.store(), "mapa": Chart.store(), "missoes": Quests.store(), "favores": Errands.store()}
	if Story.step == Story.FREE:
		var s: Trawler = world.ship
		data.barco = [s.position.x, s.position.z, s.rotation.y, s.moored]
		data.a_bordo = world.on_ship
	if away:       # o que se pescou na visita vem junto para casa; o resto do mundo dele fica como estava
		var home: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
		if home is Dictionary:
			home.mochila = Bag.store()
			home.reforma = Refit.store()
			home.moveis = Furniture.store()
			home.mapa = Chart.store()      # a ilha dele e igual
			_write(home)
		return
	_write(data)


static func _write(all: Dictionary) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(all, "\t"))


static func spot(otherwise: Vector3) -> Vector3:
	var p: Array = data.get("lugar", [])
	return Vector3(p[0], p[2] if p.size() > 2 else 0.0, p[1]) if p.size() >= 2 else otherwise


## Onde ficou a traineira: {pos, yaw, moored}, ou vazio se nunca saiu do pier.
static func ship() -> Dictionary:
	var b: Array = data.get("barco", [])
	return {"pos": Vector2(b[0], b[1]), "yaw": float(b[2]), "moored": bool(b[3])} if b.size() == 4 else {}


## Jogo novo: esquece tudo, menos o visual do personagem.
static func wipe() -> void:
	data = {}
	Bag.restore({})
	Chat.restore({})
	Quests.restore({})
	Refit.restore({})
	Furniture.restore({})
	Chart.restore({})
	if on and FileAccess.file_exists(FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Story.step = Story.STEPS[0]
	DayNight.day = 0
	DayNight.hour = 9.0
