class_name Trawler
extends AnimatableBody3D
## A traineira em que o jogador mora (tools/build_trawler.py). Proa em +Z, altura 0 na linha d'agua. Anda-se a pe no conves:
## a cada tique o barco leva junto quem esta em cima. Quem cuida das teclas e o Skipper.
## Comeca abandonada: o conserto zera `rust` e as pinturas compradas trocam `paints` (Refit).

const PAINTS := {"fundo": Color("#3d4a4c"), "faixa": Color("#cfc8b8"), "borda": Color("#a39c90"), "cabine": Color("#d6cdbb"), "ferro": Color("#4a4644"),
	"latao": Color("#b98a3c"), "boia": Color("#e6dcc8"), "listra": Color("#b8483c"),
	"casco": Color("#5b2c2c"), "teto": Color("#7e3230"), "detalhe": Color("#8f3f38"), "chamine": Color("#4c6a68")}
const SAME := {"costela": "casco", "cinta": "ferro"}       # pecas com a tinta de outra
const RUSTY := {"cabine": 0.62, "faixa": 0.6, "borda": 0.75, "latao": 0.25, "boia": 0.0, "listra": 0.0}     # quanto cada tinta enferruja
# medidas de tools/build_trawler.py (la a proa e -Y)
const L := 3.0
const W := 1.56
const DECK := 0.48
const EDGE_DEPTH := 0.3    # agua de que precisa no costado e no meio
const KEEL_DEPTH := 0.5
const SILL := 1.38         # de onde sai a prancha, no portalo
const REACH := 5.6         # ate onde ela chega, a partir do meio do barco
const GATE := Vector2(-1.35, -2.15)
const CAB := Vector2(0.98, 1.05)       # meias medidas da cabine, com o meio em CZ
const CZ := 1.2
const NOSE: Array[Vector2] = [Vector2(0.98, 1.75), Vector2(0.85, 2.27), Vector2(0.52, 2.62), Vector2(0, 2.78)]      # a frente dela, em curva, de um lado ate o bico
const DOOR := Vector2(-0.74, -0.04)
const HELM := Vector3(0, DECK, CZ + 0.60)      # onde fica quem dirige
const WHEEL := Vector3(0, DECK + 0.88, CZ + 0.99)
const HATCH := Vector3(0.43, DECK, CZ - 0.30)
const LANTERN := Vector3(-0.38, DECK + 1.78, CZ - 1.23)
const FUNNEL := Vector3(0.38, 3.2, CZ - 0.42)
const OPEN_CUT := 1.35     # a cabine cortada nesta altura mostra quem esta dentro
const WHOLE := 4.0
const SPEED := 4.8         # a toda
const GEARS := {-1: -0.32, 0: 0.0, 1: 0.45, 2: 1.0}     # a alavanca: re, parado, devagar, a toda
const GEAR_HOLD := 0.45    # segurando a tecla, passa mais uma marcha a cada tanto (s)
const TURN := 0.62         # rad/s

