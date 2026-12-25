class_name Fishing
extends Node3D
## Pesca: vara na mao, arremesso, espera, fisgada, disputa e peixe na mao. No barco a personagem fica em pe antes.
## O corpo vem das animacoes "pescar_*"; a vara e movida aqui e as maos vao atras dela (RowGrip).

enum S { AWAY, RISING, READY, CHARGE, CAST, WAIT, BITE, FIGHT, LAND, SHOW, LOST, REEL, SITTING }

# medidas de tools/houses/rod.py (la a frente e -Y)
const TIP := Vector3(0, 1.10, 0.166)
const TIP_BENT := Vector3(0, 0.90, 0.566)
const CRANK := Vector3(0.037, 0.135, 0.088)
const DANGLE := 0.26       # linha solta quando a vara esta recolhida
const NEAR := 1.2          # alcance do arremesso (m)
const FAR := 12.0
const WINDUP := 0.22        # tempo minimo com a vara atras antes de soltar
const BITE_TIME := 1.1
const WAIT_BITE := [3.5, 8.0]  # segundos ate o peixe fisgar
const REEL_SPEED := 0.8         # m/s que o peixe vem enquanto se segura
const DRIFT := 0.3              # m/s que ele se afasta com a linha frouxa (mais a forca dele)
const RED := 0.75               # tensao em que a linha fica vermelha
const SNAP_TIME := 0.8          # segurando no maximo por isso, arrebenta
const LAND_AT := 1.6            # perto assim, o peixe esta na mao
const ESCAPE := 4.0             # afastou isso alem de onde fisgou, fugiu
const LIFT := 1.41              # altura das maos com o peixe acima da cabeca
const RAISE := 0.32             # segundos ate la em cima
## Mesma ordem de tools/fish_shapes.py. open: so em alto-mar; pull: forca na linha; fat: quilos por metro cubico de comprimento;
## price: moedas por peixe e por quilo; tint: a cor do nome.
## way: o jeito de lutar (ver _temper); lift: grande, erguido acima da cabeca com as duas maos (os outros, pelo rabo com uma so);
## cell: o vulto dele em fish_shade.png (px).
const FISH := [
	{"id": "sardinha", "name": "Sardinha", "cm": [12, 24], "pull": 0.7, "weight": 5.0, "open": false, "fat": 9.5, "price": [5.0, 20.0], "tint": "#a9dcee", "way": "treme", "lift": false, "cell": [0, 0, 40, 20]},
	{"id": "pargo", "name": "Pargo", "cm": [28, 55], "pull": 1.0, "weight": 3.0, "open": false, "fat": 17.5, "price": [14.0, 12.0], "tint": "#ff9478", "way": "mergulha", "lift": false, "cell": [40, 0, 40, 20]},
	{"id": "robalo", "name": "Robalo", "cm": [40, 90], "pull": 1.2, "weight": 2.0, "open": false, "fat": 11.0, "price": [18.0, 10.0], "tint": "#ffd257", "way": "corre", "lift": false, "cell": [0, 20, 40, 20]},
	{"id": "baiacu", "name": "Baiacu", "cm": [15, 32], "pull": 0.9, "weight": 2.0, "open": false, "fat": 27.0, "price": [16.0, 25.0], "tint": "#ffab4a", "way": "incha", "lift": false, "cell": [40, 20, 40, 20]},
	{"id": "atum", "name": "Atum", "cm": [70, 160], "pull": 1.4, "weight": 3.0, "open": true, "fat": 16.0, "price": [45.0, 3.5], "tint": "#8db4ff", "way": "mergulha", "lift": true, "cell": [0, 40, 40, 20]},
	{"id": "palhaco", "name": "Peixe-palhaço", "cm": [7, 13], "pull": 0.6, "weight": 1.5, "open": false, "fat": 20.0, "price": [18.0, 60.0], "tint": "#ff9a4d", "way": "treme", "lift": false, "cell": [40, 40, 40, 20]},
	{"id": "cirurgiao", "name": "Cirurgião-azul", "cm": [14, 28], "pull": 0.85, "weight": 1.5, "open": false, "fat": 22.0, "price": [18.0, 30.0], "tint": "#6fa8ff", "way": "corre", "lift": false, "cell": [0, 60, 40, 20]},
	{"id": "cavala", "name": "Cavala", "cm": [25, 48], "pull": 0.9, "weight": 3.0, "open": false, "fat": 9.0, "price": [9.0, 14.0], "tint": "#7fdccb", "way": "corre", "lift": false, "cell": [40, 60, 40, 20]},
	{"id": "garoupa", "name": "Garoupa", "cm": [40, 110], "pull": 1.35, "weight": 1.2, "open": false, "fat": 17.0, "price": [28.0, 5.0], "tint": "#e0a070", "way": "mergulha", "lift": true, "cell": [0, 80, 40, 20]},
	{"id": "moreia", "name": "Moreia", "cm": [60, 130], "pull": 1.15, "weight": 1.0, "open": false, "fat": 2.5, "price": [24.0, 10.0], "tint": "#e2c469", "way": "treme", "lift": true, "cell": [40, 80, 40, 20]},
	{"id": "dourado", "name": "Dourado", "cm": [60, 130], "pull": 1.25, "weight": 2.5, "open": true, "fat": 7.5, "price": [30.0, 6.0], "tint": "#ffe05a", "way": "corre", "lift": true, "cell": [0, 100, 40, 20]},
	{"id": "espada", "name": "Peixe-espada", "cm": [160, 320], "pull": 1.6, "weight": 0.9, "open": true, "fat": 6.0, "price": [90.0, 1.6], "tint": "#9fb6ff", "way": "mergulha", "lift": true, "cell": [0, 120, 80, 40]},
]
## Os raros: um por cardume, de vez em quando. O id deles e "especie:raro" (Bag.kind junta os dois), e assim cada um tem o seu
## espaco na mochila e nenhum pedido dos moradores leva um por engano. pull e worth multiplicam os da especie; cm: o
## menor e o maior tamanho, cada um como partes do menor e do maior da especie (todo gigante passa do maior comum);
## shade: o vulto na agua; swim: quao depressa nada; orbit: em que volta do cardume.
const RARE := {
	"gigante": {"name": "gigante", "odds": 0.042, "worth": 2.5, "cm": [0.0, 1.15, 0.0, 1.55], "pull": 1.2, "shade": 1.7, "swim": 0.6, "orbit": 0.30, "hang": 1.4},
	"mini": {"name": "em miniatura", "odds": 0.042, "worth": 2.0, "cm": [0.35, 0.0, 0.70, 0.0], "pull": 0.75, "shade": 0.6, "swim": 2.2, "orbit": 0.30, "hang": 0.5},
	"ouro": {"name": "de ouro", "odds": 0.0145, "worth": 8.0, "cm": [1.0, 0.0, 0.0, 1.0], "pull": 1.2, "shade": 1.0, "swim": 1.0, "orbit": 0.70, "hang": 1.0},
	"gigante_ouro": {"name": "gigante de ouro", "odds": 0.0025, "worth": 15.0, "cm": [0.0, 1.15, 0.0, 1.55], "pull": 1.3, "shade": 1.7, "swim": 0.6, "orbit": 0.30, "hang": 1.4},
}
const GOLD := "#ffc93a"
## O bau do tesouro: nao e peixe, nao vai para a mochila; as moedas saem na hora.
const CHEST := {"id": "bau", "name": "Baú do tesouro", "cm": [60, 60], "pull": 1.2, "tint": "#ffd257", "way": "pesa", "lift": true, "cell": [40, 100, 40, 20]}
const CHEST_ODDS := 0.07
const CHEST_COINS := [[40, 120], [120, 280]]     # perto da praia, em alto-mar
const ANY := "robalo"              # o vulto quando nao ha cardume
const AHEAD := {"bau": 0.30, "espada": 0.29, "garoupa": 0.27, "atum": 0.23}      # quanto a peca erguida fica para a frente, para nao entrar na cabeca nem no chapeu (as outras: 0.20)
const HANDS := 0.24               # do meio do peixe erguido a cada mao
const HINGE := Vector3(0, 0.24, -0.17)
const TAIL := 0.83                # onde se segura o rabo, da boca para tras
const BURST := {"treme": 0.9, "corre": 1.6, "incha": 1.9, "mergulha": 1.5, "pesa": 0.0}      # quanto dura cada arrancada
const TIRED := 1.5                # depois dela cansa: hora de puxar

signal landed(id: String, kg: float)   # o peixe foi para a mochila

const MOUSE_REACH := 150.0       # pixels do meio ate a inclinacao toda
const TOLD := 26                # quantos numeros o tell() manda

