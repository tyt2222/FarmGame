class_name DayNight
extends Node3D
## Dia e noite: a hora anda, o sol cruza o ceu de leste para oeste, a lua toma o lugar dele, e ao escurecer acendem os postes e as
## janelas. Os shaders sem luz leem daylight e lamps (globais, em project.godot). F4 adianta uma hora (so em teste).

const HOUR := 60.0        # segundos de verdade em cada hora do jogo: o dia inteiro dura 24 minutos
const SUN := Vector2(5.5, 18.8)     # nasce e se poe
const MOON := Vector2(19.3, 5.1)
## hora, cor e forca do sol (ou da lua), cor e forca da luz ambiente, fundo. As 9h e a luz para a qual a ilha foi pintada.
const LOOK := [
	[0.0, Color("#8fb2ff"), 0.34, Color("#5a74bd"), 0.46, Color("#0b1c36")],
	[4.6, Color("#8fb2ff"), 0.30, Color("#5a74bd"), 0.46, Color("#0d2140")],
	[5.3, Color("#ff9a6a"), 0.00, Color("#7480bb"), 0.48, Color("#27405f")],
	[6.4, Color("#ffa470"), 0.95, Color("#a3a0d2"), 0.60, Color("#3f5f78")],
	[8.0, Color("#ffc685"), 1.08, Color("#9db2e2"), 0.57, Color("#235470")],
	[9.0, Color("#ffd595"), 1.08, Color("#9db2e2"), 0.55, Color("#1b4c66")],
	[15.5, Color("#ffd595"), 1.08, Color("#9db2e2"), 0.55, Color("#1b4c66")],
	[17.2, Color("#ffa14e"), 1.30, Color("#aa9dcc"), 0.62, Color("#54586f")],
	[18.3, Color("#ff7844"), 1.05, Color("#a487c0"), 0.62, Color("#5a4263")],
	[19.05, Color("#ff7548"), 0.00, Color("#6a74b6"), 0.48, Color("#233158")],
	[20.2, Color("#8fb2ff"), 0.34, Color("#5a74bd"), 0.46, Color("#0b1c36")],
	[24.0, Color("#8fb2ff"), 0.34, Color("#5a74bd"), 0.46, Color("#0b1c36")],
]

## O ceu, que so aparece com a camera deitada: hora, alto, meio e horizonte (onde o mar some).
const SKY := [
	[0.0, Color("#0a1530"), Color("#142a4e"), Color("#24456a")],
	[4.6, Color("#0d1a38"), Color("#1c3358"), Color("#33527a")],
	[5.3, Color("#2b3a69"), Color("#7d7199"), Color("#e39c8a")],
	[6.4, Color("#4f7da6"), Color("#b5abb8"), Color("#fbc08f")],
	[8.0, Color("#3b7da8"), Color("#80b8c9"), Color("#e6e0c9")],
	[15.5, Color("#3b7da8"), Color("#80b8c9"), Color("#e6e0c9")],
	[17.2, Color("#4f7fa3"), Color("#c4b0a4"), Color("#fcbf78")],
	[18.3, Color("#4c4c88"), Color("#cb7389"), Color("#ff9355")],
	[19.05, Color("#222f5c"), Color("#574f80"), Color("#a8687a")],
	[20.2, Color("#0a1530"), Color("#142a4e"), Color("#24456a")],
	[24.0, Color("#0a1530"), Color("#142a4e"), Color("#24456a")],
]

const INDOORS := 9.0      # dentro das casas a luz e sempre a desta hora

static var hour := 9.0    # continua ao ir para a tela de personagem e voltar
static var day := 0       # dias desde o comeco; o primeiro e uma segunda-feira

var env: Environment
var sun: DirectionalLight3D
var running := true       # parado no menu principal
var shown := -1.0         # hora mostrada no lugar da verdadeira (fim de tarde do menu); < 0 = a verdadeira
var lamps := 0.0          # 0 de dia, 1 com tudo aceso
var village: Village
var houses: Houses
var lighthouse: Lighthouse
var sea: ShaderMaterial
var horizon := Color.WHITE
var weather: Weather      # as nuvens de chuva apagam o sol
var _sky := ShaderMaterial.new()


