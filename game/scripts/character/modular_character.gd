class_name ModularCharacter
extends Node3D
## Personagem modular. Uso:
##   var p := ModularCharacter.new()
##   add_child(p)
##   p.apply_config({"parts": {"cabelo": {"id": "longo"}}, "colors": {"pele": "#f0c09a"}})
##   p.equip("cima", "camiseta", ["#ffffff"])
##   p.play("andar")
## O visual inteiro cabe em um Dictionary (get_config/apply_config), pronto para salvar em JSON.

const RENAMED := {"cachos": "coque", "trancas": "tranca", "semi_preso": "tranca", "espetado": "curto", "baguncado": "curto"}   ## pecas que sairam: saves antigos usam a nova
const LIBRARY := "res://assets/character_library.glb"
const TEX := "res://assets/textures/%s.png"
const SLOTS: PackedStringArray = ["cabelo", "chapeu", "barba", "rosto", "pescoco", "cima", "baixo", "cintura", "pes", "costas"]
const FACE_SLOTS: PackedStringArray = ["eyes", "brows", "mouth", "marks"]
const FACE_TEX := {"eyes": "face_eyes", "brows": "face_brows", "mouth": "face_mouths", "marks": "face_marks"}
const SHAPES: PackedStringArray = ["feminino", "robusto"]

static var _items := {}       # "slot/id" -> entrada do catalogo
static var _by_slot := {}     # slot -> Array de ids
static var _faces := {}       # eyes/brows/mouth/marks -> Array de nomes
static var _meshes := {}      # "slot__id" -> {mesh, skin}

const SLEEVELESS := ["regata", "regata_lisa", "faixa"]  # sem manga, a alca de mochila e macacao desce ate a pele
const TUCKED := ["macacao", "saia_avental", "saia_floral", "saia_pregas"]  # a blusa entra por dentro destas pecas
const ONCE := ["levantar", "pescar_lancar", "pescar_fisgar", "pescar_triste"]  # tocam uma vez e param no fim
var skeleton: Skeleton3D
var anim: AnimationPlayer
var parts := {}               # slot -> {"id": String, "colors": Array}
var colors := {"pele": "#f2c39b", "cabelo": "#8a4b2a", "olhos": "#5c8a4a"}
var face := {"eyes": "redondo", "brows": "normal", "mouth": "sorriso", "marks": "nenhuma"}
var shape := {"feminino": 0.0, "robusto": 0.0, "altura": 1.0, "cabeca": 1.0}

var _nodes := {}              # slot (ou corpo/cabeca) -> MeshInstance3D
var _face_mat: ShaderMaterial
var _blink_t := 2.0
var _anim := "parado"         # nome pedido em play(), sem o sufixo masculino


static func _load_static() -> void:
	if not _items.is_empty():
		return
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))
	for it: Dictionary in cat["items"]:
		_items[it.slot + "/" + it.id] = it
		_by_slot.get_or_add(it.slot, []).append(it.id)
	_faces = JSON.parse_string(FileAccess.get_file_as_string("res://assets/faces.json"))


## Ids disponiveis em um slot de peca ou de rosto.
static func options(slot: String) -> Array:
	_load_static()
	return _faces[slot] if _faces.has(slot) else _by_slot.get(slot, [])


static func item_info(slot: String, id: String) -> Dictionary:
	_load_static()
	return _items.get(slot + "/" + id, {})


func _ready() -> void:
	_load_static()
	var lib: Node3D = load(LIBRARY).instantiate()
	add_child(lib)
	skeleton = lib.find_children("*", "Skeleton3D", true, false)[0]
	anim = lib.find_children("*", "AnimationPlayer", true, false)[0]
	for m: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		if not _meshes.has(str(m.name)):
			_meshes[str(m.name)] = {"mesh": m.mesh, "skin": m.skin}
		m.get_parent().remove_child(m)
		m.queue_free()
	for a in anim.get_animation_list():
		anim.get_animation(a).loop_mode = Animation.LOOP_NONE if a.begins_with("embarcar") or a in ONCE else Animation.LOOP_LINEAR
	anim.playback_default_blend_time = 0.35
	_add_hair_physics()
	var arms := WideArms.new()
	arms.look = self
	skeleton.add_child(arms)
	skeleton.add_child(HalfShoulder.new(), false, Node.INTERNAL_MODE_BACK)
	_nodes["corpo"] = _spawn("base__corpo")
	_nodes["cabeca"] = _spawn(_head_key())
	_blink_t = randf_range(1.0, 4.0)
	_rebuild()
	play("parado")