var puppet := false             # a pesca de um amigo: so desenha o que o follow() contou
var player: Player
var camera: OrbitCamera
var spots: FishSpots
var hook: Hook                 # o outro que ocupa as maos; so o do jogador
var ui := FishingUI.new()
var sea_level := func(_x: float, _z: float) -> float: return 0.0
var ground := func(_x: float, _z: float) -> float: return -2.0
var open_sea := func(_x: float, _z: float) -> float: return 0.0
var film := func(_eye: Callable, _aim: Callable) -> void: pass   # leva a camera para o peixe erguido (Story.film)
var mouse_needed := func() -> bool: return false      # a mochila esta aberta (World)
var unfilm := func() -> void: pass
var state := S.AWAY
var rings: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]  # mira e ondinhas, para o water.gdshader

var _t := 0.0                              # tempo no estado atual
var _rod: MeshInstance3D                   # RodParts.make: o canico, com o resto dentro
var _crank: MeshInstance3D
var _parts := []                           # as partes que ela tem agora
var _bob: MeshInstance3D
var _fish_mesh: MeshInstance3D
var _line := MeshInstance3D.new()
var _grip: RowGrip
var _shown := 0.0
var _pos := Vector3(-0.16, 0.80, 0.0)      # punho da vara, no espaco do personagem
var _pitch := -0.6                         # 0 = em pe, + = para a frente
var _roll := 0.3
var _bend := 0.0
var _bend_v := 0.0
var _pace := 0.0                           # com a vara no ombro: 0.5 andando, 1 correndo
var _left := 0.0                           # quanto a mao esquerda segue a vara (ou o peixe)
var _spin := 0.0
var _target := Vector3.ZERO                 # onde o mouse aponta, ja dentro do alcance
var _aim := Vector3.FORWARD
var _bob_at := Vector3.ZERO
var _bob_v := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _flying := 0.0
var _thrown := false
var _spot := {}
var _bite_in := 0.0
var _nibbles: Array[float] = []
var _dip := 0.0                            # boia puxada para baixo
var _jig := 0.0                            # tremido da boia (beliscada, fisgada), some sozinho
var _drag := Vector3.ZERO                  # para onde o peixe arrasta a boia na fisgada
var _ripple: Array[float] = [9.0, 9.0]
var _ripple_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ripple_n := 0
var _catch := {}
var hooked := Vector4.ZERO                 # peixe na linha: x, z, rumo, comprimento (para o water.gdshader)
var tension := 0.0                         # 0 linha frouxa .. 1 no limite
var _holding := false
var _over := 0.0                           # tempo no limite
var _dist := 0.0                           # do personagem ao peixe
var _start := 0.0
var _way := 0.0                            # direcao (angulo no chao) em que o peixe esta
var _mood := ""                            # "" nada, aviso, age (a arrancada do jeito dele), cansou
var _mood_t := 0.0
var _stuck := false
var _turn := 1.0                           # para que lado corre
var _way0 := 0.0                           # a direcao no comeco da luta
var _act := ""                             # o que ele faz nesta arrancada: "corre" ou o jeito da especie
var _run := Vector3.ZERO                   # para onde foge, no chao; zero: nao foge
var _lean := Vector2.ZERO                  # para onde a vara e puxada na tela, seguindo o mouse
var _mouse := Vector2.ZERO                 # quanto o mouse andou desde o meio, de 0 a 1
var _caught := false                       # o mouse esta preso na luta, sem cursor
var _mouse_from := Vector2.ZERO            # onde ele volta a aparecer
var _tilt := Vector2.ZERO                  # quanto o corpo cai: para a esquerda dele e para tras
var _head := 0.0                           # rumo do vulto
var _no_chest := false                     # acabou de sair um bau
var thrash := 0.0                          # o quanto o peixe bate na agua: 0 so ronda, 1 na arrancada
var hooked_look := Vector2(1, 1)           # quanto o vulto aparece e quao gordo esta
var _line_mat := StandardMaterial3D.new()
var _reel := AudioStreamPlayer.new()
var _told := PackedFloat32Array()
var _message := ""
var _message_t := 0.0


# ------------------------------------------------------------------ pecas
static func kind(id: String) -> Dictionary:
	if id == CHEST.id:
		return CHEST
	return Bag.kind(id)


## Recorte do vulto em fish_shade.png (0 a 1).
static func shade_cell(id: String) -> Vector4:
	var c: Array = kind(id).cell
	return Vector4(c[0] / 80.0, c[1] / 160.0, c[2] / 80.0, c[3] / 160.0)


## "robalo:ouro" -> "robalo"
static func base(id: String) -> String:
	return id.get_slice(":", 0)


## "robalo:ouro" -> "ouro"; vazio se e um peixe comum.
static func rare(id: String) -> String:
	return id.get_slice(":", 1) if ":" in id else ""


static func golden(id: String) -> bool:
	return rare(id).ends_with("ouro")


## Que raro nada num cardume novo; quase sempre nenhum.
static func draw_rare() -> String:
	var x := randf() / RodParts.bonus("luck")
	for r: String in RARE:
		x -= RARE[r].odds
		if x < 0.0:
			return r
	return ""


## O vulto que a agua mostra: o da especie do cardume, ou o do raro. Se morder outra coisa (outra especie, um bau), so se ve na luta.
func shade_id() -> String:
	if not state in [S.WAIT, S.BITE, S.FIGHT]:
		return ANY
	if puppet or state == S.FIGHT or rare(_catch.get("id", "")) != "":
		return _catch.get("id", ANY)
	return str(_spot.get("kind", ANY))


## Comprimento do vulto na agua (m).
static func shade_long(cm: float) -> float:
	return 0.40 + cm * 0.0050


## O de um peixe qualquer da especie, para o cardume.
static func school_long(id: String) -> float:
	var f := kind(base(id))
	return minf(clampf(shade_long((f.cm[0] + f.cm[1]) * 0.5), 0.48, 1.3) * float(RARE.get(rare(id), {}).get("shade", 1.0)), 3.0)


## Sorteia uma especie: deep, cardume de alto-mar; perto da praia so os da costa.
static func draw(deep: bool) -> String:
	var total := 0.0
	var odds := FISH.map(func(f: Dictionary) -> float: return f.weight * ((3.0 if f.open else 0.5) if deep else (0.0 if f.open else 1.0)))
	for w: float in odds:
		total += w
	var x := randf() * total
	for i in FISH.size():
		x -= odds[i]
		if x < 0.0:
			return FISH[i].id
	return FISH[0].id


## O bau, com a tampa e as moedas dentro.
static func make_chest() -> MeshInstance3D:
	var box := make_part("bau")
	var lid := make_part("bau_tampa")
	lid.name = "tampa"
	lid.position = HINGE
	box.add_child(lid)
	var gold := make_part("bau_ouro")
	(gold.material_override as ShaderMaterial).set_shader_parameter("tint", Color("#ffb52e"))
	box.add_child(gold)
	return box


static func make_catch(id: String) -> MeshInstance3D:
	return make_chest() if id == CHEST.id else make_fish(id)


static func make_fish(id: String) -> MeshInstance3D:
	var m := make_part("peixe_" + base(id))
	if golden(id):
		(m.material_override as ShaderMaterial).shader = load("res://shaders/gold.gdshader")
	return m


## Pendurado pelo rabo: o comprimento de verdade (cm). Os miudos crescem um pouco, para nao sumirem no punho; most: ate onde vai sem
## arrastar no chao (m).
static func hang_size(id: String, cm: float, most := 0.95) -> float:
	return clampf(cm * 0.01, minf(0.38 * float(RARE.get(rare(id), {}).get("hang", 1.0)), most), most) / _long(id)


## Erguido com as duas maos: o comprimento de verdade (cm) e mais um pouco, para impressionar; acima de 1,60 m cresce so a metade, para caber na tela.
static func lift_size(id: String, cm: float) -> float:
	var long := cm * 0.0115
	return clampf((long if long < 1.6 else 1.6 + (long - 1.6) * 0.5) / _long(id), 1.0, 3.0)


## O comprimento do modelo (m).
static func _long(id: String) -> float:
	var box := AABB(_tris(id)[0], Vector3.ZERO)
	for p in _tris(id):
		box = box.expand(p)
	return box.size.y


## Quantos centimetros tem um peixe deste peso.
static func length_of(id: String, kg: float) -> float:
	var f := kind(id)
	return pow(kg / f.fat, 1.0 / 3.0) * 100.0 if kg > 0.0 else (f.cm[0] + f.cm[1]) * 0.5


static func ahead(id: String, size: float) -> float:
	return AHEAD.get(base(id), 0.20) + 0.13 * maxf(0.0, size - 1.0)


## Pendurado pelo rabo, de cabeca para baixo e de lado para quem olha; hand: onde a mao segura.
static func by_tail(id: String, hand: Vector3, face: Basis, swing: float, size: float) -> Transform3D:
	var b := (face * Basis(Vector3.BACK, swing) * Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD)).scaled(Vector3.ONE * size)
	return Transform3D(b, hand - b * tail_of(id))


