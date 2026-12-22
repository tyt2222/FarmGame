class_name Shipyard
extends Node3D
## Estaleiro: galpao sobre estacas a oeste do pier, com a rampa de lancar barcos, um casco em obra la dentro e um
## barco grande sendo montado na areia, onde o carpinteiro (Carpenter) trabalha. O modelo vem de tools/build_town.py;
## a origem dele e o meio da frente do piso, com o mar em +Z.

const DIR := 101.0                 # direcao a partir do meio da ilha (graus, 90 = sul)
const INLAND := 6.2                # da beira da agua ate a frente do piso (m)
const ABOVE := 0.30                # folga do piso sobre o ponto mais alto da areia embaixo dele
const SIZE := Vector2(2.8, 6.4)    # meia largura e fundo do piso
const ROOF := 0.7                  # o telhado passa do piso
const RAMP := Vector2(1.1, 12.0)   # meia largura e comprimento dos trilhos para o mar
const DOOR := Vector3(3.8, 0, -4.2)       # patamar da porta lateral, onde a trilha chega
const LAMP := Vector3(-3.42, 1.91, 0.04)
const YARD := Vector3(-8.75, 0, -4.4)    # barco grande na areia, atravessado, com a proa para o galpao
const YARD_TURN := 73.7                   # quanto ele gira em relacao ao galpao (graus)
## Onde fica cada coisa solta da obra (no modelo do galpao) e para que lado vai o comprimento dela (graus)
const LOOSE := {"obra_cavalete": [Vector3(-11.42, 0, -1.54), 72.0], "obra_tabuas": [Vector3(-11.22, 0, -2.16), 72.0],
	"obra_caixa": [Vector3(-5.6, 0, -6.32), 72.0], "obra_balde": [Vector3(-5.05, 0, -6.15), 0.0]}
## Material de cada parte: textura, musgo, tom e manchas de musgo espalhadas (telhado)
const LOOKS := {
	"estaleiro": ["driftwood", 0.30, Color(0.80, 0.72, 0.66)], "estaleiro_paredes": ["driftwood", 0.0, Color(1.06, 1.02, 0.95)],
	"estaleiro_oitao": ["driftwood", 0.0, Color(1.06, 1.02, 0.95)], "estaleiro_piso": ["driftwood", 0.0, Color(0.98, 0.86, 0.74)],
	"estaleiro_objetos": ["driftwood", 0.0, Color(1.18, 1.04, 0.86)], "estaleiro_casco": ["driftwood", 0.0, Color(1.24, 1.08, 0.86)],
	"estaleiro_placa": ["driftwood", 0.0, Color(0.80, 0.72, 0.66)], "estaleiro_telhado": ["props", 0.42, Color(1, 1, 1), 1.0],
	"estaleiro_beiral": ["props", 0.0, Color(1, 1, 1)], "estaleiro_janela": ["props", 0.0, Color(1, 1, 1)],
	"estaleiro_placa_texto": ["props", 0.0, Color(1, 1, 1)], "estaleiro_porta": ["driftwood", 0.0, Color(1.06, 1.02, 0.95)],
	"barco_obra": ["driftwood", 0.0, Color(1.26, 1.10, 0.88)], "barco_calcos": ["driftwood", 0.0, Color(0.92, 0.82, 0.72)],
	"obra_cavalete": ["driftwood", 0.0, Color(0.92, 0.82, 0.72)], "obra_tabuas": ["driftwood", 0.0, Color(0.92, 0.82, 0.72)],
	"obra_caixa": ["driftwood", 0.0, Color(0.92, 0.82, 0.72)], "obra_balde": ["driftwood", 0.0, Color(0.92, 0.82, 0.72)],
}

var ground := func(_x: float, _z: float) -> float: return 0.0
var at := Transform3D.IDENTITY    # do modelo para o mundo
var yard := Transform3D.IDENTITY  # do barco grande para o mundo, no chao
var door := Vector2.ZERO          # onde a trilha chega
var carpenter: Carpenter
var _loose := {}                  # coisa solta da obra -> do modelo para o mundo


