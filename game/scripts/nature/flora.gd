class_name Flora
extends Node3D
## Palmeiras na areia e jardins no fundo do raso: capim, algas, corais e estrelas-do-mar.

## Palmeiras: direcao (graus, 90 = sul), distancia da beira para dentro (m), modelo, tamanho
const PALMS := [
	# em grupos de duas ou tres, com uma alta e outra baixa, e praia aberta entre eles
	[5.0, 5.0, 0, 1.08], [9.0, 7.2, 2, 0.86], [30.0, 4.6, 1, 1.0], [34.0, 7.0, 2, 0.9], [37.5, 5.0, 0, 1.1], [52.0, 5.0, 2, 1.0],
	[Vector2(13.32, 23.12), -92.9, 0, 0.95], [70.0, 6.4, 0, 0.85], [74.0, 4.4, 2, 1.05],
	[Vector2(-18.46, 22.25), -137.1, 1, 0.92], [154.0, 6.8, 0, 1.0], [172.0, 7.0, 2, 1.08],
	[203.0, 4.8, 1, 1.05], [207.0, 7.0, 2, 0.85], [211.5, 5.4, 0, 0.95], [236.0, 5.0, 0, 1.0], [240.0, 7.0, 1, 0.82],
	[263.5, 6.2, 1, 0.8], [268.0, 4.6, 0, 1.12], [272.0, 6.8, 2, 0.9], [298.0, 5.0, 1, 1.05],
	[322.0, 6.0, 0, 0.95], [326.0, 4.6, 2, 1.05], [330.5, 7.0, 1, 0.8], [348.0, 4.6, 2, 1.0],
	# em volta do estaleiro (e onde mais se marcar o lugar): [posicao, giro (graus), modelo, tamanho]
	[Vector2(-21.9, 30.2), 5.0, 1, 0.89], [Vector2(-9.45, 27.88), -142.5, 0, 1.14], [Vector2(-1.7, 38.0), 55.0, 2, 1.05],
]
## Arvores: lugar, especie (tools/build_trees.py), tamanho, giro (graus). O "pinheiro" tambem esta pronto, guardado para depois.
const TREES := [
	# em volta da praca
	[Vector2(4.6, 15.8), "flamboyant", 0.95, 20.0], [Vector2(15.6, -6.0), "flamboyant", 0.88, 200.0],
	# gramado atras do casarao
	[Vector2(-13.0, -27.0), "amendoeira", 1.08, 70.0], [Vector2(-6.5, -24.2), "mangueira", 1.0, 150.0], [Vector2(1.5, -28.4), "amendoeira", 1.15, 300.0],
	[Vector2(8.6, -25.0), "mangueira", 1.12, 20.0], [Vector2(15.8, -28.0), "amendoeira", 1.0, 190.0],
	# quintais do leste e do oeste
	[Vector2(24.4, 1.4), "mangueira", 0.98, 250.0], [Vector2(28.2, 6.0), "amendoeira", 1.05, 40.0], [Vector2(26.4, -9.6), "mangueira", 0.86, 100.0],
	[Vector2(-27.4, 5.4), "amendoeira", 1.12, 130.0], [Vector2(-23.0, 3.4), "mangueira", 0.94, 320.0], [Vector2(-25.4, -12.8), "amendoeira", 0.92, 10.0],
	# gramado do sul
	[Vector2(9.4, 25.6), "mangueira", 1.0, 60.0],
]
const TREE_NEAR := 30.0     # ate aqui (m) existe a versao de perto; a leve comeca em TREE_FAR. A troca e aos poucos, no meio (SWAP em plant.gdshaderinc)
const TREE_FAR := 16.0
const MOVED := [[Vector2(5.339, 11.012), Vector2(5.530, 10.480)]]      # do gramado, arrumadas a mao (F3): [de, para]
const GARDENS := 34         # canteiros em volta da ilha
const SHALLOW := -0.46      # faixa de fundo onde crescem: alem dela a agua ja nao deixa ver
const DEEP := -0.85
const CLEAR_TOP := -0.32    # nada passa desta altura: nem a onda baixa descobre, nem o barco raspa
## Altura de cada modelo e as fileiras de cor que ele pode usar
const REEF := {
	"capim_0": [0.36, [0]], "capim_1": [0.36, [0]], "alga_0": [0.62, [0, 1]], "alga_1": [0.62, [0]],
	"coral_galho": [0.36, [0, 1, 2, 5]], "coral_leque": [0.36, [0, 2, 3, 5]], "coral_bola": [0.18, [3, 1, 7, 0]], "coral_tubo": [0.34, [6, 2, 1, 3]],
	"estrela": [0.05, [5, 1, 3, 2]],
}

var ground := func(_x: float, _z: float) -> float: return 0.0
var trail := func(_x: float, _z: float) -> float: return 0.0
var edge := func(_x: float, _z: float) -> float: return 0.0     # trilha que leva pedrinhas na beira
var meadow := func(_x: float, _z: float) -> float: return 0.0   # quanto o chao e gramado
var clear_of := func(p: Vector2, _r: float) -> Vector2: return p      # afasta a moita das cercas (Village)
var bare := func(_p: Vector2) -> bool: return false              # tira a planta depois do sorteio, sem mudar as outras de lugar
var bushes_at: Array[Vector3] = []     # x, z e raio das moitas do gramado, para os testes
var keep_out := func(_p: Vector2) -> bool: return false   # predios: nada de enfeite em cima
var shore: Shore
var player: Node3D
var palms: Array[Vector3] = []
var counts := {}
var _palm_mat: ShaderMaterial
var _hiding: Array[ShaderMaterial] = []  # somem em pontilhado na frente do personagem
var _grass: Array[ShaderMaterial] = []   # capins que abrem quando o personagem passa
var _steps: Array[Vector4] = []          # x, y, z e ha quanto tempo ele saiu dali (s)
var _ways: Array[Vector2] = []           # para onde ia em cada passo
var _last := Vector3.INF
var _going := Vector2.ZERO               # velocidade dele, amaciada (m/s)
var _touch := {}                         # quadrado de 2 m -> plantas que farfalham: [lugar, raio, cor da folha, dentro dela]
var _inside: Array = []
var _hush := 0.0                         # espera ate o proximo farfalhar
var _crowns: Array[MeshInstance3D] = []  # palmeiras, de onde caem as folhas
var _leaves: Array[Dictionary] = []


