class_name Weather
extends Node3D
## Chuva. Em que dias e horas ela cai sai so do numero do dia, entao todos os jogos no mesmo mundo veem a mesma. As gotas caem em
## volta do personagem e param no primeiro telhado, copa ou chao (mapa de alturas); os aros no mar e nas pocas sao dos
## shaders (rain.gdshaderinc). F5 liga e desliga a chuva (so em teste).
## Com amigos vale o ceu do dono do mundo (Net): quem visita pede a ele.
## Tempestade: tem os dias dela e so existe no alto-mar; perto da ilha o tempo segue o que era. F6 chama e manda embora (so em teste).

const DRY_DAYS := 2            # a historia comeca com tempo bom
const CHANCE := 0.42
const CLOSING := 0.6           # horas para o ceu fechar antes e abrir depois
const WETTING := 14.0          # segundos ate ficar tudo molhado
const DRYING := 75.0
const STORM_CHANCE := 0.25
const CALM_WAY := Vector3(-0.5, -17.0, -0.25)      # rumo e velocidade das gotas; na tempestade o vento as deita
const STORM_WAY := Vector3(-7.0, -19.0, -4.5)
const BOX := 72.0              # largura do circulo em que chove (m), como em rain_fall.gdshader
const TOP := 15.0
const GRID := 4.0              # o mapa de alturas anda aos saltos disto
const AFLOAT := 2              # camada do que se mexe na agua (mar e barcos): fica fora do mapa de alturas

static var forced := -1.0      # < 0: conforme o dia; senao, a forca da chuva

static var storm_forced := -1.0
const TESTING := true          # enquanto e teste, F4, F5 e F6 valem tambem no jogo exportado

var world
var storm := 0.0               # tempestade la fora, 0 a 1
var gale := 0.0                # quanto dela pega o jogador, onde ele esta
var cover := 0.0               # ceu fechado, 0 a 1
var rain := 0.0
var wet := 0.0
var _drops := GPUParticles3D.new()
var _splash := GPUParticles3D.new()
var _heights := GPUParticlesCollisionHeightField3D.new()
var _clock := -1.0
var _decks := {}               # barco -> os respingos dele
static var _tops := {}
var _cover := 0.0              # sem contar a tempestade
var _rain := 0.0
var _mid := Vector3.INF


## Quando chove neste dia: [das, ate, forca], em horas, ou vazio. Pode passar da meia-noite.
static func plan(day: int) -> Array:
	if day < DRY_DAYS:
		return []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("chuva %d" % day)
	if dice.randf() > CHANCE:
		return []
	var from := dice.randf_range(6.0, 21.0)
	return [from, from + dice.randf_range(2.5, 6.0), dice.randf_range(0.55, 1.0)]


## Ceu fechado e forca da chuva numa hora qualquer: Vector2(cover, rain).
static func at(day: int, hour: float) -> Vector2:
	var out := Vector2.ZERO
	for back in 2:      # a de ontem pode ainda estar caindo
		var p := plan(day - back)
		if p.is_empty():
			continue
		var h := hour + back * 24.0
		var closed := smoothstep(p[0] - CLOSING, p[0], h) * (1.0 - smoothstep(p[1], p[1] + CLOSING, h))
		var falls := smoothstep(p[0], p[0] + 0.4, h) * (1.0 - smoothstep(p[1] - 0.4, p[1], h))
		out = Vector2(maxf(out.x, closed * lerpf(0.75, 1.0, p[2])), maxf(out.y, falls * float(p[2])))
	return out


## A tempestade deste dia: [das, ate], em horas, ou vazio.
static func storm_plan(day: int) -> Array:
	if day < DRY_DAYS + 1:
		return []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("tempestade %d" % day)
	if dice.randf() > STORM_CHANCE:
		return []
	var from := dice.randf_range(8.0, 20.0)
	return [from, from + dice.randf_range(3.0, 6.0)]


static func storm_at(day: int, hour: float) -> float:
	var out := 0.0
	for back in 2:
		var p := storm_plan(day - back)
		if not p.is_empty():
			var h := hour + back * 24.0
			out = maxf(out, smoothstep(p[0], p[0] + 0.5, h) * (1.0 - smoothstep(p[1] - 0.5, p[1], h)))
	return out


## Quanto da tempestade ha onde o mar ja e isto de aberto (World._open_sea). A mesma conta esta no water.gdshader.
func gale_from(off: float) -> float:
	return storm * smoothstep(0.25, 0.62, off)


func gale_at(x: float, z: float) -> float:
	return gale_from(world._open_sea(x, z))


## Onde o jogador esta no mundo: no quarto do barco, e o lugar do barco.
func place() -> Vector2:
	var p: Vector3 = world.ship.position if world.skipper.below() else world.player.position
	return Vector2(p.x, p.z)