## Acha o lugar antes do terreno existir: a trilha ate a porta e pintada junto com ele.
func place() -> void:
	var dir := Vector2.from_angle(deg_to_rad(DIR))
	var r := 20.0
	while ground.call(dir.x * r, dir.y * r) > -0.12:
		r += 0.05
	var front := dir * (r - INLAND)
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var top := -INF
	for i in 9:
		for j in 9:
			var q := Vector3(front.x, 0, front.y) + basis * Vector3(lerpf(-SIZE.x, SIZE.x, i / 8.0), 0, -SIZE.y * j / 8.0)
			top = maxf(top, ground.call(q.x, q.z))
	at = Transform3D(basis, Vector3(front.x, top + ABOVE, front.y))
	var d := at * DOOR
	door = Vector2(d.x, d.z)
	# o barco grande assenta na media da areia entre a proa e a popa
	var y := at * YARD
	var across := basis * Basis(Vector3.UP, deg_to_rad(YARD_TURN))
	var h := 0.0
	for k in [-2.0, 0.0, 2.0]:
		var q := y + across * Vector3(0, 0, k)
		h += ground.call(q.x, q.z) / 3.0
	yard = Transform3D(across, Vector3(y.x, h, y.z))


func build(shore: Shore) -> void:
	var model: Node3D = load("res://assets/town.glb").instantiate()
	var props: Node3D = load("res://assets/shore.glb").instantiate()
	for part: String in LOOKS:
		var look: Array = LOOKS[part]
		var m := _part(model, part, _weathered(look[0], look[1], look[2], look[3] if look.size() > 3 else 0.0))
		if part.begins_with("barco"):
			m.transform = yard * (model.find_child(part) as Node3D).transform
			m.add_to_group("prop")
			m.set_meta("prop", "barco_em_obra")   # as pecas do barco andam juntas
			m.set_meta("pivot", yard)
		elif part.begins_with("obra"):
			var from := (model.find_child(part) as Node3D).transform
			_loose[part] = _settled(part, from * m.mesh.get_aabb().get_center())
			m.transform = _loose[part] * from
			m.add_to_group("prop")
			m.set_meta("prop", part)
			m.set_meta("pivot", Transform3D(Basis.IDENTITY, m.transform * m.mesh.get_aabb().get_center()))
	var ramp := _part(model, "estaleiro_rampa", shore._material("driftwood", 0.0))
	shore._float_line(ramp, 0.35)
	shore._draw_foam()
	_lamp(props, shore)
	carpenter = Carpenter.new()
	carpenter.yard = yard
	carpenter.ground = ground
	carpenter.hammer = (model.find_child("martelo") as MeshInstance3D).mesh
	carpenter.hammer_mat = _weathered("driftwood", 0.0, Color(1.0, 0.9, 0.8))
	add_child(carpenter)
	model.free()
	props.free()
	_collide()


## Poe um objeto solto da obra no lugar dele (LOOSE), assentado na areia: sobe ou desce e inclina junto com o chao.
## c e o meio do objeto, no modelo.
func _settled(part: String, c: Vector3) -> Transform3D:
	var spot := at * (LOOSE[part][0] as Vector3)
	var turn := at.basis * Basis(Vector3.UP, deg_to_rad(LOOSE[part][1]))
	var h := func(dx: float, dz: float) -> float:
		var q := spot + turn * Vector3(dx, 0, dz)
		return ground.call(q.x, q.z)
	var tilt := Basis(Vector3.RIGHT, -atan2(h.call(0.0, 0.5) - h.call(0.0, -0.5), 1.0)) * Basis(Vector3.BACK, atan2(h.call(0.3, 0.0) - h.call(-0.3, 0.0), 0.6))
	return Transform3D(turn * tilt, Vector3(spot.x, h.call(0.0, 0.0), spot.z)) * Transform3D(Basis.IDENTITY, -Vector3(c.x, 0, c.z))


func _lamp(props: Node3D, shore: Shore) -> void:
	var lamp := _part(props, "lampiao", shore._material("fishing", 0.0))
	lamp.transform = at * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.35), LAMP)
	var glass := _part(props, "lampiao_luz", null)
	glass.transform = lamp.transform
	var glow := OmniLight3D.new()
	glow.light_color = Color("#ffc069")
	glow.light_energy = 0.7
	glow.omni_range = 4.0
	glow.position = at * (LAMP + Vector3(0, -0.4, 0.3))
	add_child(glow)
	LampFlame.light_up(glass, glow)


