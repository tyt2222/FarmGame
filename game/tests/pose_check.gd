extends RefCounted
## Mede uma pose quadro a quadro, depois das animacoes e do RowGrip: pulso, torcao e cotovelo dentro do que um braco faz, mao no
## cabo, nada atravessando nada e nenhum tranco de um quadro para o outro. Usado por test_poses.gd.

## medida -> [limite, o que quer dizer]
const LIMITS := {
	"pulso": [1.0, "pulso dobrado (rad)"],
	"torcao": [1.75, "braco torcido (rad)"],
	"cotovelo": [2.35, "cotovelo dobrado demais (rad)"],
	"alcance": [0.02, "a mao nao chega no cabo (m)"],
	"braco_corpo": [0.02, "braco dentro do tronco (m)"],
	"braco_cabeca": [0.015, "braco dentro da cabeca (m)"],
	"braco_perna": [0.02, "braco dentro da perna (m)"],
	"braco_braco": [0.025, "um braco dentro do outro (m)"],
	"peca_corpo": [0.02, "peca dentro do tronco (m)"],
	"peca_cabeca": [0.02, "peca dentro da cabeca (m)"],
	"peca_chapeu": [0.04, "peca dentro do chapeu (m)"],
	"peca_perna": [0.02, "peca dentro da perna (m)"],
	"peca_braco": [0.025, "peca dentro do antebraco (m)"],
	"giro": [0.45, "tranco no giro da mao (rad por quadro)"],
	"salto": [0.10, "tranco no lugar da mao (m por quadro)"],
}
const FIST := 0.042          # raio da mao fechada e do antebraco
const FORE := 0.032
const BAND := 0.04           # fatia do corpo (m)
const AROUND := 16

var look: ModularCharacter
var grip: RowGrip
var tools: Array = []        # MeshInstance3D na mao
var worst := {}              # medida -> [valor, quadro, detalhe]
var now := {}                # as medidas deste quadro
var frame := 0
var _solids := {}            # parte -> {fatia: raios em volta}
var _center := {}            # parte -> centro (x, z) por fatia
var _points := {}            # peca -> pontos dela
var _last := {}
var _moved := 0.0            # quanto as maos andaram: zero e boneco parado, que nao mede nada
var _seen := false           # alguma peca apareceu
var _sk: Skeleton3D


func _init(who: ModularCharacter, with: RowGrip = null) -> void:
	look = who
	grip = with
	_sk = look.skeleton
	var tree := {"tronco": ["pelvis", "spine", "chest"], "cabeca": ["head"], "coxa.L": ["thigh.L"], "coxa.R": ["thigh.R"], "canela.L": ["shin.L"], "canela.R": ["shin.R"]}
	for part: String in tree:
		_solid(part, ["corpo", "cabeca", "cabelo"] if part == "cabeca" else ["corpo"], tree[part])
	if look._nodes.has("chapeu"):
		_solid("chapeu", ["chapeu"], ["head"])
	_sk.skeleton_updated.connect(_measure)


func done() -> void:
	_sk.skeleton_updated.disconnect(_measure)


## As medidas que passaram do limite, em texto.
func faults(allow := {}) -> PackedStringArray:
	var out := PackedStringArray()
	if frame == 0 or (_moved < 0.0001 and not allow.has("parado")):
		out.append("nao mediu: boneco parado")
	if tools and not _seen:
		out.append("nao mediu: a peca nao apareceu")
	for m: String in LIMITS:
		if worst.has(m) and worst[m][0] > allow.get(m, LIMITS[m][0]):
			out.append("%s %.2f em %d%s" % [LIMITS[m][1], worst[m][0], worst[m][1], " " + worst[m][2] if worst[m][2] else ""])
	return out


func bone(part: String) -> int:
	var i := _sk.find_bone(part)
	return i if i >= 0 else _sk.find_bone(part.replace(".", "_"))


