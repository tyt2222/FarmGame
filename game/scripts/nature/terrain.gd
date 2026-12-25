class_name Terrain
extends RefCounted
## O chao da ilha: a altura em cada ponto, a beira, as trilhas, onde ha grama e a malha. Quem monta e o world.gd.

const SIZE := 140                # lado do terreno (m)
const ISLAND := 1.4              # escala da ilha: a beira fica a 29 m x isto do centro, a faixa de areia nao muda

var world                        # world.gd
var pier: Shore                 # o pier, as pedras e a ponte
var shipyard: Shipyard
var market: Market
var lighthouse: Lighthouse
var houses: Houses
var noise := FastNoiseLite.new()
var _south := 10.0
var mesh: Mesh
var material := ShaderMaterial.new()
var ground: MeshInstance3D
var shore_map: ImageTexture      # distancia ate a beira, para os shaders


func _init() -> void:
	noise.seed = 4
	noise.frequency = 0.05


## Acha a beira sul, onde fica o pier. Depois de o farol ter lugar.
func find_south() -> void:
	while shore(Shore.PIER_X, _south) > 0.0:
		_south += 0.05


func shore(x: float, z: float) -> float:  # metros ate a beira; negativo = mar
	return maxf(main_shore(x, z), lighthouse.islet(x, z))


func main_shore(x: float, z: float) -> float:
	return (29.0 + noise.get_noise_2d(x / ISLAND, z / ISLAND) * 9.0) * ISLAND - Vector2(x, z).length()


## Na frente do pier o chao e nivelado de lado a lado, senao a rampa entra torta na areia.
func level_x(x: float, z: float) -> float:
	return lerpf(x, Shore.PIER_X, smoothstep(_south - 10.0, _south - 5.0, z) * (1.0 - smoothstep(2.0, 4.5, absf(x - Shore.PIER_X))))


func height(x: float, z: float) -> float:
	x = level_x(x, z) if z > _south - 10.0 else x
	var s := shore(x, z)
	var h := clampf(s * (0.10 if s > 0.0 else 0.16), -2.2, 0.55) + smoothstep(9.0, 12.0, s) * 0.35
	return pier.bridge.flatten(x, z, houses.flatten(x, z, market.flatten(x, z, h + smoothstep(12.0, 20.0, s) * noise.get_noise_2d(x * 1.5 + 90, z * 1.5) * 0.8)))


func _trail_x(z: float) -> float:
	# endireita antes da praia para chegar de frente na rampa do pier, e acaba debaixo dela
	return lerpf(1.2 + 2.0 * sin(z * 0.22), Shore.PIER_X, smoothstep(_south - 19.0, _south - 11.0, z))


## Distancia ate a trilha principal, que vai do pier ate a praca.
func _off_trail(x: float, z: float) -> float:
	return Vector2(x - _trail_x(maxf(z, Market.CENTER.y)), minf(z - Market.CENTER.y, 0.0)).length()


## Ramal reto: sai da porta na direcao dela ate encontrar a trilha.
func ramal(from: Vector2, out: Vector2) -> Array:
	var p := from
	for i in 400:
		if absf(p.x - _trail_x(p.y)) < 0.3:
			break
		p += out * 0.05
	return [from, p]