var sea_level := func(_x: float, _z: float) -> float: return 0.0
var rough := func(_p: Vector3) -> float: return 0.0      # quanto de tempestade ha neste ponto
var free_water := func(_p: Vector2, _depth: float) -> bool: return true     # ha essa agua, e nada no caminho?
var footing := func(_p: Vector2) -> float: return -2.0       # altura do chao ou do pier
var clear_land := func(_p: Vector3) -> bool: return true     # cabe alguem de pe neste ponto?
var rider: Player
var led := {}              # a de um amigo (Friend): {pos, yaw, speed}; o jogador pode andar nela, mas nao dirigir
var tied := {}             # a prancha que esta posta (moor)
var model := "trawler"
var motor := false         # navegando sozinho: solta fumaca sem ninguem no leme
var open_up := false       # mostrar a cabine por dentro numa cena
var rust := 1.0
var paints := PAINTS.duplicate()
var print_id := ""         # estampa do casco: assets/textures/estampa_<id>.png
var moored := true
var steering := false
var speed := 0.0
var gear := 0              # a marcha engatada (GEARS); fica assim ate mexerem na alavanca
var lamps := 0.0
var _want := Vector2.ZERO
var _spin := 0.0
var _push := 0             # para que lado a tecla da alavanca esta apertada, e ha quanto tempo
var _pushed := 0.0
var _surge := 0.0          # arrancando (+) ou freando (-): a proa levanta ou mergulha
var _spray := 0.0
var _clock := 0.0
var _heave := -0.04
var _glide := {}
var _wheel := 0.0
var _churn := 0.0         # a helice: quanto gira (rad/s) e onde esta
var _screw := 0.0
var _cut := WHOLE
var _inside := false       # mostrar a cabine por dentro
var _mats := {}
var _model: Node3D
var _rest := {}            # peca que se mexe -> transform parada
var _plank: CollisionShape3D
var _plank_at := Transform3D.IDENTITY     # da borda para fora em +X
var _plank_long := 0.0
var _gates := {}           # lado (1 ou -1) -> colisao que o fecha
var _front := 0.0          # fumaca: quanto ja subiu e quanto ja acabou
var _tail := 1.0
var _landing := {}         # prancha a por quando acabar de encostar
var _smoke: MeshInstance3D
var _glow := OmniLight3D.new()
var _wash := AudioStreamPlayer.new()
var _engine := AudioStreamPlayer.new()
var _running := false
var _bump := 0.0


func _ready() -> void:
	sync_to_physics = false
	process_physics_priority = -10     # antes de quem esta a bordo
	_load_model()
	_collide()
	_glow.light_color = Color("#ffc069")
	_glow.omni_range = 4.5
	_glow.position = LANTERN
	_glow.visible = false
	add_child(_glow)
	_smoke = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	_smoke.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/smoke.gdshader")
	mat.set_shader_parameter("own_seed", 7.0)
	_smoke.material_override = mat
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke.extra_cull_margin = 3.0
	_smoke.transform = Transform3D(Basis.from_scale(Vector3(1.9, 2.9, 1.0)), FUNNEL)
	_smoke.visible = false
	add_child(_smoke)
	var water: AudioStreamOggVorbis = load("res://assets/sfx/casco.ogg")
	water.loop = true
	_wash.stream = water
	_wash.volume_linear = 0.0
	add_child(_wash)
	var strokes: AudioStreamOggVorbis = load("res://assets/sfx/motor.ogg")
	strokes.loop = true
	_engine.stream = strokes
	_engine.volume_linear = 0.0
	add_child(_engine)
	moor({})