# ------------------------------------------------------------------ o corpo, em fatias
func _solid(part: String, nodes: Array, labels: Array) -> void:
	var sums := {}
	var all: Array[Vector3] = []
	for key: String in nodes:
		if look._nodes.has(key):
			all.append_array(_vertices(look._nodes[key], labels))
	for p in all:
		var b := roundi(p.y / BAND)
		var s: Array = sums.get_or_add(b, [Vector2(INF, INF), Vector2(-INF, -INF)])
		s[0] = Vector2(minf(s[0].x, p.x), minf(s[0].y, p.z))
		s[1] = Vector2(maxf(s[1].x, p.x), maxf(s[1].y, p.z))
	var rays := {}
	var mid := {}
	for b: int in sums:
		mid[b] = (sums[b][0] + sums[b][1]) * 0.5
		var r := PackedFloat32Array()
		r.resize(AROUND)
		rays[b] = r
	for p in all:
		var b := roundi(p.y / BAND)
		var v: Vector2 = Vector2(p.x, p.z) - mid[b]
		var k := posmod(roundi(v.angle() / TAU * AROUND), AROUND)
		rays[b][k] = maxf(rays[b][k], v.length())
	for b: int in rays:      # setor sem vertice: entre os vizinhos
		var r: PackedFloat32Array = rays[b]
		var full := r.duplicate()
		for k in AROUND:
			if r[k] > 0.0:
				continue
			var i := 1
			while i < AROUND and r[posmod(k - i, AROUND)] <= 0.0:
				i += 1
			var j := 1
			while j < AROUND and r[(k + j) % AROUND] <= 0.0:
				j += 1
			full[k] = lerpf(r[posmod(k - i, AROUND)], r[(k + j) % AROUND], float(i) / float(i + j)) if i + j < AROUND else 0.0
		rays[b] = full
	_solids[part] = rays
	_center[part] = mid