## Caminho das palafitas: sai da trilha entre a casa da familia e o estaleiro e passa na escada de cada uma.
const STILT_TRAILS := [
	[Vector2(0.1, 26.0), Vector2(-5.0, 25.0), Vector2(-11.0, 24.2), Vector2(-17.0, 24.6), Vector2(-24.0, 27.6), Vector2(-26.4, 28.9)],
	[Vector2(-17.0, 24.6), Vector2(-22.0, 23.0), Vector2(-25.5, 19.6), Vector2(-31.0, 18.0), Vector2(-36.0, 17.2), Vector2(-40.6, 16.6), Vector2(-41.1, 15.0)],
	[Vector2(-36.0, 17.2), Vector2(-37.3, 12.0), Vector2(-37.6, 8.0), Vector2(-40.0, 6.0), Vector2(-42.6, 5.6), Vector2(-42.6, 4.0)],
]
## Caminhos da vila. Da praca saem o do norte para cada lado do casarao; a volta do oeste passa na capela, na Lia e desce ate o
## caminho das palafitas; a do leste passa na Dra. Helen e nas salinas e desce ate o caminho da ponte. Nao mexem na divisa da grama.
const MEADOW_TRAILS := [
	[Vector2(3.6, -2.6), Vector2(7.6, -6.6), Vector2(13.0, -9.6), Vector2(18.0, -8.6), Vector2(23.0, -6.0), Vector2(29.0, -3.6), Vector2(33.5, -4.0)],
	[Vector2(-1.2, -2.6), Vector2(-5.2, -6.6), Vector2(-10.5, -9.8), Vector2(-14.4, -12.4)],   # ate a capela
	[Vector2(-10.5, -9.8), Vector2(-13.8, -7.0), Vector2(-16.0, -2.0), Vector2(-16.4, 6.0), Vector2(-14.8, 12.0), Vector2(-14.3, 18.0), Vector2(-14.6, 24.4)],
	[Vector2(21.0, -7.0), Vector2(20.4, -1.0), Vector2(18.6, 6.0), Vector2(18.2, 13.0), Vector2(18.4, 19.6)],
	[Vector2(1.6, 20.6), Vector2(6.0, 21.7), Vector2(12.0, 21.7), Vector2(18.4, 19.8), Vector2(23.6, 18.7), Vector2(26.6, 20.6)],   # ate a ponte
	[Vector2(1.2, -8.4), Vector2(1.2, -3.0)],      # porta de cada casa: Abel, Jo, Lorraine, Helen, Lia, Otto, Barlow, Cecily
	[Vector2(-5.5, 1.0), Vector2(-2.0, 0.6)],
	[Vector2(8.4, 0.0), Vector2(4.4, 0.0)],
	[Vector2(15.2, -14.0), Vector2(12.8, -9.6)],
	[Vector2(-18.0, -1.6), Vector2(-16.0, -1.0)],
	[Vector2(-20.7, 18.6), Vector2(-21.2, 23.2)],
	[Vector2(-9.5, 19.1), Vector2(-9.7, 24.3)],
	[Vector2(12.3, 18.5), Vector2(12.2, 21.7)],
	[Vector2(35.8, 29.8), Vector2(37.3, 28.4), Vector2(38.8, 26.4), Vector2(40.6, 24.6), Vector2(42.3, 24.4)],   # na ilhota: da ponte ate o Toby e ate a porta do farol
	[Vector2(35.8, 29.8), Vector2(37.6, 30.4), Vector2(39.3, 30.4)],
]
var _ramals := []


func path(x: float, z: float) -> float:  # qualquer trilha: nada de planta em cima
	return maxf(maxf(road(x, z), beach_trail(x, z)), forecourt(x, z))


## O calcamento na frente do quadro de pedidos, entre a rua do casarao e a do nordeste.
const FORECOURT := [[Vector2(1.6, -7.0), Vector2(4.4, -7.0), Vector2(6.0, -6.0)], [Vector2(2.2, -5.4), Vector2(5.0, -5.4)]]


func forecourt(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.8, 1.5, _trail_distance(FORECOURT, x, z))


## Caminho das palafitas: estreito e fraco (marcado de tanto passar), e some antes de chegar na agua.
func beach_trail(x: float, z: float) -> float:
	var d := minf(_stilt_distance(x, z), _trail_distance(MEADOW_TRAILS, x, z))
	var join := _junction(x, z)   # perto da trilha principal alarga ate quase a largura dela
	d -= 0.25 * _town(x, z)       # rua calcada e um pouco mais larga
	return (1.0 - smoothstep(0.6 + 0.2 * join, 1.3 + 0.2 * join, d)) * smoothstep(1.4, 2.6, shore(x, z))