## O corpo do peixe cortado em y (a boca em 0, o rabo em -y), sem as barbatanas: x da barriga e das costas.
static func _slice(tris: PackedVector3Array, y: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for i in tris.size():
		var a := tris[i]
		var b := tris[i + 1 if i % 3 < 2 else i - 2]
		if (a.y - y) * (b.y - y) < 0.0:
			var p := a.lerp(b, (y - a.y) / (b.y - a.y))
			if absf(p.z) > 0.012:
				out = Vector2(minf(out.x, p.x), maxf(out.y, p.x))
	return out


static func _tris(id: String) -> PackedVector3Array:
	id = base(id)
	if not _faces.has(id):
		var m := make_part("peixe_" + id)
		_faces[id] = m.mesh.get_faces()
		m.free()
	return _faces[id]


## O ponto mais fino antes da nadadeira do rabo: e ali que a mao fecha.
static func tail_of(id: String) -> Vector3:
	id = base(id)
	if not _tails.has(id):
		var tris := _tris(id)
		var end := 0.0
		for p in tris:
			end = minf(end, p.y)
		var best := INF
		_tails[id] = Vector3(0, end * TAIL, 0)
		for i in 21:
			var y := end * lerpf(0.70, 0.90, i / 20.0)
			var cut := _slice(tris, y)
			if cut.x < cut.y and cut.y - cut.x < best:
				best = cut.y - cut.x
				_tails[id] = Vector3((cut.x + cut.y) * 0.5, y, 0)
	return _tails[id]


static var _faces := {}
static var _tails := {}


static func make_part(part: String) -> MeshInstance3D:
	var model: Node3D = load("res://assets/fishing.glb").instantiate()
	var m: MeshInstance3D = model.find_child(part)
	m.owner = null
	m.get_parent().remove_child(m)
	model.free()
	m.transform = Transform3D.IDENTITY
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/part.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % ("fish" if part.begins_with("peixe") else "fishing")))
	m.material_override = mat
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return m


## Peixe de barriga para baixo com a cabeca em dir (no modelo: cabeca +Y, costas +X).
static func swim_basis(dir: Vector3) -> Basis:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var back := side.cross(dir)
	return Basis(back, dir, back.cross(dir))


func _ready() -> void:
	_dress([0, 0, 0] if puppet else RodParts.worn)
	_bob = make_part("boia")
	_bob.visible = false
	add_child(_bob)
	var mat := _line_mat
	mat.albedo_color = Color("#e9dfc4")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line.mesh = ImmediateMesh.new()
	_line.material_override = mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_line)
	var spin: AudioStreamOggVorbis = load("res://assets/sfx/molinete.ogg")
	spin.loop = true
	_reel.stream = spin
	add_child(_reel)
	_grip = RowGrip.new()
	_grip.grips = _hold
	_grip.body = _sway
	_grip.active = false
	player.look.skeleton.add_child(_grip)
	ui.camera = camera
	ui.target = player
	if puppet:
		set_process_unhandled_input(false)
		ui.queue_free()


## Monta a vara com estas partes, se ja nao for assim.
func _dress(k: Array) -> void:
	if k == _parts:
		return
	_parts = k.duplicate()
	var old := _rod
	_rod = RodParts.make(k)
	_crank = _rod.get_node("manivela")
	_rod.visible = false
	player.look.skeleton.add_child(_rod)
	if old:
		_rod.transform = old.transform
		_rod.visible = old.visible
		old.queue_free()


# ------------------------------------------------------------------ com amigos (Net, Friend)
func tell() -> PackedFloat32Array:
	if _shown <= 0.0:
		return PackedFloat32Array()
	return PackedFloat32Array([state, _pos.x, _pos.y, _pos.z, _pitch, _roll, _bend, _left, _spin, tension, 1.0 if _holding else 0.0, _bob_at.x, _bob_at.y, _bob_at.z, 1.0 if _thrown else 0.0,
		hooked.x, hooked.y, hooked.z, hooked.w, hooked_look.x, hooked_look.y, thrash, _catch.get("big", 0.4), _tilt.x, _tilt.y, RodParts.code()])


func caught() -> String:
	return _catch.id if _fish_mesh or state == S.FIGHT else shade_id() if hooked.w > 0.0 else ""


func follow(r: PackedFloat32Array, fish: String) -> void:
	_told = r
	if not r.is_empty():
		_dress(RodParts.from_code(int(r[25])))
	var next: S = clampi(int(r[0]), 0, S.size() - 1) as S if not r.is_empty() else S.AWAY
	if next != state:
		if state == S.CAST and next == S.WAIT or next in [S.BITE, S.LAND]:
			Splash.at(self, _bob_at, 1.0)
		if next == S.LAND:
			_from = _bob_at
		state = next
		_t = 0.0
	if state in [S.WAIT, S.BITE, S.FIGHT, S.LAND, S.SHOW] and not kind(fish).is_empty() and (_catch.get("id", "") != fish or state in [S.WAIT, S.BITE, S.FIGHT]):
		_catch = kind(fish).duplicate()
		_catch.big = clampf(r[22], 0.0, 1.0)
	if state in [S.LAND, S.SHOW] and not _fish_mesh and _catch.get("id", "") == fish and fish != "":
		_fish_mesh = make_catch(fish)
		add_child(_fish_mesh)
	elif not state in [S.LAND, S.SHOW] and _fish_mesh:
		_fish_mesh.queue_free()
		_fish_mesh = null


func _mirror(delta: float) -> void:
	_shown = 0.0 if state in [S.AWAY, S.RISING, S.SITTING] else 1.0
	_rod.visible = _shown > 0.0
	_grip.active = _shown > 0.0
	_bob.visible = _shown > 0.5 and not state in [S.LAND, S.SHOW]
	_find_pace(delta)
	if not _told.is_empty():
		var k := 1.0 - exp(-22.0 * delta)
		_pos = _pos.lerp(Vector3(_told[1], _told[2], _told[3]), k)
		_pitch = lerpf(_pitch, _told[4], k)
		_roll = lerpf(_roll, _told[5], k)
		_bend = lerpf(_bend, _told[6], k)
		_left = _told[7]
		_spin = lerpf(_spin, _told[8], k)
		tension = _told[9]
		_holding = _told[10] > 0.5
		_tilt = _tilt.lerp(Vector2(_told[23], _told[24]).limit_length(1.0) if state == S.FIGHT else Vector2.ZERO, k)
		var there := Vector3(_told[11], _told[12], _told[13])
		if _told[14] < 0.5:      # pendurada na vara
			there = _tip() + Vector3.DOWN * DANGLE
			k = 1.0
		_thrown = _told[14] > 0.5
		_bob_at = there if _bob_at.distance_to(there) > 6.0 else _bob_at.lerp(there, k)
	_mirror_fish(delta)
	RodParts.bend(_rod, _bend)
	_crank.rotation.x = _spin
	_bob.global_position = _bob_at
	_move_fish()
	_draw_line()


## O peixe na linha do amigo: o vulto, a espuma e os respingos da briga.
func _mirror_fish(delta: float) -> void:
	if _told.is_empty() or _told[18] <= 0.0:
		hooked = Vector4.ZERO
		thrash = 0.0
		return
	var k := 1.0 - exp(-14.0 * delta) if hooked.w > 0.0 else 1.0
	hooked = Vector4(lerpf(hooked.x, _told[15], k), lerpf(hooked.y, _told[16], k), lerp_angle(hooked.z, _told[17], k), clampf(_told[18], 0.0, 4.0))
	hooked_look = Vector2(lerpf(hooked_look.x, _told[19], k), maxf(0.2, lerpf(hooked_look.y, _told[20], k)))
	thrash = lerpf(thrash, clampf(_told[21], 0.0, 1.0), k)
	if state == S.FIGHT:
		var wild := thrash > 0.7
		if fmod(_t, 0.24 if wild else 0.42 if _holding else 0.7) < delta:
			var at := Vector3(_bob_at.x + randf_range(-0.12, 0.12), sea_level.call(_bob_at.x, _bob_at.z), _bob_at.z + randf_range(-0.12, 0.12))
			Splash.at(self, at, randf_range(0.6, 0.95) if wild else randf_range(0.3, 0.45))


# ------------------------------------------------------------------ comandos
func busy() -> bool:
	return state != S.AWAY and state != S.READY or hook != null and hook.busy()


## Guarda a vara, ou o gancho, se estiver so na mao.
func stow() -> void:
	if state == S.READY:
		put_away()
	if hook and hook.state == Hook.S.READY:
		hook.put_away()


func _input(e: InputEvent) -> void:      # na luta o mouse e a vara; com o botao direito, gira a camera
	if _caught and e is InputEventMouseMotion and not camera.turning:
		_mouse = (_mouse + e.screen_relative / MOUSE_REACH).limit_length(1.0)