func _ready() -> void:
	_heights.size = Vector3(BOX + 8.0, 24.0, BOX + 8.0)
	_heights.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	_heights.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_heights.heightfield_mask = 1
	_heights.visible = false
	add_child(_heights)

	var burst := ParticleProcessMaterial.new()
	burst.gravity = Vector3.ZERO
	var ink := ShaderMaterial.new()
	ink.shader = load("res://shaders/rain_splash.gdshader")
	ink.render_priority = 1      # sempre por cima da agua, de qualquer lado que se olhe
	var patch := _droplets()
	patch.surface_set_material(0, ink)
	_setup(_splash, burst, patch, 4200, 0.34)
	_splash.emitting = false

	var fall := ShaderMaterial.new()
	fall.shader = load("res://shaders/rain_fall.gdshader")
	var streak := CylinderMesh.new()
	streak.top_radius = 0.012
	streak.bottom_radius = 0.012
	streak.height = 1.0
	streak.radial_segments = 4
	streak.rings = 0
	streak.cap_top = false
	streak.cap_bottom = false
	var pale := ShaderMaterial.new()
	pale.shader = load("res://shaders/rain_drop.gdshader")
	streak.material = pale
	_setup(_drops, fall, streak, 10000, 1.15)
	_drops.collision_base_size = 0.05
	_drops.sub_emitter = _drops.get_path_to(_splash)
	_drops.preprocess = 1.2      # quando recomeca, a chuva ja esta caindo
	_drops.emitting = false


## Respingos no conves e no teto dos barcos: andam e balancam com eles.
func _wet_decks(on: bool) -> void:
	for host: Node3D in ([world.boat] as Array[Node3D]) + world._hulls():
		var p: GPUParticles3D = _decks.get(host.get_instance_id())
		if not p:
			if not on:
				continue
			p = _deck(host)
			_decks[host.get_instance_id()] = p
			host.add_child(p)
		p.emitting = on
		p.visible = on
		p.amount_ratio = lerpf(0.15, 1.0, rain)
		if host is Trawler:
			(p.process_material as ShaderMaterial).set_shader_parameter("ceiling", Trawler.OPEN_CUT if (host as Trawler)._inside else 100.0)


func _deck(host: Node3D) -> GPUParticles3D:
	afloat(host)
	var big := host is Trawler
	var kind := "traineira" if big else "remo"
	if not _tops.has(kind):
		_tops[kind] = _find_tops(host, Vector2(1.6, 3.1) if big else Vector2(0.5, 1.4), 360 if big else 90)
	var how := ShaderMaterial.new()
	how.shader = load("res://shaders/rain_deck.gdshader")
	how.set_shader_parameter("spots", _tops[kind])
	var mesh := _droplets()
	var ink := ShaderMaterial.new()
	ink.shader = load("res://shaders/rain_splash.gdshader")
	ink.render_priority = 1
	ink.set_shader_parameter("deck", true)
	mesh.surface_set_material(0, ink)
	var p := GPUParticles3D.new()
	p.process_material = how
	p.draw_pass_1 = mesh
	p.amount = 40 if big else 6
	p.lifetime = 0.34
	p.local_coords = true
	p.fixed_fps = 60
	p.interpolate = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = AFLOAT
	p.visibility_aabb = AABB(Vector3(-3, -1, -4), Vector3(6, 6, 8))
	return p


## Pontos onde a chuva bate primeiro: raios de cima para baixo no modelo, no espaco do barco.
static func _find_tops(host: Node3D, half: Vector2, tries: int) -> ImageTexture:
	var hulls: Array = []
	for m: MeshInstance3D in host.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree() and not m.mesh is QuadMesh and m.mesh.get_aabb().size.length() > 0.5:
			hulls.append([host.global_transform.affine_inverse() * m.global_transform, m.mesh.generate_triangle_mesh()])
	var found: Array[Vector3] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in tries:
		var from := Vector3(dice.randf_range(-half.x, half.x), 6.0, dice.randf_range(-half.y, half.y))
		var best := Vector3(0, -INF, 0)
		for h: Array in hulls:
			var back: Transform3D = (h[0] as Transform3D).affine_inverse()
			var hit: Dictionary = (h[1] as TriangleMesh).intersect_ray(back * from, (back.basis * Vector3.DOWN).normalized()) if h[1] else {}
			if not hit.is_empty():
				var at_: Vector3 = (h[0] as Transform3D) * (hit.position as Vector3)
				if at_.y > best.y:
					best = at_
		if best.y > 0.05:
			found.append(best)
	if found.is_empty():
		found.append(Vector3(0, -50, 0))
	var img := Image.create(found.size(), 1, false, Image.FORMAT_RGBF)
	for i in found.size():
		img.set_pixel(i, 0, Color(found[i].x, found[i].y, found[i].z))
	return ImageTexture.create_from_image(img)


## Tira do mapa de alturas tudo o que e deste barco (ou do mar).
static func afloat(host: Node) -> void:
	for m: Node in [host] + host.find_children("*", "GeometryInstance3D", true, false):
		if m is GeometryInstance3D:
			(m as GeometryInstance3D).layers = AFLOAT


