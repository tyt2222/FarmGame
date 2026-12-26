extends "res://tests/test.gd"
## Moradores e visuais prontos em fila, na luz da ilha, para conferir o corpo com roupa, cabelo, barba e chapeu.
## "corpo/rook" mostra so quem tem "rook" no nome ("corpo/rook/perto": o rosto e o pescoco); "corpo/cabelos" e "corpo/chapeus" mostram as cabecas de perto; "corpo/camadas", cada blusa com cada peca de baixo; "corpo/roupas", cada peca de cima e de baixo ("corpo/roupas/cima": so elas). Com "aberto" fica na tela: arrastar gira, rolar aproxima, Espaco troca a animacao.

const ANIMS := ["parado", "andar", "correr", "acenar", "sentado"]
const ROW := 5
var stand: Array[Node3D] = []
var heroes: Array[ModularCharacter] = []
var _yaw := 20.0
var _far := 6.2
var _high := 0.85
var _anim := 0
var _eye: Camera3D


func start() -> void:
	pass


func run() -> void:
	_stage()
	if "previa" in args:
		await _versus()
		return
	if "axila" in args:
		await _armpits()
		return
	if "camadas" in args:
		await _layers()
		return
	if "roupas" in args:
		await _clothes()
		return
	if "cabelos" in args or "chapeus" in args:
		await _heads()
		return
	var cast: Dictionary = Residents.ALL.merged(CharacterPresets.ALL)
	var who := cast.keys()
	var asked := Array(args).filter(func(a: String) -> bool: return a not in ["corpo", "aberto", "perto"] and "/" not in a)
	if not asked.is_empty():
		who = who.filter(func(k: String) -> bool: return asked.any(func(a: String) -> bool: return a.to_lower() in k.to_lower()))
	check(not who.is_empty(), "achou quem mostrar")
	if "perto" in args:
		_far = 1.3
		_high = 1.08
		_eye.fov = 30.0
	for start_ in range(0, who.size(), ROW):
		var row := who.slice(start_, start_ + ROW)
		for i in row.size():
			_put(cast[row[i]], (i - (row.size() - 1) / 2.0) * 1.15, row[i])
		while "aberto" in args:
			await get_tree().process_frame
		var n := start_ / ROW
		for side: int in [20, 90, 160, 250]:
			_yaw = side
			await _shot("fila%d_%d" % [n, side])
		_yaw = 60.0
		for a: String in ["andar", "correr", "sentado"]:
			for h in heroes:
				h.play(a, 1.0, 0.0)
			await wait(0.35)
			await _shot("fila%d_%s" % [n, a])
		for s in stand:
			s.queue_free()
		stand.clear()
		heroes.clear()


## Cada cabelo e cada barba de perto, em volta da cabeca; "chapeus": todos os cabelos com cada chapeu.
func _heads() -> void:
	var base: Dictionary = CharacterPresets.ALL["Trilha"].duplicate(true)
	base.shape = {"altura": 1.0}
	var tests := []
	if "chapeus" in args:
		for hat: String in ModularCharacter.options("chapeu"):
			for id: String in ModularCharacter.options("cabelo"):
				tests.append([hat + " " + id, {"cabelo": {"id": id}, "chapeu": {"id": hat}}])
	else:
		for id: String in ModularCharacter.options("cabelo"):
			tests.append([id, {"cabelo": {"id": id}}])
		for id: String in ModularCharacter.options("barba"):
			tests.append([id, {"cabelo": {"id": "curto"}, "barba": {"id": id}}])
	var paint := ["#a585cf", "#7a4a2c", "#d9a35c", "#b8553a"]
	_far = 2.1
	_high = 1.13
	_eye.fov = 40.0
	for start_ in range(0, tests.size(), 4):
		for i in mini(4, tests.size() - start_):
			var cfg := base.duplicate(true)
			cfg.parts.merge(tests[start_ + i][1], true)
			cfg.colors.cabelo = paint[i]
			_put(cfg, (i - 1.5) * 0.62, "")
			print("CABECA %d %s" % [start_ + i, tests[start_ + i][0]])
		for side: int in ([35, 215] if "chapeus" in args else [0, 35, 90, 150, 180]):
			_yaw = side
			await _shot("cabeca%02d_%d" % [start_ / 4, side])
		for n in stand:
			n.queue_free()
		stand.clear()
		heroes.clear()
	check(tests.size() > 10, "todos aparecem")
	var old := ModularCharacter.new()
	old.apply_config({"parts": {"cabelo": {"id": "trancas"}}})
	check(old.parts.cabelo.id == "tranca", "save antigo com trancas ganha o cabelo novo")
	old.free()


