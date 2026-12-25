class_name SaveGame
extends RefCounted
## O jogo salvo: em que ponto da historia esta, dia e hora, onde o jogador parou, onde ficou o barco dele, o que ele carrega (Bag) e
## com quem conversou (Chat) e o conserto do barco (Refit) e os moveis dele (Furniture) e o mapa (Chart).
## Sistema novo que guarda alguma coisa: store() e restore() estaticos nele e uma linha em parts(). Salvar, abrir, comecar de novo e
## visitar um amigo passam todos por essa lista.
## Grava sozinho a cada passo da historia, de tempos em tempos e ao sair (world.gd). O visual do personagem tem o proprio arquivo.

const FILE := "user://saltwick.json"
const BACKUP := "user://saltwick.anterior.json"      # a gravacao de antes, para quando a ultima nao abre
const BROKEN := "user://saltwick.quebrado.json"      # a que nao abriu, guardada
const VERSION := 2

static var on := true          # os testes desligam
static var data := {}
static var away := false       # no mundo de um amigo (Net): nada vai para o arquivo
static var _read := false


## Chave no arquivo -> quem guarda. A ordem importa: os moveis dependem do conserto.
static func parts() -> Dictionary:
	return {"mochila": Bag, "conversas": Chat, "reforma": Refit, "moveis": Furniture, "mapa": Chart, "missoes": Quests, "favores": Errands}


static func read() -> void:
	if _read or not on:
		return
	_read = true
	var saved := _load()
	if saved.is_empty():
		return
	data = _upgrade(saved)
	Story.step = data.get("passo", Story.step)
	if not Story.step in Story.STEPS:
		Story.step = Story.STEPS[0]
	DayNight.day = int(data.get("dia", 0))
	DayNight.hour = float(data.get("hora", 9.0))
	_restore(data)


static func store(world: Node) -> void:
	if not on or world.menu != null:
		return
	var at: Vector3 = world.last_position
	data = {"versao": VERSION, "passo": Story.step, "dia": DayNight.day, "hora": DayNight.hour, "lugar": [at.x, at.z, at.y]}
	data.merge(_mine())
	if Story.step == Story.FREE:
		var s: Trawler = world.ship
		data.barco = [s.position.x, s.position.z, s.rotation.y, s.moored]
		data.a_bordo = world.on_ship
	if away:       # o que se ganhou na visita vem junto para casa; o dia, a hora e os lugares do mundo dele ficam como estavam
		var home := _load()
		if not home.is_empty():
			home = _upgrade(home)
			home.merge(_mine(), true)
			_write(home)
		return
	_write(data)


static func _mine() -> Dictionary:
	var out := {}
	var all := parts()
	for key: String in all:
		out[key] = all[key].store()
	return out


static func _restore(from: Dictionary) -> void:
	var all := parts()
	for key: String in all:
		var part: Variant = from.get(key, {})
		all[key].restore(part if part is Dictionary else {})


## Saves antigos ganham o que faltava. Um passo por versao, do mais velho ao mais novo.
static func _upgrade(from: Dictionary) -> Dictionary:
	if int(from.get("versao", 1)) < 2:
		if from.get("passo", "") == Story.FREE:
			var bag: Dictionary = from.get_or_add("mochila", {})
			if not bag.has("ferramentas"):      # de quando todos ja tinham a vara
				bag.ferramentas = ["vara"]
			var talks: Dictionary = from.get_or_add("conversas", {})
			if not talks.has("aula"):           # de antes do favor do Jonah
				talks.aula = true
		from.versao = 2
	return from


static func _open(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()      # e nao parse_string, que reclama no registro
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary else {}


## O arquivo ou, se ele nao abre, a gravacao anterior. O estragado vai para o lado em vez de ser perdido.
static func _load() -> Dictionary:
	var found := _open(FILE)
	if not found.is_empty():
		return found
	if FileAccess.file_exists(FILE):
		DirAccess.rename_absolute(FILE, BROKEN)
		push_warning("O save nao abriu: usando a gravacao anterior.")
	return _open(BACKUP)


## Escreve ao lado e so entao troca: se o computador desligar no meio, a gravacao de antes continua inteira.
static func _write(all: Dictionary) -> void:
	var fresh := FILE + ".novo"
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if not f:
		return
	var fine := f.store_string(JSON.stringify(all, "\t"))
	f.close()
	if not fine:
		return
	if FileAccess.file_exists(FILE):
		DirAccess.rename_absolute(FILE, BACKUP)
	DirAccess.rename_absolute(fresh, FILE)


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
	_restore({})
	HeartScenes.later = {}
	for path: String in [FILE, BACKUP]:
		if on and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Story.step = Story.STEPS[0]
	DayNight.day = 0
	DayNight.hour = 9.0