## O cursor some na luta e volta onde estava. Com um menu ou a mochila abertos ele fica livre.
func _catch_mouse() -> void:
	var want: bool = state == S.FIGHT and not Music.busy() and get_window().has_focus() and not mouse_needed.call()
	if want == _caught and (not want or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		return
	if want and not _caught:
		_mouse_from = get_viewport().get_mouse_position()
	if want:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_free_mouse()
	_caught = want


func _free_mouse() -> void:
	if _caught and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_inside_tree():
			get_viewport().warp_mouse(_mouse_from)
	_caught = false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_free_mouse()


## O corpo cai para onde a vara puxa (RowGrip.body).
func _sway() -> Dictionary:
	if _tilt.length() < 0.01:
		return {}
	return {"spine": Vector3(-9.0 * _tilt.y, 6.0 * _tilt.x, -13.0 * _tilt.x), "chest": Vector3(-7.0 * _tilt.y, 8.0 * _tilt.x, -12.0 * _tilt.x), "head": Vector3(8.0 * _tilt.y, -8.0 * _tilt.x, 14.0 * _tilt.x)}


func _unhandled_input(e: InputEvent) -> void:
	if OS.is_debug_build() and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F8:
		spots.next_rare()      # para testar: o cardume mais perto ganha um raro, um de cada vez
	elif e.is_action_pressed("vara"):
		if state == S.READY:
			put_away()
		elif state == S.AWAY and not player.busy and "vara" in Bag.tools:
			take_out()
	elif e.is_action_pressed("pescar"):
		match state:
			S.READY:
				_enter(S.CHARGE)
			S.WAIT:
				_enter(S.REEL)
			S.BITE:
				_enter(S.FIGHT)
			S.SHOW:
				if _t > 0.8:
					_t = 99.0


func take_out() -> void:
	if player.boat and not player.standing:
		_stand_up()
	else:
		_enter(S.READY)


## Troca pelo gancho sem sentar no barco.
func drop() -> void:
	_enter(S.AWAY)


func put_away() -> void:
	if player.standing:
		_sit_down()
	else:
		_enter(S.AWAY)


## No barco: recolhe os remos, levanta e so entao pega a vara.
func _stand_up() -> void:
	player.standing = true
	_enter(S.RISING)
	player.boat.rise(player.look, 0.8).finished.connect(func() -> void: _enter(S.READY))


func _sit_down() -> void:
	_enter(S.SITTING)
	player.boat.settle(player.look).finished.connect(func() -> void:
		player.standing = false
		_enter(S.AWAY))


func hint_text() -> String:
	if _message_t > 0.0:
		return _message
	match state:
		S.READY: return "Clique onde quer jogar a boia     Q  guardar a vara"
		S.CHARGE: return "Solte para arremessar"
		S.WAIT: return "Nada por aqui: mire no círculo de bolhas     Clique  recolher" if _spot.is_empty() else "Espere a boia afundar"
		S.BITE: return "Clique!"
		S.FIGHT: return _fight_hint()
	return ""


func _fight_hint() -> String:
	if _run != Vector3.ZERO:
		return "Está fugindo! Incline com o mouse para o lado contrário"
	if tension >= RED:
		return "Solte!"
	match _mood:
		"age": return {"incha": "Inchou! Espere murchar", "mergulha": "Mergulhou! Solte a linha"}.get(_act, "")
		"cansou": return "Cansou! Puxe agora"
	return "É pesado... puxe com calma" if _catch.way == "pesa" else "Segure o clique para puxar     Linha vermelha: solte"


func _say(text: String) -> void:
	_message = text
	_message_t = 2.2


# ------------------------------------------------------------------ estados
func _enter(next: S) -> void:
	state = next
	_t = 0.0
	var look := player.look
	player.rooted = state in [S.CHARGE, S.CAST, S.WAIT, S.BITE, S.FIGHT, S.LAND, S.SHOW, S.LOST, S.REEL]
	match state:
		S.READY:
			_thrown = false
			_dress(RodParts.worn)
			look.play("parado")
		S.CHARGE:
			look.play("pescar_armar")
		S.CAST:
			look.play("pescar_lancar", 1.0, 0.06)
			_to = _target
		S.WAIT:
			look.play("pescar_espera")
		S.BITE:
			ui.alert = 1.0
			var away := randf() * TAU
			_drag = Vector3(cos(away), 0, sin(away)) * 0.45  # o peixe leva a boia um pouco
			Sfx.play(self, "fisgada")
			_wave_at(_bob_at)
			Splash.at(self, _bob_at, 1.0)
		S.FIGHT:
			ui.alert = 0.0
			Sfx.play(self, "puxada")
			look.play("pescar_fisgar", 1.0, 0.06)
			if _catch.is_empty():
				_catch = _choose()
			_from = _bob_at
			_bend_v += 6.0
			var out := _bob_at - look.global_position
			_way = atan2(out.x, out.z)
			_way0 = _way
			_dist = Vector2(out.x, out.z).length()
			_start = maxf(_dist, 3.2)
			tension = 0.2
			_over = 0.0
			_mood = ""
			_act = ""
			_run = Vector3.ZERO
			_mood_t = randf_range(0.8, 1.6)
			_no_chest = _catch.id == CHEST.id
			if rare(_catch.id) != "":
				spots.claim(_spot)
			Splash.at(self, _bob_at, 1.0)
		S.LAND:
			look.play("pescar_fisgar", 0.8, 0.1)
			spots.take(_spot)
			_release_spot()
			_fish_mesh = make_catch(_catch.id)
			add_child(_fish_mesh)
			Splash.drip(_fish_mesh)
			_from = _bob_at
			_wave_at(_bob_at)
			Splash.at(self, _bob_at, clampf(0.8 + _catch.size * 0.009, 0.9, 2.0))
		S.SHOW:
			look.play("pescar_mostrar", 1.0, 0.2)
			Sfx.play(self, "coleta")
			if _catch.id == CHEST.id:
				ui.show_card(_catch, false)
			else:
				ui.show_card(_catch, Bag.add(_catch.id, _catch.kg))
			ui.shine = _prize_at
			film.call(_eye, func() -> Vector3: return _seen(look.global_transform * Vector3(0, 1.30 if _catch.id != CHEST.id else 1.75, 0)))
		S.LOST:
			look.play("pescar_triste", 1.0, 0.2)
			_release_spot()
			_from = _bob_at
		S.REEL:
			look.play("pescar_puxar", 1.2)
			_release_spot()
			_from = _bob_at


func _release_spot() -> void:
	if not _spot.is_empty():
		_spot.held = false
	_spot = {}


## O que vem na linha: o raro que nada ali, ou quase sempre a especie do cardume; de vez em quando outra, ou um bau.
func _choose(only := "") -> Dictionary:
	var deep: bool = not _spot.is_empty() and _spot.deep
	if only == "" and _spot.get("rare", "") != "":      # o raro morde primeiro
		only = "%s:%s" % [_spot.kind, _spot.rare]
	if only == CHEST.id or only == "" and not _no_chest and randf() < CHEST_ODDS * RodParts.bonus("luck"):
		var chest := CHEST.duplicate()
		var pay: Array = CHEST_COINS[1 if deep else 0]
		chest.merge({"big": 0.5, "size": 60, "kg": 0.0, "coins": snappedi(randi_range(pay[0], pay[1]), 5)})
		var part := RodParts.find(deep)
		if part != "":
			chest.part = part
		return chest
	var id := only if only != "" else str(_spot.kind) if not _spot.is_empty() and randf() < 0.9 else draw(deep)
	var c: Dictionary = Bag.kind(id).duplicate()
	c.big = pow(randf(), 0.9 if deep else 1.6)      # de 0, o menor da especie, a 1
	c.size = roundi(lerpf(c.cm[0], c.cm[1], c.big))
	c.kg = maxf(0.001 if rare(id) == "mini" else 0.01, snappedf(c.fat * pow(c.size * 0.01, 3.0) * randf_range(0.92, 1.10), 0.001 if rare(id) == "mini" else 0.01))
	return c


func _process(delta: float) -> void:
	_t += delta
	if puppet:
		_mirror(delta)
		return
	_message_t -= delta
	match state:
		S.READY:
			_aim_at_mouse()
		S.CHARGE:
			_aim_at_mouse()
			_face(_aim, delta, 16.0)
			if _t >= WINDUP and not Input.is_action_pressed("pescar"):
				_enter(S.CAST)
		S.CAST:
			_face(_aim, delta, 20.0)
			if not _thrown and _t > 0.22:
				_thrown = true
				Sfx.play(self, "lancamento")
				_from = _bob_at
				_flying = 0.0
			if _thrown:
				_fly(delta)
		S.WAIT:
			_wait(delta)
			_lurk(delta)
		S.BITE:
			_dip = lerpf(_dip, 0.30 + 0.04 * sin(_t * 30.0), 1.0 - exp(-18.0 * delta))  # vai para baixo d'agua
			_jig = maxf(_jig, 0.6)
			_bob_at += _drag * delta
			if _t > BITE_TIME:
				_say("Soltou a isca... espere de novo")
				_plan_bite()
				_enter(S.WAIT)
			else:
				_lurk(delta)
		S.FIGHT:
			_fight(delta)
		S.LAND:
			if _t > 0.85:
				_enter(S.SHOW)
		S.SHOW:
			if _catch.id == CHEST.id and _t >= 0.6 and _t - delta < 0.6:
				Sfx.play(self, "porta_abre")
			if _t > 4.2:
				_drop_fish()
				_shown = 0.0
				_enter(S.READY)
		S.LOST:
			if _t > 1.5:
				_enter(S.READY)
		S.REEL:
			if _t > 0.9:
				_enter(S.READY)
	_move_rod(delta)
	_move_bobber(delta)
	_move_fish()
	_draw_line()
	_catch_mouse()
	_update_rings(delta)
	_sound_reel()


## De frente para quem ergue o peixe, um pouco de lado e acima do chao.
func _eye() -> Vector3:
	var p := _seen(player.look.global_transform * Vector3(0.75, 1.50, 3.9) if _catch.id != CHEST.id else player.look.global_transform * Vector3(0.75, 1.75, 4.9))
	return Vector3(p.x, maxf(p.y, ground.call(p.x, p.z) + 0.7), p.z)


func _prize_at() -> Vector3:
	if not _lifts():
		return _fish_mesh.global_transform * _fish_mesh.get_aabb().get_center() if _fish_mesh else _seen(player.look.global_transform * _fish_hand())
	return _seen(player.look.skeleton.global_transform * (lift_at(_catch.id, _lift_size()) + (Vector3.UP * 0.2 if _catch.id == CHEST.id else Vector3.ZERO)))


## O peixe erguido vai para a mochila.
func _drop_fish() -> void:
	ui.hide_card()
	unfilm.call()
	if _catch.id == CHEST.id:
		Bag.coins += int(_catch.coins)
		if _catch.has("part"):
			RodParts.gain(_catch.part)
		Sfx.play(self, "moeda")
	landed.emit(_catch.id, _catch.kg)
	var f := _fish_mesh
	_fish_mesh = null
	f.queue_free()


func _aim_at_mouse() -> void:
	var m := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(m)
	var dir := camera.project_ray_normal(m)
	if dir.y > -0.02:
		return
	var me := player.look.global_position
	var flat := from + dir * ((-0.1 - from.y) / dir.y) - me
	flat.y = 0.0
	if flat.length() > 0.05:
		_aim = flat.normalized()
	_target = me + _aim * clampf(flat.length(), NEAR, FAR * RodParts.bonus("cast"))


func _face(dir: Vector3, delta: float, rate: float) -> void:
	var yaw := atan2(dir.x, dir.z)
	if player.boat:
		yaw -= player.boat.global_rotation.y
	player.look.rotation.y = lerp_angle(player.look.rotation.y, yaw, 1.0 - exp(-rate * delta))


func _fly(delta: float) -> void:
	var far := _from.distance_to(_to)
	_flying = minf(1.0, _flying + delta / (0.35 + 0.055 * far))
	var level: float = sea_level.call(_to.x, _to.z)
	var land: float = ground.call(_to.x, _to.z)
	_to.y = maxf(level, land + 0.05)
	_bob_at = _from.lerp(_to, _flying) + Vector3.UP * (0.55 + 0.07 * far) * 4.0 * _flying * (1.0 - _flying)
	if _flying < 1.0:
		return
	if land > level - 0.10:
		_say("A boia precisa cair na água")
		_enter(S.REEL)
		return
	Splash.at(self, _to, 1.0)
	Sfx.play(self, "boia")
	_wave_at(_to)
	_dip = 0.16
	_spot = spots.at(_to)
	if not _spot.is_empty():
		_spot.held = true
		_plan_bite()
	_enter(S.WAIT)


func _plan_bite() -> void:
	_bite_in = randf_range(WAIT_BITE[0], WAIT_BITE[1]) * RodParts.bonus("wait")
	_catch = _choose()
	var from := spots.leader(_spot)      # o que sai da roda e vem ate a isca
	if hooked.w <= 0.0:
		hooked = Vector4(from.x, from.y, from.z, 0.0)
	_head = atan2(hooked.x - _to.x, hooked.y - _to.z)
	_nibbles.clear()
	for i in randi_range(1, 3):  # beliscadas de mentira antes da fisgada
		_nibbles.append(randf_range(1.4, _bite_in - 0.7))


func _wait(delta: float) -> void:
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-5.0 * delta))
	if _spot.is_empty():
		return
	for n in _nibbles:
		if _t >= n and _t - delta < n:
			_dip = 0.12
			_jig = 1.0
			Sfx.play(self, "beliscada")
			_wave_at(_bob_at)
	if _t >= _bite_in:
		var swims: String = _spot.get("rare", "")
		if rare(_catch.id) != "" and rare(_catch.id) != swims:      # um amigo fisgou o raro antes
			_catch = _choose()
		_enter(S.BITE)