func _load_model() -> void:
	_model = load("res://assets/%s.glb" % model).instantiate()
	add_child(_model)
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _material(str(m.name).split("_")[-1])
		if str(m.name).ends_with("_vidro"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if str(m.name).get_slice("_", 0) in ["leme", "alcapao", "helice", "guia"]:
			_rest[m] = m.transform
			m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	refresh()


## Troca o barco inteiro: o do correio (mailboat) usa o mesmo casco, com outra cabine e outras cores.
func dress(file: String, colors: Dictionary, worn: float) -> void:
	_model.free()
	_mats.clear()
	_rest.clear()
	model = file
	paints = PAINTS.merged(colors, true)
	rust = worn
	_inside = false
	_cut = WHOLE
	_load_model()


# ------------------------------------------------------------------ pintura
## Peca que se mexe ou some: leme, alcapao, porta, prancha, casa (todas as malhas dela).
func pieces(piece: String) -> Array:
	return _model.find_children(piece + "_*", "MeshInstance3D", true, false)


func refresh() -> void:
	for paint: String in _mats:
		var same: String = SAME.get(paint, paint)
		if paints.has(same):
			_mats[paint].set_shader_parameter("paint", paints[same])
			_mats[paint].set_shader_parameter("rust", rust * RUSTY.get(same, 0.9))
	for paint: String in ["casco", "cinta"]:
		if _mats.has(paint):
			_mats[paint].set_shader_parameter("printed", print_id != "")
			if print_id != "":
				_mats[paint].set_shader_parameter("decal", load("res://assets/textures/estampa_%s.png" % print_id))
				_mats[paint].set_shader_parameter("contour", contour())
				_mats[paint].set_shader_parameter("stern", half(-L))
	if print_id != "" and _mats.has("cinta"):      # a estampa passa por cima da cinta, que fica da cor do casco
		_mats.cinta.set_shader_parameter("paint", (paints.casco as Color).darkened(0.12))
	if _mats.has("madeira"):
		_mats.madeira.set_shader_parameter("tint", Color("#f4e3c9").lerp(Color("#cfc6bb"), rust))


func _material(paint: String) -> Material:
	if _mats.has(paint):
		return _mats[paint]
	var mat: Material
	if paint in ["vidro", "escuro", "lampada"]:
		var s := StandardMaterial3D.new()
		s.albedo_color = {"vidro": Color(0.05, 0.08, 0.11, 0.72), "escuro": Color("#0b0d10"), "lampada": Color("#ffcf86")}[paint]
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if paint == "vidro":
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat = s
	else:
		mat = ShaderMaterial.new()
		var tex: String = {"madeira": "driftwood"}.get(paint, "")
		mat.shader = load("res://shaders/%s.gdshader" % ("hull" if tex == "" else "part"))
		if tex != "":
			mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	_mats[paint] = mat
	return mat


# ------------------------------------------------------------------ forma
## Meia largura do conves neste z (a conta de half() em build_trawler.py).
static func half(z: float) -> float:
	var t := -z / L
	var bow := maxf(0.0, (-0.1 - t) / 0.9)
	var stern := maxf(0.0, (t + 0.1) / 1.1)
	return maxf(0.05, W * (1.0 - pow(bow, 3.0) - 0.17 * pow(stern, 2.6)))


## Quantos metros de costado ha da proa ate cada z, em 32 passos: a estampa nao estica na curva da proa.
static func contour() -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in 32:
		var a := L - L * 2.0 * i / 32.0
		var b := L - L * 2.0 * (i + 1) / 32.0
		out.append(out[i] + Vector2(half(a), a).distance_to(Vector2(half(b), b)))
	return out


func _collide() -> void:
	_box(Vector3(0, DECK - 0.25, 0), Vector3(W * 2.0, 0.5, L * 2.0))
	for s: float in [1.0, -1.0]:
		var zs := [-3.0, GATE.y, GATE.x, 0.0, 1.0, 1.8, 2.4, 2.8, 3.1]     # borda falsa, mais alta que o desenho: ninguem pula fora
		for i in zs.size() - 1:
			var a := Vector3(s * half(zs[i]), DECK + 0.55, zs[i])
			var b := Vector3(s * half(zs[i + 1]), DECK + 0.55, zs[i + 1])
			if i == zs.size() - 2:
				b.x = 0.0
			var c := _box((a + b) * 0.5, Vector3(0.14, 1.3, a.distance_to(b) + 0.04), Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)))
			if i == 1:
				_gates[s] = c
	_box(Vector3(0, DECK + 0.55, -3.1), Vector3(W * 2.0, 1.3, 0.14))
	# cabine: lados, frente e o fundo com o vao da porta
	for s: float in [1.0, -1.0]:
		_box(Vector3(s * CAB.x, DECK + 0.95, (CZ - CAB.y + NOSE[0].y) * 0.5), Vector3(0.10, 1.9, NOSE[0].y - CZ + CAB.y))
		for i in NOSE.size() - 1:
			var a := Vector3(s * NOSE[i].x, DECK + 0.95, NOSE[i].y)
			var b := Vector3(s * NOSE[i + 1].x, DECK + 0.95, NOSE[i + 1].y)
			_box((a + b) * 0.5, Vector3(0.10, 1.9, a.distance_to(b) + 0.04), Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)))
	_box(Vector3(0, DECK + 0.45, CZ + 1.16), Vector3(0.74, 0.9, 0.30))     # painel do leme
	_box(Vector3((DOOR.y + CAB.x) * 0.5, DECK + 0.95, CZ - CAB.y), Vector3(CAB.x - DOOR.y, 1.9, 0.10))
	_box(Vector3((DOOR.x - CAB.x) * 0.5, DECK + 0.95, CZ - CAB.y), Vector3(CAB.x + DOOR.x, 1.9, 0.10))
	for s: float in [1.0, -1.0]:     # sobe do conves para a prancha sem tropecar na borda
		_ramp(Vector2(s * 1.42, DECK + 0.10), Vector2(s * 0.95, DECK - 0.02))
	_plank = _box(Vector3.ZERO, Vector3.ONE)