func _process(delta: float) -> void:
	_blink_t -= delta
	if _face_mat:
		_face_mat.set_shader_parameter("blink", 1.0 if _blink_t < 0.0 else 0.0)
	if _blink_t < -0.11:
		_blink_t = randf_range(1.8, 5.0)


## fade: tempo de mistura com a animacao anterior; negativo = o de costume.
func play(anim_name: String, speed := 1.0, fade := -1.0) -> void:
	_anim = anim_name
	var clip := anim_name
	if float(shape.feminino) < 0.5 and anim.has_animation(anim_name + "_m"):
		clip += "_m"
	# entre uma passada e outra, continua do mesmo ponto do ciclo para as pernas nao pularem
	var from := str(anim.current_animation)
	var phase := -1.0
	if from != clip and _is_gait(from) and _is_gait(clip):
		phase = anim.current_animation_position / anim.current_animation_length
	# gestos levam mais tempo para entrar e sair; entre passadas a troca e curta
	var blend := 0.45
	if _is_gesture(from) or _is_gesture(clip):
		blend = 0.6
	elif _is_gait(from) and _is_gait(clip):
		blend = 0.3
	if fade >= 0.0:
		blend = fade
	anim.play(clip, blend, speed, speed < 0.0)
	if phase >= 0.0:
		anim.seek(phase * anim.current_animation_length)


func _is_gesture(clip: String) -> bool:
	return clip == "acenar" or clip == "maos_na_cintura"


func _is_gait(clip: String) -> bool:
	return clip.begins_with("andar") or clip.begins_with("correr")


## Troca a peca de um slot. id vazio = remove. Sem cores, usa as padrao da peca.
func equip(slot: String, id: String, item_colors: Array = []) -> void:
	if id.is_empty():
		parts.erase(slot)
	elif item_info(slot, id).is_empty():
		push_warning("Peca inexistente: %s/%s" % [slot, id])
		return
	else:
		var c: Array = item_info(slot, id).colors.duplicate()
		for i in mini(c.size(), item_colors.size()):
			c[i] = item_colors[i]
		parts[slot] = {"id": id, "colors": c}
	if is_node_ready():
		_rebuild_slot(slot)
		_update_shared()


func set_part_color(slot: String, index: int, color: Color) -> void:
	if parts.has(slot):
		parts[slot].colors[index] = "#" + color.to_html(false)
		_apply_materials(_nodes[slot], parts[slot].colors)


## channel: pele, cabelo ou olhos
func set_color(channel: String, color: Color) -> void:
	colors[channel] = "#" + color.to_html(false)
	_rebuild()


## slot: eyes, brows, mouth ou marks
func set_face(slot: String, id: String) -> void:
	face[slot] = id
	_update_face()


## Falando: abre a boca por um instante, sem mudar o rosto escolhido.
func speak(open: bool) -> void:
	var opts: Array = _faces.mouth
	_face_mat.set_shader_parameter("mouth", Vector2(maxi(0, opts.find("aberto" if open else face.mouth)), opts.size()))


## key: feminino, robusto (0..1), altura, cabeca (multiplicador)
func set_shape(key: String, value: float) -> void:
	shape[key] = value
	if key == "feminino" and anim:
		_update_head()
		play(_anim)
	_update_shared()


func get_config() -> Dictionary:
	return {"parts": parts.duplicate(true), "colors": colors.duplicate(), "face": face.duplicate(), "shape": shape.duplicate()}


func apply_config(cfg: Dictionary) -> void:
	parts = {}
	colors.merge(cfg.get("colors", {}), true)
	face.merge(cfg.get("face", {}), true)
	shape = {"feminino": 0.0, "robusto": 0.0, "altura": 1.0, "cabeca": 1.0}
	shape.merge(cfg.get("shape", {}), true)
	var wanted: Dictionary = cfg.get("parts", {})
	for slot: String in wanted:
		var id: String = RENAMED.get(wanted[slot].id, wanted[slot].id)
		var info := item_info(slot, id)
		if info.is_empty():
			continue
		var c: Array = info.colors.duplicate()
		var given: Array = wanted[slot].get("colors", [])
		for i in mini(c.size(), given.size()):
			c[i] = given[i]
		parts[slot] = {"id": id, "colors": c}
	if is_node_ready():
		_rebuild()