## O vulto de quem vai morder: ronda a boia, chega para beliscar e recua; na fisgada leva a boia.
func _lurk(delta: float) -> void:
	if _spot.is_empty() or _catch.is_empty():
		return
	var long := school_long(shade_id())
	var close := smoothstep(_bite_in - 0.45, _bite_in, _t) if state == S.WAIT else 1.0
	for n in _nibbles:
		close = maxf(close, 1.0 - smoothstep(0.0, 0.5, absf(_t - n)))
	var turn := _head + _t * 0.55
	var r := lerpf(lerpf(0.75, 0.45, smoothstep(0.0, _bite_in, _t)) + long * 0.15, 0.06, close)
	var at := Vector2(_bob_at.x, _bob_at.z) + Vector2(sin(turn), cos(turn)) * r
	var round := turn + PI * 0.5                   # nadando em roda; perto, vira a boca para a isca
	var look := round + angle_difference(round, turn + PI) * close if state == S.WAIT else atan2(_drag.x, _drag.z)
	var k := 1.0 - exp(-(lerpf(1.2, 9.0, smoothstep(0.5, 2.5, _t)) if state == S.WAIT else 9.0) * delta)      # chega sem pressa
	var was := Vector2(hooked.x, hooked.y).lerp(at, k)
	hooked = Vector4(was.x, was.y, lerp_angle(hooked.z, look, k), long)
	hooked_look = Vector2(lerpf(0.80, 0.95, close), 1.0)


## O jeito do peixe: avisa, arranca do modo dele e depois cansa, que e a hora de puxar.
func _temper(delta: float) -> void:
	var way: String = _catch.way
	if way == "pesa":
		return
	_mood_t -= delta
	if _mood_t <= 0.0:
		match _mood:
			"":
				_mood = "aviso"
				_mood_t = 0.4 if way == "treme" else 0.6
				# quem tem um truque alterna: foge, faz o truque, foge...
				_act = "corre" if _act != "corre" and way != "treme" else way
				_turn = -1.0 if randf() < 0.5 else 1.0
				if absf(angle_difference(_way0, _way)) > 0.5:      # longe demais para um lado: volta
					_turn = signf(angle_difference(_way, _way0))
				_run = _flight(way == "treme") if _act in ["corre", "treme"] else Vector3.ZERO
				Sfx.play(self, "beliscada")
				_wave_at(_bob_at)
			"aviso":
				_mood = "age"
				_mood_t = BURST[_act]
				Splash.at(self, _bob_at, 1.0)
				Sfx.play(self, "boia")
			"age":
				_mood = "cansou" if way != "treme" else ""
				_mood_t = TIRED if way != "treme" else randf_range(1.0, 1.8)
				_run = Vector3.ZERO
			_:
				_mood = ""
				_mood_t = randf_range(1.4, 2.8)


## Uma das oito direcoes da tela, sempre para longe de quem pesca; side: so para os lados.
func _flight(side: bool) -> Vector3:
	var away := Vector3(sin(_way), 0, cos(_way))
	var across := Vector3(cos(_way), 0, -sin(_way)) * _turn
	var out: float = 0.0 if side else [0.0, 1.0, 1.0, 3.0].pick_random()
	var want := (across + away * out).normalized()
	var on := _on_screen(want)
	return _on_ground(Vector2.from_angle(snappedf(on.angle(), PI * 0.5)) if side else on)


func _on_ground(v: Vector2) -> Vector3:
	var right := (camera.global_basis.x * Vector3(1, 0, 1)).normalized()
	return right * v.x + right.cross(Vector3.UP) * v.y


func _on_screen(v: Vector3) -> Vector2:
	var right := (camera.global_basis.x * Vector3(1, 0, 1)).normalized()
	return Vector2(v.dot(right), v.dot(right.cross(Vector3.UP)))


