class_name Houses
extends Node3D
## Casas dos moradores (ver docs/npcs.md): palafitas na beira, com as estacas da frente na agua rasa. O modelo vem de
## tools/build_houses.py; a origem de cada casa e o meio da frente do piso, com o mar em +Z.
## Por dentro e outra dimensao, maior que a casa por fora (como em Harvest Moon): E na porta escurece a tela e leva para
## a sala, que fica no alto (AWAY), cercada de escuro.

const SHALLOW := -0.25             # a frente do piso fica onde o fundo chega a essa altura
const ABOVE := 0.55                # folga do piso sobre a areia mais alta embaixo dele
const STEP := Vector2(0.27, 0.2)   # pisada e espelho da escada (do lado +X, saindo da varanda)
const STAIR := Vector3(0.2, 0.95, 6.0)  # de z a z (no modelo, y) e degraus
const AWAY := Vector3(0, 60, 0)    # onde fica o interior, em relacao a casa
const FADE := 0.35
const UPSTAIRS := "_sotao"        # sala de cima: <nome>_sotao, em Homes.ALL[nome].attic; subir ou descer a escada leva de uma a outra

var builder := HouseBuilder.new(self)
var ground := func(_x: float, _z: float) -> float: return 0.0
var can_use := func() -> bool: return true   # o mundo diz se da para usar a porta (nao no barco, nem pescando)
var player: Player
var camera: OrbitCamera
var at := {}                        # nome -> do modelo para o mundo
var inside := ""                    # em que casa o jogador esta por dentro ("" = fora)
var hint := ""                      # o que o E faz aqui, para a dica na tela
var peek := false                  # a camera espia uma sala sem ninguem entrar nela
var rooms := {}                     # nome -> sala de dentro
var doors := {}                     # nome -> [folha da porta, fechada, aberta]
var inner_doors := {}               # nome -> a porta vista de dentro: o mesmo, e a nevoa atras dela
var _swings := {}                   # folha -> movimento em curso
var _level := {}                    # casas no chao: nome -> altura do chao aplainado
var _near := ""                     # a porta perto do jogador
var fade: ColorRect                 # a tela escura das viagens
var moving := false                 # passando por uma porta ou escada
var _closeness := 1.0


## Acha o lugar de cada casa antes do terreno: anda da ilha para o mar ate o raso.
func place() -> void:
	for name: String in Homes.ALL:
		var h: Dictionary = Homes.ALL[name]
		var deck: Vector2 = h.deck
		if h.get("kind", "") == "ground":
			_settle(name)
			continue
		var dir := Vector2.from_angle(deg_to_rad(h.dir))
		var r := 20.0
		while ground.call(dir.x * r, dir.y * r) > SHALLOW:
			r += 0.05
		var front := dir * r
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		var top := -INF
		for i in 9:
			for j in 9:
				var q := Vector3(front.x, 0, front.y) + basis * Vector3(lerpf(-deck.x, deck.x, i / 8.0), 0, -deck.y * j / 8.0)
				top = maxf(top, ground.call(q.x, q.z))
		at[name] = Transform3D(basis, Vector3(front.x, top + ABOVE, front.y))


## Casa no chao: o chao embaixo fica na media do terreno do lugar, e o piso base acima dele.
func _settle(name: String) -> void:
	var h: Dictionary = Homes.ALL[name]
	var dir := Vector2.from_angle(deg_to_rad(h.face))
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var o := Vector3(h.pos.x, 0, h.pos.y)
	var r: Rect2 = h.flat
	var sum := 0.0
	for i in 9:
		for j in 9:
			var q := o + basis * Vector3(lerpf(r.position.x, r.end.x, i / 8.0), 0, -lerpf(r.position.y, r.end.y, j / 8.0))
			sum += ground.call(q.x, q.z)
	var level := sum / 81.0
	at[name] = Transform3D(basis, o + Vector3(0, level + h.base, 0))
	_level[name] = level


