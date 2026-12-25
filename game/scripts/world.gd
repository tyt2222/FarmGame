extends Node3D
## Ilha jogavel. O personagem e o salvo na tela de customizacao (tecla C abre).

const SAVE := "user://personagem.json"
const EDITOR := "res://demo.tscn"
const KEYS := {"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"caminhar": [KEY_SHIFT], "acenar": [KEY_E], "personalizar": [KEY_C], "barco": [KEY_F], "vara": [KEY_Q], "pescar": [KEY_SPACE], "arrumar": [KEY_B], "mapa": [KEY_M], "missoes": [KEY_J], "trocar": [KEY_R]}

static var last_position := Vector3(0, 0, 4)
static var started := false     # ja passou pelo menu principal

var player: Player
var camera: OrbitCamera
var terrain := Terrain.new()
var sea := Sea.new()
var shipyard := Shipyard.new()
var market := Market.new()
var village := Village.new()
var lighthouse := Lighthouse.new()
var houses := Houses.new()
var mail := Mailboxes.new()
var villagers := Villagers.new()
var ambience := Ambience.new()
var sitting := Sitting.new()
var _island := true     # desenhada ou nao
var shore := Shore.new()
var flora := Flora.new()
var boat := Boat.new()
static var rowboat := false      # o barco a remo esta guardado, fora do jogo: true traz de volta (use_rowboat)
var ship := Trawler.new()       # onde o jogador mora
var skipper := Skipper.new()
var story := Story.new()
var chart := Chart.new()       # o mapa (M)
var throttle := Throttle.new()
var bench := RodBench.new()    # o Otto troca as partes da vara
var decorate := Decorate.new() # arrumar o quarto dela
var on_ship := false            # a bordo da traineira, para o save
var hint := Label.new()
var hotbar := Hotbar.new()
var backpack := Backpack.new()
var clock := Clock.new()
var purse := Purse.new()
var compass := Compass.new()
var held := HeldFish.new()
var chat := Chat.new()
var jonah := FirstCatch.new()
var hearts := HeartScenes.new()
var errands := Errands.new()
var nearby := Nearby.new()
var board := NoticeBoard.new()
var day := DayNight.new()
var weather := Weather.new()
var lightning := Lightning.new()
var menu: MainMenu              # menu principal, enquanto aberto
var _screen := CanvasLayer.new()
var spots := FishSpots.new()
var fishing := Fishing.new()
var flotsam := Flotsam.new()
var hook := Hook.new()
var _spot := {}                 # onde o barco encosta para descer; vazio = longe do raso
var _spot_t := 0.0


func _ready() -> void:
	SaveGame.read()
	Net.settle(self)
	last_position = SaveGame.spot(last_position)
	_ground_and_sea()
	lighthouse.place(terrain.main_shore)
	terrain.find_south()
	shipyard.ground = terrain.height
	shipyard.place()
	market.ground = terrain.height
	market.place()
	houses.ground = terrain.height
	houses.place()
	shore.bridge.place(terrain.height)
	_setup_input()
	_light()
	terrain.build()
	sea.build()
	_decorate()
	_people()
	_moor()
	_start_fishing()
	_hud()
	sea.start_sound()
	day.village = village
	day.houses = houses
	day.lighthouse = lighthouse
	day.sea = sea.material
	weather.world = self
	add_child(weather)
	day.weather = weather
	lightning.world = self
	add_child(lightning)
	weather.step(0.0)
	add_child(day)
	day.refresh()
	ambience.world = self
	add_child(ambience)
	if OS.is_debug_build():   # F3: arrastar enfeites de lugar
		var arrange := Arrange.new()
		arrange.world = self
		add_child(arrange)
	story.world = self
	add_child(story)
	chat.world = self
	add_child(chat)
	jonah.world = self
	add_child(jonah)
	hearts.world = self
	add_child(hearts)
	errands.world = self
	add_child(errands)
	board.world = self
	add_child(board)
	fishing.film = story.film
	fishing.unfilm = story.unfilm
	fishing.landed.connect(func(_id: String, _kg: float) -> void:
		backpack.bump()
		SaveGame.store(self))
	hook.hauled.connect(func(_wood: int, _coins: int) -> void:
		backpack.bump()
		SaveGame.store(self))
	held.look = player.look
	add_child(held)
	if not started:
		_wait_for_player(true)
		menu = MainMenu.new()
		menu.world = self
		add_child(menu)
	else:
		story.begin.call_deferred()
		Net.ready_to_play.call_deferred()



## O que o chao e o mar precisam conhecer.
func _ground_and_sea() -> void:
	terrain.world = self
	terrain.pier = shore
	terrain.shipyard = shipyard
	terrain.market = market
	terrain.lighthouse = lighthouse
	terrain.houses = houses
	sea.world = self
	sea.terrain = terrain
	sea.boat = boat
	sea.ship = ship
	sea.spots = spots
	sea.fishing = fishing
	sea.hook = hook
	sea.day = day
	sea.weather = weather
	sea.lightning = lightning


## Com o menu principal aberto o mundo segue vivo, mas ninguem joga.
func _wait_for_player(wait: bool) -> void:
	player.set_physics_process(not wait)
	day.running = not wait
	for n: Node in [fishing, spots, hook, flotsam]:
		n.process_mode = PROCESS_MODE_DISABLED if wait else PROCESS_MODE_INHERIT
	_screen.visible = not wait


## Chamado pelo menu quando a camera chega no personagem.
func begin() -> void:
	started = true
	menu = null
	sea.material.set_shader_parameter("foam_map", shore.foam_map)
	_wait_for_player(false)
	camera.make_current()
	story.begin()
	Net.ready_to_play()


func _process(delta: float) -> void:
	on_ship = skipper.aboard()
	if not player.boat and not player.seated and not on_ship and houses.inside == "" and not lighthouse.inside and hull_under(player.position) == null:  # quem sai do jogo no mar volta de onde embarcou
		last_position = player.position
	sea.step(delta)
	Music.place = _song()
	var arms_free := not (player.busy or player.boat or player.standing or player.seated or player.acting or player.ship) and fishing.state == Fishing.S.AWAY and hook.state == Hook.S.AWAY
	held.hold(str(Bag.slots[Bag.hand].id) if arms_free and Bag.hand > 0 and not Bag.slots[Bag.hand].is_empty() else "", (Bag.slots[Bag.hand].get("kgs", [0.0]) as Array).max())
	_spot_t -= delta
	if _spot_t <= 0.0:
		_spot_t = 0.25
		_spot = _dock() if player.boat and not player.busy else {}
	_show_island(houses.inside == "" and not lighthouse.inside)
	_boat_hint()


## A musica de agora: a do mar a bordo, a da taverna no salao, e na vila a do dia ou a da noite.
func _song() -> String:
	if menu == null and (player.boat != null or not ship.moored and on_ship):
		return "mar"
	if houses.inside == "jo" and (DayNight.hour > 10.5 or DayNight.hour < 1.0):
		return "taverna"
	return "noite" if day.lamps > 0.5 else "ilha"


## A minha traineira e as dos amigos.
func hulls() -> Array[Trawler]:
	return [ship] as Array[Trawler] + Net.ships()


## "Estou preso" (menu do Esc): monta a ilha de novo com o jogador na entrada do pier. Assim solta de qualquer coisa: parede, assento,
## casa, cena. A traineira solta no mar volta para a vaga; ocupada, espera ao largo com ele a bordo.
func unstuck() -> void:
	if menu:
		return
	set_process(false)
	ship.process_mode = PROCESS_MODE_DISABLED
	var safe: Vector3 = shore._pier * Vector3(0, 0, -6.0)
	last_position = Vector3(safe.x, 0, safe.z)
	on_ship = false
	if Story.step == Story.FREE and not ship.moored:
		var home: Dictionary = skipper.berth
		if ship.fits(home.pos, home.yaw):
			ship.position = Vector3(home.pos.x, 0, home.pos.y)
			ship.rotation.y = home.yaw
			ship.moored = true
		else:
			var free := Net.arrival()
			ship.position = Vector3(free.x, 0, free.y)
			ship.rotation.y = PI
			on_ship = true
	SaveGame.store(self)
	SaveGame.data.merge({"lugar": [safe.x, safe.z, 0.0], "a_bordo": on_ship}, true)
	if Story.step == Story.FREE:
		SaveGame.data.barco = [ship.position.x, ship.position.z, ship.rotation.y, ship.moored]
	Net._reload()
	Net.panel.toast("Pronto! Você está de volta %s." % ("ao seu barco" if on_ship else "à entrada do píer"))


## A traineira em que este ponto esta, ou null.
func hull_under(p: Vector3) -> Trawler:
	for s in hulls():
		if s.holds(p):
			return s
	return null


## De dentro das casas e do farol nao se ve a ilha, 60 m abaixo: nem desenha.
func _show_island(on: bool) -> void:
	if on == _island:
		return
	_island = on
	camera.far = OrbitCamera.FAR if on else 45.0
	for n: Node3D in ([flora, village, shore, shipyard, terrain.ground, flotsam] as Array) + sea.planes:
		n.visible = on


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("personalizar"):
		get_tree().change_scene_to_file(EDITOR)
	elif e.is_action_pressed("mapa"):
		if chart.can_open():
			chart.unroll()
	elif e.is_action_pressed("barco"):
		if player.busy or player.standing or fishing.busy() or Free.busy_screen(self):
			return
		if not player.boat:
			if _near_boat():
				fishing.stow()
				player.enter_boat(boat, _boarding_side())
		else:
			var spot := _dock()
			if not spot.is_empty():
				player.leave_boat(spot)


func _setup_input() -> void:
	for a: String in KEYS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k: int in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if a == "pescar":
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			InputMap.action_add_event(a, click)


## Altura do chao.
func height(x: float, z: float) -> float:
	return terrain.height(x, z)


func _decorate() -> void:
	shore.ground = terrain.height
	shore.sea_level = sea.level
	shore.boat = boat
	shore.islet = lighthouse.center
	add_child(shore)
	shipyard.build(shore)
	add_child(shipyard)
	market.counter = houses.at["lorraine"].translated(Houses.AWAY) * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-1.41, 0, -2.66))
	market.build()
	add_child(market)
	village.ground = terrain.height
	village.build()
	add_child(village)
	lighthouse.ground = terrain.height
	lighthouse.build()
	add_child(lighthouse)
	houses.build()
	add_child(houses)
	var stems := {}
	for name: String in Homes.ALL:
		if Homes.ALL[name].get("kind", "") == "ground":
			var t: Transform3D = houses.at[name]
			var foot := Vector2((t * Vector3(0, 0, 1.1)).x, (t * Vector3(0, 0, 1.1)).z)
			var out := Vector2(t.basis.z.x, t.basis.z.z).normalized()
			stems[name] = terrain.ramal(foot, out) if Homes.ALL[name].get("path", true) else [foot, foot + out * 2.3]
	mail.place(stems, terrain.height)
	mail.build(HouseBuilder.weathered)
	add_child(mail)
	var blots := PackedVector4Array()
	var dirs := PackedVector2Array()
	for b: Array in shipyard.blots() + lighthouse.blots() + houses.blots():
		blots.append(b[0])
		dirs.append(b[1])
	terrain.material.set_shader_parameter("plaza", Market.CENTER)
	terrain.material.set_shader_parameter("blots", blots)
	terrain.material.set_shader_parameter("blot_dirs", dirs)
	sea.material.set_shader_parameter("foam_map", shore.foam_map)
	sea.material.set_shader_parameter("fish_shade", load("res://assets/textures/fish_shade.png"))
	flora.ground = terrain.height
	flora.shore = shore
	flora.trail = func(x: float, z: float) -> float: return maxf(terrain.road(x, z), terrain.beach_trail(x, z))
	flora.bare = func(p: Vector2) -> bool: return terrain.forecourt(p.x, p.y) > 0.01 or p.distance_to(Village.SIGN) < 0.8
	flora.clear_of = village.clear_of
	flora.edge = terrain.road   # pedrinhas so na beira da trilha principal
	flora.meadow = terrain.grass
	flora.keep_out = func(p: Vector2) -> bool: return shipyard.covers(p) or market.covers(p) or lighthouse.covers(p) or houses.covers(p) or mail.covers(p) or village.covers(p)
	add_child(flora)
	sea.material.set_shader_parameter("foam_span", Shore.FOAM_SPAN)