## Para onde puxar na tela: o contrario da fuga, do jeito que a camera esta vendo agora.
func pull_goal() -> Vector2:
	return Vector2.ZERO if _run == Vector3.ZERO else _on_screen(-_run).normalized()


func _shade_now() -> float:
	return minf(shade_long(_catch.size / float(_catch.get("scale", 1.0))) * float(RARE.get(rare(_catch.id), {}).get("shade", 1.0)), 4.0)


## Segurar puxa e estica a linha; soltar alivia, e o peixe aproveita para se afastar.
func _fight(delta: float) -> void:
	_holding = Input.is_action_pressed("pescar")
	var pull: float = _catch.pull
	_temper(delta)
	var tight := 1.0      # quanto a linha estica, o peixe vem e o peixe foge, no jeito de agora
	var come := 1.0
	var flee := 1.0
	_lean = _lean.lerp(_mouse, 1.0 - exp(-14.0 * delta))
	if _mood == "cansou":
		tight = 0.5
		come = 1.7
		flee = 0.3
	elif _mood == "age":
		match _act:
			"corre", "treme":
				var good := smoothstep(0.15, 0.75, _lean.dot(pull_goal()))      # nao precisa ser exato
				tight = lerpf(1.8, 0.6, good)
				come = lerpf(0.4, 1.35, good)
				flee = lerpf(1.6, 0.6, good)
				_way += _run.dot(Vector3(cos(_way), 0, -sin(_way))) * lerpf(0.50, 0.15, good) * delta
				_dist += maxf(0.0, _run.dot(Vector3(sin(_way), 0, cos(_way)))) * lerpf(0.55, 0.0, good) * delta
			"incha":
				tight = 1.7
				come = 0.15
				flee = 0.2
			"mergulha":
				tight = 2.2
				come = 0.2
				flee = 1.5
	if _holding:
		tension = minf(1.0, tension + (0.24 + 0.14 * pull * RodParts.bonus("heavy")) * RodParts.bonus("tight") * tight * delta)
		_dist -= REEL_SPEED * RodParts.bonus("reel") / pull * come * (1.6 if _stuck else 1.0) * delta
	else:
		tension = maxf(0.0, tension - 0.9 * delta)
		_dist += (0.0 if _catch.way == "pesa" else DRIFT + 0.15 * pull) * flee * delta
	_over = _over + delta if tension >= 1.0 else 0.0

	# nada de um lado para o outro, e vem (ou vai) na direcao do personagem
	var me := player.look.global_position
	var alive := 0.0 if _catch.way == "pesa" else 1.0
	var hard := 3.0 if _mood == "age" and _act == "treme" else 1.0
	var way := _way + (sin(_t * 1.3) * 0.22 + sin(_t * 3.1) * 0.06 * hard) * alive
	var away := Vector3(sin(way), 0, cos(way))
	var far := maxf(_start, _dist)      # casco, pier ou areia no caminho: ele espera ali, na agua, ate a linha acabar
	while far > _dist and ground.call(me.x + away.x * (far - 0.3), me.z + away.z * (far - 0.3)) < sea_level.call(_bob_at.x, _bob_at.z) - 0.14:
		far -= 0.3
	_stuck = far > _dist
	var go := me + away * maxf(far, _dist)
	_bob_at = _bob_at.lerp(Vector3(go.x, _bob_at.y, go.z), 1.0 - exp(-4.0 * delta))
	var level: float = sea_level.call(_bob_at.x, _bob_at.z)
	var deep := 1.0 if _mood == "age" and _act == "mergulha" else 0.0
	_dip = lerpf(_dip, 0.08 + 0.10 * tension + 0.03 * sin(_t * 9.0) + 0.35 * deep, 1.0 - exp(-8.0 * delta))
	var head := way + sin(_t * (13.0 if _holding else 8.0)) * 0.18 * hard * alive
	if _run != Vector3.ZERO:
		head = atan2(_run.x, _run.z) + sin(_t * 12.0) * 0.10 * hard
	hooked = Vector4(_bob_at.x, _bob_at.z, lerp_angle(hooked.z, head, 1.0 - exp(-10.0 * delta)), _shade_now())
	var fat := 1.7 if _mood == "age" and _act == "incha" else 1.0
	hooked_look = hooked_look.lerp(Vector2(lerpf(0.9, 0.35, deep), fat), 1.0 - exp(-7.0 * delta))
	_face(_bob_at - me, delta, 6.0)
	player.look.anim.speed_scale = 1.0
	if _t >= 0.5:
		player.look.play("pescar_puxar", 1.3 if _holding else 0.45, 0.2)
	var wild := _mood == "age" and _act != "mergulha"
	thrash = lerpf(thrash, 0.0 if _catch.way == "pesa" else 1.0 if wild else 0.15 if _mood in ["age", "cansou"] else 0.45, 1.0 - exp(-5.0 * delta))
	if fmod(_t, 0.24 if wild else 0.42 if _holding else 0.7) < delta:
		var at := Vector3(_bob_at.x + randf_range(-0.12, 0.12), level, _bob_at.z + randf_range(-0.12, 0.12))
		Splash.at(self, at, randf_range(0.6, 0.95) if wild else randf_range(0.3, 0.45))
		_wave_at(at)

	if _over >= SNAP_TIME * RodParts.bonus("snap"):
		_say("A linha arrebentou!" if rare(_catch.id) == "" else "A linha arrebentou, e o raro fugiu!")
		Sfx.play(self, "lancamento")
		_enter(S.LOST)
	elif _dist > _start + ESCAPE:
		_say("O peixe fugiu!" if rare(_catch.id) == "" else "O raro fugiu!")
		_enter(S.LOST)
	elif _dist <= LAND_AT:
		_enter(S.LAND)


func _sound_reel() -> void:
	var on := Music.sfx_level > 0.0 and (state == S.REEL or (state == S.FIGHT and _holding))
	if state != S.FIGHT and (not state in [S.WAIT, S.BITE] or _spot.is_empty()):
		hooked.w = 0.0
		thrash = 0.0
	if state != S.FIGHT:
		_run = Vector3.ZERO
		_lean = Vector2.ZERO
		_mouse = Vector2.ZERO
	if on != _reel.playing:
		if on:
			_reel.play(randf() * 1.5)
		else:
			_reel.stop()
	if on:
		_reel.pitch_scale = 1.0 + (0.35 * tension if state == S.FIGHT else 0.15)
		_reel.volume_db = -9.0 + linear_to_db(Music.sfx_level)


# ------------------------------------------------------------------ vara
## Apoiada no ombro ela balanca com o passo: a mao sobe e desce, e a vara gira em cima dele.
func _step() -> float:
	var anim := player.look.anim
	if not anim.is_playing():
		return 0.0
	return _pace * sin(TAU * 2.0 * anim.current_animation_position / anim.current_animation_length)


func _find_pace(delta: float) -> void:
	var gait: String = player.look.anim.current_animation if state == S.READY else ""
	_pace = move_toward(_pace, 1.0 if gait.begins_with("correr") else 0.5 if gait.begins_with("andar") else 0.0, delta * 5.0)


## Para onde a vara vai em cada momento.
func _rod_goal() -> Dictionary:
	var shoulder := {"pos": Vector3(-0.13, 0.89, 0.21), "pitch": -0.80, "roll": 0.28, "bend": 0.05, "rate": 9.0, "left": 0.0}
	var front := {"pos": Vector3(-0.12, 0.77, 0.24), "pitch": 0.70, "roll": 0.0, "bend": 0.10, "rate": 9.0, "left": 1.0}
	match state:
		S.AWAY, S.RISING, S.SITTING:
			return {"pos": Vector3(-0.18, 0.84, 0.02), "pitch": -0.9, "roll": 0.5, "bend": 0.0, "rate": 9.0, "left": 0.0}
		S.READY:      # correndo o tronco cai para a frente: o cabo sai da frente da barriga
			shoulder.pos += Vector3(-0.07, 0.02, 0.07) * _pace
			shoulder.pitch -= 0.14 * _pace
			return shoulder
		S.CHARGE:
			return {"pos": Vector3(-0.21, 0.98, 0.11), "pitch": -1.18, "roll": 0.30, "bend": 0.08 + 0.02 * sin(_t * 14.0), "rate": 10.0, "left": 0.0}
		S.CAST:
			if _t < 0.10:
				return {"pos": Vector3(-0.21, 0.98, 0.12), "pitch": -1.45, "roll": 0.28, "bend": 0.2, "rate": 22.0, "left": 0.0}
			if _t < 0.42:
				return {"pos": Vector3(-0.10, 0.90, 0.29), "pitch": 1.22, "roll": 0.0, "bend": 0.2, "rate": 20.0, "left": 0.0}
			front.rate = 7.0
		S.WAIT:
			front.pitch += 0.03 * sin(_t * 2.1) + _dip * 0.8
			front.bend += _dip * 2.5
		S.BITE:
			front.pos.z += 0.03
			front.pitch = 0.88 + 0.04 * sin(_t * 34.0)
			front.bend = 0.55
			front.rate = 16.0
		S.FIGHT:
			front.pos = Vector3(-0.08 + 0.05 * minf(0.0, _tilt.x), 0.80, 0.25)
			front.pitch = 0.30 + 0.10 * sin(_t * 5.7) if _t > 0.35 else -0.05
			front.roll = 0.16 * sin(_t * 1.7) - (0.75 if _tilt.x > 0.0 else 0.55) * _tilt.x
			front.pitch -= 0.25 * _tilt.y
			front.bend = 0.3 + 0.65 * tension + (0.07 * sin(_t * 40.0) if tension >= RED else 0.0)
			front.rate = 14.0
		S.LAND:
			return {"pos": Vector3(-0.14, 0.88, 0.15), "pitch": -0.15, "roll": 0.18, "bend": 0.5 * maxf(0.0, 1.0 - _t * 2.5), "rate": 13.0, "left": 1.0 if _t > 0.4 else 0.0}
		S.SHOW:
			shoulder.left = 1.0
			return shoulder
		S.LOST:
			front.pitch = 1.05
			front.left = 0.0 if _t > 0.5 else 1.0
		S.REEL:
			front.pitch = 0.65
			front.bend = 0.25
	return front


