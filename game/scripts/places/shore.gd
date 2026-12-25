class_name Shore
extends Node3D
## Enfeites do raso e da praia. O contorno de cada um na linha d'agua vira espuma no water.gdshader
## (foam_map) e barra o barco, a boia e os cardumes.

const FOAM_SPAN := 140.0   # lado do quadrado coberto pelo mapa (m), centrado na ilha
const FOAM_SIZE := 1400    # pixels do mapa
const FOAM_REACH := 0.8    # ate onde a espuma chega (m)
## Grupos de pedras: direcao (graus, 90 = sul) e as pecas {modelo, avanco para o mar (m), desvio ao longo da praia (m), tamanho}
const ROCKS := [
	[18.0, [["g1", 3.6, 0.0, 1.0], ["m2", 2.6, 1.9, 1.0], ["p1", 1.7, -1.2, 1.0], ["p2", 4.4, 2.6, 1.1]]],
	[47.0, [["m1", 2.4, 0.0, 1.0], ["p2", 1.5, 1.1, 1.0], ["p1", 2.9, -1.2, 1.2]]],
	[104.0, [["g2", 4.0, 0.0, 1.0], ["m1", 3.0, -2.0, 0.9], ["p1", 2.0, 0.6, 1.1], ["p2", 1.4, -1.6, 0.9]]],
	[138.0, [["m2", 2.2, 0.0, 1.0], ["p1", 1.3, 1.0, 1.0]]],
	[176.0, [["g1", 4.2, 0.0, 1.15], ["g2", 3.4, 2.6, 0.8], ["m1", 2.1, -1.4, 1.0], ["p2", 1.5, 0.8, 1.0], ["p1", 2.6, 4.6, 1.2]]],
	[232.0, [["m1", 2.6, 0.0, 1.1], ["m2", 2.0, 1.8, 0.8], ["p2", 1.2, -0.9, 1.0]]],
	[284.0, [["g2", 3.8, 0.0, 1.1], ["m2", 2.4, -1.8, 1.0], ["p1", 1.6, 1.2, 1.0], ["p2", 3.2, 2.4, 1.2]]],
	[330.0, [["m1", 2.2, 0.0, 1.0], ["p1", 1.4, -1.1, 1.1], ["p2", 2.8, 1.3, 1.0]]],
]

## As da ilhota do farol, do mesmo jeito, a partir do meio dela: um quebra-mar no lado do mar aberto, dois grupos menores nas
## pontas e algumas encostadas no pe da torre.
const ISLET_ROCKS := [
	[42.0, [["g1", 0.2, 0.0, 1.55], ["g2", 0.7, 2.3, 1.25], ["m1", -0.9, -1.5, 1.25], ["g1", 1.6, -2.3, 1.1], ["m2", 2.4, 0.9, 1.15], ["m2", 0.6, 4.4, 1.0],
		["p2", -1.5, 0.7, 1.2], ["p1", -0.8, 3.7, 1.3], ["p1", 1.9, -3.9, 1.3]]],
	[112.0, [["g2", 0.8, 0.0, 1.0], ["m1", -0.2, -1.8, 1.0], ["p2", -0.7, 1.3, 1.3], ["p1", 1.4, 1.9, 1.2]]],
	[-18.0, [["m2", 0.5, 0.0, 1.3], ["m1", 1.3, 1.3, 0.9], ["p1", -0.6, 1.1, 1.2], ["p2", 0.3, -1.6, 1.1]]],
	[70.0, [["m2", -5.3, 0.0, 1.1], ["m1", -5.0, -1.5, 0.8], ["p1", -4.4, 1.1, 1.4]]],
]

const OLD_PIER := [71.0, 1.6, 12.0]     # direcao (graus), avanco para o mar (m) e giro (graus)
const PERCH := Vector3(0.64, 1.18, 2.95)  # topo da estaca da gaivota
const DEEPEST := {"p": -0.5, "m": -0.85, "g": -1.35}  # fundo maximo para cada tamanho: mais que isso nao encosta no chao
## Pier, no espaco dele (+Z = mar, origem na beira da agua). Medidas de tools/build_shore.py
const PIER_X := 1.5                     # no meio de dois vertices do terreno, para a trilha sair simetrica
const DECK := 0.52
const WIDE := 1.15             # meia largura
const END := 10.6
const HEAD := Vector2(-3.1, 7.55)  # a ponta vai ate este x e comeca neste z
const PIER := [Rect2(-WIDE, -1.0, WIDE * 2.0, END + 1.0), Rect2(HEAD.x, HEAD.y, -WIDE - HEAD.x + 0.1, END - HEAD.y)]   # passarela e ponta em L
const RAMP := Rect2(-WIDE, -3.3, WIDE * 2.0, 2.3)
const RAMP_DROP := 0.40
const BERTH := Vector2(WIDE + 0.80, 4.1)      # centro do barco encostado, entre dois mouroes
const LAMP := Vector3(0.38, 2.15, 10.36)