## Tabua inclinada no meio do portalo, de um ponto (x, y) ao outro.
func _ramp(a: Vector2, b: Vector2) -> CollisionShape3D:
	var d := (b - a).normalized()
	var up := Vector2(-d.y, d.x) * signf(d.x)
	var mid := (a + b) * 0.5 - up * 0.05
	return _box(Vector3(mid.x, mid.y, (GATE.x + GATE.y) * 0.5), Vector3(a.distance_to(b), 0.1, 0.78), Basis(Vector3.BACK, atan2(up.y, up.x) - PI * 0.5))


func _box(at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	c.transform = Transform3D(turn, at)
	add_child(c)
	return c


## Quanto o ponto entra no casco: acima de 0, dentro.
func hit(p: Vector2) -> float:
	var q := to_local(Vector3(p.x, global_position.y, p.y))
	return minf(half(q.z) + 0.1 - absf(q.x), L + 0.15 - absf(q.z)) if absf(q.z) < L + 0.15 else 0.0


## Em cima do conves?
func aboard(p: Vector3) -> bool:
	var q := to_local(p)
	return absf(q.z) < L + 0.1 and absf(q.x) < half(q.z) and q.y > DECK - 0.3 and q.y < DECK + 1.6


## No conves ou na prancha.
func holds(p: Vector3) -> bool:
	if aboard(p):
		return true
	var q := _plank_at.affine_inverse() * to_local(p)
	return moored and q.x > -0.5 and q.x < _plank_long + 0.4 and absf(q.z) < 0.36 and absf(q.y) < 1.2


func in_cabin(p: Vector3) -> bool:
	var q := to_local(p)
	return absf(q.x) < CAB.x and q.z > CZ - CAB.y - 0.1 and q.z < NOSE[-1].y - 0.72 * absf(q.x) and q.y > DECK - 0.3 and q.y < DECK + 1.6


# ------------------------------------------------------------------ comandos
## cmd: x o leme, y a alavanca (- para a frente). Cada toque passa uma marcha; segurar passa as outras, mas nunca cruza o parado.
func steer(cmd: Vector2) -> void:
	_want = cmd
	var way := 1 if cmd.y < -0.3 else -1 if cmd.y > 0.3 else 0
	_pushed += get_physics_process_delta_time()
	if way != 0 and (way != _push or _pushed > GEAR_HOLD and gear != 0):
		_pushed = 0.0
		var next := clampi(gear + way, -1, 2)
		if next != gear:
			gear = next
			Sfx.play(self, "placa", 1.0)
	_push = way


## Atraca com a prancha {side, end (no mundo, em terra)}; vazio solta o barco. Os portalos so abrem do lado da prancha.
func moor(plank: Dictionary) -> void:
	moored = not plank.is_empty()
	tied = plank
	gear = 0
	for n in 4:
		for m: Node3D in pieces("prancha_%d" % (n + 1)):
			m.visible = false
	for s: float in _gates:
		(_gates[s] as CollisionShape3D).set_deferred("disabled", moored and s == plank.side)
	_plank.set_deferred("disabled", not moored)
	if not moored:
		return
	# contas com o barco nivelado, como ele fica atracado
	var level := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, -0.04, position.z))
	var from := Vector3(float(plank.side) * SILL, DECK + 0.095, (GATE.x + GATE.y) * 0.5)
	var way: Vector3 = level.affine_inverse() * ((plank.end as Vector3) + Vector3.UP * 0.035) - from
	_plank_long = way.length()
	var x := way.normalized()
	var z := x.cross(Vector3.UP).normalized()
	var frame := Basis(x, z.cross(x), z)
	_plank_at = Transform3D(frame, from)
	(_plank.shape as BoxShape3D).size = Vector3(_plank_long + 0.35, 0.1, 0.78)
	_plank.transform = Transform3D(frame, from + x * (_plank_long * 0.5 + 0.215) - frame.y * 0.03)
	var n := clampi(roundi(_plank_long), 1, 4)
	for m: Node3D in pieces("prancha_%d" % n):
		m.visible = true
		m.transform = Transform3D(frame * Basis.from_scale(Vector3(0.02, 1, 1)), from)
		create_tween().tween_property(m, "transform", Transform3D(frame * Basis.from_scale(Vector3(_plank_long / n, 1, 1)), from), 0.6).set_trans(Tween.TRANS_SINE)