func _ready() -> void:
	var model: Node3D = load("res://assets/shore.glb").instantiate()
	_palm_mat = _material("plants", 0.16, 1.0)
	_palm_mat.shader = load("res://shaders/plant_see_through.gdshader")
	_hiding.append(_palm_mat)
	for p: Array in PALMS:
		_palm(model, p)
	_reef(model)
	_litter(model)
	_meadow(model)
	_crabs(model)
	model.free()
	_trees()
	_falling()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and player:
		for mat in _hiding:
			mat.set_shader_parameter("eye", cam.global_position)
			mat.set_shader_parameter("hero", player.get_global_transform_interpolated().origin + Vector3.UP * 0.8)
	if player:
		_brush_grass(player.get_global_transform_interpolated().origin, delta)
		_drop_leaves(delta)


## O que cai de cada arvore: [forma, fileira de foliage.png]. As repetidas caem mais.
const FALLS := {
	"palmeira": [["fita", 0], ["fita", 1], ["fita", 6]],
	"amendoeira": [["folha", 0], ["folha", 1], ["folha", 6]],
	"mangueira": [["folha", 0], ["folha", 0], ["folha", 1], ["folha", 6]],
	"flamboyant": [["petala", 4], ["petala", 4], ["petala", 4], ["folha", 1]],
}
## forma -> [comprimento, largura (m), quanto dobra na nervura, quanto a ponta curva, metros por segundo caindo, quanto balanca para o lado (m)]
const SHAPES := {"folha": [0.42, 0.22, 0.35, 0.10, 0.62, 0.42], "fita": [0.60, 0.13, 0.45, 0.16, 0.72, 0.30], "petala": [0.27, 0.24, 0.55, 0.05, 0.42, 0.34]}
const WIND := Vector2(0.80, 0.60)      # para onde o vento leva (o mesmo de plant.gdshaderinc)
var _leaf_meshes := {}
var _woods := {}      # malha da arvore -> so tronco, galhos e raizes, para as folhas nao passarem por dentro


## Folhas e petalas que se soltam das arvores perto do jogador, balancam como um pendulo ate o chao e descansam ali um pouco.
## Sao sempre as mesmas, reaproveitadas.
func _falling() -> void:
	var mat := _material("foliage", 0.0, 1.0)
	for i in 14:
		var m := MeshInstance3D.new()
		m.material_override = mat
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_leaves.append({"node": m, "wait": randf() * 20.0})


## Folha dobrada na nervura e curvada para a ponta, com o meio na origem.
func _leaf_mesh(form: String, row: int) -> Mesh:
	var key := "%s%d" % [form, row]
	if _leaf_meshes.has(key):
		return _leaf_meshes[key]
	var s: Array = SHAPES[form]
	var wide: Array = [0.10, 0.80, 1.0, 0.62, 0.0] if form != "petala" else [0.15, 0.62, 1.0, 0.92, 0.35]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(i: int, side: float) -> void:
		var k := i / 4.0
		var w: float = wide[i] * s[1] * 0.5
		st.set_color(Color(1.0, 0.0, 0.8))
		st.set_uv(Vector2(0.15 + 0.8 * k, (row + 0.5 + 0.42 * side) / 8.0))
		st.add_vertex(Vector3((k - 0.5) * s[0], absf(side) * w * s[2] - s[3] * s[0] * 4.0 * (k - 0.5) * (k - 0.5), side * w))
	for i in 4:
		for side: float in [-1.0, 1.0]:
			for v: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, side], [i, 0.0], [i + 1, side], [i, side]]:
				point.call(v[0], v[1])
	st.generate_normals()
	_leaf_meshes[key] = st.commit()
	return _leaf_meshes[key]


func _drop_leaves(delta: float) -> void:
	var near := _crowns.filter(func(c: MeshInstance3D) -> bool: return c.global_position.distance_to(player.global_position) < 28.0)
	for l: Dictionary in _leaves:
		var m: MeshInstance3D = l.node
		if not m.visible:
			l.wait -= delta
			if l.wait <= 0.0 and not near.is_empty():
				var tree: MeshInstance3D = near.pick_random()
				for again in 2:      # das arvores mais perto caem mais
					var other: MeshInstance3D = near.pick_random()
					if other.global_position.distance_squared_to(player.global_position) < tree.global_position.distance_squared_to(player.global_position):
						tree = other
				_let_go(l, tree)
			continue
		var p := _fall(l, delta)
		var high: float = l.at.y - l.floor
		var loose: float = l.loose
		if high <= 0.0:
			l.rest += delta
		# inclina para o lado do balanco, como presa a um fio; no chao, deita na ladeira
		var tip := Basis(Vector3(0, 0, 1).rotated(Vector3.UP, -l.way), sin(l.swing) * 0.95 * loose)
		var flat := _lean(Vector2(p.x, p.z)) if high < 0.6 and l.floor > 0.03 else Basis.IDENTITY
		var b := Basis.IDENTITY.slerp(flat, 1.0 - smoothstep(0.0, 0.6, high)) * tip * Basis(Vector3.UP, l.turn)
		# descansa e some afundando na grama; na agua, some logo
		var stay: float = 7.0 if l.floor > 0.03 else 1.2
		var gone := smoothstep(stay, stay + 1.5, l.rest)
		m.transform = Transform3D(b.scaled(Vector3.ONE * l.size * (1.0 - 0.6 * gone)), p + Vector3.DOWN * 0.06 * gone)
		if gone >= 1.0:
			m.visible = false
			l.wait = randf_range(3.0, 14.0)


