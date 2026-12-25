class_name Sea
extends RefCounted
## O mar: a altura da agua em cada ponto (a mesma conta dos shaders), as placas que seguem o jogador, a luz, o rastro dos barcos,
## os vultos dos peixes e o som das ondas. Quem monta e o world.gd, que chama o step() a cada quadro.

var world                               # world.gd
var terrain: Terrain
var player: Player
var camera: OrbitCamera
var boat: Boat
var ship: Trawler
var spots: FishSpots
var fishing: Fishing
var hook: Hook
var day: DayNight
var weather: Weather
var lightning: Lightning
var sound := AudioStreamPlayer.new()
var material := ShaderMaterial.new()
var _quiet := ShaderMaterial.new()      # o mesmo mar sem barco, rastro nem cardume por perto, e o das placas do horizonte
var _far := ShaderMaterial.new()
var _keys: Array[StringName] = []
var _lamps: Array[OmniLight3D] = []     # os que alcancam a agua
var planes: Array[MeshInstance3D] = []  # os planos de agua, que andam junto com o jogador
static var swell_time := 0.0            # com amigos, o do dono do mundo (Net)
var state := 0.4                        # 0 mar liso, 1 tempestade: muda a altura das ondas, o balanco e a espuma
var _lead := 0                          # a traineira cujo rastro aparece
var _wake: Array[Vector4] = []          # rastro do barco (ver wake_path em water.gdshader)
var _wake_t := 0.0
var _wake_big := false


# ------------------------------------------------------------------ montar
func build() -> void:
	# 120 x 120 m em volta do jogador, com um vertice a cada 50 cm, em blocos: so os que aparecem na tela sao desenhados
	material.shader = load("res://shaders/water.gdshader")
	_quiet.shader = load("res://shaders/water_quiet.gdshader")
	_far.shader = load("res://shaders/water_far.gdshader")
	for u: Dictionary in material.shader.get_shader_uniform_list():
		_keys.append(StringName(u.name))
	material.set_shader_parameter("shore_map", terrain.shore_map)
	material.set_shader_parameter("shore_span", float(Terrain.SIZE))
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	plane.subdivide_width = 39
	plane.subdivide_depth = 39
	for i in 36:
		_piece(plane, Vector2(i % 6, i / 6) * 20.0 - Vector2(50, 50))

	# mar ate o horizonte: quatro placas em volta da malha, na mesma altura e sem sobrepor
	for away: Array in [[Vector2(0, -560), Vector2(2120, 1000)], [Vector2(0, 560), Vector2(2120, 1000)],
			[Vector2(-560, 0), Vector2(1000, 120)], [Vector2(560, 0), Vector2(1000, 120)]]:
		var slab := PlaneMesh.new()
		slab.size = away[1]
		_piece(slab, away[0])


func _piece(mesh: Mesh, offset: Vector2) -> void:
	var plane := MeshInstance3D.new()
	plane.mesh = mesh
	plane.position.y = -0.12
	plane.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	plane.material_override = _far if offset.length() > 500.0 else material
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.layers = Weather.AFLOAT
	plane.extra_cull_margin = 5.0  # as vagas passam da altura da malha
	plane.set_meta("offset", offset)
	plane.set_meta("half", (mesh as PlaneMesh).size * 0.5)
	world.add_child(plane)
	_quiet.render_priority = -1
	_far.render_priority = -1
	material.render_priority = -1     # antes de chuva, fumaca e vidro: senao a placa de mar mais perto da camera os apaga
	planes.append(plane)


func start_sound() -> void:
	var waves: AudioStreamOggVorbis = load("res://assets/sea.ogg")
	waves.loop = true
	sound.stream = waves
	sound.bus = Ambience.outside()   # dentro das casas o mar fica abafado
	sound.volume_linear = 0.0
	world.add_child(sound)
	sound.play()