func _stilt_distance(x: float, z: float) -> float:
	return _trail_distance(STILT_TRAILS, x, z)


func _trail_distance(trails: Array, x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := INF
	var near := _near_trail(trails, q)
	for i in range(0, near.size(), 2):
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, near[i], near[i + 1])))
	return d


## So os trechos que podem ser o mais perto de alguem neste quadrado de 2 m: a conta da trilha e feita dezenas de milhares de vezes.
var _trail_cells := {}
const TRAIL_CELL := 2.0


func _near_trail(trails: Array, q: Vector2) -> PackedVector2Array:
	var name := 0 if is_same(trails, MEADOW_TRAILS) else 1 if is_same(trails, STILT_TRAILS) else 2
	var cell := Vector3i(floori(q.x / TRAIL_CELL), floori(q.y / TRAIL_CELL), name)
	var known: Variant = _trail_cells.get(cell)
	if known != null:
		return known
	var mid := (Vector2(cell.x, cell.y) + Vector2.ONE * 0.5) * TRAIL_CELL
	var far := PackedFloat32Array()
	var least := INF
	for t: Array in trails:
		for i in t.size() - 1:
			far.append(mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, t[i], t[i + 1])))
			least = minf(least, far[-1])
	var out := PackedVector2Array()
	var n := 0
	for t: Array in trails:
		for i in t.size() - 1:
			if far[n] <= least + TRAIL_CELL * 1.42:     # a diagonal do quadrado
				out.append_array([t[i], t[i + 1]])
			n += 1
	_trail_cells[cell] = out
	return out


## 1 em cima da trilha principal, 0 longe: o caminho das palafitas sai dela forte e vai se apagando.
func _junction(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.8, 11.0, _off_trail(x, z))


func road(x: float, z: float) -> float:  # trilha que cruza a ilha
	var d := _off_trail(x, z)
	# ramais retos ate a porta do estaleiro e ate a escada das casas no chao
	if _ramals.is_empty():
		_ramals.append(ramal(shipyard.door, Vector2(shipyard.at.basis.x.x, shipyard.at.basis.x.z).normalized()))
		for r: Array in houses.paths():
			_ramals.append(ramal(r[0], r[1]))
	var q := Vector2(x, z)
	for r: Array in _ramals:
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, r[0], r[1])) + 0.15)
	d = minf(d - 0.35 * _town(x, z), q.distance_to(Market.CENTER) - 3.9)   # debaixo da praca nao ha grama
	return (1.0 - smoothstep(0.7, 1.5, d)) * smoothstep(0.0, 1.5, shore(x, z))


## Onde as trilhas sao ruas de pedra: do portal ate um pouco depois da praca. 1 = calcada; na borda faltam pedras.
func _town(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(1.2, -3.0), Vector2(0.4, 20.0)))
	return (1.0 - smoothstep(9.0, 13.0, d)) * (1.0 - smoothstep(22.5, 24.5, z))


## Divisa entre o gramado e a praia do sul: segue o meio do caminho das palafitas e continua ate o mercado.
const BORDER := [Vector2(-31.0, 18.0), Vector2(-25.5, 19.6), Vector2(-22.0, 23.0), Vector2(-17.0, 24.6), Vector2(-11.0, 24.2), Vector2(-5.0, 25.0), Vector2(0.1, 26.0), Vector2(6.0, 26.6), Vector2(20.0, 25.6)]


func _border(x: float) -> float:
	for i in BORDER.size() - 1:
		if x < BORDER[i + 1].x:
			return lerpf(BORDER[i].y, BORDER[i + 1].y, clampf(inverse_lerp(BORDER[i].x, BORDER[i + 1].x, x), 0.0, 1.0))
	return BORDER[-1].y


