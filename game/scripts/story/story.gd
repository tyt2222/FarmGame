class_name Story
extends Node3D
## O comeco do jogo: a chegada no barco do correio, o prefeito no pier, o Ben no estaleiro, a noite na taverna e a entrega do barco.
## Cada passo de STEPS fica no save; quem volta no meio de uma cena a ve de novo desde o comeco.

const STEPS := ["chegada", "ben", "taverna", "quarto", "manha", "barco", "livre"]
const FREE := "livre"
const WAKE := 7.0
const BEN_AT := Vector3(1.18, 0, -0.80)    # consertando a parede do quarto do barco
const FROM := Vector3(-25, 0, 5)           # de onde vem o barco do correio, a partir da vaga
const AWAY := Vector3(34, 0, 13)
const VOYAGE := 12.0                       # segundos
const LOFT := "jo" + Houses.UPSTAIRS
const BEDS := [Vector3(2.0, 0, -2.5), Vector3(-2.0, 0, -2.5)]     # ao pe das duas camas de hospede
const TALK := 2.4                          # distancia para conversar (m)
const TINTS := {"Prefeito Abel": Color("#3b5f94"), "Ben": Color("#a2553a"), "Jo": Color("#8a4a72"), "Jake": Color("#3f7f5c"), "Carteiro": Color("#5b6f86"), "Você": Color("#b07a2c")}
const MAIL_PAINTS := {"casco": Color("#2f5f80"), "faixa": Color("#f1e6cf"), "borda": Color("#e6d5b3"), "cabine": Color("#efe4cd"), "teto": Color("#efe4cd"),
	"listra": Color("#b8483c"), "detalhe": Color("#b8483c"), "ferro": Color("#4a5560"), "chamine": Color("#b8483c")}
const POSTMAN := {
	"parts": {"cabelo": {"id": "curto"}, "barba": {"id": "bigode"}, "chapeu": {"id": "bone", "colors": ["#2f5f80", "#f1e6cf"]},
		"cima": {"id": "gola_botao", "colors": ["#2f5f80", "#f1e6cf", "#e2b64c"]}, "baixo": {"id": "calca", "colors": ["#3b4552"]}, "pes": {"id": "botas"}},
	"colors": {"pele": "#d79a6c", "cabelo": "#6b4a34", "olhos": "#4a3a2c"},
	"face": {"eyes": "gentil", "brows": "normal", "mouth": "sorriso", "marks": "nenhuma"},
	"shape": {"robusto": 0.3, "altura": 1.05}}

static var step := "chegada"

var world
var hint := ""                             # o que o E faz aqui, para a dica na tela
var scene := false                         # numa cena: o jogador so le
var speech := Speech.new()
var guide := Guide.new()
var _cam := Camera3D.new()
var _shot := {}                            # {eye, aim: Callables, from, t, time, fov}
var _postman: ModularCharacter
var _met := false                          # o Ben ja levou o susto e falou do bau
var _jake: Villager                        # guiando o jogador
var _called := 0.0
var _save := 0.0


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(speech)
	add_child(guide)
	add_child(_cam)
	_cam.far = OrbitCamera.FAR
	if step == FREE:
		return
	_lock_ship(step != "barco")
	match step:
		"barco":
			pass      # o barco ja esta no pier, com o Ben la dentro
		"chegada":
			_board()
		"manha":     # a cena comeca na cama
			var door: Vector3 = world.houses.at["jo"] * Vector3(0, 0, 2.6)
			world.player.position = Vector3(door.x, world.height(door.x, door.z) + 0.05, door.z)
		_:
			_stow()
	_wish()


## Chamado quando o jogador assume (o menu acabou).
func begin() -> void:
	if step == "chegada":
		_arrival()
	elif step == "manha":
		_take()
		await _dark(true, 0.4)
		_morning()
	elif step == "barco":
		await _until(func() -> bool: return world.villagers.ready_to_walk)
		_ben_below()