## As cinco gotinhas de um respingo num desenho so; o rain_splash.gdshader joga cada uma para um lado.
func _droplets() -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.03
	var one := box.get_mesh_arrays()
	var pen := SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		for i: int in one[Mesh.ARRAY_INDEX]:
			pen.set_uv2(Vector2(k, 0))
			pen.add_vertex(one[Mesh.ARRAY_VERTEX][i])
	return pen.commit()


func _setup(p: GPUParticles3D, how: Material, mesh: Mesh, count: int, life: float) -> void:
	p.process_material = how
	p.draw_pass_1 = mesh
	p.amount = count
	p.lifetime = life
	p.local_coords = false
	p.fixed_fps = 60
	p.interpolate = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	p.visibility_aabb = AABB(Vector3(-BOX, -30, -BOX), Vector3(BOX * 2.0, 60, BOX * 2.0))
	add_child(p)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("rain", 0.0)
	RenderingServer.global_shader_parameter_set("wet", 0.0)


func _process(delta: float) -> void:
	step(delta)
	var out: bool = not world.day.inside()
	var on := rain > 0.01 and out
	_drops.emitting = on
	_drops.visible = rain > 0.0 and out
	_splash.visible = _drops.visible
	_heights.visible = on
	_wet_decks(on)
	if on:
		_drops.amount_ratio = lerpf(0.15, 1.0, rain)
		_follow()


## O que o relogio manda agora. Se a hora pulou, o molhado pula junto.
func step(delta: float) -> void:
	var now := DayNight.day * 24.0 + DayNight.hour
	var jumped := absf(now - _clock) > 0.1
	_clock = now
	var want := at(DayNight.day, DayNight.hour) if forced < 0.0 else Vector2(1.0 if forced > 0.0 else 0.0, forced)
	var quick := 1.0 if jumped else delta / 4.0       # o F5 tambem chega aos poucos
	_cover = move_toward(_cover, want.x, quick)
	_rain = move_toward(_rain, want.y, quick)
	storm = move_toward(storm, storm_at(DayNight.day, DayNight.hour) if storm_forced < 0.0 else storm_forced, 1.0 if jumped and storm_forced < 0.0 else delta / 6.0)
	if storm > 0.0 and world.player and world.houses.inside in ["", Skipper.ROOM]:
		var here := place()
		gale = move_toward(gale, gale_at(here.x, here.y), delta / 3.0)
	else:
		gale = 0.0
	cover = maxf(_cover, gale)
	rain = maxf(_rain, gale)
	if jumped:
		wet = clampf(rain * 1.6, 0.0, 1.0)
	elif rain > 0.02:
		wet = move_toward(wet, 1.0, delta / WETTING * rain)
	else:
		wet = move_toward(wet, 0.0, delta / DRYING)
	RenderingServer.global_shader_parameter_set("rain", rain)
	RenderingServer.global_shader_parameter_set("wet", wet)


## A chuva cai em volta de quem a camera segue, e girar a camera nao mexe nela. Nas cenas, cai onde a camera olha.
func _follow() -> void:
	var eye := get_viewport().get_camera_3d()
	if not eye:
		return
	var ahead := -eye.global_basis.z
	var far := clampf(eye.global_position.y / maxf(-ahead.y, 0.01), 5.0, 16.0)
	var mid := eye.global_position + ahead * far
	if eye is OrbitCamera:
		mid = (eye as OrbitCamera).target.global_position
	var jumped := Vector2(mid.x - _mid.x, mid.z - _mid.z).length() > 12.0
	_mid = mid
	var way := CALM_WAY.lerp(STORM_WAY, gale)
	(_drops.process_material as ShaderMaterial).set_shader_parameter("way", way)
	# nasce contra o vento, para cair em volta de quem olha
	_drops.global_position = Vector3(mid.x - way.x * 0.8, TOP if eye is OrbitCamera else maxf(TOP, eye.global_position.y + 3.0), mid.z - way.z * 0.8)
	_splash.global_position = _drops.global_position      # so para a camera saber onde eles estao
	var spot := Vector3(snappedf(mid.x, GRID), 9.0, snappedf(mid.z, GRID))
	if _heights.global_position != spot:
		_heights.global_position = spot
	if jumped:
		_drops.restart()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (TESTING or OS.is_debug_build()) or not e is InputEventKey or not e.pressed or e.echo or world.menu != null:
		return
	if e.physical_keycode == KEY_F5:
		Net.order_sky(0.0 if _rain > 0.0 else 1.0, storm_forced)
	elif e.physical_keycode == KEY_F6:
		Net.order_sky(forced, 0.0 if storm > 0.5 or storm_forced > 0.0 else 1.0)


## O ceu mandado: o meu ou o do dono do mundo. Avisa quando a tempestade muda.
static func obey(falls: float, gales: float) -> void:
	forced = clampf(falls, -1.0, 1.0)
	gales = clampf(gales, -1.0, 1.0)
	if gales == storm_forced:
		return
	storm_forced = gales
	if gales > 0.0:
		Net.panel.toast("Tempestade no alto-mar: navegue para longe da ilha.")
	elif gales == 0.0:
		Net.panel.toast("A tempestade está passando.")