var _yards := {}      # nome -> meio (x, z) e raio do terreno aplainado
var _back := {}       # nome -> mundo para a casa


## Terreno aplainado embaixo das casas no chao (usado pelo terreno, como o mercado).
func flatten(x: float, z: float, y: float) -> float:
	var here := Vector2(x, z)
	for name: String in _level:
		if not _yards.has(name):      # circulo que cobre o terreno da casa: fora dele nao ha o que aplainar
			var yard: Rect2 = Homes.ALL[name].flat
			var mid: Vector3 = at[name] * Vector3(yard.get_center().x, 0, -yard.get_center().y)
			_yards[name] = Vector3(mid.x, mid.z, yard.size.length() * 0.5 + 1.8)
			_back[name] = (at[name] as Transform3D).affine_inverse()
		var near: Vector3 = _yards[name]
		if here.distance_squared_to(Vector2(near.x, near.y)) > near.z * near.z:
			continue
		var t: Transform3D = at[name]
		var q: Vector3 = _back[name] * Vector3(x, t.origin.y, z)
		var r: Rect2 = Homes.ALL[name].flat
		var d := Vector2(maxf(maxf(r.position.x - q.x, q.x - r.end.x), 0.0), maxf(maxf(r.position.y + q.z, -q.z - r.end.y), 0.0)).length()
		y = lerpf(_level[name], y, smoothstep(0.0, 1.8, d))
	return y


func build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	builder.build()
	_overlay()


## Janelas acesas a noite e um lampiao na varanda. Cada casa dorme na sua hora.
var _lamps := 0.0
var windows := {}      # casa -> [material das janelas, luz da varanda]
var stained: Array[StandardMaterial3D] = []


## Quanto a casa esta acesa, de 0 a 1.
func lit(name: String) -> float:
	return windows[name][0].get_shader_parameter("on") * _lamps


## Sala com luz concentrada nos lampioes e no fogao (DayNight escurece o sol e a luz ambiente nela).
func cozy() -> bool:
	return inside != "" and inside.trim_suffix(UPSTAIRS) not in ["jo", "ignatius", "abel"]     # estas ja tem a luz acertada


func light_up(k: float, hour: float, tint: Vector3) -> void:
	_lamps = k
	var late := fposmod(hour - 12.0, 24.0) + 12.0      # 1h da manha = 25
	for name: String in windows:
		var on := maxf(1.0 - smoothstep(Homes.BEDTIME[name], Homes.BEDTIME[name] + 0.1, late), smoothstep(29.2, 29.4, late))
		windows[name][0].set_shader_parameter("on", on)
		var o: OmniLight3D = windows[name][1]
		o.light_energy = 0.9 * k * on
		o.visible = o.light_energy > 0.01
	for m in stained:
		m.albedo_color = Color(tint.x, tint.y, tint.z).linear_to_srgb().clamp()


func _overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)


func _process(_delta: float) -> void:
	if not player:
		return
	hint = ""
	_near = ""
	if moving or player.boat or player.busy or player.standing:
		pass
	elif inside != "":
		var q := (rooms[inside] as Node3D).transform.affine_inverse() * player.global_position
		if inside == Skipper.ROOM:   # o quarto da traineira cuida de si
			pass
		elif inside.ends_with(UPSTAIRS):
			if q.y < -0.7:
				_climb(false)
		elif Homes.ALL[inside].has("attic") and q.y > 1.6:
			_climb(true)
		elif absf(q.x) < 0.8 and q.z > -0.9:
			hint = "E  sair"
			_near = inside
	else:
		for name: String in Homes.ALL:
			var q := (at[name] as Transform3D).affine_inverse() * player.global_position
			var b: Vector3 = Homes.ALL[name].body
			if absf(q.x) < 0.7 and q.z < -0.55 and q.z > -b.y - 0.1 and q.y > -0.3 and q.y < 1.0:
				hint = "E  entrar"
				_near = name
	var want := 0.7 if inside != "" else 1.0
	if want != _closeness and camera:
		_closeness = want
		camera.closeness = want