func _lock_ship(locked: bool) -> void:
	world.skipper.process_mode = PROCESS_MODE_DISABLED if locked else PROCESS_MODE_INHERIT


## A traineira ainda esta com o Ben: some do pier.
func _stow() -> void:
	var s: Trawler = world.ship
	if _postman:
		_postman.queue_free()
		_postman = null
	s.motor = false
	s.moor({})
	s.moored = true
	s.visible = false
	s.position = Vector3(0, 0, 400)
	s.process_mode = PROCESS_MODE_DISABLED


func _home() -> Vector3:
	return Vector3(world.skipper.berth.pos.x, 0, world.skipper.berth.pos.y)


func _pier(x: float, z: float) -> Vector3:
	return world.shore._pier * Vector3(x, Shore.DECK, z)


func _to(next: String) -> void:
	step = next
	_wish()
	SaveGame.store(world)


## O que falta fazer neste passo e para onde o balaozinho aponta.
func _wish() -> void:
	guide.goal = {"ben": "Fale com o Ben no estaleiro", "taverna": "Vá até a taverna e fale com a Jo", "quarto": "Suba e durma numa das camas",
		"manha": "Siga o Jake até o píer", "barco": "Desça pelo alçapão do barco e fale com o Ben"}.get(step, "")
	guide.target = _target
	# quem a historia precisa encontrar fica no lugar, seja que hora for
	world.villagers.plans = {"Jo Marsh": "balcao_da_taverna"} if step in ["chegada", "ben", "taverna", "quarto"] else {}
	if step in ["chegada", "ben"]:
		world.villagers.plans["Ben Hale"] = "estaleiro"
	if step in ["chegada", "manha", "barco"]:      # ninguem pescando no caminho do barco
		world.villagers.plans["Grandpa Jonah"] = "casa"


func _target() -> Vector3:
	var houses: Houses = world.houses
	var into := houses.inside
	var door: Vector3 = houses.at["jo"] * Vector3(0, 2.5, 0.2)
	match step:
		"ben":
			return _head(_body("Ben Hale")) if into == "" else Vector3.INF
		"taverna":
			return door if into == "" else _head(_body("Jo Marsh")) if into == "jo" else Vector3.INF
		"quarto":
			if into == LOFT:
				return _room(LOFT) * (BEDS[0] + Vector3(0.3, 1.2, 0.9))
			return door if into == "" else _room("jo") * Vector3(1.5, 1.3, -5.6) if into == "jo" else Vector3.INF
		"manha":
			return _head(_jake.look) if _jake and into == "" else Vector3.INF
		"barco":
			if into == Skipper.ROOM:
				return world.skipper.trunk.global_position + Vector3.UP * 1.1 if _met else Vector3.INF
			return world.ship.to_global(Trawler.HATCH + Vector3.UP * 1.6) if into == "" else Vector3.INF
	return Vector3.INF


func _room(name: String) -> Transform3D:
	return (world.houses._rooms[name] as Node3D).global_transform


# ------------------------------------------------------------------ gente
## O corpo que aparece: quem esta no oficio e o boneco que trabalha.
func _body(name: String) -> ModularCharacter:
	var v: Villager = world.villagers.all[name]
	return v.spot.work.look if v.spot.get("work") and not v.walking else v.look


func _head(who: Node3D) -> Vector3:
	var look := who as ModularCharacter
	var i := look.skeleton.find_bone("head")
	if i < 0:
		return look.global_position + Vector3.UP * 1.9
	return look.skeleton.global_transform * look.skeleton.get_bone_global_pose(i).origin + Vector3.UP * 0.72


func _place(name: String, p: Vector3, yaw: float, act := "parado", home := "") -> Dictionary:
	return {"plan": "historia", "key": "", "act": act, "pos": p, "yaw": yaw, "stem": [p], "door": "", "home": home, "inside": home != "", "work": null, "hidden": false}


