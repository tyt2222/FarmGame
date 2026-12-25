class_name FishSpots
extends Node3D
## Cardumes: pontos do mar com bolhas, sombras nadando e um circulo de espuma. So neles ha peixe, e a sombra e a da especie.
## Num ou noutro nada um raro (Fishing.RARE), diferente dos outros: e ele que morde primeiro, e quem o fisga o tira dali.
## Bolhas, espuma e sombras sao desenhadas no water.gdshader (fish_spots); aqui fica o sorteio.
## Com amigos os cardumes sao os mesmos para todos: o dono do mundo sorteia e conta (tell); quem visita so ouve (hear).

const COUNT := 6
const NEAR_SHORE := 3      # quantos ficam ao alcance de quem pesca da praia
const FORGET := 55.0       # longe do jogador, o cardume muda de lugar
const CLEAR := 3.2         # nenhum raso nem areia a menos disso (m)
const SURF := 7.6          # daqui ate a beira quebram as ondas da praia: nada de cardume (m)
const TOGETHER := 30.0     # amigos mais perto que isso dividem os mesmos cardumes
const DEEP := 16.0         # mais longe que isso da beira: cardume de alto-mar (maior, mais escuro, peixe grande)

var sea_level := func(_x: float, _z: float) -> float: return 0.0
var ground := func(_x: float, _z: float) -> float: return -2.0
var to_shore := func(_x: float, _z: float) -> float: return 99.0   # metros ate a beira
var player: Node3D
var spots: Array[Dictionary] = []   # os COUNT que aparecem: {id, pos, radius, life, show, fish, held, by, wait, deep, kind: a especie, rare: o raro ou ""}
var _groups := {}           # em volta de quem nascem -> COUNT cardumes: 0 eu, ou o numero do amigo
var _known := {}            # numa visita: numero -> cardume, como o dono contou
var _next := 1
var swim := 0.0            # relogio do nado, para o water.gdshader


func _ready() -> void:
	if Net.visiting():
		spots = _group()
	else:
		_groups[0] = _group()
		spots.assign(_groups[0])


func _group() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in COUNT:
		out.append(_blank(i * 0.2))
	return out


func _blank(wait: float) -> Dictionary:
	return {"id": 0, "pos": Vector2.ZERO, "radius": 1.0, "life": 0.0, "show": 0.0, "fish": 0, "held": false, "by": false, "wait": wait, "deep": false, "kind": "sardinha", "rare": "", "pick": false, "on": false}


func _all() -> Array:
	if Net.visiting():
		return _known.values()
	var out := []
	for g: Array in _groups.values():
		out.append_array(g)
	return out


## O cardume que cobre este ponto, ou vazio.
func at(p: Vector3) -> Dictionary:
	for s in spots:
		if s.show > 0.4 and s.life > 0.0 and s.pos.distance_to(Vector2(p.x, p.z)) < s.radius + 0.25:
			return s
	return {}


## Tirou um peixe: depois de alguns, o cardume vai embora.
func take(s: Dictionary) -> void:
	if Net.visiting():
		Net.took_fish(s.id)
		return
	s.fish -= 1
	if s.fish <= 0 and not s.by:      # ainda ha um amigo com a boia ali: espera por ele
		s.life = 0.0


## A aula do Jonah: um cardume de sardinhas neste ponto, que nao vai embora. Numa visita quem manda nos cardumes e o dono do mundo.
func teach(p: Vector2) -> Dictionary:
	if Net.visiting():
		return {}
	for s: Dictionary in _all():      # os que estiverem em cima dali vao embora
		if s.pos.distance_to(p) < 5.0:
			s.life = 0.0
	var s: Dictionary = spots[COUNT - 1]
	s.merge({"id": _next, "pos": p, "radius": 1.5, "life": 9999.0, "show": 0.0, "fish": 99, "held": false, "wait": 0.0, "deep": false, "kind": "sardinha", "rare": ""}, true)
	_next += 1
	return s