## Com o barco aqui, da para por a prancha ate terra firme? {side, end} da mais curta, ou vazio.
func plank_from(at: Vector2, yaw: float, look := true) -> Dictionary:
	var best := {}
	var shortest := REACH
	for s: float in [1.0, -1.0]:
		var x := 1.7
		while x < shortest:
			var p := at + Vector2(s * x, (GATE.x + GATE.y) * 0.5).rotated(-yaw)
			var h: float = footing.call(p)
			if h > 0.03:
				var end := at + Vector2(s * (x + 0.35), (GATE.x + GATE.y) * 0.5).rotated(-yaw)
				var top: float = footing.call(end)
				var foot := Vector3(end.x, top, end.y)
				if top > 0.03 and top < 0.9 and (not look or clear_land.call(foot)):
					best = {"side": s, "end": foot}
					shortest = x
				break
			x += 0.1
	return best


## Desliza ate a vaga e atraca. voyage: segundos de uma viagem mais longa, com rastro e som de quem navega.
func dock(to: Vector2, yaw: float, plank: Dictionary, voyage := 0.0) -> void:
	_landing = plank
	var from := Vector2(position.x, position.z)
	_glide = {"from": from, "yaw": rotation.y, "to": to, "end": yaw, "t": 0.0, "voyage": voyage > 0.0,
		"time": voyage if voyage > 0.0 else clampf(from.distance_to(to) * 0.6 + absf(angle_difference(rotation.y, yaw)) * 1.1, 0.6, 5.0)}


## Atraca na hora, sem manobra: a tela esta escura (Skipper).
func place(to: Vector2, yaw: float, plank: Dictionary) -> void:
	var was := global_transform
	_glide = {}
	_want = Vector2.ZERO
	speed = 0.0
	_spin = 0.0
	position = Vector3(to.x, position.y, to.y)
	rotation = Vector3(0, yaw, 0)
	moor(plank)
	_carry(was)
	reset_physics_interpolation()
	if rider:
		rider.reset_physics_interpolation()
		rider.look.reset_physics_interpolation()


func gliding() -> bool:
	return not _glide.is_empty()


func swing_lid(open: bool) -> Tween:
	var t := create_tween().set_parallel()
	for m: Node3D in pieces("alcapao"):
		var rest: Transform3D = _rest[m]
		t.tween_property(m, "transform", Transform3D(rest.basis.rotated(Vector3.BACK, deg_to_rad(-100.0)), rest.origin) if open else rest, 0.35).set_trans(Tween.TRANS_SINE)
	return t


