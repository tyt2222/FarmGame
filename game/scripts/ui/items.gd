class_name Items
extends RefCounted
## O catalogo de tudo o que se carrega. Coisa nova: uma entrada em ALL. Os peixes e os raros vem de Fish, com o tipo "peixe".

## type: "recurso", "missao" ou "ferramenta". counted: a etiqueta diz quantos mesmo com um so.
## icon: a peca de salvage.glb e a textura dela (sem tex, a sucata), a largura do quadro (m), o meio e de que lado se olha; a vara nao
## tem: muda com as partes (Backpack._shoot_rod).
const ALL := {
	"vara": {"name": "Vara", "type": "ferramenta"},
	"gancho": {"name": "Gancho", "type": "ferramenta", "icon": {"model": Hook.MODEL, "wide": 0.44, "mid": Vector3(0, -0.13, 0), "from": Vector3(0.5, 0.35, 1.0)}},
	"madeira": {"name": "Madeira", "type": "recurso", "counted": true, "icon": {"model": "feixe", "wide": 0.80, "mid": Vector3(0, 0.02, 0), "from": Vector3(0.8, 0.7, 1.0)}},
	"ursinho": {"name": "Capitão Pompom", "type": "missao", "icon": {"model": "ursinho", "tex": "pelucia", "wide": 0.32, "mid": Vector3(0, 0.145, 0), "from": Vector3(0.45, 0.3, 1.0)}},
}

static var icons := {}                 # id daqui, de Fish ou de Furniture -> textura (Backpack, Decorate)


## Todos os ids, menos os raros.
static func ids() -> Array:
	return ALL.keys() + Fish.ALL.map(func(f: Dictionary) -> String: return f.id)


## Os dados do item, com id e type; vazio se nao existe.
static func get_info(id: String) -> Dictionary:
	var out: Dictionary = ALL.get(id, {}).duplicate()
	if out.is_empty():
		out = Fish.info(id).duplicate()
		if not out.is_empty():
			out.type = "peixe"
	else:
		out.id = id
	return out


static func exists(id: String) -> bool:
	return ALL.has(id) or is_fish(id)


static func is_fish(id: String) -> bool:
	return not Fish.info(id).is_empty()


## Recurso ou coisa de missao: na mochila so tem a conta.
static func is_stuff(id: String) -> bool:
	return ALL.has(id) and ALL[id].type != "ferramenta"


static func name_of(id: String) -> String:
	return str(ALL[id].name if ALL.has(id) else Fish.info(id).get("name", ""))