func _move_rod(delta: float) -> void:
	var had := _shown > 0.0
	_shown = 0.0 if state in [S.AWAY, S.RISING, S.SITTING] else 1.0
	_rod.visible = _shown > 0.0
	_grip.active = _shown > 0.0
	if _shown <= 0.0:
		return
	var drag := _on_ground(_lean) if state == S.FIGHT else Vector3.ZERO      # do ponto de vista de quem pesca
	var facing := player.look.global_basis.orthonormalized()
	_tilt = _tilt.lerp(Vector2(drag.dot(facing.x), -drag.dot(facing.z)), 1.0 - exp(-10.0 * delta))
	_find_pace(delta)
	var goal := _rod_goal()
	var k := 1.0 - exp(-goal.rate * delta) if had else 1.0      # sai da mochila ja na mao
	var before := _pitch
	_pos = _pos.lerp(goal.pos, k)
	_pitch = lerpf(_pitch, goal.pitch, k)
	_roll = lerpf(_roll, goal.roll, k)
	_left = move_toward(_left, goal.left, delta * 5.0)
	# a ponta tem inercia: verga para tras no arranque e chicoteia quando para
	var whip := -(_pitch - before) / maxf(delta, 0.001) * 0.045
	var dt := minf(delta, 0.033) * 0.5
	for i in 2:
		_bend_v += ((goal.bend + whip - _bend) * 420.0 - _bend_v * 17.0) * dt
		_bend += _bend_v * dt
	_bend = clampf(_bend, -0.6, 1.15)
	RodParts.bend(_rod, _bend)
	if state == S.FIGHT and _t > 0.5:
		_spin += (13.0 if _holding else -6.0) * delta
	elif state in [S.REEL, S.LOST]:
		_spin += 16.0 * delta
	_crank.rotation.x = _spin


## Quanto o tronco saiu da pose de repouso: a vara acompanha.
func _chest() -> Transform3D:
	var sk := player.look.skeleton
	var i := sk.find_bone("chest")
	return sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()


## Chamado pelo RowGrip depois da animacao: prende a vara ao tronco e diz onde cada mao segura.
func _hold() -> Dictionary:
	var sk := player.look.skeleton
	var moved := _chest()
	var up := smoothstep(0.0, RAISE, _t) if state == S.SHOW and _lifts() else 0.0      # erguendo o peixe com as duas maos: a vara some
	var step := _step()
	_rod.transform = Transform3D((Basis(Vector3.BACK, _roll) * Basis(Vector3.RIGHT, _pitch + 0.10 * step)).scaled(Vector3.ONE * (1.0 if up <= 0.0 else 0.01)), moved * (_pos - Vector3(0, 0.026, 0.024) * step))
	if state == S.SHOW and _lifts():
		var both := lift_grips(sk, _catch.id, _lift_size())
		for hand: String in both:
			var low := sk.global_transform * (moved * (_pos if hand == "R" else _fish_hand()))
			both[hand].point = low.lerp(both[hand].point, up)
		return both
	var t := _rod.global_transform
	var face := sk.global_transform.basis.orthonormalized()
	var shaft := t.basis.y.normalized()
	var out := {"R": {"point": t.origin, "axis": shaft, "shrug": 0.05, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": shaft.cross(-(face * moved.basis.orthonormalized()).x)}}
	if state in [S.READY, S.CHARGE, S.SHOW] or (state == S.CAST and _t < 0.10):      # vara no ombro: o cotovelo vai para tras, e o antebraco sobe reto ate o cabo
		out.R.pole = Vector3(0.45, -1.0, -1.1)
		out.R.slant = 0.3 * _pace
		out.R.bend = 0.58
	if _left > 0.0:
		if state in [S.LAND, S.SHOW]:
			out["L"] = {"point": sk.global_transform * (moved * _fish_hand()), "axis": face.y, "weight": _left, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": face * Vector3(-0.5, 0.1, 1)}
		else:
			var c := _crank.global_transform
			out["L"] = {"point": c * RodParts.KNOBS[_parts[1]], "axis": -c.basis.x.normalized(), "weight": _left, "shrug": 0.09, "thumb": true, "grasp": true, "free": true, "bend": 0.9, "fingers": face.z}
	return out


func _fish_hand() -> Vector3:  # onde a mao esquerda ergue o peixe
	if not _lifts():      # pelo rabo, na altura do rosto, um pouco para o lado
		return Vector3(0.31, 1.13, 0.24)
	return Vector3(0.25, 1.02, 0.31)


func _lifts() -> bool:
	return _catch.get("lift", false)


func _lift_size() -> float:
	return 1.0 if _catch.id == CHEST.id else lift_size(_catch.id, _cm())


func _cm() -> float:
	return _catch.size if _catch.has("size") else lerpf(_catch.cm[0], _catch.cm[1], _catch.get("big", 0.4))


## Erguido acima da cabeca: o meio dele, no espaco do personagem.
static func lift_at(id: String, size: float) -> Vector3:
	return Vector3(0, LIFT - (0.0 if id == CHEST.id else (_under(id, -1.0, size).x + _under(id, 1.0, size).x) * 0.5 * size), ahead(id, size))


## Deitado de lado para a camera, inclinado o bastante para a barriga encostar nas duas maos.
static func laid(id: String, size: float, wave := 0.0) -> Basis:
	var tilt := (_under(id, -1.0, size).x - _under(id, 1.0, size).x) * size / (2.0 * HANDS)
	return Basis(Vector3.BACK, tilt - wave) * swim_basis(Vector3.LEFT)


## A barriga em cima de cada mao, a partir do meio da peca (x: altura, y: ao longo do corpo, ainda sem o tamanho).
static func _under(id: String, side: float, size: float) -> Vector2:
	var key := "%s %d %.2f" % [id, side, size]
	if not _bellies.has(key):
		var box := AABB(_tris(id)[0], Vector3.ZERO)
		for p in _tris(id):
			box = box.expand(p)
		var mid := box.get_center()
		var along := (swim_basis(Vector3.LEFT).inverse() * Vector3(side * HANDS, 0, 0)).y / size
		var cut := _slice(_tris(id), mid.y + along)
		_bellies[key] = Vector2((cut.x if cut.x < cut.y else box.position.x) - mid.x, along)
	return _bellies[key]


static var _bellies := {}


## As duas maos espalmadas por baixo do que esta erguido; moved: quanto o corpo se mexeu.
static func lift_grips(sk: Skeleton3D, id: String, size: float, moved := Transform3D.IDENTITY) -> Dictionary:
	var t := sk.global_transform * moved
	var b := t.basis.orthonormalized()
	var out := {}
	for hand: String in ["R", "L"]:
		var side := -1.0 if hand == "R" else 1.0
		var p := Vector3(side * (0.27 if id == CHEST.id else HANDS), LIFT, ahead(id, size))
		out[hand] = {"point": t * p, "axis": b * Vector3(-side, 0, 0), "weight": 1.0, "shrug": 0.14, "thumb": true, "grasp": 0.3, "bend": 0.95, "fingers": b * Vector3(side * 0.6, 0, -1)}
	return out


## Um ponto do personagem onde ele esta sendo desenhado (entre dois tiques de fisica).
func _seen(p: Vector3) -> Vector3:
	var look := player.look
	return look.get_global_transform_interpolated() * (look.global_transform.affine_inverse() * p)


# ------------------------------------------------------------------ boia, peixe e linha
func _tip() -> Vector3:
	return _seen(_rod.global_transform * TIP.lerp(TIP_BENT, _bend))


func _move_bobber(delta: float) -> void:
	var was := _bob.visible
	_bob.visible = _shown > 0.5 and state not in [S.LAND, S.SHOW]
	if not _bob.visible:
		return
	var tip := _tip()
	var hang := tip + Vector3.DOWN * DANGLE
	if not _thrown and (not was or _bob_at.distance_to(tip) > 2.0):
		_bob_at = hang
		_bob_v = Vector3.ZERO
	var tilt := Vector3.UP
	if not _thrown:  # pendulo na ponta da vara
		var dt := clampf(delta, 0.001, 0.033)
		_bob_v = (_bob_v + Vector3.DOWN * 9.0 * dt) * exp(-1.8 * dt)
		var next := _bob_at + _bob_v * dt
		if next.distance_to(tip) > DANGLE:
			next = tip + (next - tip).normalized() * DANGLE
		_bob_v = ((next - _bob_at) / dt).limit_length(9.0)
		_bob_at = next
		if tip.distance_to(_bob_at) > 0.02:
			tilt = (tip - _bob_at).normalized()
	elif state == S.CAST:
		tilt = Vector3(sin(_flying * 14.0), cos(_flying * 14.0), 0.3).normalized()
	elif state in [S.REEL, S.LOST]:  # volta deslizando na agua e sobe para a ponta
		var k := smoothstep(0.0, 1.0, _t / 0.85)
		_bob_at = _from.lerp(hang, k)
		var low := maxf(sea_level.call(_bob_at.x, _bob_at.z), ground.call(_bob_at.x, _bob_at.z) + 0.05)
		_bob_at.y = lerpf(low, hang.y, smoothstep(0.45, 1.0, k))
		if k >= 1.0:
			_thrown = false
			_bob_v = Vector3.ZERO
	else:
		_jig = maxf(0.0, _jig - delta * 2.2)
		_bob_at.y = sea_level.call(_bob_at.x, _bob_at.z) - _dip + 0.02 * sin(_t * 2.6) + 0.03 * _jig * sin(_t * 41.0)
		var pull := Vector3(tip.x - _bob_at.x, 0, tip.z - _bob_at.z).normalized()
		var shake := Vector3(sin(_t * 37.0), 0, cos(_t * 29.0)) * 0.55 * _jig
		tilt = (Vector3.UP + pull * (0.5 if state == S.FIGHT else 0.10) + Vector3(sin(_t * 1.7), 0, cos(_t * 1.3)) * 0.14 + shake).normalized()
	_bob.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, tilt)), _bob_at)


