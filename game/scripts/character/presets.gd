class_name CharacterPresets
## Visuais prontos. Serve de exemplo do formato aceito por ModularCharacter.apply_config().

const ALL := {
	"Campo": {
		"parts": {"cabelo": {"id": "rabo_baixo"}, "cima": {"id": "gola_botao"}, "baixo": {"id": "jeans"}, "pes": {"id": "botas", "colors": ["#7a5a44", "#4c4a50", "#dfe6ea"]}},
		"colors": {"pele": "#f2bd94", "cabelo": "#a8502a", "olhos": "#7a4a30"},
		"face": {"eyes": "redondo", "brows": "normal", "mouth": "neutro", "marks": "sardas"}},
	"Trilha": {
		"parts": {"cabelo": {"id": "longo"}, "cima": {"id": "regata_lisa"}, "baixo": {"id": "short"}, "cintura": {"id": "cinto", "colors": ["#35406a", "#e0b04a"]}, "pes": {"id": "botas"}},
		"colors": {"pele": "#f4c3a0", "cabelo": "#b8924e", "olhos": "#4c9a78"},
		"face": {"eyes": "cilios", "brows": "normal", "mouth": "sorriso", "marks": "nenhuma"},
		"shape": {"feminino": 0.8}},
	"Explorador": {
		"parts": {"cabelo": {"id": "calvo"}, "barba": {"id": "bigode"}, "chapeu": {"id": "safari"}, "cima": {"id": "explorador"},
			"baixo": {"id": "calca", "colors": ["#a5653a"]}, "cintura": {"id": "cinto_corda"}, "pes": {"id": "botas"}, "pescoco": {"id": "bandana"}},
		"colors": {"pele": "#f0b98e", "cabelo": "#ece8e2", "olhos": "#5a6f86"},
		"face": {"eyes": "gentil", "brows": "grossa", "mouth": "neutro", "marks": "rugas"},
		"shape": {"robusto": 0.45}},
	"Vovó": {
		"parts": {"cabelo": {"id": "coque"}, "chapeu": {"id": "lenco"}, "cima": {"id": "blusa"}, "baixo": {"id": "saia_avental"},
			"pes": {"id": "tamancos"}, "pescoco": {"id": "laco"}},
		"colors": {"pele": "#f6cfae", "cabelo": "#f3dc9a", "olhos": "#6b8fb0"},
		"face": {"eyes": "gentil", "brows": "fina", "mouth": "sorriso", "marks": "corado"},
		"shape": {"feminino": 0.8, "robusto": 0.55, "altura": 0.95}},
	"Mecânica": {
		"parts": {"cabelo": {"id": "rabo_de_cavalo"}, "cima": {"id": "camiseta"}, "baixo": {"id": "macacao"}, "pes": {"id": "botas", "colors": ["#70433c", "#4c2c2a", "#c98f6a"]}},
		"colors": {"pele": "#f7c8a0", "cabelo": "#d9672c", "olhos": "#5f9a4c"},
		"face": {"eyes": "redondo", "brows": "normal", "mouth": "ladino", "marks": "sardas"},
		"shape": {"feminino": 0.6}},
	"Praiana": {
		"parts": {"cabelo": {"id": "longo"}, "cima": {"id": "faixa"}, "baixo": {"id": "saia_floral"}, "pes": {"id": "sandalias"}},
		"colors": {"pele": "#eeb892", "cabelo": "#a585cf", "olhos": "#4c8fb8"},
		"face": {"eyes": "cilios", "brows": "fina", "mouth": "batom", "marks": "corado"},
		"shape": {"feminino": 1.0, "altura": 1.03}},
	"Aventureiro": {
		"parts": {"cabelo": {"id": "liso"}, "cima": {"id": "sueter"}, "baixo": {"id": "bermuda"}, "pes": {"id": "tenis"}, "costas": {"id": "mochila"}, "cintura": {"id": "cinto"}},
		"colors": {"pele": "#a8683f", "cabelo": "#3a2723", "olhos": "#6b4526"},
		"face": {"eyes": "redondo", "brows": "grossa", "mouth": "aberto", "marks": "nenhuma"}},
	"Estudante": {
		"parts": {"cabelo": {"id": "chanel"}, "rosto": {"id": "oculos"}, "cima": {"id": "regata"}, "baixo": {"id": "saia_pregas"}, "pes": {"id": "tenis", "colors": ["#3f5b86"]}, "pescoco": {"id": "cachecol"}},
		"colors": {"pele": "#f3cdb0", "cabelo": "#34324a", "olhos": "#7a5a9c"},
		"face": {"eyes": "pontinho", "brows": "preocupada", "mouth": "surpreso", "marks": "corado"},
		"shape": {"feminino": 0.7, "altura": 0.92}},
}

const SKIN := ["#f9dcc4", "#f2c39b", "#e0a478", "#c58454", "#9a5f3b", "#6e4029"]
const HAIR := ["#2e2430", "#5a3524", "#8a4b2a", "#d9672c", "#f0cf7a", "#ece8e2", "#a585cf", "#4f9fb5", "#d97a94"]
const EYES := ["#5f9a4c", "#4c8fb8", "#6b4526", "#7a5a9c", "#b8863a", "#5a6f86"]
const CLOTH := ["#f4efe4", "#c94f43", "#e2a24c", "#5b8fcf", "#4e8a52", "#7d5a9c", "#8a5a3a", "#4f8a8b", "#d97a94", "#3d4258"]


static func random() -> Dictionary:
	var parts := {}
	var chance := {"cabelo": 1.0, "cima": 1.0, "baixo": 1.0, "pes": 1.0, "chapeu": 0.4, "barba": 0.2, "rosto": 0.2, "pescoco": 0.35, "cintura": 0.2, "costas": 0.2}
	for slot: String in chance:
		if randf() < chance[slot]:
			var id: String = ModularCharacter.options(slot).pick_random()
			var cols := []
			for c in ModularCharacter.item_info(slot, id).colors:
				cols.append(CLOTH.pick_random() if id != "saia_floral" else c)
			parts[slot] = {"id": id, "colors": cols}
	var face := {}
	for s in ModularCharacter.FACE_SLOTS:
		face[s] = ModularCharacter.options(s).pick_random()
	return {"parts": parts, "face": face,
		"colors": {"pele": SKIN.pick_random(), "cabelo": HAIR.pick_random(), "olhos": EYES.pick_random()},
		"shape": {"feminino": randf(), "robusto": randf() * randf(), "altura": randf_range(0.9, 1.08), "cabeca": randf_range(0.95, 1.08)}}


const CHOSEN := "user://carta_lida"      # existe depois que o primeiro personagem foi criado (o nome e de quando havia uma carta)
static var _fresh := not FileAccess.file_exists(CHOSEN)


## Primeira vez neste computador: ainda nao criou o personagem.
static func fresh() -> bool:
	return _fresh


static func keep() -> void:
	_fresh = false
	var f := FileAccess.open(CHOSEN, FileAccess.WRITE)
	if f:
		f.store_string("1")


## O corpo do jogador: altura no maximo, sem robustez e cabeca no meio. So a forma feminina ou masculina se escolhe.
static func fit(cfg: Dictionary) -> Dictionary:
	var out := cfg.duplicate(true)
	var shape: Dictionary = out.get("shape", {})
	shape.merge({"altura": 1.12, "robusto": 0.0, "cabeca": 1.025}, true)
	out["shape"] = shape
	return out