const SEASON := 28        # dias
const SEASONS := ["primavera", "verão", "outono", "inverno"]


static func season() -> int:
	return day / SEASON % 4


## "16 de primavera"
static func date() -> String:
	return "%d de %s" % [day % SEASON + 1, SEASONS[season()]]


## 0 = segunda ... 6 = domingo
static func weekday() -> int:
	return posmod(day, 7)


## Adianta as horas; passando da meia-noite, muda o dia.
static func advance(hours: float) -> void:
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1


static func clock() -> String:
	var m := int(hour * 60.0 + 0.001) % 1440
	return "%02d:%02d" % [m / 60, m % 60]


func _ready() -> void:
	_sky.shader = load("res://shaders/menu_sky.gdshader")
	var dome := Sky.new()
	dome.sky_material = _sky
	dome.radiance_size = Sky.RADIANCE_SIZE_32
	dome.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = dome
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED


## O ceu so e desenhado quando a borda de cima da tela passa do horizonte.
func _show_sky() -> void:
	var cam := get_viewport().get_camera_3d()
	var up := false
	if cam and not inside():
		up = cam.project_ray_normal(Vector2.ZERO).y > -0.03 or cam.project_ray_normal(Vector2(get_viewport().get_visible_rect().size.x, 0)).y > -0.03
	env.background_mode = Environment.BG_SKY if up else Environment.BG_COLOR


func _paint_sky(hour: float) -> void:
	var i := 0
	while hour >= SKY[i + 1][0]:
		i += 1
	var t := smoothstep(SKY[i][0], SKY[i + 1][0], hour)
	var c: Array = [1, 2, 3].map(func(k: int) -> Color: return (SKY[i][k] as Color).lerp(SKY[i + 1][k], t))
	if weather and weather.cover > 0.0:
		var gray := [Color("#5d6c78"), Color("#7f8e97"), Color("#a9b4b6")]
		for k in 3:
			c[k] = (c[k] as Color).lerp((gray[k] as Color) * clampf((c[1] as Color).get_luminance() / 0.68, 0.12, 1.0), 0.88 * weather.cover)
			c[k] = (c[k] as Color).darkened(0.38 * weather.gale).lerp(Color("#aab6e6"), 0.45 * weather.world.lightning.flash)
			c[k].a = 1.0
	_sky.set_shader_parameter("cover", weather.cover if weather else 0.0)
	horizon = c[2]
	_sky.set_shader_parameter("zenith", c[0])
	_sky.set_shader_parameter("middle", c[1])
	_sky.set_shader_parameter("horizon", c[2])
	_sky.set_shader_parameter("cloud_lit", (c[2] as Color).lerp(Color.WHITE, 0.55 * (c[2] as Color).get_luminance()))
	_sky.set_shader_parameter("cloud_dim", (c[1] as Color).lerp(c[2], 0.25))
	sea.set_shader_parameter("haze", c[2])


func _process(delta: float) -> void:
	_show_sky()
	if not running:
		return
	advance(delta / HOUR)
	refresh()


func refresh() -> void:
	var hour := shown if shown >= 0.0 else DayNight.hour
	lamps = maxf(smoothstep(17.5, 18.8, hour), 1.0 - smoothstep(5.3, 6.3, hour))
	if shown >= 0.0:      # no menu as janelas acendem mais cedo
		lamps = maxf(lamps, smoothstep(16.5, 17.2, hour))
	_shine(INDOORS if inside() else hour)
	_paint_sky(hour)
	RenderingServer.global_shader_parameter_set("daylight", _daylight())
	RenderingServer.global_shader_parameter_set("lamps", lamps)
	village.light_up(lamps)
	houses.light_up(lamps, hour, _daylight())


func inside() -> bool:
	return houses.inside != "" or houses.peek or (lighthouse and lighthouse.inside)