# ------------------------------------------------------------------ cada quadro
func step(delta: float) -> void:
	var beach := 1.0 - smoothstep(1.0, 14.0, terrain.shore(player.position.x, player.position.z)) if world.menu == null else 1.0  # 1 na beira, 0 longe
	sound.volume_linear = 0.08 * beach * beach * Music.sea_level
	# as ondas desenhadas seguem o que esta saindo na caixa de som
	material.set_shader_parameter("clock", _clock())
	terrain.material.set_shader_parameter("clock", _clock())
	swell_time += delta
	material.set_shader_parameter("swell_time", swell_time)
	state = lerpf(0.4, 0.55, weather.cover)
	material.set_shader_parameter("sea_state", state)
	material.set_shader_parameter("storm", weather.storm)
	var hits := PackedVector4Array()
	for b: Dictionary in lightning.blasts:
		hits.append(Vector4(b.at.x, b.at.y, b.age, 1.0))
	hits.resize(3)
	material.set_shader_parameter("blasts", hits)
	# o mar nao tem fim: a malha segue o jogador, de vertice em vertice para as ondas nao tremerem
	var mid := Vector2(player.position.x, player.position.z).snappedf(0.5)
	material.set_shader_parameter("center", mid)
	for s in planes:
		var at: Vector2 = mid + s.get_meta("offset")
		s.position.x = at.x
		s.position.z = at.y
	var afloat := boat.get_global_transform_interpolated()
	material.set_shader_parameter("to_boat", afloat.affine_inverse())
	material.set_shader_parameter("boat", Vector3(afloat.origin.x, boat.speed, afloat.origin.z))
	var lead := _leading()
	var big := lead.get_global_transform_interpolated()
	material.set_shader_parameter("to_ship", big.affine_inverse())
	var others := PackedVector4Array()
	for s: Trawler in world.hulls():
		if s != lead:
			var at := s.get_global_transform_interpolated().origin
			others.append(Vector4(at.x, at.z, sin(s.rotation.y), cos(s.rotation.y)))
	others.resize(3)
	material.set_shader_parameter("other_ships", others)
	var spots_ := PackedVector4Array()
	var lays := PackedVector4Array()
	for s: Node3D in ([boat] as Array[Node3D]) + world.hulls():
		var t := s.get_global_transform_interpolated()
		var up := t.basis.y.normalized()
		var on := t.origin + up * (Boat.DRAFT if s == boat else 0.0)      # um ponto da linha d'agua
		var fall := Vector2(-up.x, -up.z) / maxf(up.y, 0.3)
		spots_.append(Vector4(on.x, on.z, sin(s.rotation.y), cos(s.rotation.y)))
		lays.append(Vector4(on.y, fall.x, fall.y, 1.0 if s == boat else 2.0))
	spots_.resize(5)
	lays.resize(5)
	material.set_shader_parameter("hug_at", spots_)
	material.set_shader_parameter("hug_lay", lays)
	if player.boat or lead.moored:
		_leave_wake(afloat * Vector3(0, 0, 1.2), boat.speed, false, delta)
	else:
		_leave_wake(big * Vector3(0, 0, -2.5), lead.speed, true, delta)
	material.set_shader_parameter("fish_spots", spots.for_shader())
	material.set_shader_parameter("rings", _rings())
	var hooked := PackedVector4Array()      # o meu peixe e os dos amigos
	var cells := PackedVector4Array()
	var looks := PackedVector2Array()
	var thrash := PackedFloat32Array()
	var gold := PackedFloat32Array()
	for f in _anglers():
		hooked.append(f.hooked)
		cells.append(Fishing.shade_cell(f.shade_id()))
		looks.append(f.hooked_look)
		thrash.append(f.thrash)
		gold.append(1.0 if Fishing.golden(f.shade_id()) else 0.0)
	hooked.resize(4)
	cells.resize(4)
	looks.resize(4)
	thrash.resize(4)
	gold.resize(4)
	material.set_shader_parameter("hooked", hooked)
	material.set_shader_parameter("hooked_cell", cells)
	material.set_shader_parameter("hooked_look", looks)
	material.set_shader_parameter("thrash", thrash)
	material.set_shader_parameter("hooked_gold", gold)
	material.set_shader_parameter("fish_cells", spots.cells())
	material.set_shader_parameter("swim_time", spots.swim)
	material.set_shader_parameter("fish_rare", spots.rares())
	material.set_shader_parameter("fish_sizes", spots.sizes())
	_light()
	_share(mid, hits)


## O mar calcula a propria luz (bask em water.gdshaderinc): recebe o sol, a luz ambiente e os seis lampioes mais perto.
func _light() -> void:
	var sun := day.sun
	var c := sun.light_color.srgb_to_linear() * (sun.light_energy if sun.visible else 0.0)
	material.set_shader_parameter("sun_dir", sun.global_basis.z)
	material.set_shader_parameter("sun_light", Vector3(c.r, c.g, c.b))
	c = day.env.ambient_light_color.srgb_to_linear() * day.env.ambient_light_energy
	material.set_shader_parameter("sky_light", Vector3(c.r, c.g, c.b))
	if _lamps.is_empty():
		for o: OmniLight3D in world.find_children("*", "OmniLight3D", true, false):
			var at := o.global_position
			if at.y < o.omni_range and terrain.shore(at.x, at.z) < o.omni_range and not ship.is_ancestor_of(o) and not lightning.is_ancestor_of(o) and not (world.menu and world.menu.is_ancestor_of(o)):
				_lamps.append(o)
	var lit: Array[OmniLight3D] = []
	for s: Trawler in world.hulls():
		lit.append(s._glow)
	for b: Dictionary in lightning.blasts:
		lit.append(b.light)
	lit.append_array(_lamps)
	lit = lit.filter(func(o: OmniLight3D) -> bool: return is_instance_valid(o) and o.is_visible_in_tree() and o.light_energy > 0.01)
	var here := camera.global_position
	lit.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
		return a.global_position.distance_to(here) - a.omni_range < b.global_position.distance_to(here) - b.omni_range)
	var spots_ := PackedVector4Array()
	var glows := PackedVector4Array()
	for o: OmniLight3D in lit.slice(0, 6):
		var at := o.global_position
		var hue := o.light_color.srgb_to_linear() * o.light_energy
		spots_.append(Vector4(at.x, at.y, at.z, o.omni_range))
		glows.append(Vector4(hue.r, hue.g, hue.b, o.omni_attenuation))
	spots_.resize(6)
	glows.resize(6)
	material.set_shader_parameter("lamps_at", spots_)
	material.set_shader_parameter("lamps_glow", glows)