var ground := func(_x: float, _z: float) -> float: return 0.0
var sea_level := func(_x: float, _z: float) -> float: return 0.0
var player: Node3D
var boat: Node3D
var foam_map: ImageTexture
var islet := Vector2.ZERO       # meio da ilhota do farol
var _outlines: Array[PackedVector2Array] = []   # contorno na agua, no mundo: pares de pontos (segmentos)
var _bounds: Array[Vector3] = []                # x, z, raio
var _mats := {}
var bridge := Bridge.new()
var _pier := Transform3D.IDENTITY
var _beaches := {}              # direcao -> distancia ja medida
var _glow: OmniLight3D


func _ready() -> void:
	var model: Node3D = load("res://assets/shore.glb").instantiate()
	_rocks(model, ROCKS, Vector2.ZERO, 20.0)
	_rocks(model, ISLET_ROCKS, islet, 3.0)
	_build_pier(model)
	_build_old_pier(model)
	model.free()
	_build_bridge()      # a espuma e desenhada depois da rampa do estaleiro (Shipyard.build)


func _rocks(model: Node3D, groups: Array, from: Vector2, near: float) -> void:
	for group: Array in groups:
		var dir := Vector2.from_angle(deg_to_rad(group[0]))
		var edge := beach(dir, from, near)
		for r: Array in group[1]:
			var p: Vector2 = from + dir * (edge + float(r[1])) + dir.orthogonal() * float(r[2])
			while ground.call(p.x, p.y) < DEEPEST[str(r[0])[0]]:
				p -= dir * 0.1
			_rock(model, "pedra_" + str(r[0]), p, float(r[3]))


## Distancia do meio da ilha (ou de from) ate a beira da agua nesta direcao.
func beach(dir: Vector2, from := Vector2.ZERO, near := 20.0) -> float:
	var key := [dir, from, near]
	if _beaches.has(key):
		return _beaches[key]
	var r := near
	while true:      # de metro em metro, e o ultimo de 10 em 10 cm
		var next := r
		for i in 10:
			next += 0.1
		if ground.call(from.x + dir.x * next, from.y + dir.y * next) <= -0.12:
			break
		r = next
	while ground.call(from.x + dir.x * r, from.y + dir.y * r) > -0.12:
		r += 0.1
	_beaches[key] = r
	return r


func _rock(model: Node3D, part: String, p: Vector2, size: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = (model.find_child(part) as MeshInstance3D).mesh
	m.material_override = _material("stone")
	m.position = Vector3(p.x, maxf(ground.call(p.x, p.y) - 0.08, 0.0), p.y)   # na areia alta sobe junto
	m.rotation.y = p.x * 7.0 + p.y * 3.0  # cada uma virada para um lado, sempre o mesmo
	m.scale = Vector3.ONE * size
	add_child(m)
	m.create_trimesh_collision()
	_float_line(m)
	m.add_to_group("prop")
	m.set_meta("prop", part)


func _build_pier(model: Node3D) -> void:
	var z := 20.0
	while ground.call(PIER_X, z) > -0.12:
		z += 0.05
	_pier = Transform3D(Basis.IDENTITY, Vector3(PIER_X, 0, z))
	var deck := _part(model, "pier", _material("driftwood", 0.0))
	var piles := _part(model, "pier_estacas", _material("driftwood", 0.0))
	_part(model, "lampiao", _material("fishing", 0.0))
	_glow = OmniLight3D.new()
	_glow.light_color = Color("#ffc069")
	_glow.light_energy = 0.7
	_glow.omni_range = 4.0
	_glow.position = _pier * LAMP
	add_child(_glow)
	LampFlame.light_up(_part(model, "lampiao_luz", null), _glow)
	piles.create_trimesh_collision()
	var body := StaticBody3D.new()  # piso liso: as tabuas tortas fariam a personagem tremer
	for r: Rect2 in PIER:
		_slab(body, Vector3(r.get_center().x, DECK - 0.1, r.get_center().y), Vector3(r.size.x + 0.24, 0.2, r.size.y + 0.24), 0.0)  # com folga, para nao escorregar na quina
	var slope := atan(RAMP_DROP / RAMP.size.y)
	_slab(body, Vector3(0, DECK - RAMP_DROP * 0.5 - 0.1, RAMP.get_center().y), Vector3(RAMP.size.x, 0.2, RAMP.size.y / cos(slope) + 0.06), -slope)
	deck.add_child(body)
	_float_line(piles, 0.35)


func _build_old_pier(model: Node3D) -> void:
	var dir := Vector2.from_angle(deg_to_rad(OLD_PIER[0]))
	var p: Vector2 = dir * (beach(dir) + float(OLD_PIER[1]))
	var at := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y) + deg_to_rad(OLD_PIER[2])).scaled(Vector3.ONE * 1.2), Vector3(p.x, 0, p.y))
	_part(model, "velho", _material("driftwood", 0.0), at).create_trimesh_collision()
	var piles := _part(model, "velho_estacas", _material("driftwood", 0.0), at)
	piles.create_trimesh_collision()
	_float_line(piles, 0.45)
	var gull := Gull.new()
	gull.setup(model, at * PERCH)
	gull.scare = func() -> Array: return [player, boat]
	add_child(gull)