## Poe o sol (ou a lua), a luz ambiente e o fundo de uma hora.
func _shine(hour: float) -> void:
	var i := 0
	while hour >= LOOK[i + 1][0]:
		i += 1
	var a: Array = LOOK[i]
	var b: Array = LOOK[i + 1]
	var t := smoothstep(a[0], b[0], hour)
	sun.light_color = (a[1] as Color).lerp(b[1], t)
	sun.light_energy = lerpf(a[2], b[2], t)
	sun.visible = sun.light_energy > 0.005
	env.ambient_light_color = (a[3] as Color).lerp(b[3], t)
	env.ambient_light_energy = lerpf(a[4], b[4], t)
	env.background_color = (a[5] as Color).lerp(b[5], t)
	if weather and not inside():
		var gray := weather.cover
		sun.light_color = sun.light_color.lerp(Color("#c3d2de"), 0.7 * gray)
		sun.light_energy *= 1.0 - 0.74 * gray
		env.ambient_light_color = env.ambient_light_color.lerp(Color("#a3b4c4"), 0.6 * gray)
		env.ambient_light_energy *= 1.0 + 0.22 * gray
		env.background_color = env.background_color.lerp(horizon, 0.3 * gray)
		sun.light_energy *= 1.0 - 0.45 * weather.gale
		env.ambient_light_energy *= 1.0 - 0.30 * weather.gale
		var flash: float = weather.world.lightning.flash
		if flash > 0.0:      # o clarao do raio
			env.ambient_light_color = env.ambient_light_color.lerp(Color("#c4ceff"), flash)
			env.ambient_light_energy += 0.42 * flash
	if running:      # no menu a nevoa e do MainMenu
		var veil := weather.rain if weather and not inside() else 0.0
		# nevoa rala ao amanhecer e um veu dourado no fim da tarde, na cor do horizonte
		var dry := 1.0 - veil
		var dawn := smoothstep(4.8, 5.8, hour) * (1.0 - smoothstep(6.8, 8.6, hour)) * dry
		var dusk := smoothstep(16.4, 17.6, hour) * (1.0 - smoothstep(18.5, 19.4, hour)) * dry
		if inside():
			dawn = 0.0
			dusk = 0.0
		env.fog_enabled = maxf(veil, maxf(dawn, dusk)) > 0.01
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = horizon
		env.fog_sky_affect = 0.0
		env.fog_depth_begin = lerpf(12.0, 16.0, veil)
		env.fog_depth_end = lerpf(130.0, 80.0, weather.gale if weather else 0.0)
		env.fog_depth_curve = 0.8
		env.fog_density = lerpf(0.55, 0.85, weather.gale if weather else 0.0) * veil + 0.42 * dawn + 0.26 * dusk
	if houses.cozy():      # salas com a luz junto dos lampioes: o resto fica mais na penumbra
		sun.light_energy *= 0.45
		env.ambient_light_energy *= 0.8
	if hour > SUN.x - 0.3 and hour < SUN.y + 0.35:
		var f := clampf(inverse_lerp(SUN.x, SUN.y, hour), 0.0, 1.0)
		sun.rotation_degrees = Vector3(-6.0 - 52.0 * sin(PI * f), lerpf(110.0, -110.0, f), 0)
	else:
		var f := clampf(fposmod(hour - MOON.x, 24.0) / fposmod(MOON.y - MOON.x, 24.0), 0.0, 1.0)
		sun.rotation_degrees = Vector3(-32.0 - 22.0 * sin(PI * f), lerpf(75.0, -75.0, f), 0)


## Quanto a luz de agora tinge o que nao recebe luz, comparada com a das 9h.
func _daylight() -> Vector3:
	var now := _sum(sun.light_color, sun.light_energy, env.ambient_light_color, env.ambient_light_energy)
	var full := _sum(LOOK[5][1], LOOK[5][2], LOOK[5][3], LOOK[5][4])
	var tint := now / full
	return tint.lerp(Vector3.ONE * (tint.x * 0.35 + tint.y * 0.5 + tint.z * 0.15), 0.6)    # so um pouco da cor: agua e fumaca nao ficam neon


func _sum(c: Color, e: float, ambient: Color, ae: float) -> Vector3:
	var s := c.srgb_to_linear() * e * 0.6 + ambient.srgb_to_linear() * ae
	return Vector3(s.r, s.g, s.b)


func _unhandled_key_input(e: InputEvent) -> void:
	if (Weather.TESTING or OS.is_debug_build()) and running and e is InputEventKey and e.pressed and e.physical_keycode == KEY_F4:
		if Net.visiting():
			Net._ask_hours.rpc_id(1, 1.0)
		else:
			advance(1.0)
