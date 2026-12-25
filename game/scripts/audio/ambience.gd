class_name Ambience
extends Node
## Som do lugar: vento, grilos e gaivotas la fora; fogo, chaleira e conversa dentro das casas. Baixo, por tras da musica.
## O que e de fora passa pelo canal OUTSIDE, que fica abafado quando o jogador entra em algum lugar.

const OUTSIDE := "Fora"
const LOOPS := ["vento", "grilos", "fogo", "chaleira", "murmurio", "chuva", "chuva_perto"]
const OPEN_AIR := ["vento", "grilos", "chuva", "chuva_perto"]
# onde o fogo queima em cada sala, e se tem chaleira em cima
const HEARTHS := {"marina": [Vector3(2.3, 0.5, -4.5), true], "jonah": [Vector3(-2.1, 0.5, -4.1), true], "ben": [Vector3(2.55, 0.5, -5.1), true],
	"lia": [Vector3(3.1, 0.5, -5.5), true], "otto": [Vector3(-3.05, 0.5, -3.35), true], "lorraine": [Vector3(-3.05, 0.5, -4.3), true],
	"barlow": [Vector3(-3.1, 0.5, -3.2), false], "cecily": [Vector3(-3.2, 0.3, -2.2), false], "toby": [Vector3(-3.0, 0.3, -2.5), false],
	"tess": [Vector3(-3.0, 0.3, -3.0), false], "bea": [Vector3(-2.7, 0.8, -4.1), false], "jo": [Vector3(-3.24, 0.3, -3.35), false],
	"abel": [Vector3(-3.32, 0.3, -3.95), false], "ignatius": [Vector3(-2.1, 0.5, -8.15), false]}
const FORGE := Vector3(-1.8, 0.8, -1.82)     # a forja do Otto, ao ar livre

var world
var level := {}                # som -> volume de agora (0 a 1), para as mudancas serem suaves
var goal := {}                 # som -> para onde vai
var _players := {}
var _filter: AudioEffectLowPassFilter
var _muffled := 0.0
var _gull_in := 6.0
var _mug_in := 3.0
var _t := 0.0


## O canal de fora, criado uma vez so (sobrevive a troca de cena).
static func outside() -> StringName:
	if AudioServer.get_bus_index(OUTSIDE) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, OUTSIDE)
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(i, f)
	return OUTSIDE


func _ready() -> void:
	outside()
	_filter = AudioServer.get_bus_effect(AudioServer.get_bus_index(OUTSIDE), 0)
	for name: String in LOOPS:
		var song: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % name)
		song.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = song
		p.volume_linear = 0.0
		if name in OPEN_AIR:
			p.bus = OUTSIDE
		add_child(p)
		_players[name] = p
		level[name] = 0.0
		goal[name] = 0.0


func _exit_tree() -> void:
	_muffle(0.0)


func _process(delta: float) -> void:
	_t += delta
	var home: String = world.houses.inside.trim_suffix(Houses.UPSTAIRS)
	var indoors: bool = home != "" or world.lighthouse.inside
	var at: Vector3 = world.player.global_position
	_muffled = move_toward(_muffled, 1.0 if indoors else 0.0, delta / 0.4)
	_muffle(_muffled)
	# rajadas: o vento sobe e desce devagar, mais forte no mar
	var gust := 0.65 + 0.35 * sin(_t * 0.23) * sin(_t * 0.071 + 1.0)
	var sailing: bool = world.player.boat or not world.ship.moored
	goal.vento = gust * (1.0 if sailing else 0.7) + 2.6 * world.weather.gale
	goal.grilos = 0.0 if sailing else smoothstep(0.5, 1.0, world.day.lamps) * (1.0 - world.weather.cover)
	goal.chuva = world.weather.rain
	goal.chuva_perto = world.weather.rain
	goal.fogo = _fire(home, at)
	goal.chaleira = goal.fogo if home != "" and HEARTHS.has(home) and HEARTHS[home][1] else 0.0
	var guests := company()
	goal.murmurio = _tavern(home, at) * clampf(guests / 6.0, 0.0, 1.0) if guests > 1 else 0.0
	for name: String in LOOPS:
		level[name] = lerpf(level[name], goal[name], 1.0 - exp(-3.0 * delta))
		var loud: float = level[name] * db_to_linear({"vento": -25.0, "grilos": -22.0, "fogo": -12.0, "chaleira": -20.0, "murmurio": -15.0, "chuva": -13.0, "chuva_perto": -15.0}[name])
		var p: AudioStreamPlayer = _players[name]
		p.volume_linear = loud * (Music.sea_level if name in OPEN_AIR else Music.sfx_level)
		if level[name] > 0.01 and not p.playing:
			p.play(randf() * p.stream.get_length())
		elif level[name] < 0.005 and p.playing:
			p.stop()
	_gulls(delta, at)
	_mugs(delta, home, guests)


## Quantos moradores estao no salao da taverna.
func company() -> int:
	var room: Transform3D = (world.houses._rooms["jo"] as Node3D).transform.affine_inverse()
	var size: Vector3 = Houses.HOMES["jo"].room
	var n := 0
	for v: Villager in world.villagers.all.values():
		var q := room * v.global_position
		if absf(q.x) < size.x and q.z < 0.0 and q.z > -size.y and absf(q.y) < 2.0:
			n += 1
	return n


static func _near(d: float, reach: float) -> float:
	return 1.0 / (1.0 + pow(d / reach, 2.0))


func _fire(home: String, at: Vector3) -> float:
	if home == "":
		return _near(at.distance_to(world.houses.at["otto"] * FORGE), 1.6) if not world.lighthouse.inside else 0.0
	if not HEARTHS.has(home):
		return 0.0
	var up: float = 0.3 if world.houses.inside != home else 1.0      # do andar de cima ouve-se pouco
	return up * (1.0 if up < 1.0 else _near(at.distance_to((world.houses._rooms[home] as Node3D).transform * (HEARTHS[home][0] as Vector3)), 2.6))


## Dentro, conversa cheia; no andar de cima e do lado de fora da porta, so um fundo.
func _tavern(home: String, at: Vector3) -> float:
	if home == "jo":
		return 1.0 if world.houses.inside == "jo" else 0.35
	if home != "" or world.lighthouse.inside:
		return 0.0
	return 0.3 * _near(at.distance_to(world.houses.at["jo"].origin), 3.0)


func _gulls(delta: float, at: Vector3) -> void:
	_gull_in -= delta
	if _gull_in > 0.0:
		return
	_gull_in = randf_range(9.0, 26.0)
	if DayNight.hour > 5.5 and DayNight.hour < 18.8 and world.weather.rain < 0.1:
		var beach := 1.0 - smoothstep(1.0, 22.0, world.terrain.shore(at.x, at.z))
		Sfx.play(self, "gaivota", randf_range(0.35, 1.0) * lerpf(0.35, 1.0, beach), OUTSIDE)


func _mugs(delta: float, home: String, guests: int) -> void:
	_mug_in -= delta
	if _mug_in > 0.0:
		return
	_mug_in = randf_range(3.5, 10.0)
	if home == "jo" and guests > 1:
		Sfx.play(self, "caneca", randf_range(0.4, 1.0) * (1.0 if world.houses.inside == "jo" else 0.3))


## k: 0 ao ar livre, 1 atras das paredes.
func _muffle(k: float) -> void:
	_filter.cutoff_hz = 20000.0 * pow(600.0 / 20000.0, k)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(OUTSIDE), -7.0 * k)