## Um amigo tirou um peixe deste.
func taken(id: int) -> void:
	for s: Dictionary in _all():
		if s.id == id and s.life > 0.0:
			s.fish -= 1


## Fisgou o raro: pescado ou nao, ele nao volta para o cardume.
func claim(s: Dictionary) -> void:
	if s.get("rare", "") == "":
		return
	s.rare = ""
	if Net.visiting():
		Net.claim_rare(s.id)


## Um amigo fisgou o raro deste.
func claimed(id: int) -> void:
	for s: Dictionary in _all():
		if s.id == id:
			s.rare = ""


## Para testar (F8): o cardume mais perto troca de raro.
func next_rare() -> void:
	if Net.visiting():
		return
	var me := Vector2(player.global_position.x, player.global_position.z)
	var near := spots.filter(func(s: Dictionary) -> bool: return s.life > 0.0 and s.show > 0.4)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.distance_to(me) < b.pos.distance_to(me))
	if not near.is_empty():
		var all := _rares()
		near[0].rare = all[(all.find(near[0].rare) + 1) % all.size()]


func _process(delta: float) -> void:
	swim += delta
	if not Net.visiting():
		_live(delta)
	_pick(delta)


## Os cardumes nascem, duram e mudam de lugar em volta de cada jogador. Numa visita quem faz isso e o dono do mundo.
func _live(delta: float) -> void:
	var near := {0: Vector2(player.global_position.x, player.global_position.z)}
	var busy := {}
	for id: int in Net.friends:
		var f: Variant = Net.friends[id].node
		if is_instance_valid(f) and f.sailed:
			near[id] = f.place()
			busy[f.shoal()] = true
	for id: int in near:
		if not _groups.has(id):
			_groups[id] = _group()
	for id: int in _groups.keys():
		var gone := not near.has(id)
		var crowded := near.keys().any(func(k: int) -> bool: return not gone and k < id and near[k].distance_to(near[id]) < TOGETHER)
		for i in COUNT:
			var s: Dictionary = _groups[id][i]
			s.by = s.id != 0 and busy.has(s.id)
			if not s.held and not s.by:
				s.life -= delta
				if s.fish <= 0 or near.values().all(func(p: Vector2) -> bool: return p.distance_to(s.pos) > FORGET):
					s.life = 0.0
			if s.show <= 0.0 and s.life <= 0.0 and not gone and not crowded:
				s.wait -= delta
				if s.wait <= 0.0:
					s.wait = randf_range(2.0, 6.0) if _place(s, i < NEAR_SHORE, near[id]) else 0.5
		if gone and _groups[id].all(func(s: Dictionary) -> bool: return s.life <= 0.0):
			_groups.erase(id)


## A agua so desenha COUNT: os mais perto de mim, trocando um por outro quando o de antes ja sumiu.
func _pick(delta: float) -> void:
	var me := Vector2(player.global_position.x, player.global_position.z)
	var alive := _all().filter(func(s: Dictionary) -> bool: return s.life > 0.0)
	if alive.size() > COUNT:
		var far := func(s: Dictionary) -> float: return s.pos.distance_to(me) - (1000.0 if s.held else 0.0) - (8.0 if s.on else 0.0)
		alive.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return far.call(a) < far.call(b))
		alive.resize(COUNT)
	for s in spots:
		s.pick = false
	for s: Dictionary in alive:
		s.pick = true
	for s in spots:
		s.on = true
		s.show = move_toward(s.show, 1.0 if s.pick else 0.0, delta / 1.5)
	var waiting := alive.filter(func(s: Dictionary) -> bool: return not s.on)
	for i in COUNT:
		if waiting.is_empty():
			break
		if not spots[i].pick and spots[i].show <= 0.0:
			spots[i].on = false
			spots[i] = waiting.pop_front()
			spots[i].on = true