## Cada peca de cima e de baixo no corpo feminino, no masculino e no robusto, parada, correndo e sentada.
func _clothes() -> void:
	var tests := []
	for id: String in ModularCharacter.options("cima") if "baixo" not in args else []:
		tests.append([id, {"cima": {"id": id}, "baixo": {"id": "short"}}])
	for id: String in ModularCharacter.options("baixo") if "cima" not in args else []:
		tests.append([id, {"cima": {"id": "camiseta"}, "baixo": {"id": id}}])
	_far = 3.3
	_high = 0.66
	for t: Array in tests:
		for i in 4:
			var look: Dictionary = [{"feminino": 1.0}, {}, {"robusto": 1.0}, {"feminino": 1.0}][i]
			var parts: Dictionary = t[1].duplicate(true)
			parts.merge({"cabelo": {"id": "coque"}, "pes": {"id": "botas" if i == 2 else "sandalias"}})
			if i == 3:
				parts.costas = {"id": "mochila"}
			_put({"parts": parts, "colors": {"pele": "#f2c39b", "cabelo": "#8a4b2a"}, "shape": look}, (i - 1.5) * 0.76, "")
		for side: int in [15, 90, 180]:
			_yaw = side
			await _shot("roupa_%s_%d" % [t[0], side])
		_yaw = 50.0
		for a: String in ["correr", "sentado"]:
			for h in heroes:
				h.play(a, 1.0, 0.0)
			await wait(0.3)
			await _shot("roupa_%s_%s" % [t[0], a])
		_yaw = 130.0
		await _shot("roupa_%s_sentado_costas" % t[0])
		for n in stand:
			n.queue_free()
		stand.clear()
		heroes.clear()
	check(tests.size() > 5, "todas as roupas aparecem")


## De perto, embaixo do braco: cada blusa (e sem nenhuma) com os bracos abertos para o lado, para a frente e erguidos. "corpo/axila/regata": so essa.
func _armpits() -> void:
	var tops := [""] + ModularCharacter.options("cima")
	var only := tops.filter(func(id: String) -> bool: return id in args)
	if not only.is_empty():
		tops = only
	_far = 1.75
	_high = 0.88
	for id: String in tops:
		for i in 4:
			var parts := {"cabelo": {"id": "curto"}, "baixo": {"id": "short"}}
			if id != "":
				parts.cima = {"id": id}
				if i == 3:
					parts.baixo.id = "macacao"
			_put({"parts": parts, "colors": {"pele": "#f2c39b"}, "shape": {"feminino": 1.0} if i > 1 else {"robusto": 0.4}}, (i - 1.5) * 0.62, "")
			var lift := Lift.new()
			lift.side = [0.8, 1.6, 0.0, 0.0][i]
			lift.front = [0.0, 0.0, 1.5, 2.7][i]
			heroes[-1].skeleton.add_child(lift)
		for side: int in [0, 90, 180]:
			_yaw = side
			await _shot("axila_%s_%d" % [id if id != "" else "pele", side])
		for s in stand:
			s.queue_free()
		stand.clear()
		heroes.clear()
	check(tops.size() > 0, "todas as blusas aparecem")


## Ergue os dois bracos, para o lado ou para a frente.
class Lift extends SkeletonModifier3D:
	var side := 0.0
	var front := 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		for s: String in ["L", "R"]:
			var i := sk.find_bone("upperarm." + s)
			if i < 0:
				i = sk.find_bone("upperarm_" + s)
			var rest := sk.get_bone_global_rest(i)
			var p := sk.get_bone_global_pose(i)
			p.basis = Basis(Vector3.RIGHT, -front) * Basis(Vector3.BACK, side if s == "L" else -side) * rest.basis
			sk.set_bone_global_pose(i, p)