## So as placas de agua com algo em cima usam o shader completo; as outras, o enxuto, com os mesmos valores.
func _share(mid: Vector2, hits: PackedVector4Array) -> void:
	for key in _keys:
		var v: Variant = material.get_shader_parameter(key)
		_quiet.set_shader_parameter(key, v)
		_far.set_shader_parameter(key, v)
	var busy := PackedVector3Array([Vector3(boat.position.x, boat.position.z, 9.0)])      # x, z e ate onde vai
	for s: Trawler in world.hulls():
		busy.append(Vector3(s.position.x, s.position.z, 8.0 if s.moored else 28.0))
	for f: Vector4 in Array(spots.for_shader()) + Array(_rings()):
		if f.w > 0.0:
			busy.append(Vector3(f.x, f.y, f.z + 1.0))
	for f in _anglers():
		if f.hooked.w > 0.0:
			busy.append(Vector3(f.hooked.x, f.hooked.y, 4.0))
	for h in hits:
		if h.w > 0.0:
			busy.append(Vector3(h.x, h.y, 8.0 + 6.5 * h.z))
	for s in planes:
		var half: Vector2 = s.get_meta("half")
		if half.x > 20.0:
			continue
		var at: Vector2 = mid + s.get_meta("offset")
		var plain := true
		for b in busy:
			var gap := ((Vector2(b.x, b.y) - at).abs() - half).max(Vector2.ZERO)
			if gap.length() < b.z:
				plain = false
				break
		var want := _quiet if plain else material
		if s.material_override != want:
			s.material_override = want


## A mira e as ondinhas do que esta na mao: a vara ou o gancho.
func _rings() -> Array[Vector4]:
	return fishing.rings if hook.state == Hook.S.AWAY else hook.rings


## A minha pesca e as dos amigos.
func _anglers() -> Array[Fishing]:
	var out: Array[Fishing] = [fishing]
	for f: Dictionary in Net.friends.values():
		if is_instance_valid(f.node):
			out.append(f.node._rod)
	return out


## O mar desenha um rastro so: o da minha traineira ou, com ela parada, o da de um amigo que navega mais perto.
func _leading() -> Trawler:
	var best := ship
	if ship.moored and not player.boat:
		var near := 60.0
		for s in Net.ships():
			var far := s.global_position.distance_to(player.global_position)
			if not s.moored and far < near:
				near = far
				best = s
	if best.get_instance_id() != _lead:
		_lead = best.get_instance_id()
		_wake.clear()
	return best


## big: o da traineira, mais comprido; ao trocar de barco o rastro recomeca.
func _leave_wake(bow: Vector3, speed: float, big: bool, delta: float) -> void:
	var now := Vector4(bow.x, bow.z, 0.0, smoothstep(0.3, 2.2, speed) * (lerpf(0.7, 1.25, clampf(speed / Trawler.SPEED, 0.0, 1.0)) if big else 1.0))
	if big != _wake_big:
		_wake_big = big
		_wake.clear()
		material.set_shader_parameter("ship_wake", big)
	if _wake.is_empty():
		_wake.resize(16)
		_wake.fill(now)
	for i in range(1, 16):
		_wake[i].z += delta
	_wake[0] = now
	_wake_t += delta
	if _wake_t >= (0.4 if big else 0.12) and speed > 0.15:
		_wake_t = 0.0
		_wake.insert(1, now)
		_wake.resize(16)
	material.set_shader_parameter("wake_path", _wake)


# ------------------------------------------------------------------ altura da agua
func _clock() -> float:
	return sound.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


## Altura da agua num ponto: a mesma conta do water.gdshader.
func level(x: float, z: float) -> float:
	var off := open(x, z)
	return -0.12 + (_beach(Vector2(x, z)) * (1.0 - off) if off < 1.0 else 0.0) + swell(x, z, off) + _blast_wave(x, z)