func _can_stand(p: Vector3) -> bool:
	if skipper.below() or shore.bridge.holds(Vector3(p.x, player.position.y, p.z), 0.3) or hull_under(Vector3(p.x, player.position.y, p.z)):
		return true
	# no piso, so nao pode ir mais para fora: quem esta rente a beirada ainda anda ao longo dela
	if player.position.y > 0.1 and shore.off_deck(p.x, p.z) <= shore.off_deck(player.position.x, player.position.z) + 0.0001:
		return true
	var h := height(p.x, p.z)
	return h > -0.45 or h > terrain.footing(player.position.x, player.position.z)


## Contornar um mourao empurra para o lado: se for para fora do piso e ali for fundo, fica na beirada.
func _hold_back(was: Vector3, now: Vector3) -> Vector3:
	if hull_under(now) or was.y < 0.1 or height(now.x, now.z) > -0.45 or shore.off_deck(was.x, was.z) > 0.01 or shore.off_deck(now.x, now.z) <= 0.0:
		return now
	var p := shore.onto_deck(now.x, now.z)
	return Vector3(p.x, now.y, p.y)


func _exit_tree() -> void:
	SaveGame.store(self)
	Music.place = "ilha"


# ------------------------------------------------------------------ barco
func _moor() -> void:  # encostado no pier, de proa para o mar
	boat.ground = terrain.footing
	boat.hits = func(p: Vector2, yaw: float) -> float: return maxf(shore.hull_hit(p, yaw), _ship_hit(p, yaw))
	boat.blocked = shore.covers
	boat.sea_level = sea.level
	use_rowboat(rowboat)
	add_child(boat)
	# a traineira fica atravessada na ponta do pier, com o portalo na frente da passarela
	var home := shore._pier * Vector3(1.75, 0, Shore.END + 1.95)
	ship.rider = player
	ship.sea_level = sea.level
	ship.rough = func(p: Vector3) -> float: return weather.gale_at(p.x, p.z)
	ship.free_water = func(p: Vector2, depth: float) -> bool:
		return height(p.x, p.y) < -depth and not (shore.covers(p, 0.1) or houses.covers(p, 0.0) or shipyard.covers(p)) and _boat_gap(p) > 0.0 and not Net.ships().any(func(s: Trawler) -> bool: return s.hit(p) > 0.0)
	ship.footing = func(p: Vector2) -> float: return terrain.footing(p.x, p.y)
	ship.clear_land = _room_to_stand
	ship.position = Vector3(home.x, 0, home.z)
	ship.rotation.y = PI * 0.5
	add_child(ship)
	for s: Node3D in [boat, ship]:
		Weather.afloat(s)
	decorate.world = self
	bench.world = self
	skipper.world = self
	skipper.ship = ship
	skipper.start = SaveGame.ship()
	skipper.berth = {"pos": Vector2(home.x, home.z), "yaw": PI * 0.5}
	add_child(skipper)
	if SaveGame.data.get("a_bordo", false):
		player.position = ship.transform * Vector3(0, Trawler.DECK + 0.1, -0.9)