## Um passo da queda; devolve onde a folha esta.
func _fall(l: Dictionary, delta: float) -> Vector3:
	l.t += delta
	var gust := 0.6 + 0.4 * sin(l.t * 0.9 + l.phase)
	var high: float = l.at.y - l.floor
	# solta devagar, e perto do chao para de balancar
	l.loose = smoothstep(0.0, 0.9, l.t) * smoothstep(0.0, 0.55, high)
	if high > 0.0:
		l.at += Vector3(WIND.x, 0, WIND.y) * delta * l.drift * gust * smoothstep(0.0, 0.8, l.t)
		l.swing += delta * l.pace
		# desce depressa no meio do balanco e quase para nas pontas
		l.at.y -= delta * l.fall * smoothstep(-0.2, 0.7, l.t) * (0.55 + 0.9 * cos(l.swing) * cos(l.swing))
		l.floor = maxf(ground.call(l.at.x, l.at.z), 0.0) + 0.02
		l.turn += delta * l.spin * l.loose
	var p: Vector3 = l.at + Vector3(cos(l.way), 0, sin(l.way)) * sin(l.swing) * l.wide * l.loose
	p.y = maxf(p.y, l.floor)
	return p


## So a madeira da arvore: as fileiras 2 e 3 da textura (no coqueiro, a 2).
func _wood(tree: MeshInstance3D) -> TriangleMesh:
	if not _woods.has(tree.mesh):
		var last := 0.375 if str(tree.get_meta("prop")).begins_with("palmeira") else 0.5
		var faces := PackedVector3Array()
		for k in tree.mesh.get_surface_count():
			var a := tree.mesh.surface_get_arrays(k)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, index.size(), 3):
				var v := (uv[index[t]].y + uv[index[t + 1]].y + uv[index[t + 2]].y) / 3.0
				if v > 0.25 and v < last:
					for n in 3:
						faces.append(at[index[t + n]])
		var wood := TriangleMesh.new()
		wood.create_from_faces(faces)
		_woods[tree.mesh] = wood
	return _woods[tree.mesh]


## Ensaia a queda desta folha antes de solta-la, "steps" passos por chamada para nao pesar num quadro so. "room" = folga em volta dela (m).
## Devolve 1 se chegou ao chao com o caminho livre, -1 se encostou em tronco, galho ou raiz, 0 se ainda falta.
func _rehearse(l: Dictionary, steps: int, room: float) -> int:
	if l.get("trial") == null:
		l.trial = l.duplicate()
		l.trial.trees = _crowns.filter(func(c: MeshInstance3D) -> bool: return Vector2(c.position.x - l.at.x, c.position.z - l.at.z).length() < 6.0).map(
			func(c: MeshInstance3D) -> Array: return [_wood(c), c.global_transform.affine_inverse()])
	var t: Dictionary = l.trial
	var before: Vector3 = t.at
	var x := Vector3(room, 0, 0)
	var z := Vector3(0, 0, room)
	for k in steps:
		var p := _fall(t, 1.0 / 60.0)
		for c: Array in t.trees:
			var wood: TriangleMesh = c[0]
			var into: Transform3D = c[1]
			var at := into * p
			if not (wood.intersect_segment(into * before, at).is_empty() and wood.intersect_segment(at - into.basis * x, at + into.basis * x).is_empty()
					and wood.intersect_segment(at - into.basis * z, at + into.basis * z).is_empty()):
				l.trial = null
				return -1
		before = p
		if t.at.y <= t.floor:
			l.trial = null
			return 1
	return 0


## Solta uma folha por um caminho livre: escolhe um ponto da copa, ensaia a queda e, se nao serve, tenta outro.
func _let_go(l: Dictionary, tree: MeshInstance3D) -> void:
	if l.get("trial") == null:
		_pick_leaf(l, tree)
	(l.node as MeshInstance3D).visible = _rehearse(l, 12, 0.25) == 1


## Uma folha sai de dentro da copa.
func _pick_leaf(l: Dictionary, tree: MeshInstance3D) -> void:
	var kind: String = str(tree.get_meta("prop")).get_slice("_", 0)
	var what: Array = (FALLS[kind] as Array).pick_random()
	var s: Array = SHAPES[what[0]]
	var box := tree.mesh.get_aabb()
	var round_ := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * (0.7 if kind != "palmeira" else 0.35)
	var top := box.get_center() + Vector3(round_.x * box.size.x * 0.5, 0, round_.y * box.size.z * 0.5)
	top.y = box.position.y + box.size.y * (randf_range(0.62, 0.80) if kind != "palmeira" else 0.84)
	l.at = tree.global_transform * top
	l.floor = maxf(ground.call(l.at.x, l.at.z), 0.0) + 0.02
	l.t = 0.0
	l.rest = 0.0
	l.phase = randf() * TAU
	l.swing = randf() * TAU
	l.pace = randf_range(2.0, 2.9)
	l.way = randf() * TAU
	l.wide = float(s[5]) * randf_range(0.7, 1.25)
	l.fall = float(s[4]) * randf_range(0.85, 1.2)
	l.drift = randf_range(0.15, 0.50)
	l.turn = randf() * TAU
	l.spin = randf_range(-1.3, 1.3)
	l.size = randf_range(0.85, 1.2)
	(l.node as MeshInstance3D).mesh = _leaf_mesh(what[0], what[1])


## As plantas abrem em volta do personagem, sao levadas para onde ele vai e, quando ele sai, voltam balancando como mola.
func _brush_grass(at: Vector3, delta: float) -> void:
	var speed := Vector2(at.x - _last.x, at.z - _last.z) / maxf(delta, 0.001) if _last.distance_to(at) < 1.0 else Vector2.ZERO
	_last = at
	_going = _going.lerp(speed, 1.0 - exp(-12.0 * delta))
	var way := (_going / 3.0).limit_length(1.0)
	for i in _steps.size():
		if Vector2(_steps[i].x - at.x, _steps[i].z - at.z).length() > 0.7:  # a mola so solta depois que ele sai de cima
			_steps[i].w += delta
	if _steps.is_empty() or Vector3(_steps[0].x, _steps[0].y, _steps[0].z).distance_to(at) > 0.5:
		_steps.push_front(Vector4(at.x, at.y, at.z, 0.0))
		_steps.resize(mini(_steps.size(), 16))
		_ways.push_front(way)
		_ways.resize(mini(_ways.size(), 16))
	var list := PackedVector4Array([Vector4(at.x, at.y, at.z, 1.0)])
	var ways := PackedVector2Array([way])
	for i in _steps.size():
		var s := _steps[i]
		list.append(Vector4(s.x, s.y, s.z, exp(-1.9 * s.w) * cos(7.5 * s.w)))
		ways.append(_ways[i])
	while list.size() < 17:
		list.append(Vector4.ZERO)
		ways.append(Vector2.ZERO)
	for mat in _grass:
		mat.set_shader_parameter("steps", list)
		mat.set_shader_parameter("ways", ways)
		mat.set_shader_parameter("rustle", way.length())
	_rustle(at, delta)