func _move_fish() -> void:
	if not _fish_mesh:
		return
	var hand := _seen(player.look.skeleton.global_transform * (_chest() * _fish_hand()))
	var face := player.look.get_global_transform_interpolated().basis.orthonormalized()
	var swing := (0.30 * exp(-_t * 2.5) if state == S.SHOW else 0.2) * sin(_t * (5.0 if state == S.SHOW else 8.0))
	var hung := Transform3D(face * Basis(Vector3.BACK, swing) * Basis(Vector3.UP, 0.12 * sin(_t * 3.0) * exp(-_t * 2.5)), hand)      # grande: pela boca, antes de erguer
	if _catch.id == CHEST.id:
		hung = Transform3D(face, hand - face * Vector3(0.1, 0.1, -0.1))
	elif not _lifts():
		hung = by_tail(_catch.id, hand, face, swing * 0.6, hang_size(_catch.id, _cm()))
	if state == S.LAND:
		var k := clampf(_t / 0.8, 0.0, 1.0)
		var arc := func(u: float) -> Vector3: return _from.lerp(hung.origin, u) + Vector3.UP * 4.4 * u * (1.0 - u)
		var p: Vector3 = arc.call(k)
		var dir: Vector3 = (arc.call(k + 0.03) - p).normalized()
		var fly := face * Basis(Vector3.RIGHT, _t * 1.2 * (1.0 - k)) if _catch.id == CHEST.id else swim_basis(dir)
		var turn := fly.get_rotation_quaternion().slerp(hung.basis.get_rotation_quaternion(), smoothstep(0.45, 1.0, k))
		_fish_mesh.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * lerpf(1.0, hung.basis.get_scale().x, k)), p)
	elif not _lifts():
		_fish_mesh.global_transform = hung
	else:       # da mao para cima da cabeca, deitado de lado para a camera, passando um pouco e assentando
		var k := clampf(_t / RAISE, 0.0, 1.0)
		var over := 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)
		var size := _lift_size()
		var top := _seen(player.look.skeleton.global_transform * (lift_at(_catch.id, size)))
		var lying := face if _catch.id == CHEST.id else face * laid(_catch.id, size)
		var turn := hung.basis.get_rotation_quaternion().slerp(lying.get_rotation_quaternion(), smoothstep(0.0, 0.8, k))
		var middle := Vector3.ZERO if _catch.id == CHEST.id else _fish_mesh.get_aabb().get_center()
		_fish_mesh.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * lerpf(1.0, size, k)), hand.lerp(top, over) + face.z * 0.18 * sin(PI * k)) * Transform3D(Basis.IDENTITY, -middle * k)
	if _catch.id == CHEST.id:
		var open := smoothstep(0.6, 0.95, _t) if state == S.SHOW else 0.0
		(_fish_mesh.get_node("tampa") as Node3D).rotation.x = -1.75 * open - 0.06 * open * sin(_t * 9.0) * exp(-_t)
		return
	# no ar ele se debate; na mao, sossega logo
	_fish_mesh.set_blend_shape_value(0, sin(_t * 24.0) * (0.9 if state == S.LAND else 0.6 * exp(-_t * 5.0)))


func _draw_line() -> void:
	var im: ImmediateMesh = _line.mesh
	im.clear_surfaces()
	if _shown < 0.5 or state == S.SHOW:
		return
	var a := _tip()
	var b := _fish_mesh.global_position if _fish_mesh else _bob_at + _bob.global_basis.y * 0.10
	# uma curva so da ponta da vara a boia, sem deitar na agua; puxando, estica reta
	var slack := 0.0
	match state:
		S.WAIT: slack = clampf(1.0 - _dip * 5.0, 0.25, 1.0)
		S.BITE: slack = 0.15
		S.FIGHT: slack = 0.05 if _holding else 0.65 * (1.0 - tension)
		S.REEL, S.LOST: slack = 0.35
	var flying := state == S.CAST and _thrown
	# a cor avisa: clara, laranja, vermelha
	var tight := tension if state == S.FIGHT else 0.0
	var color := Color(RodParts.COLORS[_parts[2]]).lerp(Color("#ffa531"), smoothstep(0.35, 0.65, tight))
	_line_mat.albedo_color = color.lerp(Color("#f0291c"), smoothstep(RED - 0.07, RED, tight))
	var thick := 1.0 + 1.1 * smoothstep(0.4, RED, tight)
	var eye := camera.global_position
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run := flat.length()
	var side := Vector3(-flat.y, 0, flat.x).normalized() if run > 0.01 else Vector3.ZERO
	var gust := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.0007)
	var sag := minf(slack * (0.10 * run + 0.15), 0.23 * maxf(0.2, a.y - b.y))      # com mais que um quarto da altura ela entraria na agua
	for i in 29:
		var k := i / 28.0
		var hump := 4.0 * k * (1.0 - k)
		var p := a.lerp(b, k)
		if flying:
			p += Vector3.UP * 0.10 * a.distance_to(b) * hump
		else:
			p += Vector3.DOWN * sag * hump + side * slack * 0.05 * run * sin(PI * k) * gust
		p += side * 0.022 * smoothstep(0.55, 1.0, tight) * sin(PI * 3.0 * k) * sin(Time.get_ticks_msec() * 0.075)      # no limite, a linha vibra
		var wide := (b - a).cross(eye - p).normalized() * 0.0007 * thick * maxf(6.0, eye.distance_to(p))
		im.surface_add_vertex(p - wide)
		im.surface_add_vertex(p + wide)
	im.surface_end()


func _wave_at(p: Vector3) -> void:
	_ripple_n = 1 - _ripple_n
	_ripple[_ripple_n] = 0.0
	_ripple_at[_ripple_n] = Vector2(p.x, p.z)


func _update_rings(delta: float) -> void:
	rings[0] = Vector4.ZERO
	if state in [S.READY, S.CHARGE]:  # mira: onde a boia vai cair
		var full := 1.0 if state == S.CHARGE else 0.7
		rings[0] = Vector4(_target.x, _target.z, 0.24 + 0.03 * sin(_t * (12.0 if state == S.CHARGE else 4.0)), full)
	elif state in [S.WAIT, S.BITE, S.FIGHT]:
		rings[0] = Vector4(_bob_at.x, _bob_at.z, 0.10, 0.55)
	for i in 2:
		_ripple[i] += delta
		rings[i + 1] = Vector4(_ripple_at[i].x, _ripple_at[i].y, 0.10 + 0.55 * _ripple[i], maxf(0.0, 1.0 - _ripple[i] / 1.1))