## Tira a pessoa da rotina e a poe neste lugar.
func _call(name: String, p: Vector3, yaw: float, act := "parado", home := "") -> Villager:
	var crowd: Villagers = world.villagers
	var v: Villager = crowd.all[name]
	crowd.held[name] = true
	crowd._release(name)
	crowd._leave_work(v)
	v.settle(_place(name, p, yaw, act, home))
	return v


func _walk_to(v: Villager, p: Vector3, yaw: float) -> void:
	var goal := _place(v.id, p, yaw)
	v.go(goal, [{"way": world.villagers.way(v.spot, goal), "home": ""}])


## Em linha reta, sem procurar caminho: para chegar na hora certa de uma cena.
func _walk_straight(v: Villager, p: Vector3, yaw: float) -> void:
	v.go(_place(v.id, p, yaw), [{"way": world.villagers._even([v.position, p]), "home": ""}])


func _yaw(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _say(who: Node3D, name: String, text: String) -> void:
	await speech.say(func() -> Vector3: return _head(who), name, text, TINTS[name], 0.0, who as ModularCharacter)


func _me(text: String) -> void:
	await _say(world.player.look, "Você", text)


# ------------------------------------------------------------------ cenas
func _take() -> void:
	var p: Player = world.player
	scene = true
	hint = ""
	world.fishing.stow()
	p.busy = true
	p.acting = true
	guide.bars = true
	guide.quiet = true
	world._screen.visible = false
	world.day.running = false


func _give() -> void:
	var p: Player = world.player
	speech.close()
	p.acting = false
	p.busy = false
	guide.bars = false
	guide.quiet = false
	world._screen.visible = true
	world.day.running = true
	world.camera.lead = Vector3.ZERO
	if not _shot.is_empty():
		_shot = {}
		world.camera.make_current()
	scene = false


## Presos a este no: se a cena for trocada no meio, a espera morre junto.
func _wait(seconds: float) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	await t.finished


func _until(condition: Callable, limit := 30.0) -> void:
	while limit > 0.0 and not condition.call():
		limit -= 0.05
		await _wait(0.05)


func _dark(on: bool, time := 0.7) -> void:
	await create_tween().tween_property(world.houses._fade, "color:a", 1.0 if on else 0.0, time).finished


## Leva a camera ate aim visto de eye (funcoes: podem acompanhar o barco). time 0 corta direto.
func _look(eye: Callable, aim: Callable, time := 1.6, fov := 42.0) -> void:
	var now := get_viewport().get_camera_3d()
	_shot = {"eye": eye, "aim": aim, "from": now.global_transform, "was": now.fov, "t": 0.0, "time": time, "fov": fov}
	_move_camera(0.0)
	_cam.make_current()


## Devolve a camera ao jogador, sem corte.
func _look_back(time := 1.2) -> void:
	var c: OrbitCamera = world.camera
	_shot = {"goal": c, "from": _cam.global_transform, "was": _cam.fov, "t": 0.0, "time": time, "fov": c.fov}
	await _wait(time)


## A camera de fora das cenas: aproxima de alguma coisa (o peixe pescado) e depois volta sozinha.
func film(eye: Callable, aim: Callable, time := 0.75) -> void:
	_look(eye, aim, time, 38.0)


func unfilm(time := 0.7) -> void:
	if _shot.is_empty() or scene:
		return
	await _look_back(time)
	if not scene and _shot.has("goal"):
		_shot = {}
		world.camera.make_current()


func _move_camera(delta: float) -> void:
	_shot.t += delta
	var k := smoothstep(0.0, 1.0, _shot.t / _shot.time) if _shot.time > 0.0 else 1.0
	var goal: Transform3D
	if _shot.has("goal"):
		goal = (_shot.goal as Node3D).global_transform
	else:
		var eye: Vector3 = _shot.eye.call()
		goal = Transform3D(Basis.IDENTITY, eye).looking_at(_shot.aim.call())
	_cam.global_transform = (_shot.from as Transform3D).interpolate_with(goal, k)
	_cam.fov = lerpf(_shot.was, _shot.fov, k)


## Enquadra duas pessoas de lado, do lado livre mais perto de onde a camera ja esta.
func _two(a: Vector3, b: Vector3, time := 1.4, far := 4.6) -> void:
	var mid := (a + b) * 0.5 + Vector3.UP * 1.0
	var line := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var now := get_viewport().get_camera_3d().global_position - mid
	now.y = 0.0
	var space := get_world_3d().direct_space_state
	var best := Vector3.ZERO
	var cost := INF
	for s: float in [1.0, -1.0]:
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
			var d := (line.cross(Vector3.UP) * s).rotated(Vector3.UP, turn)
			var eye := mid + d * far + Vector3.UP * 0.75
			var c := now.normalized().angle_to(d) + absf(turn) * 0.5
			for from: Vector3 in [mid, a + Vector3.UP * 1.2, b + Vector3.UP * 1.2]:     # nem parede nem gente na frente
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, eye, 1 | Villagers.LAYER, [world.player.get_rid()])).is_empty():
					c += 10.0
			if c < cost:
				cost = c
				best = eye
	_look(func() -> Vector3: return best, func() -> Vector3: return mid + Vector3.UP * 0.32, time, 40.0)