## Guarda uma planta para farfalhar quando ele entrar nela. Cor transparente = so o som (capim).
func _rustles(p: Vector3, wide: float, color: Color) -> void:
	var cell := Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))
	if not _touch.has(cell):
		_touch[cell] = []
	_touch[cell].append([p, wide, color, false])


func _rustle(at: Vector3, delta: float) -> void:
	_hush -= delta
	_inside = _inside.filter(func(t: Array) -> bool:
		t[3] = Vector2(t[0].x - at.x, t[0].z - at.z).length() < t[1] + 0.25
		return t[3])
	if _going.length() < 0.5:
		return
	var cell := Vector2i(floori(at.x / 2.0), floori(at.z / 2.0))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for t: Array in _touch.get(cell + Vector2i(i, j), []):
				var p: Vector3 = t[0]
				if t[3] or absf(p.y - at.y) > 0.8 or Vector2(p.x - at.x, p.z - at.z).length() > t[1]:
					continue
				t[3] = true
				_inside.append(t)
				var hard := clampf(_going.length() / 4.0, 0.3, 1.0)
				var leafy: bool = t[2].a > 0.0
				if leafy:
					_burst(p.lerp(at, 0.4) + Vector3.UP * 0.5, t[2], hard)
				if _hush <= 0.0:
					Sfx.play(self, "folha", hard * (1.0 if leafy else 0.45))
					_hush = 0.16


## Folhinhas (ou petalas) que se soltam, voam para onde ele vai e caem planando.
func _burst(at: Vector3, color: Color, hard: float) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	var st := SurfaceTool.new()  # folhinha pontuda, dobrada na nervura
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0.08, 0), Vector3(0.042, 0.0, 0.016), Vector3(0, -0.06, 0), Vector3(0, 0.08, 0), Vector3(0, -0.06, 0), Vector3(-0.042, 0.0, 0.016)]:
		st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	p.mesh = st.commit()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = roundi(lerpf(3.0, 8.0, hard))
	p.lifetime = 1.1
	p.direction = Vector3(_going.x * 0.25, 1.0, _going.y * 0.25)
	p.spread = 50.0
	p.initial_velocity_min = 0.7 * hard
	p.initial_velocity_max = 1.9 * hard
	p.gravity = Vector3(0, -2.6, 0)
	p.damping_min = 0.8
	p.damping_max = 1.6
	p.angle_max = 360.0
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(0.75, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.3).timeout.connect(p.queue_free)


func _material(tex: String, bend: float, pace: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plant.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	mat.set_shader_parameter("bend", bend)
	mat.set_shader_parameter("pace", pace)
	return mat


## Onde a palmeira cabe: o lugar pedido ou o mais perto dele que nao pegue trilha, predio nem outra palmeira.
func _palm_spot(angle: float, inland: float) -> Vector2:
	var first := Vector2.ZERO
	for turn: float in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0, -9.0, 12.0, -12.0, 15.0, -15.0, 18.0, -18.0]:
		for more: float in [0.0, -1.5, 1.5, 3.0, 4.5, 6.0]:
			var dir := Vector2.from_angle(deg_to_rad(angle + turn))
			var p := dir * (shore.beach(dir) - maxf(inland + more, 2.5))
			if first == Vector2.ZERO:
				first = p
			var clear := true
			for k in 9:
				var q := p + (Vector2.ZERO if k == 8 else Vector2.from_angle(k * TAU / 8.0) * 2.0)
				if trail.call(q.x, q.y) > 0.02 or keep_out.call(q):
					clear = false
					break
			for other in palms:
				if Vector2(other.x, other.z).distance_to(p) < 2.4:
					clear = false
			if clear:
				return p
	return first


func _palm(model: Node3D, d: Array) -> void:
	var fixed: bool = d[0] is Vector2
	var dir: Vector2 = (d[0] as Vector2).normalized() if fixed else Vector2.from_angle(deg_to_rad(d[0]))
	var p: Vector2 = d[0] if fixed else _palm_spot(d[0], d[1])
	var m := MeshInstance3D.new()
	m.mesh = (model.find_child("palmeira_%d" % d[2]) as MeshInstance3D).mesh
	m.material_override = _palm_mat
	m.position = Vector3(p.x, ground.call(p.x, p.y), p.y)
	m.rotation.y = deg_to_rad(d[1]) if fixed else atan2(dir.x, dir.y) + 1.3 * sin(float(d[0]) * 12.9898)  # tortas para o mar, abertas em leque
	m.scale = Vector3.ONE * float(d[3])
	add_child(m)
	m.add_to_group("prop")
	m.set_meta("prop", "palmeira_%d" % d[2])
	_crowns.append(m)
	palms.append(m.position)
	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.17
	shape.height = 2.0
	var c := CollisionShape3D.new()
	c.shape = shape
	c.position.y = 0.9
	body.add_child(c)
	m.add_child(body)


func _trees() -> void:
	var model: Node3D = load("res://assets/trees.glb").instantiate()
	var mats := {}
	for d: Array in TREES:
		var kind: String = d[1]
		if not mats.has(kind):
			mats[kind] = _material("arvore_" + kind, 0.14, 1.0)
			mats[kind].shader = load("res://shaders/plant_see_through.gdshader")
			_hiding.append(mats[kind])
		var p: Vector2 = d[0]
		var near := MeshInstance3D.new()
		near.mesh = (model.find_child(kind) as MeshInstance3D).mesh
		near.position = Vector3(p.x, ground.call(p.x, p.y), p.y)
		near.rotation.y = deg_to_rad(d[3])
		near.scale = Vector3.ONE * float(d[2])
		near.visibility_range_end = TREE_NEAR
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # a sombra e sempre a da versao leve, para nao trocar
		var light: Mesh = (model.find_child(kind + "_longe") as MeshInstance3D).mesh
		var shade := MeshInstance3D.new()
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var far := MeshInstance3D.new()
		far.visibility_range_begin = TREE_FAR
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for m: MeshInstance3D in [shade, far]:
			m.mesh = light
			near.add_child(m)
		for m: MeshInstance3D in [near, shade, far]:
			m.material_override = mats[kind]
		near.set_instance_shader_parameter("swap", 1.0)
		far.set_instance_shader_parameter("swap", -1.0)
		add_child(near)
		near.add_to_group("prop")
		near.set_meta("prop", kind)
		_crowns.append(near)
		var shape := CylinderShape3D.new()
		shape.radius = 0.32
		shape.height = 2.0
		var c := CollisionShape3D.new()
		c.shape = shape
		c.position.y = 0.9
		var body := StaticBody3D.new()
		body.add_child(c)
		near.add_child(body)
	model.free()