func grass(x: float, z: float) -> float:
	# junto do caminho o gramado encosta nele; mais a oeste, onde ele so passa na areia, a grama fica longe
	var near := 1.0 - smoothstep(3.0, 8.0, _stilt_distance(x, z))
	var mid := lerpf(9.6, lerpf(12.5, 5.0, smoothstep(-30.0, -25.0, x)), near)
	return smoothstep(mid - 2.4, mid + 2.4, shore(x, z)) * (1.0 - smoothstep(-0.8, 0.8, z - _border(x)))


## O que nao muda enquanto o jogo esta aberto: a malha do chao, a colisao dela e o mapa da beira. Voltar para a ilha nao refaz.
static var _land := []


func _land_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := SIZE + 1
	for i in side:
		for j in side:
			var x := float(i) - SIZE / 2.0
			var z := float(j) - SIZE / 2.0
			st.set_color(Color(grass(x, z), road(x, z), maxf(beach_trail(x, z), forecourt(x, z)), _junction(x, z)))
			st.set_uv(Vector2(_town(x, z), 0.0))
			st.add_vertex(Vector3(x, height(x, z), z))
	for i in SIZE:
		for j in SIZE:
			for k: int in [0, side, side + 1, 0, side + 1, 1]:
				st.add_index(i * side + j + k)
	st.generate_normals()
	return st.commit()


## Distancia ate a beira, de 50 em 50 cm.
func _shore_map() -> ImageTexture:
	var cells := SIZE * 2
	var map := Image.create_empty(cells, cells, false, Image.FORMAT_RH)
	for i in cells:
		for j in cells:
			var x := (i + 0.5) * 0.5 - SIZE * 0.5
			var z := (j + 0.5) * 0.5 - SIZE * 0.5
			map.set_pixel(i, j, Color(shore(level_x(x, z), z), 0, 0))
	return ImageTexture.create_from_image(map)


## Poe o chao no mundo.
func build() -> void:
	if _land.is_empty():
		var made := _land_mesh()
		_land = [made, made.create_trimesh_shape(), _shore_map()]
	var m := MeshInstance3D.new()
	ground = m
	m.mesh = _land[0]
	mesh = m.mesh
	material.shader = load("res://shaders/terrain.gdshader")
	m.material_override = material
	world.add_child(m)
	var rock := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	solid.shape = _land[1]
	rock.add_child(solid)
	m.add_child(rock)
	shore_map = _land[2]
	material.set_shader_parameter("shore_span", float(SIZE))
	material.set_shader_parameter("shore_map", shore_map)


## O fundo, contando as pedras como terra: para a boia e os cardumes.
func bottom(x: float, z: float) -> float:
	return 0.5 if pier.covers(Vector2(x, z)) or world.hulls().any(func(s: Trawler) -> bool: return s.hit(Vector2(x, z)) > 0.0) else height(x, z)


## Onde se pisa: o chao ou o piso do pier.
func footing(x: float, z: float) -> float:
	return maxf(height(x, z), pier.deck(x, z))


func softness(p: Vector3) -> float:  # areia marca bem, trilha de terra marca pouco, grama e agua nao
	if p.y < -0.10 or _on_deck(p) or market.paved(p) or lighthouse.paved(p):
		return 0.0
	if path(p.x, p.z) > 0.5:
		if _town(p.x, p.z) > 0.5:
			return 0.0
		return 0.5
	return 1.0 if grass(p.x, p.z) < 0.45 else 0.0


func _on_deck(p: Vector3) -> bool:
	if shipyard.on_wood(p) or lighthouse.on_wood(p) or houses.on_wood(p) or pier.bridge.holds(p):
		return true
	var d := pier.deck(p.x, p.z)
	if world.hull_under(p):
		return true
	return d > -1.0 and p.y > d - 0.15


func surface(p: Vector3) -> String:
	if _on_deck(p):
		return "madeira"
	if market.paved(p) or lighthouse.paved(p):
		return "pedra"
	if height(p.x, p.z) < -0.12:
		return "agua"
	if path(p.x, p.z) > 0.5:
		return "pedra" if _town(p.x, p.z) > 0.5 else "terra"
	return "grama" if grass(p.x, p.z) >= 0.45 else "areia"