## Ondas da praia: a conta de beach.gdshaderinc, linha por linha.
func _beach(q: Vector2) -> float:
	var so := -0.75 - terrain.shore(terrain.level_x(q.x, q.y), q.y)
	var c := _clock() / 7.0 + 0.05 * sin(q.x * 0.21 + q.y * 0.13) + 0.04 * sin(q.y * 0.31 - q.x * 0.17)
	var r := Vector2(q.y, q.x)
	var run := maxf(_reach(q, floorf(c)) * _surge(fposmod(c, 1.0)), 0.42 * _reach(r, floorf(c + 0.5)) * _surge(fposmod(c + 0.5, 1.0)))
	return lerpf(run, 0.08, smoothstep(1.0, 8.0, so)) + 0.13 * _crest(q, so, c) + 0.06 * _crest(r, so, c + 0.5)


func _reach(q: Vector2, n: float) -> float:
	n = fposmod(n, 8.0)
	return 0.20 + 0.055 * sin(q.x * 0.35 + n * 2.1) + 0.045 * sin(q.y * 0.47 - n * 3.3) + 0.025 * sin((q.x + q.y) * 1.1 + n * 1.7)


func _surge(t: float) -> float:
	return sin(t / 0.4 * PI * 0.5) if t < 0.4 else 0.5 + 0.5 * cos((t - 0.4) / 0.6 * PI)


func _crest(q: Vector2, so: float, c: float) -> float:
	var f := fposmod(c + so / 7.0, 1.0)
	var b := (f if f < 0.5 else f - 1.0) * 7.0
	b /= 0.65 if b < 0.0 else 1.5
	var n := fposmod(floorf(c + so / 7.0 + 0.5), 8.0)
	var size := clampf(0.62 + 0.30 * sin(q.x * 0.42 - n * 2.7) + 0.28 * sin(q.y * 0.38 + n * 1.9), 0.12, 1.1)
	return exp(-b * b) * size * (1.0 - smoothstep(4.0, 10.5, so)) * smoothstep(-0.4, 1.8, so)


func open(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + 7.0 * sin(x * 0.11 + z * 0.05) + 5.0 * sin(z * 0.17 - x * 0.07)
	return smoothstep(42.0, 155.0, r)


func swell(x: float, z: float, off: float) -> float:
	var q := Vector2(x + 3.0 * sin(z * 0.071 + x * 0.023), z + 3.0 * sin(x * 0.053 - z * 0.031))
	var h := 0.10 * _wave(q, Vector2(0.62, 0.785), 19.7, 1.15, 0.6) \
		+ 0.14 * _wave(q, Vector2(0.80, 0.60), 13.0, 1.45, 0.0) \
		+ 0.09 * smoothstep(0.0, 0.5, off) * _wave(q, Vector2(0.96, 0.28), 8.3, 1.80, 1.7) \
		+ 0.055 * smoothstep(0.15, 0.7, off) * _wave(q, Vector2(0.45, 0.893), 5.7, 2.15, 4.1) \
		+ 0.032 * smoothstep(0.3, 0.9, off) * _wave(q, Vector2(0.98, -0.199), 3.9, 2.60, 2.3)
	var group := 0.75 + 0.25 * sin(q.x * 0.11 + q.y * 0.047 - swell_time * 0.3)
	h *= group * off * lerpf(0.4, 4.0, state)
	var k := weather.gale_from(off)
	if k > 0.0:
		h += k * (0.85 + 0.15 * sin(q.x * 0.05 - q.y * 0.03 + swell_time * 0.21)) * (1.15 * _wave(q, Vector2(0.80, 0.60), 38.0, 1.25, 0.4) \
			+ 0.62 * _wave(q, Vector2(0.35, 0.937), 23.0, 1.62, 2.1) \
			+ 0.32 * _wave(q, Vector2(0.98, 0.199), 12.5, 2.15, 5.0) \
			+ 0.14 * _wave(q, Vector2(0.60, -0.80), 7.5, 2.75, 1.0))
	return h


## A onda redonda de cada raio.
func _blast_wave(x: float, z: float) -> float:
	var h := 0.0
	for b: Dictionary in lightning.blasts:
		var r := Vector2(x, z).distance_to(b.at)
		var a: float = b.age
		var ring := (r - 1.5 - 6.5 * a) / 1.6
		h += 1.1 * exp(-ring * ring - a * 0.75) - 1.3 * exp(-r * r * 0.25 - a * 4.0)
	return h


func _wave(q: Vector2, dir: Vector2, length: float, speed: float, phase: float) -> float:
	return 2.0 * pow(0.5 + 0.5 * sin(q.dot(dir) * TAU / length - swell_time * speed + phase), 1.6) - 0.78