## Onde vao as maos no leme, para o RowGrip.
func grips() -> Dictionary:
	var frame := get_global_transform_interpolated()
	var out := {}
	for hand: String in ["L", "R"]:
		var a := (1.0 if hand == "L" else -1.0) * deg_to_rad(68.0) - _wheel * 0.35
		var out_ := Vector3(sin(a), cos(a), 0)
		out[hand] = {"point": frame * (WHEEL + out_ * 0.25), "axis": frame.basis * Vector3(cos(a), -sin(a), 0), "shrug": 0.06, "fingers": frame.basis * Vector3(0, 0.1, 1)}
	return out


# ------------------------------------------------------------------ movimento
func _physics_process(delta: float) -> void:
	_clock += delta
	var was := global_transform
	var yaw := rotation.y
	var at := position
	var pace := speed
	if gliding():
		_glide.t = minf(_glide.t + delta / float(_glide.time), 1.0)
		var k := smoothstep(0.0, 1.0, _glide.t)
		var p: Vector2 = (_glide.from as Vector2).lerp(_glide.to, k)
		at = Vector3(p.x, at.y, p.y)
		yaw = lerp_angle(_glide.yaw, _glide.end, k)
		speed = 6.0 * _glide.t * (1.0 - _glide.t) * (_glide.from as Vector2).distance_to(_glide.to) / float(_glide.time) if _glide.voyage else 0.0
		_spin = 0.0
		if _glide.t >= 1.0:
			_glide = {}
			moor(_landing)
	elif not led.is_empty():
		at = Vector3(led.pos.x, at.y, led.pos.y)
		_spin = lerpf(_spin, angle_difference(yaw, led.yaw) / delta, 1.0 - exp(-4.0 * delta))
		yaw = led.yaw
		speed = led.speed
	else:
		var goal: float = GEARS[gear] * SPEED if steering else 0.0
		speed = move_toward(speed, goal, (1.6 if goal * speed < 0.0 else 1.1 if absf(goal) > absf(speed) else 0.8) * delta)      # pesado: demora a embalar e a parar
		# so vira andando; de re o leme responde ao contrario
		var bite := clampf(absf(speed) / 1.6, 0.0, 1.0) * (1.0 if speed >= 0.0 else -1.0) if steering else 0.0
		_spin = lerpf(_spin, -_want.x * TURN * bite, 1.0 - exp(-2.0 * delta))
		if not moored:
			var now := _blocked(at, yaw)
			if _blocked(at, yaw + _spin * delta) <= now:
				yaw += _spin * delta
			else:
				_spin = 0.0
			var step := Vector3(sin(yaw), 0, cos(yaw)) * speed * delta
			if _blocked(at + step, yaw) <= now:
				at += step
			else:
				if absf(speed) > 0.8 and _bump <= 0.0:
					_bump = 1.5
					Sfx.play(self, "batida", clampf(absf(speed) / SPEED, 0.4, 1.0))
				speed *= exp(-9.0 * delta)
				if absf(speed) < 0.3:      # encalhado: a alavanca volta para o meio
					gear = 0
	_bump -= delta
	_surge = lerpf(_surge, clampf((speed - pace) / delta, -2.0, 2.0), 1.0 - exp(-2.2 * delta))
	_wheel = lerpf(_wheel, _want.x if steering else 0.0, 1.0 - exp(-3.0 * delta))
	# casco pesado: sobe devagar com a vaga e balanca pouco; atracado, quase nada
	var calm := 0.25 if moored else 1.0
	var wild := clampf(rough.call(at), 0.0, 1.0)      # na tempestade ele sobe e desce com cada vaga
	_heave = lerpf(_heave, lerpf(-0.04, _level(at), calm), 1.0 - exp(-lerpf(2.5, 7.0, wild) * delta))
	at.y = _heave + 0.008 * sin(_clock * 1.1)
	var fore := Vector3(sin(yaw), 0, cos(yaw)) * 2.4
	var port := Vector3(cos(yaw), 0, -sin(yaw)) * 1.2
	var pitch := (0.006 * sin(_clock * 0.9) - lerpf(0.5, 0.85, wild) * atan((_level(at + fore) - _level(at - fore)) / 4.8)) * calm - 0.009 * speed - 0.045 * _surge
	var roll := (0.010 * sin(_clock * 0.7 + 1.0) + lerpf(0.35, 0.75, wild) * atan((_level(at + port) - _level(at - port)) / 2.4)) * calm + 0.13 * _spin * speed / SPEED
	var give := 1.0 - exp(-lerpf(3.0, 6.0, wild) * delta)
	rotation = Vector3(lerpf(rotation.x, pitch, give), yaw, lerpf(rotation.z, roll, give))
	position = at
	_carry(was)