## A porta da dica de agora.
func door() -> Vector3:
	return (rooms[_near] as Node3D).global_position if inside != "" else (at[_near] as Transform3D) * Vector3(0, 0, -(Homes.ALL[_near].body as Vector3).y)


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" or moving or not e.is_action_pressed("acenar") or not can_use.call():
		return
	get_viewport().set_input_as_handled()
	if inside == "":
		_enter(_near)
	else:
		_leave(_near)


## A porta abre, a tela escurece e o jogador aparece do outro lado; na volta ela fecha atras dele (como no farol).
func _enter(name: String) -> void:
	hold()
	Sfx.play(self, "porta_abre")
	await _swing(doors[name], 2)
	var inner: Array = inner_doors[name]
	_stop(inner[0])
	(inner[0] as Node3D).transform = inner[2]
	(inner[3] as Node3D).visible = true
	var room: Node3D = rooms[name]
	await travel(room.transform * Vector3(0, 0.05, -0.8), room.transform.basis * Vector3.FORWARD, name)
	if inside == name and not moving:   # quem ja esta saindo de novo encontra a porta aberta
		_swing(inner, 1)
		Sfx.play(self, "porta_fecha")


func _leave(name: String) -> void:
	hold()
	Sfx.play(self, "porta_abre")
	await _swing(inner_doors[name], 2)
	_stop(doors[name][0])
	(doors[name][0] as Node3D).transform = doors[name][2]
	var t: Transform3D = at[name]
	await travel(t * Vector3(0, 0.05, -0.8), t.basis * Vector3.BACK, "")
	if inside == "" and not moving:   # quem ja esta entrando de novo e que manda na porta
		_swing(doors[name], 1)
		Sfx.play(self, "porta_fecha")


## Um morador passa pela porta, vista de fora ou de dentro: abre e fecha atras dele, a nao ser que o jogador esteja usando a mesma.
func let_through(name: String) -> void:
	if moving or inside != "" and inside != name:
		return
	var door: Array = doors[name] if inside == "" else inner_doors[name]
	var loud := 0.7 - player.global_position.distance_to((door[0] as Node3D).global_position) / 14.0   # de longe nao se ouve
	Sfx.play(self, "porta_abre", loud)
	await _swing(door, 2)
	await get_tree().create_timer(0.9).timeout
	if not moving:
		_swing(door, 1)
		Sfx.play(self, "porta_fecha", loud)


## door: uma entrada de doors ou de inner_doors; to: 1 fecha, 2 abre.
func _swing(door: Array, to: int) -> void:
	_stop(door[0])
	if door.size() > 3 and to == 2:
		(door[3] as Node3D).visible = true
	var t := create_tween()
	_swings[door[0]] = t
	t.tween_property(door[0], "transform", door[to], 0.35).set_trans(Tween.TRANS_SINE)
	if door.size() > 3 and to == 1:
		t.tween_callback((door[3] as Node3D).hide)
	await get_tree().create_timer(0.35).timeout   # e nao t.finished: um movimento interrompido nunca termina


func _stop(leaf: Node3D) -> void:
	if _swings.has(leaf):
		(_swings[leaf] as Tween).kill()


## No meio da escada: passa para a sala de cima ou volta para a de baixo.
func _climb(up: bool) -> void:
	var name := inside.trim_suffix(UPSTAIRS)
	var spot: Array = Homes.ALL[name].attic["arrive" if up else "leave"]
	var into := name + UPSTAIRS if up else name
	var room: Transform3D = (rooms[into] as Node3D).transform
	travel(room * (spot[0] as Vector3), room.basis * (spot[1] as Vector3), into)


func hold() -> void:
	moving = true
	hint = ""
	player.rooted = true
	player.velocity = Vector3.ZERO
	player.look.play("parado")


