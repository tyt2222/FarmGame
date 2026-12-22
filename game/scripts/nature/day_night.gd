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
	[6.4, Color("#ff9f66"), 0.62, Color("#98a0d0"), 0.58, Color("#3f5f78")],
	[8.0, Color("#ffc685"), 1.00, Color("#9db2e2"), 0.57, Color("#235470")],
	[9.0, Color("#ffd595"), 1.08, Color("#9db2e2"), 0.55, Color("#1b4c66")],
	[15.5, Color("#ffd595"), 1.08, Color("#9db2e2"), 0.55, Color("#1b4c66")],
	[17.2, Color("#ffa75c"), 1.00, Color("#a7a0d0"), 0.62, Color("#54586f")],
	[18.3, Color("#ff7548"), 0.55, Color("#8f86c2"), 0.56, Color("#5a4263")],
	[19.05, Color("#ff7548"), 0.00, Color("#6a74b6"), 0.48, Color("#233158")],
	[20.2, Color("#8fb2ff"), 0.34, Color("#5a74bd"), 0.46, Color("#0b1c36")],
	[24.0, Color("#8fb2ff"), 0.34, Color("#5a74bd"), 0.46, Color("#0b1c36")],
]

const INDOORS := 9.0      # dentro das casas a luz e sempre a desta hora

static var hour := 9.0    # continua ao ir para a tela de personagem e voltar
static var day := 0       # dias desde o comeco; o primeiro e uma segunda-feira

var env: Environment
var sun: DirectionalLight3D
var running := true       # parado no menu principal
var lamps := 0.0          # 0 de dia, 1 com tudo aceso
var village: Village
var houses: Houses
var lighthouse: Lighthouse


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


func _process(delta: float) -> void:
	if not running:
		return
	advance(delta / HOUR)
	refresh()


func refresh() -> void:
	lamps = maxf(smoothstep(17.5, 18.8, hour), 1.0 - smoothstep(5.3, 6.3, hour))
	_shine(INDOORS if inside() else hour)
	RenderingServer.global_shader_parameter_set("daylight", _daylight())
	RenderingServer.global_shader_parameter_set("lamps", lamps)
	village.light_up(lamps)
	houses.light_up(lamps, hour, _daylight())


func inside() -> bool:
	return houses.inside != "" or (lighthouse and lighthouse.inside)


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
	if OS.is_debug_build() and running and e is InputEventKey and e.pressed and e.physical_keycode == KEY_F4:
		advance(1.0)