## No pe de uma arvore: nem moita nem flor nascem dentro do tronco e das raizes.
func _by_tree(p: Vector2, gap: float) -> bool:
	return TREES.any(func(d: Array) -> bool: return p.distance_to(d[0]) < gap * float(d[2]))


## Canteiros com um tema cada: capinzal, algas, recife de coral ou misto.
func _reef(model: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var spots := {}
	for part: String in REEF:
		spots[part] = []
	for g in GARDENS:
		var dir := Vector2.from_angle(TAU * (g + rng.randf_range(-0.3, 0.3)) / GARDENS)
		var r := shore.beach(dir)
		var want := rng.randf_range(-0.68, -0.56)
		while ground.call(dir.x * r, dir.y * r) > want:
			r += 0.1
		var mid := dir * r
		var theme := g % 4
		var n: int = [26, 14, 24, 20][theme]
		var wide: float = [2.1, 1.7, 1.15, 1.9][theme]  # o recife e mais junto
		for i in n:
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf())
			var part: String
			match theme:
				0: part = ["capim_0", "capim_1"][i % 2] if i < n - 2 else "estrela"
				1: part = ["alga_0", "alga_1", "capim_0"][i % 3]
				2: part = ["coral_galho", "coral_bola", "coral_leque", "coral_tubo"][(i + g) % 4] if i < n - 2 else "estrela"
				_: part = ["capim_0", "coral_bola", "alga_0", "capim_1", "coral_galho", "estrela"][i % 6]
			_plant(spots[part], part, p, rng)
	var plants := _material("plants", 0.11, 0.85)
	plants.set_shader_parameter("glow", 0.6)
	plants.set_shader_parameter("part_way", 0.22)
	_grass.append(plants)
	var corals := _material("corals", 0.0, 1.0)
	corals.set_shader_parameter("glow", 0.6)
	for part: String in REEF:
		var soft := part.begins_with("capim") or part.begins_with("alga")
		_spread(model, part, spots[part], plants if soft else corals, false)


## As copias vao em blocos de 24 m, para a placa so receber as que estao perto da tela.
const BLOCK := 24.0


func _spread(model: Node3D, part: String, list: Array, mat: Material, shadow: bool) -> void:
	counts[part] = list.size()
	var blocks := {}
	for one: Array in list:
		var at := ((one[0] as Transform3D).origin / BLOCK).round()
		blocks.get_or_add(Vector2i(int(at.x), int(at.z)), []).append(one)
	for some: Array in blocks.values():
		_spread_block(model, part, some, mat, shadow)


func _spread_block(model: Node3D, part: String, list: Array, mat: Material, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = (model.find_child(part.get_slice("@", 0)) as MeshInstance3D).mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_custom_data(i, Color(list[i][1], 0, 0))
	const PETALS := [Color("#e58fb4"), Color("#4f8ede"), Color("#4f8ede"), Color("#a765c8"), Color("#e4604f")]
	for i in list.size():
		var at: Transform3D = list[i][0]
		var size := at.basis.y.length()
		if part.begins_with("moita"):
			_rustles(at.origin, 0.5 * size, Color("#b9dc58"))
		elif part.begins_with("muda"):
			_rustles(at.origin, 0.28 * size, Color("#b9dc58"))
		elif part.begins_with("flores"):
			_rustles(at.origin, 0.28 * size, PETALS[int(part.get_slice("@", 0).right(1))])
		elif part.begins_with("tufo"):
			_rustles(at.origin, 0.25 * size, Color(0, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.add_to_group("prop")
	node.set_meta("prop", part)
	node.material_override = mat
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Miudezas da areia. Cada uma tem a sua faixa: distancia da beira para dentro (m), quantas, tamanho e fileiras de cor.
const LITTER := {
	"concha": [0.5, 3.4, 80, 1.0, 1.7, [0, 1, 4, 3]], "buzio": [0.6, 4.2, 42, 1.0, 1.6, [4, 1, 3, 0]], "estrela": [0.4, 2.2, 16, 0.8, 1.2, [5, 1, 3]],
	"seixo_0": [0.2, 4.5, 60, 0.9, 1.8, [0]], "seixo_1": [0.2, 4.5, 50, 0.9, 1.8, [0]], "alga_seca": [0.9, 2.3, 44, 0.8, 1.5, [0, 1]],
}
## Troncos: direcao (graus), distancia da beira (m), modelo, tamanho, giro (graus) em relacao a beira
const LOGS := [[111.0, 2.2, "tronco_0", 1.0, 12.0], [64.0, 2.6, "tronco_1", 1.0, -25.0], [42.0, 1.6, "galho", 1.2, 40.0], [20.0, 2.4, "tronco_0", 0.9, 8.0],
	[84.0, 3.6, "galho", 1.0, 70.0], [146.0, 1.9, "tronco_1", 1.15, -15.0], [168.0, 2.8, "galho", 1.3, 20.0], [205.0, 2.1, "tronco_0", 1.1, -20.0],
	[240.0, 2.0, "tronco_1", 1.0, 30.0], [272.0, 2.5, "tronco_0", 0.95, 5.0], [309.0, 1.8, "galho", 1.2, -35.0], [336.0, 2.3, "tronco_1", 1.1, 15.0]]


func _litter(model: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var soft := _material("plants", 0.07, 1.6)
	soft.set_shader_parameter("part_way", 0.42)
	_grass.append(soft)
	var shells := _material("corals", 0.0, 1.0)
	var stones := _material("stone", 0.0, 1.0)
	var drift: ShaderMaterial = shore._material("driftwood", 0.0).duplicate()
	drift.set_shader_parameter("tint", Vector3(1.22, 1.26, 1.30))  # madeira lavada pelo mar, mais clara
	for d: Array in LOGS:
		var dir := Vector2.from_angle(deg_to_rad(d[0]))
		var p := dir * (shore.beach(dir) - float(d[1]))
		var m := MeshInstance3D.new()
		m.mesh = (model.find_child(d[2]) as MeshInstance3D).mesh
		m.material_override = drift
		var size: float = d[3]
		m.transform = Transform3D((_lean(p) * Basis(Vector3.UP, atan2(dir.x, dir.y) + PI * 0.5 + deg_to_rad(d[4]))).scaled(Vector3.ONE * size), Vector3(p.x, ground.call(p.x, p.y) - 0.03, p.y))
		add_child(m)
		if d[2] != "galho":
			m.create_trimesh_collision()
		m.add_to_group("prop")
		m.set_meta("prop", d[2])
		palms.append(m.position)  # nada nasce em cima
	for part: String in LITTER:
		var k: Array = LITTER[part]
		var list := []
		var heart := 0.0
		for i: int in k[2]:
			if i % 4 == 0:  # em grupinhos, nao espalhado por igual
				heart = rng.randf() * TAU
			var dir := Vector2.from_angle(heart + rng.randf_range(-0.045, 0.045))
			var p := dir * (shore.beach(dir) - rng.randf_range(k[0], k[1]))
			if trail.call(p.x, p.y) > 0.02 or shore.off_deck(p.x, p.y) < 0.4 or _taken(p, 0.45):
				continue
			var b := _lean(p) * Basis(Vector3.UP, rng.randf() * TAU)
			var rows: Array = k[5]
			list.append([Transform3D(b.scaled(Vector3.ONE * rng.randf_range(k[3], k[4])), Vector3(p.x, ground.call(p.x, p.y), p.y)), float(rows[rng.randi() % rows.size()])])
		var mat := soft if part.begins_with("alga") else stones if part.begins_with("seixo") else shells
		_spread(model, part + "@areia", list, mat, true)
	_dune_grass(model, soft)
	var nuts := []
	for i in PALMS.size():
		if i % 5 == 4:
			continue
		var a := rng.randf() * TAU
		var p := Vector2(palms[i].x, palms[i].z) + Vector2.from_angle(a) * rng.randf_range(0.5, 1.5)
		if trail.call(p.x, p.y) < 0.02:
			nuts.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), a, 0.4)), Vector3(p.x, ground.call(p.x, p.y) - 0.01, p.y)), 0.0])
	_spread(model, "coco", nuts, soft, true)