func _build_bridge() -> void:
	var model: Node3D = load("res://assets/path.glb").instantiate()
	_part(model, "ponte", _material("driftwood", 0.0), bridge.at)
	_float_line(_part(model, "ponte_estacas", _material("driftwood", 0.0), bridge.at), 0.5)
	model.free()
	var body := StaticBody3D.new()
	bridge.collide(body)
	add_child(body)


func _slab(body: StaticBody3D, at: Vector3, size: Vector3, tilt: float) -> void:
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	c.shape = box
	c.position = at
	c.rotation.x = tilt
	body.add_child(c)


func _part(model: Node3D, part: String, mat: Material, at := _pier) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.material_override = mat
	m.transform = at * from.transform
	add_child(m)
	return m


## Altura do piso do pier neste ponto, ou -INF fora dele.
func deck(x: float, z: float) -> float:
	var p := Vector2(x - _pier.origin.x, z - _pier.origin.z)
	for r: Rect2 in PIER:
		if r.has_point(p):
			return DECK
	if RAMP.has_point(p):
		return DECK - RAMP_DROP * (RAMP.end.y - p.y) / RAMP.size.y
	return -INF


## Quanto falta para o ponto estar em cima do piso (m); 0 = em cima.
func off_deck(x: float, z: float) -> float:
	return onto_deck(x, z).distance_to(Vector2(x, z))


## O ponto do piso mais perto deste.
func onto_deck(x: float, z: float) -> Vector2:
	var o := Vector2(_pier.origin.x, _pier.origin.z)
	var p := Vector2(x, z) - o
	var best := Vector2.INF
	for r: Rect2 in PIER + [RAMP]:
		var q := p.clamp(r.position, r.end)
		if p.distance_squared_to(q) < p.distance_squared_to(best):
			best = q
	return best + o


## Vaga do barco ao lado do pier, no formato de World._dock: o lado -X do barco fica no pier.
func berth(yaw: float) -> Dictionary:
	var p := _pier * Vector3(BERTH.x, 0, BERTH.y)
	var out := absf(angle_difference(yaw, 0.0)) <= PI * 0.5
	return {"pos": Vector2(p.x, p.z), "yaw": 0.0 if out else PI, "side": -1.0 if out else 1.0}


func _material(tex: String, moss := 1.0) -> ShaderMaterial:
	if not _mats.has(tex):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/shore.gdshader")
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
		mat.set_shader_parameter("moss_tex", load("res://assets/textures/moss.png"))
		mat.set_shader_parameter("moss", moss)
		_mats[tex] = mat
	return _mats[tex]


# ------------------------------------------------------------------ linha d'agua
## Corta a malha no nivel da agua e guarda o contorno. apart > 0: pecas a mais que isso viram contornos separados.
func _float_line(m: MeshInstance3D, apart := 0.0) -> void:
	var pieces: Array[PackedVector2Array] = [PackedVector2Array()]
	var faces := m.mesh.get_faces()
	var t := m.transform
	for i in range(0, faces.size(), 3):
		var cut: Array[Vector2] = []
		for k in 3:
			var a := t * faces[i + k]
			var b := t * faces[i + (k + 1) % 3]
			if (a.y > 0.0) != (b.y > 0.0):
				var q := a.lerp(b, a.y / (a.y - b.y))
				cut.append(Vector2(q.x, q.z))
		if cut.size() == 2 and cut[0].distance_to(cut[1]) > 0.004:
			var home := 0
			if apart > 0.0:
				while home < pieces.size() and not pieces[home].is_empty() and pieces[home][0].distance_to(cut[0]) > apart:
					home += 1
				if home == pieces.size():
					pieces.append(PackedVector2Array())
			pieces[home].append_array([cut[0], cut[1]])
	for out in pieces:
		if out.is_empty():
			continue
		var box := Rect2(out[0], Vector2.ZERO)
		for q in out:
			box = box.expand(q)
		var far := 0.0
		for q in out:
			far = maxf(far, q.distance_to(box.get_center()))
		_outlines.append(out)
		_bounds.append(Vector3(box.get_center().x, box.get_center().y, far))