## Leva junto quem esta no conves; ao leme, a pessoa fica no lugar dela.
func _carry(was: Transform3D) -> void:
	if not rider or rider.boat:
		return
	if steering and led.is_empty():
		rider.global_position = global_transform * HELM
		rider.look.rotation.y = rotation.y
	elif holds_at(was, rider.global_position):
		rider.global_position = global_transform * (was.affine_inverse() * rider.global_position)
		rider.look.rotation.y += angle_difference(was.basis.get_euler().y, rotation.y)


## A proa abre a agua: respingos dos dois lados, maiores a toda e com vaga.
func _throw_spray(delta: float) -> void:
	var pace := speed / SPEED
	if pace < 0.3 or moored or rider.global_position.distance_to(global_position) > 45.0:
		return
	_spray -= delta * (0.5 + pace)
	if _spray > 0.0:
		return
	_spray = randf_range(0.16, 0.30)
	var side := 1.0 if randf() < 0.5 else -1.0
	var at := global_transform * Vector3(side * randf_range(0.35, 0.75), 0, randf_range(2.2, 2.7))
	at.y = _level(at)
	Splash.at(self, at, lerpf(0.2, 0.75, pace) * randf_range(0.7, 1.1) + 0.8 * clampf(rough.call(at), 0.0, 1.0))


## O motor: pega, fica batendo baixo e acelera junto com o barco.
func _hum(delta: float, pace: float, near: float) -> void:
	var on := steering or motor
	if on != _running:
		_running = on
		if on:
			Sfx.play(self, "motor_liga", near)
	var goal := (0.13 + 0.12 * pace) * near * Music.sfx_level if on else 0.0
	_engine.volume_linear = lerpf(_engine.volume_linear, goal, 1.0 - exp(-(1.6 if on else 3.5) * delta))
	_engine.pitch_scale = lerpf(_engine.pitch_scale, 0.72 + 0.50 * pace if on else 0.5, 1.0 - exp(-2.0 * delta))
	if _engine.volume_linear > 0.001 and not _engine.playing:
		_engine.play(randf() * 3.0)
	elif _engine.volume_linear <= 0.001 and not on and _engine.playing:
		_engine.stop()


func holds_at(frame: Transform3D, p: Vector3) -> bool:
	var q := frame.affine_inverse() * p
	return absf(q.z) < L + 0.1 and absf(q.x) < half(q.z) and q.y > DECK - 0.3 and q.y < DECK + 1.6


func _level(p: Vector3) -> float:
	return sea_level.call(p.x, p.z)


## Quantos pontos em volta do casco estao no raso ou em cima de alguma coisa. So se move quem nao piora.
func _blocked(p: Vector3, yaw: float, most := 99) -> int:
	var n := 0
	for z: float in [-3.0, -2.2, -1.1, 0.0, 1.1, 2.0, 2.6, 3.1]:
		for s: float in [1.0, -1.0]:
			var v := Vector2(s * (half(z) + 0.05), z).rotated(-yaw)
			if not free_water.call(Vector2(p.x + v.x, p.z + v.y), EDGE_DEPTH):
				n += 1
			if absf(z) < 2.5:
				v = Vector2(s * 0.55, z).rotated(-yaw)
				if not free_water.call(Vector2(p.x + v.x, p.z + v.y), KEEL_DEPTH):
					n += 1
			if n >= most:
				return n
	return n