# ------------------------------------------------------------------ com amigos (Net)
func tell() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for s: Dictionary in _all():
		if s.life > 0.0:
			out.append_array([s.id, s.pos.x, s.pos.y, s.radius, 1.0 if s.deep else 0.0, _kinds().find(s.kind), _rares().find(s.rare)])
	return out


func hear(all: PackedFloat32Array) -> void:
	var now := {}
	for i in range(0, all.size() - 6, 7):
		var id := int(all[i])
		var s: Dictionary = _known[id] if _known.has(id) else _blank(0.0)
		s.merge({"id": id, "pos": Vector2(all[i + 1], all[i + 2]), "radius": clampf(all[i + 3], 0.5, 3.0), "life": 1.0, "deep": all[i + 4] > 0.5,
			"kind": _kinds()[clampi(int(all[i + 5]), 0, Fishing.FISH.size() - 1)], "rare": _rares()[clampi(int(all[i + 6]), 0, Fishing.RARE.size())]}, true)
		now[id] = s
	for id: int in _known:
		if not now.has(id):
			_known[id].life = 0.0      # foi embora: some aos poucos
	_known = now


static func _kinds() -> Array:
	return Fishing.FISH.map(func(f: Dictionary) -> String: return f.id)


static func _rares() -> Array:
	return [""] + Fishing.RARE.keys()


func _place(s: Dictionary, shore: bool, me: Vector2) -> bool:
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
		for o: Dictionary in _all():
			if not is_same(o, s) and (o.show > 0.0 or o.life > 0.0) and o.pos.distance_to(p) < 6.0:
				ok = false
		if ok:
			s.id = _next
			_next += 1
			s.pos = p
			s.deep = to_shore.call(p.x, p.y) > DEEP
			s.kind = Fishing.draw(s.deep)
			s.rare = Fishing.draw_rare()
			s.radius = randf_range(1.75, 2.05) if s.deep else randf_range(1.15, 1.40)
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


## O vulto da especie de cada cardume: o recorte em fish_shade.png, e o comprimento, quantos nadam (os grandes, menos) e
## quantos deles sairam da roda atras de uma isca, minha ou de um amigo.
func cells() -> PackedVector4Array:
	return PackedVector4Array(spots.map(func(s: Dictionary) -> Vector4: return Fishing.shade_cell(s.kind)))


func sizes() -> PackedVector3Array:
	return PackedVector3Array(spots.map(func(s: Dictionary) -> Vector3:
		var long := Fishing.school_long(s.kind)
		var away := 1 if s.held else 0
		for f: Dictionary in Net.friends.values():
			if is_instance_valid(f.node) and f.node.shoal() == s.id:
				away += 1
		return Vector3(long, 4.0 if long < 0.7 else 3.0, away)))


## Onde esta agora o primeiro peixe da roda: x, z e rumo. A mesma conta do water.gdshader.
func leader(s: Dictionary) -> Vector3:
	var i := maxi(spots.find(s), 0)
	var r: Dictionary = Fishing.RARE.get(s.rare, {})
	var a: float = (swim * (0.38 if s.deep else 0.55) + i * 9.0) * r.get("swim", 1.0)
	var orbit: float = s.radius * (r.orbit if not r.is_empty() else 0.70 + 0.05 * sin(swim * 0.9))
	return Vector3(s.pos.x + cos(a) * orbit, s.pos.y + sin(a) * orbit, atan2(-sin(a), cos(a)))


## O raro que nada entre eles: comprimento (0 = nenhum), quao depressa, em que volta, e 1 se e de ouro.
func rares() -> PackedVector4Array:
	return PackedVector4Array(spots.map(func(s: Dictionary) -> Vector4:
		if s.rare == "":
			return Vector4.ZERO
		var id := "%s:%s" % [s.kind, s.rare]
		var r: Dictionary = Fishing.RARE[s.rare]
		return Vector4(Fishing.school_long(id), r.swim, r.orbit, 1.0 if Fishing.golden(id) else 0.0)))