func travel(dest: Vector3, facing: Vector3, into: String) -> void:
	hold()
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, FADE)
	await t.finished
	if inside != "":
		(rooms[inside] as Node3D).visible = false
	inside = into
	if into != "":
		(rooms[into] as Node3D).visible = true
	player.global_position = dest
	player.velocity = Vector3.ZERO
	player.look.rotation.y = atan2(facing.x, facing.z)
	player.reset_physics_interpolation()
	player.look.reset_physics_interpolation()
	await get_tree().create_timer(0.12).timeout
	player.rooted = false
	moving = false
	t = create_tween()
	t.tween_property(fade, "color:a", 0.0, FADE)
	await t.finished


## No piso, na escada ou dentro de casa: madeira.
func on_wood(p: Vector3) -> bool:
	if inside != "":
		return true
	for name: String in Homes.ALL:
		var deck: Vector2 = Homes.ALL[name].deck
		var q := (at[name] as Transform3D).affine_inverse() * p
		if Homes.ALL[name].get("kind", "") == "ground":  # so a varanda e de madeira; os degraus sao de pedra
			if absf(q.x) < deck.x + 0.1 and q.z < 0.05 and q.z > -(Homes.ALL[name].body as Vector3).y - 0.05 and q.y > -0.3:
				return true
			if Homes.ALL[name].has("annex") and (Homes.ALL[name].annex as Rect2).grow(0.05).has_point(Vector2(q.x, -q.z)) and q.y > -0.3:
				return true
			continue
		if absf(q.x) < deck.x + 0.1 and q.z < 0.1 and q.z > -deck.y - 0.1 and q.y > -0.35:
			return true
		if q.x > deck.x - 0.1 and q.x < deck.x + STAIR.z * STEP.x + 0.1 and q.z < -STAIR.x + 0.1 and q.z > -STAIR.y - 0.1:
			return true
	return false


## Para a trilha: [pe da escada, direcao da frente] de cada casa no chao.
func paths() -> Array:
	var out := []
	for name: String in Homes.ALL:
		if Homes.ALL[name].get("kind", "") == "ground" and Homes.ALL[name].get("path", true) and at.has(name):  # antes de place() ainda nao ha lugar
			var t: Transform3D = at[name]
			var foot := t * Vector3(0, 0, 1.1)
			out.append([Vector2(foot.x, foot.z), Vector2(t.basis.z.x, t.basis.z.z).normalized()])
	return out


## Para o chao em volta: [meio e meias medidas, eixo da largura] de cada casa.
func blots() -> Array:
	var out := []
	for name: String in Homes.ALL:
		var t: Transform3D = at[name]
		var deck: Vector2 = Homes.ALL[name].deck
		var mid := t * Vector3(0, 0, -deck.y * 0.5)
		out.append([Vector4(mid.x, mid.z, deck.x + 0.1, deck.y * 0.5 + 0.1), Vector2(t.basis.x.x, t.basis.x.z).normalized()])
	return out


## Ocupado pelas casas e pelas escadas: a praia nao poe nada aqui.
func covers(p: Vector2, margin := 0.6) -> bool:
	for name: String in Homes.ALL:
		var o: Vector3 = at[name].origin
		if Vector2(o.x, o.z).distance_squared_to(p) > 225.0 and margin < 2.0:      # nenhuma casa chega tao longe da porta
			continue
		var t: Transform3D = at[name]
		var deck: Vector2 = Homes.ALL[name].deck
		var q := t.affine_inverse() * Vector3(p.x, t.origin.y, p.y)
		if Homes.ALL[name].get("kind", "") == "ground":
			var r: Rect2 = Homes.ALL[name].flat
			if q.x > r.position.x - margin and q.x < r.end.x + margin and -q.z > r.position.y - margin and -q.z < r.end.y + margin:
				return true
			continue
		if absf(q.x) < deck.x + 0.5 + margin and q.z < 0.6 + margin and q.z > -deck.y - 0.6 - margin:
			return true
		if q.x > 0.0 and q.x < deck.x + STAIR.z * STEP.x + 0.4 + margin and q.z < margin and q.z > -STAIR.y - margin:
			return true
	return false