func _vertices(node: MeshInstance3D, labels: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var mesh: ArrayMesh = node.mesh
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var per: int = a[Mesh.ARRAY_BONES].size() / verts.size()
		var shapes := mesh.surface_get_blend_shape_arrays(i)
		var mix: Array = []
		for k in shapes.size():
			var w := node.get_blend_shape_value(k)
			if w > 0.0 and not str(mesh.get_blend_shape_name(k)).begins_with("punho"):
				mix.append([shapes[k][Mesh.ARRAY_VERTEX], w])
		for v in verts.size():
			var most := 0
			for j in per:
				if a[Mesh.ARRAY_WEIGHTS][v * per + j] > a[Mesh.ARRAY_WEIGHTS][v * per + most]:
					most = j
			var b: int = a[Mesh.ARRAY_BONES][v * per + most]
			var label: String = node.skin.get_bind_name(b) if node.skin.get_bind_name(b) != "" else _sk.get_bone_name(node.skin.get_bind_bone(b))
			if not label.replace("_", ".") in labels:
				continue
			var p := verts[v]
			for m: Array in mix:
				p += (m[0][v] - verts[v]) * m[1]
			out.append(p)
	return out


## Quanto uma bola de raio r, no espaco da pose de repouso, entra nesta parte.
func _depth(part: String, p: Vector3, r: float) -> float:
	var b := roundi(p.y / BAND)
	if not _solids[part].has(b):
		return 0.0
	var v: Vector2 = Vector2(p.x, p.z) - _center[part][b]
	var a := fposmod(v.angle() / TAU * AROUND, AROUND)
	var rays: PackedFloat32Array = _solids[part][b]
	return maxf(0.0, lerpf(rays[int(a) % AROUND], rays[(int(a) + 1) % AROUND], a - floorf(a)) + r - v.length())


## Do espaco do esqueleto para o corpo em repouso, por osso.
func _inside(part: String, p: Vector3, r := 0.0) -> float:
	match part:
		"tronco":
			var most := 0.0
			for name: String in ["pelvis", "spine", "chest"]:
				var q: Vector3 = _back[name] * p
				var span: Vector2 = _span[name]
				if q.y >= span.x and q.y < span.y:
					most = maxf(most, _depth(part, q, r))
			return most
		"cabeca", "chapeu":
			return _depth(part, _back.head * p, r)
	var side := part.right(1)
	return _depth(part, _back[("thigh." if part.begins_with("coxa") else "shin.") + side] * p, r)


var _back := {}
var _span := {}


func _set_back() -> void:
	for name: String in ["pelvis", "spine", "chest", "head", "thigh.L", "thigh.R", "shin.L", "shin.R"]:
		var i := bone(name)
		_back[name] = _sk.get_bone_global_rest(i) * _sk.get_bone_global_pose(i).affine_inverse()
	if _span.is_empty():
		var spine := _sk.get_bone_global_rest(bone("spine")).origin.y
		var chest := _sk.get_bone_global_rest(bone("chest")).origin.y
		_span = {"pelvis": Vector2(-INF, spine), "spine": Vector2(spine, chest), "chest": Vector2(chest, _sk.get_bone_global_rest(bone("head")).origin.y - 0.02)}


# ------------------------------------------------------------------ medidas
func _note(m: String, value: float, what := "") -> void:
	if value > now.get(m, -1.0):
		now[m] = value
	if not worst.has(m) or value > worst[m][0]:
		worst[m] = [value, frame, what]


func _measure() -> void:
	now = {}
	_set_back()
	var arms := {}
	var busy: Dictionary = grip.fists if grip and grip.active else {}
	for side: String in ["L", "R"]:
		var up := _sk.get_bone_global_pose(bone("upperarm." + side))
		var fore := _sk.get_bone_global_pose(bone("forearm." + side))
		var hand := _sk.get_bone_global_pose(bone("hand." + side))
		var a := (fore.origin - up.origin).normalized()
		var b := (hand.origin - fore.origin).normalized()
		_note("cotovelo", a.angle_to(b), side)
		_note("pulso", b.angle_to(hand.basis.y.normalized()), side)
		_note("torcao", _twist("forearm." + side, "hand." + side, fore, hand), "no pulso " + side)
		_note("torcao", _twist("upperarm." + side, "forearm." + side, up, fore), "no cotovelo " + side)
		var palm := hand.origin + hand.basis.y.normalized() * 0.055
		arms[side] = [[fore.origin.lerp(hand.origin, 0.35), FORE], [fore.origin.lerp(hand.origin, 0.7), FORE], [hand.origin, FORE], [palm, FIST]]
		for ball: Array in arms[side]:
			_note("braco_corpo", _inside("tronco", ball[0], ball[1]), side)
			_note("braco_cabeca", _inside("cabeca", ball[0], ball[1]), side)
			for leg: String in ["coxa.L", "coxa.R"]:
				_note("braco_perna", _inside(leg, ball[0], ball[1]), side)
		var chest: Transform3D = _back.chest
		var spot := chest * palm
		var turn := (chest.basis * hand.basis).get_rotation_quaternion()
		if _last.has(side):
			_moved += spot.distance_to(_last[side][0]) + turn.angle_to(_last[side][1])
			_note("salto", spot.distance_to(_last[side][0]), side)
			_note("giro", turn.angle_to(_last[side][1]), side)
		_last[side] = [spot, turn]
	for p: Array in arms.L:
		for q: Array in arms.R:
			_note("braco_braco", maxf(0.0, p[1] + q[1] - p[0].distance_to(q[0])))
	if grip and grip.active and not busy.is_empty():
		_note("alcance", grip.reach_error)
	var inv := _sk.global_transform.affine_inverse()
	for tool: MeshInstance3D in tools:
		if not is_instance_valid(tool) or not tool.is_visible_in_tree() or tool.global_basis.get_scale().x < 0.1:
			continue
		_seen = true
		var t := inv * tool.global_transform
		for v: Vector3 in _sample(tool):
			var p := t * v
			_note("peca_corpo", _inside("tronco", p), tool.name)
			_note("peca_cabeca", _inside("cabeca", p), tool.name)
			if _solids.has("chapeu"):
				_note("peca_chapeu", _inside("chapeu", p), tool.name)
			for leg: String in ["coxa.L", "coxa.R", "canela.L", "canela.R"]:
				_note("peca_perna", _inside(leg, p), tool.name)
			for side: String in arms:      # o antebraco, do cotovelo ate perto do pulso
				var near := Geometry3D.get_closest_point_to_segment(p, arms[side][0][0], arms[side][1][0])
				_note("peca_braco", maxf(0.0, FORE - near.distance_to(p)), "%s %s" % [tool.name, side])
	frame += 1


## Quanto um osso girou em volta do anterior, fora do repouso.
func _twist(first: String, next: String, fore: Transform3D, hand: Transform3D) -> float:
	var f := bone(first)
	var h := bone(next)
	var rest := (_sk.get_bone_global_rest(f).basis.inverse() * _sk.get_bone_global_rest(h).basis).get_rotation_quaternion()
	var is_now := (fore.basis.inverse() * hand.basis).get_rotation_quaternion()
	var q := is_now * rest.inverse()
	return absf(wrapf(2.0 * atan2(q.y, q.w), -PI, PI))      # os ossos correm em Y


## Pontos da peca: os vertices e o meio das arestas compridas.
func _sample(tool: MeshInstance3D) -> PackedVector3Array:
	if _points.has(tool.mesh):
		return _points[tool.mesh]
	var seen := {}
	var faces := tool.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		for k in 3:
			var a := faces[i + k]
			var b := faces[i + (k + 1) % 3]
			var parts := ceili(a.distance_to(b) / 0.06)
			for j in parts:
				seen[a.lerp(b, float(j) / parts).snappedf(0.02)] = true
	_points[tool.mesh] = PackedVector3Array(seen.keys())
	return _points[tool.mesh]