## Poe o barco a remo na vaga dele, ou guarda: invisivel, parado, sem colisao e longe de tudo.
func use_rowboat(on: bool) -> void:
	rowboat = on
	var b := shore.berth(0.0)
	boat.position = Vector3(b.pos.x, -0.2, b.pos.y) if on else Vector3(2000, -0.2, 2000)
	boat.rotation.y = b.yaw
	boat.visible = on
	boat.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
	if boat.is_inside_tree():
		boat.reset_physics_interpolation()


## O que boia: as traineiras e, se estiver no jogo, o barco a remo.
func floating() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if rowboat:
		out.append(boat)
	out.append_array(hulls())
	return out


## Cabe alguem de pe aqui, sem pedra, parede ou mourao?
func _room_to_stand(p: Vector3) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = 0.26
	body.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.transform.origin = p + Vector3.UP * 0.85
	q.exclude = [player.get_rid(), ship.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Quanto o barco a remo entra na traineira.
func _ship_hit(p: Vector2, yaw: float) -> float:
	var worst := 0.0
	for s in hulls():
		if p.distance_to(Vector2(s.position.x, s.position.z)) < 6.0:
			for q: Vector2 in Boat.KEEL + [Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
				worst = maxf(worst, s.hit(p + q.rotated(-yaw)))
	return worst


## Distancia ate o barco a remo; negativa dentro dele.
func _boat_gap(p: Vector2) -> float:
	var q := (p - Vector2(boat.position.x, boat.position.z)).rotated(boat.rotation.y)
	return maxf(absf(q.x) - 0.7, absf(q.y) - 1.55)


func _start_fishing() -> void:
	spots.player = player
	spots.sea_level = sea.level
	spots.ground = terrain.bottom
	spots.to_shore = func(x: float, z: float) -> float: return -0.75 - terrain.shore(x, z)
	add_child(spots)
	fishing.player = player
	fishing.camera = camera
	fishing.spots = spots
	fishing.sea_level = sea.level
	fishing.ground = terrain.bottom
	fishing.open_sea = sea.open
	add_child(fishing)
	flotsam.player = player
	flotsam.sea_level = sea.level
	flotsam.ground = terrain.bottom
	flotsam.shove = _shove
	flotsam.to_shore = spots.to_shore
	add_child(flotsam)
	hook.player = player
	hook.camera = camera
	hook.flotsam = flotsam
	hook.sea_level = sea.level
	hook.ground = terrain.bottom
	add_child(hook)
	fishing.hook = hook


## Para onde os cascos empurram o que boia aqui: para o lado, para fora deles.
func _shove(p: Vector2) -> Vector2:
	for s in hulls():
		var side := s.global_basis.x.normalized() * signf(s.to_local(Vector3(p.x, s.global_position.y, p.y)).x + 0.001)
		var out := Vector2(side.x, side.z).normalized()
		if s.hit(p - out * 0.45) > 0.0:
			return out * s.hit(p - out * 0.45)
	var gap := _boat_gap(p) - 0.35
	return (p - Vector2(boat.position.x, boat.position.z)).normalized() * -gap if gap < 0.0 and boat.visible else Vector2.ZERO


func _near_boat() -> bool:
	return rowboat and Net.rower() == 0 and not skipper.aboard() and Vector2(player.position.x - boat.position.x, player.position.z - boat.position.z).length() < 2.6 and player.position.y < boat.position.y + 1.5   # nao de cima da ponte


## A vaga mais proxima em que o barco boia e um dos lados e raso o bastante para ficar em pe
## (o mesmo limite de quem anda). Devolve {pos, yaw, side}, ou vazio se estiver longe da praia.
func _dock() -> Dictionary:
	var here := Vector2(boat.position.x, boat.position.z)
	var pier := shore.berth(boat.rotation.y)
	if here.distance_to(pier.pos) < 2.6:
		return pier
	if height(here.x, here.y) < -1.2:
		return {}
	var best := {}
	var cost := INF
	for r: float in [0.0, 0.3, 0.6, 0.9, 1.3, 1.7, 2.1, 2.5]:
		if r >= cost:
			break
		for i in (1 if r == 0.0 else 12):
			var p := here + Vector2.from_angle(TAU * i / 12.0) * r
			for k in 16:
				var turn := PI / 8.0 * ((k + 1) / 2) * (1 if k % 2 else -1)
				var c := r + 0.5 * absf(turn)
				if c >= cost:
					break
				var yaw := boat.rotation.y + turn
				var side := _shallow_side(p, yaw)
				if side != 0.0 and _fits(p, yaw):
					best = {"pos": p, "yaw": yaw, "side": side}
					cost = c
	return best


func _shallow_side(p: Vector2, yaw: float) -> float:
	var out := 0.0
	var top := -0.45
	for side: float in [1.0, -1.0]:
		var q := p + Vector2(side * 0.95, 0.12).rotated(-yaw)
		if height(q.x, q.y) > top and not shore.covers(q, 0.3):
			top = height(q.x, q.y)
			out = side
	return out


func _fits(p: Vector2, yaw: float) -> bool:
	if shore.hull_hit(p, yaw) > 0.0:
		return false
	for q: Vector2 in Boat.KEEL:
		var v := p + q.rotated(-yaw)
		if height(v.x, v.y) > -0.34:
			return false
	return true


## O lado do jogador, a nao ser que ali seja fundo demais e do outro nao.
func _boarding_side() -> float:
	var side := 1.0 if boat.to_local(player.global_position).x > 0.0 else -1.0
	var here := boat.side_point(side)
	var there := boat.side_point(-side)
	if terrain.footing(here.x, here.z) < -0.45 and terrain.footing(there.x, there.z) > terrain.footing(here.x, here.z):
		return -side
	return side


func _boat_hint() -> void:
	var text := ""
	if sitting.seated:
		text = sitting.hint
	elif story.hint != "":
		text = story.hint
	elif chat.talking or chat.hint != "":
		text = chat.hint
	elif board.hint != "":
		text = board.hint
	elif skipper.hint != "" and (ship.steering or fishing.state == Fishing.S.AWAY and hook.state == Hook.S.AWAY):
		text = skipper.hint
		if sitting.hint != "":
			text += "     " + sitting.hint
	elif player.busy:
		pass
	elif lighthouse.hint != "":
		text = lighthouse.hint
	elif houses.hint != "":
		text = houses.hint
	elif sitting.hint != "":
		text = sitting.hint
	elif fishing.state != Fishing.S.AWAY and (fishing.busy() or player.boat or not _near_boat()):
		text = fishing.hint_text()
	elif hook.state != Hook.S.AWAY and (hook.busy() or player.boat or not _near_boat()):
		text = hook.hint_text()
	elif player.boat:
		text = "F  descer" if not _spot.is_empty() else ""
	elif _near_boat():
		text = "F  entrar no barco"
	if text == "" and not player.busy:      # coisa nova que so se registrou em nearby
		text = nearby.hint()
	if skipper.spare != "" and (text == "" or text == sitting.hint and not sitting.seated):
		text = skipper.spare + ("     " + text if text != "" else "")
	text = nearby.trim(text)
	hint.text = text
	hint.visible = text != ""


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.03
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()   # cor, forca e direcao mudam com a hora: DayNight
	day.env = env
	day.sun = sun
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 90.0  # longe o bastante para o farol ter sombra visto da ilha
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS    # cada faixa redesenha a ilha: com 4 era quase tudo o que a placa recebia
	sun.directional_shadow_split_1 = 0.26       # a de perto vai um pouco alem do personagem no zoom mais longe
	add_child(sun)


# ------------------------------------------------------------------ personagens
func _people() -> void:
	player = Player.new()
	player.look = ModularCharacter.new()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	player.look.apply_config(CharacterPresets.fit(saved if saved is Dictionary else CharacterPresets.ALL["Campo"]))
	# em cima do piso em que parou: pier, ponte ou varanda, e nao no chao debaixo dele
	var floor_y := maxf(terrain.footing(last_position.x, last_position.z), shore.bridge.deck(last_position.x, last_position.z))
	player.position = Vector3(last_position.x, maxf(floor_y, last_position.y) + .05, last_position.z)
	player.can_stand = _can_stand
	player.hold_back = _hold_back
	player.softness = terrain.softness
	player.surface = terrain.surface
	player.footprints = Footprints.new()
	add_child(player.footprints)
	camera = OrbitCamera.new()
	camera.target = player
	player.camera = camera
	shore.player = player
	flora.player = player
	lighthouse.player = player
	lighthouse.can_use = func() -> bool: return Free.now(self)
	lighthouse.camera = camera
	houses.player = player
	houses.can_use = lighthouse.can_use
	houses.camera = camera
	sea.player = player
	sea.camera = camera
	add_child(player)
	add_child(camera)
	camera.make_current()
	villagers.world = self
	add_child(villagers)
	sitting.world = self
	add_child(sitting)


func _hud() -> void:
	var layer := _screen
	add_child(layer)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#241a1ecc")
	bg.set_corner_radius_all(8)
	bg.set_content_margin_all(8)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color("#f6ead2"))
	hint.add_theme_stylebox_override("normal", bg)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.visible = false
	layer.add_child(hint)
	layer.add_child(fishing.ui)
	hotbar.fishing = fishing
	hotbar.hook = hook
	hotbar.player = player
	hotbar.backpack = backpack
	fishing.mouse_needed = func() -> bool: return backpack.open
	layer.add_child(hotbar)
	layer.add_child(clock)
	layer.add_child(purse)
	nearby.world = self
	layer.add_child(nearby)
	nearby.join("historia", story, func() -> Vector3: return player.global_position, 0.0, true)
	nearby.join("fala", chat, chat.where)
	nearby.join("quadro", board, func() -> Vector3: return board.global_position)
	nearby.join("barco", skipper, skipper.place, -1.1)
	nearby.join("farol", lighthouse, lighthouse.door, -1.1)
	nearby.join("porta", houses, houses.door, -1.1)
	nearby.join("assento", sitting, sitting.place, 0.5)
	compass.world = self
	layer.add_child(compass)
	backpack.world = self
	layer.add_child(backpack)
	throttle.ship = ship
	layer.add_child(throttle)
	chart.world = self
	var above := CanvasLayer.new()      # o resto da tela some com o mapa aberto
	add_child(above)
	above.add_child(chart)
	layer.add_child(decorate)
	var front := CanvasLayer.new()      # na frente dos coracoes e dos baloes
	front.layer = 9
	add_child(front)
	front.add_child(bench)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 82)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