func _process(delta: float) -> void:
	if not _shot.is_empty():
		_move_camera(delta)
	hint = ""
	if scene:
		return
	_save += delta
	if _save > 20.0:
		_save = 0.0
		SaveGame.store(world)
	if step == FREE or not _can_talk():
		return
	var p: Vector3 = world.player.global_position
	match step:
		"ben":
			if world.houses.inside == "" and p.distance_to(_body("Ben Hale").global_position) < TALK:
				hint = "E  conversar com o Ben"
		"taverna":
			if world.houses.inside == "jo" and p.distance_to(_body("Jo Marsh").global_position) < TALK:
				hint = "E  conversar com a Jo"
		"quarto":
			if world.houses.inside == LOFT:
				for b: Vector3 in BEDS:
					if p.distance_to(_room(LOFT) * b) < 0.9:
						hint = "E  dormir"
		"manha":
			_follow(delta)
		"barco":
			if world.skipper.below() and not _met and world.villagers.held.has("Ben Hale"):
				_surprise()
			elif world.skipper.below() and _met and p.distance_to(world.skipper.trunk.global_position) < 1.15:
				hint = "E  abrir o baú"


func _can_talk() -> bool:
	var p: Player = world.player
	return world.menu == null and world.villagers.ready_to_walk and not (p.busy or p.boat or p.standing or p.seated or p.rooted or world.houses._busy or world.fishing.busy())


func _input(e: InputEvent) -> void:      # numa cena so passam as falas, o Esc e a tela cheia
	if not scene or e.is_action_pressed("ui_cancel") or e is InputEventMouseMotion or e is InputEventKey and e.physical_keycode == KEY_F11:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" or scene or not e.is_action_pressed("acenar"):
		return
	get_viewport().set_input_as_handled()
	match step:
		"barco":
			_open_trunk()
		"ben":
			_ben()
		"taverna":
			_jo()
		"quarto":
			_sleep()


# ------------------------------------------------------------------ 1. chegada
func _board() -> void:
	var s: Trawler = world.ship
	s.dress("mailboat", MAIL_PAINTS, 0.08)
	s.moor({})
	s.motor = true
	var to := -FROM
	s.position = _home() + FROM
	s.rotation = Vector3(0, atan2(to.x, to.z), 0)
	s.reset_physics_interpolation()
	_postman = ModularCharacter.new()
	s.add_child(_postman)
	_postman.apply_config(POSTMAN)
	_postman.position = Trawler.HELM
	var grip := RowGrip.new()
	grip.grips = s.grips
	_postman.skeleton.add_child(grip)
	_postman.play("parado")
	var p: Player = world.player
	p.position = s.transform * Vector3(0.1, Trawler.DECK + 0.05, -1.0)
	p.look.rotation.y = s.rotation.y