func _collide() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var W := SIZE.x
	var D := SIZE.y
	for b: Array in [
			[Vector3(0, -0.75, -D * 0.5), Vector3(W * 2.0, 1.5, D)],               # piso, cheio por baixo
			[Vector3(-W, 1.5, -D * 0.5), Vector3(0.2, 3.0, D)],                     # paredes
			[Vector3(0, 1.5, -D), Vector3(W * 2.0, 3.0, 0.2)],
			[Vector3(W, 1.5, -D * 0.5), Vector3(0.2, 3.0, D)],
			[Vector3(W + 0.55, -0.2, -4.2), Vector3(1.0, 0.4, 1.4)],                 # patamar da porta
			[Vector3(0, 0.6, 0.0), Vector3(W * 2.0, 1.2, 0.2)]]:                    # boca do galpao: nao se cai na rampa
		_box(body, at * Transform3D(Basis.IDENTITY, b[0]), b[1])
	_box(body, yard * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), Vector3(2.2, 1.2, 5.8))  # barco grande e calcos
	for b: Array in [
			["obra_cavalete", Vector3(-3.3, 0.35, 0.25), Vector3(0.6, 0.7, 2.4)],
			["obra_tabuas", Vector3(-3.2, 0.15, 1.65), Vector3(0.4, 0.3, 1.6)],
			["obra_caixa", Vector3(-1.75, 0.25, -3.05), Vector3(0.45, 0.5, 0.75)],
			["obra_balde", Vector3(-1.6, 0.15, -2.5), Vector3(0.3, 0.3, 0.3)]]:
		_box(body, _loose[b[0]] * Transform3D(Basis.IDENTITY, b[1]), b[2])


func _box(body: StaticBody3D, where: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	c.transform = where
	body.add_child(c)


func _weathered(tex: String, moss: float, tint: Color, patches := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/shore.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	mat.set_shader_parameter("moss_tex", load("res://assets/textures/moss.png"))
	mat.set_shader_parameter("moss", moss)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("patches", patches)
	mat.set_shader_parameter("chunk", 2.0)
	mat.set_shader_parameter("foot", at.origin.y - ABOVE)
	return mat


func _part(model: Node3D, part: String, mat: Material) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.material_override = mat
	m.transform = at * from.transform
	add_child(m)
	return m


## No piso ou no patamar da porta: madeira.
func on_wood(p: Vector3) -> bool:
	var q := at.affine_inverse() * p
	return absf(q.x) < SIZE.x + 1.05 and q.z < 0.0 and q.z > -SIZE.y and q.y > -0.35


## Ocupado pelo estaleiro, pela rampa e pelo barco na areia: a praia nao poe nada aqui.
## Para o chao em volta: [meio e meias medidas, eixo da largura] do galpao e do barco no estaleiro.
func blots() -> Array:
	var x := Vector2(at.basis.x.x, at.basis.x.z).normalized()
	var mid := at * Vector3(0, 0, -SIZE.y * 0.5)
	var y := Vector2(yard.basis.x.x, yard.basis.x.z).normalized()
	return [[Vector4(mid.x, mid.z, SIZE.x + 0.1, SIZE.y * 0.5 + 0.1), x], [Vector4(yard.origin.x, yard.origin.z, 1.2, 2.9), y]]


func covers(p: Vector2, margin := 0.6) -> bool:
	var q := at.affine_inverse() * Vector3(p.x, at.origin.y, p.y)
	var shed := absf(q.x) < SIZE.x + ROOF + margin and q.z < ROOF + margin and q.z > -SIZE.y - ROOF - margin
	var rails := absf(q.x) < RAMP.x + margin and q.z > 0.0 and q.z < RAMP.y + margin
	var steps := q.x > SIZE.x and q.x < DOOR.x + margin and absf(q.z - DOOR.z) < 0.8 + margin
	var y := yard.affine_inverse() * Vector3(p.x, yard.origin.y, p.y)
	var boat := absf(y.x) < 3.6 + margin and absf(y.z) < 3.8 + margin
	return shed or rails or steps or boat