## Capim da areia: no pe dos coqueiros, em moitinhas pelas dunas e ralo na beira do gramado, sempre longe da agua.
func _dune_grass(model: Node3D, mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var lists := [[], [], [], [], []]
	var put := func(p: Vector2, kind: int, size: float) -> void:
		if trail.call(p.x, p.y) > 0.01 or meadow.call(p.x, p.y) > 0.4 or ground.call(p.x, p.y) < 0.24 or shore.off_deck(p.x, p.y) < 0.4 or shore.covers(p, 0.1) or _taken(p, 0.3):
			return
		lists[kind].append([Transform3D((_lean(p) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * size), Vector3(p.x, _floor(p), p.y)), 0.0])
	var clump := func(c: Vector2, n: int, wide: float) -> void:  # o alto no meio, os miudos em volta
		for k in n:
			var far := sqrt(float(k) / n)
			var kind: int = 3 if k == 0 else [0, 1][k % 2] if far < 0.6 else [2, 4, 2][k % 3]
			put.call(c + Vector2.from_angle(k * 2.4 + rng.randf()) * far * wide, kind, rng.randf_range(0.85, 1.35))
	for i in PALMS.size():
		clump.call(Vector2(palms[i].x, palms[i].z) + Vector2.from_angle(rng.randf() * TAU) * 0.6, rng.randi_range(5, 9), 1.2)
	var hearts: Array[Vector2] = []
	for i in 6000:
		if hearts.size() >= 58:
			break
		var c := Vector2(rng.randf_range(-48, 48), rng.randf_range(-48, 48))
		if ground.call(c.x, c.y) < 0.3 or meadow.call(c.x, c.y) > 0.3 or trail.call(c.x, c.y) > 0.01 or _taken(c, 1.6) or hearts.any(func(h: Vector2) -> bool: return h.distance_to(c) < 3.2):
			continue
		hearts.append(c)
		clump.call(c, rng.randi_range(4, 11), rng.randf_range(0.6, 1.3))
	for kind in lists.size():
		_spread(model, "tufo_%d@areia" % kind, lists[kind], mat, kind == 3)


## Altura da malha do terreno (triangulos de 1 m, como em world._terrain), que nao e bem a de ground no meio deles.
func _floor(p: Vector2) -> float:
	var i := floorf(p.x)
	var j := floorf(p.y)
	var f := p - Vector2(i, j)
	var a: float = ground.call(i, j)
	var d: float = ground.call(i + 1.0, j + 1.0)
	if f.x >= f.y:
		var b: float = ground.call(i + 1.0, j)
		return a + (b - a) * f.x + (d - b) * f.y
	var c: float = ground.call(i, j + 1.0)
	return a + (c - a) * f.y + (d - c) * f.x


## Assenta uma planta larga: deitada no declive e erguida o bastante para nenhuma beirada entrar no chao.
func _settle(p: Vector2, wide: float) -> Transform3D:
	var tilt := _lean(p)
	var y := _floor(p)
	var up := 0.0
	for k in 12:
		var q := Vector2.from_angle(k * TAU / 12.0) * wide * (0.6 if k % 2 else 1.0)
		var flat := y - (tilt.y.x * q.x + tilt.y.z * q.y) / tilt.y.y
		up = maxf(up, _floor(p + q) - flat)
	return Transform3D(tilt, Vector3(p.x, y + minf(up, 0.12), p.y))


## Gramado: canteiros naturais na beira da areia e das trilhas (moita grande, menores ao lado, mudas, um macico de flores
## da mesma especie e capim), poucos no gramado aberto, pes encostados nas construcoes e lajes na beira da trilha.
func _meadow(model: Node3D) -> void:
	if _garden.is_empty():
		_garden = [_plan_meadow(), bushes_at]
	var lists: Dictionary = _garden[0]
	bushes_at = _garden[1]
	var bush := _material("foliage", 0.06, 0.9)
	bush.set_shader_parameter("glow", 0.25)
	bush.set_shader_parameter("like_ground", true)
	bush.set_shader_parameter("part_way", 0.5)  # abre quando o personagem atravessa, como o capim
	_grass.append(bush)
	var soft := _material("foliage", 0.07, 1.2)
	soft.set_shader_parameter("part_way", 0.30)
	_grass.append(soft)
	var blades := _material("plants", 0.07, 1.6)
	blades.set_shader_parameter("glow", 0.5)
	blades.set_shader_parameter("part_way", 0.42)
	_grass.append(blades)
	var stones := _material("stone", 0.0, 1.0)
	for part: String in lists:
		var mat: Material = bush if part.begins_with("moita") or part.begins_with("muda") else blades if part.begins_with("tufo") else stones if part.begins_with("laje") or part.begins_with("seixo") else soft
		_spread(model, part + "@gramado", lists[part], mat, not part.begins_with("tufo"))


static var _garden := []      # os lugares, sempre os mesmos: calculados so na primeira vez que a ilha e montada


func _plan_meadow() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	var used: Array[Vector3] = []  # x, z e raio de cada coisa posta
	var lists := {}
	for part: String in ["moita_0", "moita_1", "moita_2", "muda_0", "muda_1", "flores_0", "flores_1", "flores_2", "flores_3", "flores_4", "tufo_0", "tufo_1", "tufo_2", "tufo_3", "tufo_4", "seixo_0", "seixo_1", "laje_0", "laje_1", "laje_2"]:
		lists[part] = []
	var free := func(p: Vector2, r: float, near_trail: bool) -> bool:
		if meadow.call(p.x, p.y) < 0.97 or _taken(p, 0.9, near_trail):
			return false
		if not near_trail and trail.call(p.x, p.y) > 0.01:
			return false
		for u in used:
			if Vector2(u.x - p.x, u.y - p.y).length() < u.z + r:
				return false
		return true
	var put := func(part: String, p: Vector2, r: float, lean: bool, size: float) -> void:
		if part.begins_with("moita") or part.begins_with("muda"):
			var wide := (0.7 if part.begins_with("moita") else 0.4) * size
			var turn := rng.randf() * TAU
			var q: Vector2 = clear_of.call(p, wide)
			if q != p and (_on_trail(q) or keep_out.call(q)):
				return
			p = q
			used.append(Vector3(p.x, p.y, r))
			bushes_at.append(Vector3(p.x, p.y, wide))
			var at := _settle(p, wide)
			lists[part].append([Transform3D((at.basis * Basis(Vector3.UP, turn)).scaled(Vector3.ONE * size), at.origin), 0.0])
			return
		used.append(Vector3(p.x, p.y, r))
		var b := (_lean(p) if lean else Basis.IDENTITY) * Basis(Vector3.UP, rng.randf() * TAU)
		lists[part].append([Transform3D(b.scaled(Vector3.ONE * size), Vector3(p.x, _floor(p) - 0.01, p.y)), 0.0])
	var bushes := ["moita_0", "moita_1", "moita_2"]
	var blooms := ["flores_0", "flores_1", "flores_2", "flores_3", "flores_4"]
	var hearts: Array[Vector2] = []
	var open := 0
	for i in 4000:
		if hearts.size() >= 40:
			break
		var c := Vector2(rng.randf_range(-36, 36), rng.randf_range(-36, 36))
		if not free.call(c, 0.7, false) or hearts.any(func(h: Vector2) -> bool: return h.distance_to(c) < 5.0):
			continue
		var rim := false
		for k in 8:
			var q := c + Vector2.from_angle(k * TAU / 8.0) * 2.3
			rim = rim or meadow.call(q.x, q.y) < 0.6 or trail.call(q.x, q.y) > 0.3
		if not rim:
			if open >= 9:
				continue
			open += 1
		hearts.append(c)
		var kind := rng.randi() % 3
		put.call(bushes[kind], c, 0.5, false, rng.randf_range(1.25, 1.55))
		var turn := rng.randf() * TAU
		if rim:
			for k in rng.randi_range(1, 2):  # as menores de um lado so, para o grupo nao virar roda
				var p := c + Vector2.from_angle(turn + rng.randf_range(-0.6, 0.6) + k * 1.1) * rng.randf_range(0.95, 1.2)
				if free.call(p, 0.4, false):
					put.call(bushes[(kind + 1 + k) % 3], p, 0.45, false, rng.randf_range(0.8, 1.05))
		for k in rng.randi_range(2, 3):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.9, 1.7)
			if free.call(p, 0.25, false):
				put.call("muda_%d" % (k % 2), p, 0.25, true, rng.randf_range(0.9, 1.25))
		if rng.randf() < 0.65:
			var mid := c + Vector2.from_angle(turn + PI + rng.randf_range(-0.6, 0.6)) * 1.35
			var bloom: String = blooms[rng.randi() % blooms.size()]
			for k in rng.randi_range(2, 4):
				var p := mid + Vector2.from_angle(k * 2.1 + turn) * (0.0 if k == 0 else rng.randf_range(0.42, 0.6))
				if free.call(p, 0.16, false):
					put.call(bloom, p, 0.2, true, rng.randf_range(1.0, 1.4))
		for k in rng.randi_range(2, 4):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, 2.0)
			if free.call(p, 0.15, false):
				put.call("tufo_%d" % (k % 2), p, 0.15, true, rng.randf_range(0.9, 1.3))
	# encostado nas construcoes: um pe de moita, muda ou flor aqui e ali, junto da parede
	for i in 3000:
		var p := Vector2(rng.randf_range(-34, 34), rng.randf_range(-34, 34))
		var hugging := false
		for k in 8:
			if keep_out.call(p + Vector2.from_angle(k * TAU / 8.0) * 0.7):
				hugging = true
				break
		if not hugging or rng.randf() > 0.35 or not free.call(p, 0.6, false):
			continue
		match rng.randi() % 3:
			0: put.call(bushes[rng.randi() % 3], p, 0.6, false, rng.randf_range(0.85, 1.05))
			1: put.call("muda_%d" % (i % 2), p, 0.4, true, rng.randf_range(1.1, 1.4))
			2: put.call(blooms[rng.randi() % blooms.size()], p, 0.4, true, rng.randf_range(1.2, 1.5))
	# lajes na beira da trilha, em trechos, com folgas
	for i in 20000:
		var p := Vector2(rng.randf_range(-34, 34), rng.randf_range(-34, 34))
		if sin(p.x * 0.9 + p.y * 0.7) < -0.5:
			continue
		var t: float = edge.call(p.x, p.y)
		if t < 0.03 or t > 0.14 or not free.call(p, 0.5, true):
			continue
		put.call("laje_%d" % (i % 3), p, 0.5, true, rng.randf_range(1.1, 1.4))
	# miudezas em manchas: capim de varios portes, uma florzinha ou pedrinha no meio, e gramado limpo entre elas
	var drifts := FastNoiseLite.new()
	drifts.seed = 12
	drifts.frequency = 0.09
	var small := 0
	for i in 9000:
		if small >= 95:
			break
		var p := Vector2(rng.randf_range(-36, 36), rng.randf_range(-36, 36))
		if drifts.get_noise_2d(p.x, p.y) < 0.02 or not free.call(p, 0.5, false):
			continue
		small += 1
		var dice := rng.randf()
		if dice < 0.87:
			var n := rng.randi_range(4, 9)
			for k in n:  # moitinha: os maiores no meio, os miudos em volta
				var far := sqrt(float(k) / n)
				var q := p + Vector2.from_angle(k * 2.4 + rng.randf()) * far * 0.85
				if free.call(q, 0.05, false):
					put.call("tufo_%d" % ([3, 0, 1][k % 3] if far < 0.55 else [2, 4, 2][k % 3]), q, 0.05, true, rng.randf_range(0.8, 1.25))
		elif dice < 0.95:
			put.call(blooms[int(absf(p.x + p.y) / 9.0) % blooms.size()], p, 0.15, true, rng.randf_range(0.6, 0.8))
		else:
			put.call("seixo_%d" % (i % 2), p, 0.15, true, rng.randf_range(1.3, 2.0))
	bushes_at = bushes_at.filter(func(b: Vector3) -> bool: return not bare.call(Vector2(b.x, b.y)) and not _by_tree(Vector2(b.x, b.y), 1.3))
	for part: String in lists:
		lists[part] = lists[part].filter(func(e: Array) -> bool: return not bare.call(Vector2(e[0].origin.x, e[0].origin.z)) and not _by_tree(Vector2(e[0].origin.x, e[0].origin.z), 1.3 if part.begins_with("moita") else 0.8))
		for e: Array in lists[part]:
			for m: Array in MOVED:
				if Vector2(e[0].origin.x, e[0].origin.z).distance_to(m[0]) < 0.02:
					e[0].origin = Vector3(m[1].x, _floor(m[1]) - 0.01, m[1].y)
	return lists