func _arrival() -> void:
	_take()
	var p: Player = world.player
	var s: Trawler = world.ship
	var home: Vector2 = world.skipper.berth.pos
	var plank: Dictionary = s.plank_from(home, PI * 0.5, false)
	s.dock(home, PI * 0.5, plank, VOYAGE)
	# do mar, com a vila atras
	_look(func() -> Vector3: return s.global_position + Vector3(-5.5, 3.0, 7.5), func() -> Vector3: return s.global_position + Vector3(1.2, 1.3, -1.0), 2.4, 48.0)
	await _until(func() -> bool: return world.villagers.ready_to_walk)
	var abel := _call("Mayor Abel Thorne", _pier(0, 0.5), 0.0)      # ja espera no pier
	abel.position.y = world.villagers.floor_at(abel.position.x, abel.position.z)
	abel.spot.pos = abel.position
	abel.spot.stem = [abel.position]
	await _wait(1.6)
	p.face(p.global_position + Vector3(0.6, 0, -1.0))
	await _say(_postman, "Carteiro", "Olha lá: *Saltwick*! Segura firme que eu já encosto no píer.")
	var stand := _pier(0, 8.0)
	await _until(func() -> bool: return s._glide.is_empty() or s._glide.t > 0.62)
	abel.pace = 1.9
	_walk_straight(abel, stand, 0.0)      # chega antes do jogador, por mais que ele demore na fala do carteiro
	_look(func() -> Vector3: return _pier(5.6, 5.2) + Vector3.UP * 2.6, func() -> Vector3: return _pier(1.0, 10.6) + Vector3.UP * 0.9, 0.0, 50.0)
	await _until(func() -> bool: return not s.gliding())
	Sfx.play(s, "madeira", 1.0)
	await _wait(0.9)
	await p.lead_to(s.to_global(Vector3(0.2, Trawler.DECK, -1.75)))
	await p.lead_to(_pier(0, 10.2))
	await p.lead_to(_pier(0, 9.5))
	await _until(func() -> bool: return not abel.walking, 3.0)
	if abel.walking:
		abel.settle(abel.spot)
	p.face(abel.position)
	_two(p.global_position, abel.position)
	abel.spot.act = "acenar"
	await _say(abel.look, "Prefeito Abel", "Ei! Você chegou, finalmente!")
	abel.spot.act = "parado"
	_send_off()
	await _say(abel.look, "Prefeito Abel", "Ah, foi com você que eu conversei por cartas, não foi?")
	await _me("Fui eu, sim! É muito bom conhecer o senhor.")
	await _say(abel.look, "Prefeito Abel", "Abel Thorne, prefeito da ilha. Boas-vindas a *Saltwick*!")
	abel.spot.act = "maos_na_cintura"
	await _say(abel.look, "Prefeito Abel", "Como prometi na última carta, já preparei um lugar para você morar. E ele flutua!")
	await _me("É um barco?")
	await _say(abel.look, "Prefeito Abel", "E dos bons! Só está precisando de uns reparos. Quem cuida disso é o *Ben*, o construtor de barcos.")
	var left: bool = world.shipyard.at.origin.x < _pier(0, 0).x
	await _say(abel.look, "Prefeito Abel", "Vá conversar com ele no *estaleiro*. É só sair do píer e seguir para a %s." % ("esquerda" if left else "direita"))
	abel.spot.act = "acenar"
	await _say(abel.look, "Prefeito Abel", "Precisando de mim, estou na *prefeitura*, a casa da bandeira. Até logo!")
	_to("ben")
	await _look_back()
	_give()
	abel.pace = Villager.PACE * float(Routines.ALL["Mayor Abel Thorne"].get("passo", 1.0))
	world.villagers.free_again("Mayor Abel Thorne")