## Distancia ate o contorno mais proximo: 1 encostado, 0 a FOAM_REACH ou mais.
func _draw_foam() -> void:
	var key := hash([_outlines, _bounds, FOAM_SIZE, FOAM_SPAN, FOAM_REACH])
	if _foam_key != key:
		_foam = _kept_foam(key)
		_foam_key = key
	foam_map = ImageTexture.create_from_image(_foam)


static var _foam: Image          # a mesma ao sair da ilha e voltar
static var _foam_key := 0
const FOAM_FILE := "user://espuma.bin"


## O mapa gravado na ultima vez, se as pedras e os piers ainda sao os mesmos; senao desenha de novo e grava.
func _kept_foam(key: int) -> Image:
	var f := FileAccess.open_compressed(FOAM_FILE, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(FOAM_FILE) else null
	if f and f.get_64() == key:
		var kept := f.get_buffer(FOAM_SIZE * FOAM_SIZE)
		if kept.size() == FOAM_SIZE * FOAM_SIZE:
			return Image.create_from_data(FOAM_SIZE, FOAM_SIZE, false, Image.FORMAT_R8, kept)
	f = null
	var img := _paint_foam()
	f = FileAccess.open_compressed(FOAM_FILE, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_64(key)
		f.store_buffer(img.get_data())
	return img


func _paint_foam() -> Image:
	var img := Image.create_empty(FOAM_SIZE, FOAM_SIZE, false, Image.FORMAT_R8)
	var k := FOAM_SIZE / FOAM_SPAN
	for n in _bounds.size():
		var b := _bounds[n]
		var line := _outlines[n]
		var r := b.z + FOAM_REACH
		var from := Vector2i(((Vector2(b.x, b.y) - Vector2.ONE * r) * k).floor()) + Vector2i.ONE * (FOAM_SIZE / 2)
		var to := from + Vector2i.ONE * ceili(2.0 * r * k)
		for y in range(maxi(from.y, 0), mini(to.y, FOAM_SIZE - 1) + 1):
			for x in range(maxi(from.x, 0), mini(to.x, FOAM_SIZE - 1) + 1):
				var p := Vector2(x + 0.5 - FOAM_SIZE / 2.0, y + 0.5 - FOAM_SIZE / 2.0) / k
				var near := FOAM_REACH * FOAM_REACH
				for i in range(0, line.size(), 2):
					near = minf(near, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
				var v := 1.0 - sqrt(near) / FOAM_REACH
				if v > img.get_pixel(x, y).r:
					img.set_pixel(x, y, Color(v, 0, 0))
	return img


## Quanto o casco do barco entra em algum enfeite: 0 livre, 1 no meio.
func hull_hit(p: Vector2, yaw: float) -> float:
	var worst := 0.0
	if p.distance_to(Vector2(_pier.origin.x, _pier.origin.z + 5.0)) < 10.0:
		for i in 16:  # o casco debaixo do piso: quanto passou da beirada
			var a := TAU * i / 16.0
			var e := p + Vector2(0.64 * cos(a), 1.48 * signf(sin(a)) * pow(absf(sin(a)), 0.8)).rotated(-yaw)
			if deck(e.x, e.y) > -1.0:
				var q := Vector2(e.x - _pier.origin.x, e.y - _pier.origin.z)
				worst = maxf(worst, minf(WIDE - q.x, END - q.y) if q.x > -WIDE else minf(q.x - HEAD.x, minf(END - q.y, q.y - HEAD.y)))
	if p.distance_to(Vector2(bridge.at.origin.x, bridge.at.origin.z)) < 9.0:
		for i in 16:
			var a := TAU * i / 16.0
			worst = maxf(worst, bridge.low(p + Vector2(0.64 * cos(a), 1.48 * sin(a)).rotated(-yaw)))
	for n in _bounds.size():
		var b := _bounds[n]
		if p.distance_to(Vector2(b.x, b.y)) > b.z + 1.6:
			continue
		for q in _outlines[n]:
			var v := (q - p).rotated(yaw)
			worst = maxf(worst, 1.0 - pow(v.x / 0.66, 2.0) - pow(absf(v.y) / 1.55, 2.4))
	return worst


## Ha algo fora d'agua neste ponto (com folga em volta)?
func covers(p: Vector2, margin := 0.0) -> bool:
	if deck(p.x, p.y) > -1.0 or bridge.low(p, margin) > 0.0:
		return true
	for b in _bounds:
		if p.distance_to(Vector2(b.x, b.y)) < b.z + margin:
			return true
	return false
