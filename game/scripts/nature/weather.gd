class_name Weather
extends Node3D
## Chuva. Em que dias e horas ela cai sai so do numero do dia, entao todos os jogos no mesmo mundo veem a mesma. As gotas caem em
## volta do personagem e param no primeiro telhado, copa ou chao (mapa de alturas); os aros no mar e nas pocas sao dos
## shaders (rain.gdshaderinc). F5 liga e desliga a chuva (so em teste).

const DRY_DAYS := 2            # a historia comeca com tempo bom
const CHANCE := 0.42
const CLOSING := 0.6           # horas para o ceu fechar antes e abrir depois
const WETTING := 14.0          # segundos ate ficar tudo molhado
const DRYING := 75.0
const BOX := 72.0              # largura do circulo em que chove (m), como em rain_fall.gdshader
const TOP := 15.0
const GRID := 4.0              # o mapa de alturas anda aos saltos disto; navegando, menores, para acompanhar o barco

static var forced := -1.0      # < 0: conforme o dia; senao, a forca da chuva

var world
var cover := 0.0               # ceu fechado, 0 a 1
var rain := 0.0
var wet := 0.0
var _drops := GPUParticles3D.new()
var _splash := GPUParticles3D.new()
var _heights := GPUParticlesCollisionHeightField3D.new()
var _clock := -1.0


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


func _ready() -> void:
	_heights.size = Vector3(BOX + 8.0, 24.0, BOX + 8.0)
	_heights.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	_heights.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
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
	cover = move_toward(cover, want.x, quick)
	rain = move_toward(rain, want.y, quick)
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
	var jumped := Vector2(mid.x - _drops.global_position.x, mid.z - _drops.global_position.z).length() > 12.0
	_drops.global_position = Vector3(mid.x, TOP if eye is OrbitCamera else maxf(TOP, eye.global_position.y + 3.0), mid.z)
	_splash.global_position = _drops.global_position      # so para a camera saber onde eles estao
	var grid := GRID if world.ship.moored else 1.5
	var spot := Vector3(snappedf(mid.x, grid), 9.0, snappedf(mid.z, grid))
	if _heights.global_position != spot:
		_heights.global_position = spot
	if jumped:
		_drops.restart()


func _unhandled_key_input(e: InputEvent) -> void:
	if OS.is_debug_build() and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F5:
		forced = 0.0 if rain > 0.0 else 1.0