## O barco do correio vai embora sozinho enquanto os dois conversam.
func _send_off() -> void:
	var s: Trawler = world.ship
	s.moor({})
	var home := _home()
	s.dock(Vector2(home.x + AWAY.x, home.z + AWAY.z), PI * 0.5 - 0.35, {}, 15.0)
	await _until(func() -> bool: return not s.gliding(), 20.0)
	_stow()


# ------------------------------------------------------------------ 2. estaleiro
func _ben() -> void:
	_take()
	var ben := _body("Ben Hale")
	var p: Player = world.player
	var work: Carpenter = world.shipyard.carpenter
	work.listen_to = p
	p.face(ben.global_position)
	_two(p.global_position, ben.global_position)
	await _say(ben, "Ben", "Hum? Ah. Você deve ser a pessoa das cartas.")
	await _me("Sou, sim. O prefeito disse que você está cuidando do meu barco.")
	await _say(ben, "Ben", "É, o Abel conversou comigo. Estou reformando o barco do *antigo pescador* da ilha.")
	await _say(ben, "Ben", "Ficou parado muito tempo, coitado. Está lá dentro do galpão, todo aberto.")
	await _me("E quando ele fica pronto?")
	await _say(ben, "Ben", "Em *alguns dias*. Madeira não gosta de pressa.")
	await _say(ben, "Ben", "Até lá, durma na *taverna*, na praça. Diga para a *Jo* que fui eu que mandei.")
	work.listen_to = null
	_to("taverna")
	await _look_back()
	_give()


# ------------------------------------------------------------------ 3. taverna
func _jo() -> void:
	_take()
	var jo := _body("Jo Marsh")
	var p: Player = world.player
	p.face(jo.global_position)
	world.camera.closeness = 0.5
	world.camera.lead = (jo.global_position - p.global_position) * 0.5
	await _say(jo, "Jo", "Cara nova na ilha! Pode chegar, aqui ninguém fica com fome.")
	await _me("Foi o Ben que me mandou. Preciso de um lugar para dormir.")
	await _say(jo, "Jo", "Ah, você é a pessoa do barco velho! Então a cama é por conta da casa.")
	await _say(jo, "Jo", "Suba a *escada* ali no fundo e escolha uma das duas camas da frente. Bom descanso!")
	_to("quarto")
	world.camera.closeness = 0.7
	_give()


func _sleep() -> void:
	_take()
	await _dark(true, 0.9)
	if DayNight.hour >= Routines.DAWN:
		DayNight.day += 1
	DayNight.hour = WAKE
	_to("manha")
	await _wait(0.8)
	_morning()


# ------------------------------------------------------------------ 4. manha
## Comeca com a tela preta.
func _morning() -> void:
	var p: Player = world.player
	var houses: Houses = world.houses
	await _until(func() -> bool: return world.villagers.ready_to_walk)
	if houses.inside != "":
		(houses._rooms[houses.inside] as Node3D).visible = false
	houses.inside = LOFT
	(houses._rooms[LOFT] as Node3D).visible = true
	_bring_ship()
	var room := _room(LOFT)
	var here := room * (BEDS[0] as Vector3)
	var there := room * Vector3(0.55, 0, -2.35)
	p.global_position = here + Vector3.UP * 0.05
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	p.look.rotation.y = _yaw(here, there)
	p.face(there)
	_jake = _call("Jake Fenwick", there, _yaw(there, here), "parado", LOFT)
	world.camera.closeness = 0.5
	world.camera.lead = (there - here) * 0.5
	await _wait(0.5)
	await _say(_jake.look, "Jake", "Ei! Acorda! Acorda!")
	await _dark(false, 0.9)
	await _me("Hã? Quem é você?")
	await _say(_jake.look, "Jake", "Jake! Eu ajudo o Ben no estaleiro. Ele virou a noite no seu barco. Já está lá no *píer*!")
	await _me("Mas ele não falou em alguns dias?")
	await _say(_jake.look, "Jake", "Ele sempre fala isso. Vem, eu te levo até lá!")
	var t: Transform3D = houses.at["jo"]
	var foot: Vector3 = world.villagers._porch("jo")[-1]
	await _dark(true, 0.4)
	Sfx.play(self, "porta_abre")
	_call("Jake Fenwick", foot, _yaw(foot, t * Vector3(0, 0, -0.8)))
	(houses._rooms[LOFT] as Node3D).visible = false
	houses.inside = ""
	p.global_position = t * Vector3(0, 0.05, -0.5)
	p.reset_physics_interpolation()
	p.look.rotation.y = _yaw(p.global_position, foot)
	p.face(foot)
	world.camera.closeness = 1.0
	world.camera.lead = Vector3.ZERO
	await _wait(0.4)
	_dark(false, 0.5)
	_give()
	_jake.pace = Player.WALK
	_jake.leash = 4.5
	_walk_to(_jake, _pier(-0.85, 7.0), 0.0)
	speech.say(func() -> Vector3: return _head(_jake.look), "Jake", "Por aqui!", TINTS.Jake, 2.5, _jake.look)


