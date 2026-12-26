class_name Sfx
extends RefCounted
## Efeitos sonoros (assets/sfx, ver LICENCA.txt la): sorteia uma variacao e toca uma vez.

# nome -> [variacoes, volume em dB]
const KINDS := {"areia": [6, -15.0], "grama": [2, -13.0], "terra": [2, -14.0], "folha": [3, -13.0], "agua": [4, -15.0], "madeira": [3, -10.0], "pedra": [4, -12.0],
	"lancamento": [3, -8.0], "boia": [2, -11.0], "beliscada": [1, -16.0], "fisgada": [2, -7.0], "puxada": [2, -10.0],
	"remo": [4, -9.0], "remo_sai": [3, -16.0], "rangido": [4, -17.0], "batida": [2, -6.0], "placa": [1, -14.0], "escolha": [1, -8.0],
	"gaivota": [5, -20.0], "porta_abre": [2, -15.0], "porta_fecha": [3, -14.0], "caneca": [4, -23.0], "martelo": [3, -12.0],
	"trovao": [3, -5.0], "estouro_agua": [2, -8.0],
	"coleta": [1, -9.0], "festa": [1, -10.0], "moeda": [2, -9.0], "motor_liga": [1, -13.0]}

static var _streams := {}


static func play(host: Node, kind: String, weight := 1.0, bus := &"Master") -> void:
	if kind == "" or weight < 0.01 or Music.sfx_level <= 0.0:
		return
	if not _streams.has(kind):
		var r := AudioStreamRandomizer.new()
		for i: int in KINDS[kind][0]:
			r.add_stream(-1, load("res://assets/sfx/%s%d.ogg" % [kind, i]))
		r.random_pitch = 1.1 if not kind in ["coleta", "festa"] else 1.0      # musica nao desafina
		r.random_volume_offset_db = 1.5
		_streams[kind] = r
	var p := AudioStreamPlayer.new()  # sem 3D: a camera fica longe e os sons sao do proprio jogador
	p.stream = _streams[kind]
	p.bus = bus
	p.volume_db = KINDS[kind][1] + linear_to_db(Music.sfx_level * weight)
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