## Cada blusa com cada peca de baixo, trocando corpo, sapato e cinto: nenhuma peca pode furar a outra.
func _layers() -> void:
	_far = 3.3
	_high = 0.66
	var shoes := ModularCharacter.options("pes")
	var n := 0
	for low: String in ModularCharacter.options("baixo"):
		var tops := ModularCharacter.options("cima")
		for start_ in range(0, tops.size(), 4):
			for i in 4:
				var parts := {"cabelo": {"id": "curto"}, "cima": {"id": tops[start_ + i]}, "baixo": {"id": low, "colors": ["#5b8fcf", "#e8d9a0", "#a8424a"]}, "pes": {"id": shoes[(n + i) % shoes.size()]}}
				if (n + i) % 3 == 0:
					parts.cintura = {"id": "cinto"}
				_put({"parts": parts, "colors": {"pele": "#f2c39b", "cabelo": "#8a4b2a"}, "shape": [{"feminino": 1.0}, {"robusto": 1.0}, {}, {"feminino": 0.8, "robusto": 0.55}][(i + n) % 4]}, (i - 1.5) * 0.76, "")
			n += 1
			for side: int in [15, 200]:
				_yaw = side
				await _shot("camada_%s_%d_%d" % [low, start_ / 4, side])
			_yaw = 60.0
			for h in heroes:
				h.play("correr", 1.0, 0.0)
			await wait(0.3)
			await _shot("camada_%s_%d_correr" % [low, start_ / 4])
			for s in stand:
				s.queue_free()
			stand.clear()
			heroes.clear()
	check(n == 16, "todas as combinacoes aparecem")


## Cabelos lado a lado na mesma cor: "corpo/previa/liso/jogado".
func _versus() -> void:
	var base: Dictionary = CharacterPresets.ALL["Trilha"].duplicate(true)
	base.shape = {"altura": 1.0}
	var ids := Array(args).filter(func(a: String) -> bool: return a in ModularCharacter.options("cabelo"))
	_far = 2.9
	_high = 1.2
	_eye.fov = 40.0
	for i in ids.size():
		var cfg := base.duplicate(true)
		cfg.parts.cabelo = {"id": ids[i]}
		cfg.colors.cabelo = "#b84656"
		_put(cfg, (i - (ids.size() - 1) / 2.0) * 0.8, ids[i].replace("_", " "))
	check(not ids.is_empty(), "achou os cabelos")
	while "aberto" in args:
		await get_tree().process_frame
	for side: int in [0, 35, 90, 180, 270, 325]:
		_yaw = side
		await _shot("previa_%d" % side)


func _stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a9c7c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#a8b4d8")
	env.environment.ambient_light_energy = 0.55
	env.environment.ssao_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_color = Color("#ffe6bf")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(40, 40)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6f9a48")
	mat.roughness = 1.0
	floor_.material_override = mat
	add_child(floor_)
	_eye = Camera3D.new()
	_eye.fov = 32.0
	add_child(_eye)
	_eye.make_current()


func _put(cfg: Dictionary, x: float, title: String) -> void:
	var at := Node3D.new()
	at.position.x = x
	add_child(at)
	var h := ModularCharacter.new()
	h.apply_config(cfg)
	at.add_child(h)
	stand.append(at)
	heroes.append(h)
	var l := Label3D.new()
	l.text = title
	l.font_size = 40
	l.pixel_size = 0.0035
	l.outline_size = 12
	l.position.y = 1.72
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	at.add_child(l)


func _process(_d: float) -> void:
	if not _eye:
		return
	for s in stand:
		s.rotation_degrees.y = _yaw
	_eye.position = Vector3(0, _high + _far * 0.12, _far)
	_eye.look_at(Vector3(0, _high, 0))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask:
		_yaw += e.relative.x * 0.4
		_high = clampf(_high + e.relative.y * 0.002, 0.2, 3.2)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		_far = maxf(_far * 0.9, 1.6)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_far = minf(_far * 1.1, 11.0)
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
		_anim = (_anim + 1) % ANIMS.size()
		for h in heroes:
			h.play(ANIMS[_anim])


func _shot(name: String) -> void:
	await wait(0.15)
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