## A traineira consertada (o quanto deu) volta para a vaga.
func _bring_ship() -> void:
	var s: Trawler = world.ship
	s.process_mode = PROCESS_MODE_INHERIT
	s.visible = true
	s.position = _home()
	s.rotation = Vector3(0, PI * 0.5, 0)
	if s.model != "trawler":
		s.dress("trawler", Trawler.PAINTS, 1.0)
	s.reset_physics_interpolation()
	s.moor(s.plank_from(world.skipper.berth.pos, PI * 0.5, false))


## O Jake vai no ritmo do jogador, andando ou correndo, e espera quem fica para tras; no pier, a cena comeca quando o jogador chega.
func _follow(delta: float) -> void:
	if not _jake:
		return
	var away: float = _jake.position.distance_to(world.player.global_position)
	_called -= delta
	var fast := Vector2(world.player.velocity.x, world.player.velocity.z).length() > Player.WALK * 1.4
	var want: float = (Player.RUN if fast else Player.WALK) * (1.15 if away < 2.0 else 1.0)      # sempre um pouco a frente
	_jake.pace = move_toward(_jake.pace, want, delta * 7.0)
	_jake.leash = 6.5 if fast else 4.5
	if _jake.walking and away > _jake.leash and _called <= 0.0 and world.houses.inside == "":
		_called = 7.0
		speech.say(func() -> Vector3: return _head(_jake.look), "Jake", ["Vem! É por aqui!", "Estou te esperando!", "Anda, o Ben está lá!"].pick_random(), TINTS.Jake, 2.5, _jake.look)
	elif not _jake.walking and away < 4.5 and world.houses.inside == "":
		_delivery()


# ------------------------------------------------------------------ 5. o barco
func _delivery() -> void:
	_take()
	var p: Player = world.player
	var s: Trawler = world.ship
	var jake := _jake
	jake.leash = 0.0
	s.open_up = true
	var cabin := func() -> Vector3: return s.to_global(Vector3(-0.1, 1.2, 0.5))
	_look(func() -> Vector3: return _pier(-2.3, 3.4) + Vector3.UP * 3.0, func() -> Vector3: return _pier(0.4, 10.2) + Vector3.UP * 1.1, 1.6, 48.0)
	await p.lead_to(_pier(0.1, 8.1))
	p.face(s.global_position)
	for i in 3:
		Sfx.play(self, "martelo", 0.7)
		await _wait(0.45)
	jake.spot.yaw = _yaw(jake.position, p.global_position)
	await _say(jake.look, "Jake", "Ouviu? O Ben está *lá dentro* desde cedo, martelando.")
	_look(func() -> Vector3: return s.to_global(Vector3(2.6, 3.6, -2.6)), cabin, 1.4, 42.0)
	await _say(jake.look, "Jake", "Pode entrar! É só descer pelo *alçapão da cabine*. Eu espero aqui.")
	s.open_up = false
	_jake = null
	jake.pace = Villager.PACE * float(Routines.ALL["Jake Fenwick"].get("passo", 1.0))
	_to("barco")
	_ben_below()
	_lock_ship(false)
	await _look_back()
	_give()


