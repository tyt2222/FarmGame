class_name FishSpots
extends Node3D
## Cardumes: pontos do mar com bolhas, sombras nadando e um circulo de espuma. So neles ha peixe, e a sombra nao conta qual.
## Bolhas, espuma e sombras sao desenhadas no water.gdshader (fish_spots); aqui fica o sorteio.

const COUNT := 6
const NEAR_SHORE := 3      # quantos ficam ao alcance de quem pesca da praia
const FORGET := 55.0       # longe do jogador, o cardume muda de lugar
const CLEAR := 3.2         # nenhum raso nem areia a menos disso (m)
const SURF := 7.6          # daqui ate a beira quebram as ondas da praia: nada de cardume (m)
const DEEP := 16.0         # mais longe que isso da beira: cardume de alto-mar (maior, mais escuro, peixe grande)

var sea_level := func(_x: float, _z: float) -> float: return 0.0
var ground := func(_x: float, _z: float) -> float: return -2.0
var to_shore := func(_x: float, _z: float) -> float: return 99.0   # metros ate a beira
var player: Node3D
var spots: Array[Dictionary] = []   # {pos, radius, life, show, fish, held, wait, deep, kind: a especie}


func _ready() -> void:
	for i in COUNT:
		spots.append({"pos": Vector2.ZERO, "radius": 1.0, "life": 0.0, "show": 0.0, "fish": 0, "held": false, "wait": i * 0.2, "deep": false, "kind": "sardinha"})


## O cardume que cobre este ponto, ou vazio.
func at(p: Vector3) -> Dictionary:
	for s in spots:
		if s.show > 0.4 and s.life > 0.0 and s.pos.distance_to(Vector2(p.x, p.z)) < s.radius + 0.25:
			return s
	return {}


## Tirou um peixe: depois de alguns, o cardume vai embora.
func take(s: Dictionary) -> void:
	s.fish -= 1
	if s.fish <= 0:
		s.life = 0.0


func _process(delta: float) -> void:
	for i in COUNT:
		var s := spots[i]
		var away: float = s.pos.distance_to(Vector2(player.global_position.x, player.global_position.z))
		if not s.held:
			s.life -= delta
			if away > FORGET:
				s.life = 0.0
		s.show = move_toward(s.show, 1.0 if s.life > 0.0 else 0.0, delta / 1.5)
		if s.show <= 0.0 and s.life <= 0.0:
			s.wait -= delta
			if s.wait <= 0.0:
				s.wait = randf_range(2.0, 6.0) if _place(s, i < NEAR_SHORE) else 0.5


func _place(s: Dictionary, shore: bool) -> bool:
	var me := Vector2(player.global_position.x, player.global_position.z)
	for attempt in 12:
		var p := Vector2.ZERO
		if shore and me.length() < 60.0:  # na frente da praia, a um arremesso de quem esta no raso
			var dir := Vector2.from_angle(me.angle() + randf_range(-1.1, 1.1))
			var r := 18.0
			while ground.call(dir.x * r, dir.y * r) > -0.45 and r < 60.0:
				r += 0.25
			p = dir * (r + randf_range(5.6, 7.4))
		else:
			p = me + Vector2.from_angle(randf() * TAU) * randf_range(9.0, 28.0)
		var ok: bool = ground.call(p.x, p.y) < -0.60 and to_shore.call(p.x, p.y) > SURF and _open_water(p)
		for o in spots:
			if not is_same(o, s) and (o.show > 0.0 or o.life > 0.0) and o.pos.distance_to(p) < 6.0:
				ok = false
		if ok:
			s.pos = p
			s.deep = to_shore.call(p.x, p.y) > DEEP
			s.kind = Fishing.draw(s.deep)
			s.radius = randf_range(1.45, 1.85) if s.deep else randf_range(0.85, 1.15)
			s.life = randf_range(60.0, 120.0)
			s.fish = randi_range(3, 5) if s.deep else randi_range(2, 4)
			return true
	return false


func _open_water(p: Vector2) -> bool:
	for r: float in [CLEAR * 0.4, CLEAR * 0.7, CLEAR]:
		for i in 24:
			var q := p + Vector2.from_angle(TAU * i / 24.0) * r
			if ground.call(q.x, q.y) > -0.42:
				return false
	return true


## Para o water.gdshader: x, z, raio, forca (+2 no de alto-mar).
func for_shader() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for s in spots:
		out.append(Vector4(s.pos.x, s.pos.y, s.radius, smoothstep(0.0, 1.0, s.show) + (2.0 if s.deep else 0.0)))
	return out


## O vulto dos cardumes, igual para toda especie: o recorte em fish_shade.png, e o comprimento e quantos nadam.
func cells() -> PackedVector4Array:
	return PackedVector4Array(spots.map(func(_s: Dictionary) -> Vector4: return Fishing.shade_cell(Fishing.ANY)))


func sizes() -> PackedVector2Array:
	return PackedVector2Array(spots.map(func(s: Dictionary) -> Vector2: return Vector2(1.1, 3.0) if s.deep else Vector2(0.75, 4.0)))