## Cabe nesta vaga?
func fits(p: Vector2, yaw: float) -> bool:
	return _blocked(Vector3(p.x, 0, p.y), yaw, 1) == 0


func _process(delta: float) -> void:
	for m: Node3D in pieces("leme"):
		m.transform = (_rest[m] as Transform3D) * Transform3D(Basis(Vector3.BACK, _wheel * 1.6), Vector3.ZERO)
	var push: float = GEARS[gear] if steering and led.is_empty() else speed / SPEED
	_churn = lerpf(_churn, 15.0 * push, 1.0 - exp(-2.5 * delta))
	_screw = wrapf(_screw + _churn * delta, 0.0, TAU)
	for m: Node3D in pieces("helice"):
		m.transform = (_rest[m] as Transform3D) * Transform3D(Basis(Vector3.BACK, _screw), Vector3.ZERO)
	for m: Node3D in pieces("guia"):      # a pa vira para o lado da curva
		m.transform = (_rest[m] as Transform3D) * Transform3D(Basis(Vector3.UP, _wheel * 0.6), Vector3.ZERO)
	var hide := false
	if rider and not rider.boat:
		var q := to_local(rider.global_position)
		var eye := get_viewport().get_camera_3d()
		if eye and (not steering or not led.is_empty()) and q.length() < 9.0:
			hide = in_cabin(rider.global_position)
			# alguem atras da cabine: corta tambem
			var box := AABB(Vector3(-1.1, OPEN_CUT, CZ - 1.3), Vector3(2.2, 1.3, 3.15))
			hide = hide or box.intersects_segment(q + Vector3.UP * 0.8, to_local(eye.global_position)) != null
	hide = hide and (rider.camera == null or rider.camera.first < 0.4) or open_up      # de dentro dos olhos dele (Chart), inteira
	if hide != _inside:
		_inside = hide
		for m: Node3D in pieces("casa"):
			if str(m.name).get_slice("_", 1) in ["vidro", "escuro", "lampada"]:
				m.visible = not hide
	_cut = lerpf(_cut, OPEN_CUT if hide else WHOLE, 1.0 - exp(-(12.0 if hide else 7.0) * delta))
	for m: MeshInstance3D in pieces("casa"):
		if m.material_override is ShaderMaterial:
			m.set_instance_shader_parameter("cut", _cut if _cut < WHOLE - 0.1 else 1000.0)
	# acesa, a fumaca sobe aos poucos; apagada, a ultima termina de subir e se desfaz
	if steering or motor:
		_front = minf(_front + delta * 0.22, 1.0)
		_tail = 0.0
	else:
		_tail = minf(_tail + delta * 0.22, 1.0)
		if _tail >= 1.0:
			_front = 0.0
	_smoke.visible = _front > 0.0
	(_smoke.material_override as ShaderMaterial).set_shader_parameter("front", _front)
	(_smoke.material_override as ShaderMaterial).set_shader_parameter("tail", _tail)
	var run := global_basis.z * speed      # andando, a fumaca fica para tras
	(_smoke.material_override as ShaderMaterial).set_shader_parameter("wind", Vector2(0.5, -0.2) - Vector2(run.x, run.z) * 0.45)
	_glow.light_energy = 0.8 * lamps
	_glow.visible = lamps > 0.02
	var loud := clampf(absf(speed) / SPEED, 0.0, 1.0)
	var near := 1.0
	if not led.is_empty():
		near = clampf(1.5 - rider.global_position.distance_to(global_position) / 16.0, 0.0, 1.0)
	_hum(delta, loud, near)
	_throw_spray(delta)
	loud *= near
	_wash.volume_linear = lerpf(_wash.volume_linear, 0.30 * loud * Music.sfx_level, 1.0 - exp(-4.0 * delta))
	_wash.pitch_scale = 0.7 + 0.2 * loud
	if _wash.volume_linear > 0.0002 and not _wash.playing:
		_wash.play(randf() * 5.0)
	elif _wash.volume_linear <= 0.0002 and _wash.playing:
		_wash.stop()