## O Ben no quarto do barco, de costas, martelando a parede.
func _ben_below() -> void:
	_met = false
	_call("Ben Hale", Skipper.ROOM_AT + BEN_AT, PI * 0.5, "martelar", Skipper.ROOM)


## Quem desce o assusta. Enquanto isso, sem ninguem ver, o Jonah vai para o pier.
func _surprise() -> void:
	_take()
	var p: Player = world.player
	var ben: Villager = world.villagers.all["Ben Hale"]
	var at := Skipper.ROOM_AT
	var crowd: Villagers = world.villagers
	var jonah: Villager = crowd.all["Grandpa Jonah"]
	crowd.plans["Grandpa Jonah"] = "pesca_no_pier"
	crowd._leave_work(jonah)
	jonah.settle(crowd.spot("Grandpa Jonah", "pesca_no_pier"))
	_look(func() -> Vector3: return at + Vector3(-1.1, 2.0, 1.9), func() -> Vector3: return at + Vector3(0.65, 0.85, -1.5), 0.9, 46.0)
	p.face(ben.position)
	await _wait(2.4)
	await _me("Ben?")
	_look(func() -> Vector3: return at + Vector3(-1.0, 1.75, -2.5), func() -> Vector3: return at + Vector3(0.95, 1.05, -1.15), 0.35, 50.0)      # o rosto dele
	Sfx.play(self, "caneca")
	ben.spot.act = "parado"
	ben.look.rotation.y = _yaw(ben.position, p.global_position)
	ben.spot.yaw = ben.look.rotation.y
	var hop := create_tween()
	hop.tween_property(ben, "position:y", at.y + 0.26, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(ben, "position:y", at.y, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await _say(ben.look, "Ben", "AAAH! ...Ufa, é você. Quase martelei o *dedo*!")
	await _me("Desculpe! Ficou pronto?")
	await _say(ben.look, "Ben", "Mais ou menos. Tentei consertar tudo, mas estava *quebrado demais*.")
	await _say(ben.look, "Ben", "O motor pega e ele não afunda. Já a ferrugem e o quarto... vão ter que esperar.")
	await _me("Para mim está ótimo. Já dá para morar!")
	ben.spot.yaw = _yaw(ben.position, world.skipper.trunk.global_position)
	await _say(ben.look, "Ben", "Ah, e aquele *baú* era do antigo pescador. Nunca tive coragem de mexer.")
	ben.spot.yaw = _yaw(ben.position, p.global_position)
	ben.spot.act = "maos_na_cintura"
	await _say(ben.look, "Ben", "A *vara de pesca* dele deve estar aí dentro. Agora é sua. Pode abrir!")
	_met = true
	guide.goal = "Abra o baú"
	await _look_back()
	_give()


func _open_trunk() -> void:
	var p: Player = world.player
	var ben: Villager = world.villagers.all["Ben Hale"]
	var trunk: Trunk = world.skipper.trunk
	_take()
	guide.goal = ""
	p.face(trunk.global_position)
	await _wait(0.35)
	trunk.open()
	await _wait(1.0)
	await world.chat._receive("vara", "Vara de pescar", "tecla 1 ou Q para pegar e guardar")
	await _say(ben.look, "Ben", "Olha só, *inteirinha*! E o baú também é seu.")
	await _say(ben.look, "Ben", "Quando quiser arrumar mais o barco, me procure no estaleiro. Pode contar *comigo* sempre.")
	trunk.open(false)
	_to(FREE)
	_give()
	await _until(func() -> bool: return not world.skipper.below(), INF)
	_call("Ben Hale", _pier(0, -4.0), PI)      # na tela escura: ele volta para o estaleiro
	for name: String in ["Ben Hale", "Jake Fenwick"]:
		world.villagers.free_again(name)