## Caranguejos: direcoes (graus). Longe do pier, onde ha sempre gente.
const CRABS := [50.0, 58.0, 79.0, 108.0, 115.0, 134.0, 152.0, 185.0, 212.0, 246.0, 278.0, 312.0, 340.0, 12.0]


func _crabs(model: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/part.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/props.png"))
	var homes: Array[Vector2] = []
	for i in CRABS.size():
		var dir := Vector2.from_angle(deg_to_rad(CRABS[i]))
		var edge := shore.beach(dir)
		var p := Vector2.ZERO
		for k in 12:  # um lugar livre perto da agua
			p = dir.rotated(0.02 * k) * (edge - 1.3 - 0.15 * (i % 5))
			var alone := homes.all(func(h: Vector2) -> bool: return h.distance_to(p) > 2.5)
			if alone and not _taken(p, 1.5) and not shore.covers(p, 0.4) and ground.call(p.x, p.y) > 0.05:
				break
		homes.append(p)
		var c := Crab.new()
		c.ground = ground
		c.blocked = func(q: Vector2) -> bool: return shore.covers(q, 0.15)
		c.scare = func() -> Node3D: return player
		c.size = 0.95 + 0.11 * (i % 4)
		c.setup(model, p, mat)
		add_child(c)


func _taken(p: Vector2, gap: float, trail_ok := false) -> bool:
	if keep_out.call(p) or (not trail_ok and _on_trail(p)):
		return true
	for q in palms:
		if Vector2(q.x - p.x, q.z - p.y).length() < gap:
			return true
	return false


## Na trilha ou a menos de meio metro dela.
func _on_trail(p: Vector2) -> bool:
	for k in 5:
		var q := p + (Vector2.ZERO if k == 4 else Vector2.from_angle(k * TAU / 4.0) * 0.5)
		if trail.call(q.x, q.y) > 0.01:
			return true
	return false


## Deita no declive do chao.
func _lean(p: Vector2) -> Basis:
	var up := Vector3(ground.call(p.x - 0.2, p.y) - ground.call(p.x + 0.2, p.y), 0.4, ground.call(p.x, p.y - 0.2) - ground.call(p.x, p.y + 0.2)).normalized()
	return Basis(Quaternion(Vector3.UP, up))


func _plant(list: Array, part: String, p: Vector2, rng: RandomNumberGenerator) -> void:
	var y: float = ground.call(p.x, p.y)
	if y > SHALLOW or y < DEEP or shore.covers(p, 0.35):
		return
	var size := minf(rng.randf_range(0.95, 1.6), (CLEAR_TOP - y) / float(REEF[part][0]))
	if part == "estrela":
		size = rng.randf_range(1.0, 1.5)
	if size < 0.35:
		return
	for other: Array in list:  # nao amontoa
		if Vector2(other[0].origin.x - p.x, other[0].origin.z - p.y).length() < 0.22:
			return
	var b := (_lean(p) if part == "estrela" else Basis.IDENTITY) * Basis(Vector3.UP, rng.randf() * TAU)
	var rows: Array = REEF[part][1]
	list.append([Transform3D(b.scaled(Vector3.ONE * size), Vector3(p.x, y, p.y)), float(rows[rng.randi() % rows.size()])])