# ------------------------------------------------------------------ interno
func _spawn(key: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = key
	m.mesh = _meshes[key].mesh
	m.skin = _meshes[key].skin
	skeleton.add_child(m)
	m.skeleton = NodePath("..")
	return m


func _head_key() -> String:
	return "base__cabeca_f" if float(shape.feminino) >= 0.5 else "base__cabeca"


## Cabeca masculina e feminina sao malhas diferentes: troca quando o controle passa da metade.
func _update_head() -> void:
	if _nodes["cabeca"].mesh == _meshes[_head_key()].mesh:
		return
	_nodes["cabeca"].queue_free()
	_nodes["cabeca"] = _spawn(_head_key())
	_apply_materials(_nodes["cabeca"], [])
	_update_face()


func _rebuild() -> void:
	_update_head()
	for slot in SLOTS:
		_rebuild_slot(slot)
	_apply_materials(_nodes["corpo"], [])
	_apply_materials(_nodes["cabeca"], [])
	_update_face()
	_update_shared()


func _rebuild_slot(slot: String) -> void:
	if _nodes.has(slot):
		_nodes[slot].queue_free()
		_nodes.erase(slot)
	if parts.has(slot):
		_nodes[slot] = _spawn("%s__%s" % [slot, parts[slot].id])
		_apply_materials(_nodes[slot], parts[slot].colors)


## O nome do material no Blender diz o canal de cor e a textura: "t0.denim", "hair.hair", "skin", "face".
func _apply_materials(node: MeshInstance3D, item_colors: Array) -> void:
	for i in node.mesh.get_surface_count():
		var bits := node.mesh.surface_get_material(i).resource_name.split(".")
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/face.gdshader" if bits[0] == "face" else "res://shaders/part.gdshader")
		var c := Color.WHITE
		match bits[0]:
			"skin", "face": c = Color(colors.pele)
			"hair": c = Color(colors.cabelo)
			_: c = Color(item_colors[int(bits[0].substr(1))])
		mat.set_shader_parameter("tint", c)
		if bits.size() > 1:
			mat.set_shader_parameter("albedo_tex", load(TEX % bits[1]))
		if bits[0] == "face":
			_face_mat = mat
		node.set_surface_override_material(i, mat)


func _update_face() -> void:
	if not _face_mat:
		return
	for s in FACE_SLOTS:
		var opts: Array = _faces[s]
		_face_mat.set_shader_parameter(s + "_tex", load(TEX % FACE_TEX[s]))
		_face_mat.set_shader_parameter(s, Vector2(maxi(0, opts.find(face[s])), opts.size()))
	_face_mat.set_shader_parameter("eye_color", Color(colors.olhos))
	_face_mat.set_shader_parameter("brow_color", Color(colors.cabelo))


func _update_shared() -> void:
	var mask := 0
	var flatten := false
	for slot: String in parts:
		var info := item_info(slot, parts[slot].id)
		mask |= int(info.hide)
		flatten = flatten or info.get("flattens_hair", false)
	for n: MeshInstance3D in _nodes.values():
		for i in n.get_surface_override_material_count():
			n.get_surface_override_material(i).set_shader_parameter("hide_mask", mask)
		for s in SHAPES:
			_blend(n, s, shape[s])
		_blend(n, "sob_chapeu", 1.0 if flatten else 0.0)
		_blend(n, "sobre_pele", 0.0 if parts.has("cima") and not parts.cima.id in SLEEVELESS else 1.0)
		for key: String in ["por_dentro", "sobre_saia"]:
			_blend(n, key, 1.0 if parts.has("baixo") and parts.baixo.id in TUCKED else 0.0)
		_blend(n, "com_cinto", 1.0 if parts.has("cintura") else 0.0)
	skeleton.get_parent().scale = Vector3.ONE * float(shape.altura)
	skeleton.set_bone_pose_scale(skeleton.find_bone("head"), Vector3.ONE * float(shape.cabeca))


func _blend(n: MeshInstance3D, key: String, value: float) -> void:
	var i := n.find_blend_shape_by_name(key)
	if i >= 0:
		n.set_blend_shape_value(i, value)


func _add_hair_physics() -> void:
	var sim := SpringBoneSimulator3D.new()
	skeleton.add_child(sim)
	sim.setting_count = 1
	sim.set_root_bone_name(0, "hair1")
	sim.set_end_bone_name(0, "hair2")
	sim.set_extend_end_bone(0, true)
	sim.set_end_bone_length(0, 0.2)
	sim.set_stiffness(0, 3.5)
	sim.set_drag(0, 0.75)
	sim.set_gravity(0, 0.1)
