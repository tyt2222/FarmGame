extends Node3D
## Ilha jogavel. O personagem e o salvo na tela de customizacao (tecla C abre).

const SAVE := "user://personagem.json"
const EDITOR := "res://demo.tscn"
const SIZE := 140                # lado do terreno (m)
const ISLAND := 1.4              # escala da ilha: a beira fica a 29 m x isto do centro, a faixa de areia nao muda
const KEYS := {"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"caminhar": [KEY_SHIFT], "acenar": [KEY_E], "personalizar": [KEY_C], "barco": [KEY_F], "vara": [KEY_Q], "pescar": [KEY_SPACE], "arrumar": [KEY_B], "mapa": [KEY_M], "missoes": [KEY_J], "trocar": [KEY_R]}

static var last_position := Vector3(0, 0, 4)
static var started := false     # ja passou pelo menu principal

var player: Player
var camera: OrbitCamera
var noise := FastNoiseLite.new()
var _south := 10.0
var shipyard := Shipyard.new()
var market := Market.new()
var village := Village.new()
var lighthouse := Lighthouse.new()
var houses := Houses.new()
var mail := Mailboxes.new()
var villagers := Villagers.new()
var ambience := Ambience.new()
var sitting := Sitting.new()
var ground_mesh: Mesh
var sea_sound := AudioStreamPlayer.new()
var sea_material := ShaderMaterial.new()
var _quiet_sea := ShaderMaterial.new()   # o mesmo mar sem barco, rastro nem cardume por perto, e o das placas do horizonte
var _far_sea := ShaderMaterial.new()
var _sea_keys: Array[StringName] = []
var _sea_lamps: Array[OmniLight3D] = []  # os que alcancam a agua
var ground_material := ShaderMaterial.new()
var ground: MeshInstance3D
var _island := true     # desenhada ou nao
var _seas: Array[MeshInstance3D] = []  # os planos de agua, que andam junto com o jogador
static var _swell_time := 0.0     # com amigos, o do dono do mundo (Net)
var sea_state := 0.4            # 0 mar liso, 1 tempestade: muda a altura das ondas, o balanco e a espuma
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
var _lead := 0                  # a traineira cujo rastro aparece
var menu: MainMenu              # menu principal, enquanto aberto
var _screen := CanvasLayer.new()
var spots := FishSpots.new()
var fishing := Fishing.new()
var flotsam := Flotsam.new()
var hook := Hook.new()
var _wake: Array[Vector4] = []  # rastro do barco (ver wake_path em water.gdshader)
var _wake_t := 0.0
var _wake_big := false
var _spot := {}                 # onde o barco encosta para descer; vazio = longe do raso
var _spot_t := 0.0


func _ready() -> void:
	SaveGame.read()
	Net.settle(self)
	last_position = SaveGame.spot(last_position)
	noise.seed = 4
	noise.frequency = 0.05
	lighthouse.place(_main_shore)
	while _shore(Shore.PIER_X, _south) > 0.0:  # beira sul, onde fica o pier
		_south += 0.05
	shipyard.ground = height
	shipyard.place()
	market.ground = height
	market.place()
	houses.ground = height
	houses.place()
	shore.bridge.place(height)
	_setup_input()
	_light()
	_terrain()
	_decorate()
	_people()
	_moor()
	_start_fishing()
	_hud()
	_sea_audio()
	day.village = village
	day.houses = houses
	day.lighthouse = lighthouse
	day.sea = sea_material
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
	sea_material.set_shader_parameter("foam_map", shore.foam_map)
	_wait_for_player(false)
	camera.make_current()
	story.begin()
	Net.ready_to_play()


func _process(delta: float) -> void:
	on_ship = skipper.aboard()
	if not player.boat and not player.seated and not on_ship and houses.inside == "" and not lighthouse.inside and _hull_under(player.position) == null:  # quem sai do jogo no mar volta de onde embarcou
		last_position = player.position
	var beach := 1.0 - smoothstep(1.0, 14.0, _shore(player.position.x, player.position.z)) if menu == null else 1.0  # 1 na beira, 0 longe
	sea_sound.volume_linear = 0.08 * beach * beach * Music.sea_level
	# as ondas desenhadas seguem o que esta saindo na caixa de som
	sea_material.set_shader_parameter("clock", _sea_clock())
	ground_material.set_shader_parameter("clock", _sea_clock())
	_swell_time += delta
	sea_material.set_shader_parameter("swell_time", _swell_time)
	sea_state = lerpf(0.4, 0.55, weather.cover)
	sea_material.set_shader_parameter("sea_state", sea_state)
	sea_material.set_shader_parameter("storm", weather.storm)
	var hits := PackedVector4Array()
	for b: Dictionary in lightning.blasts:
		hits.append(Vector4(b.at.x, b.at.y, b.age, 1.0))
	hits.resize(3)
	sea_material.set_shader_parameter("blasts", hits)
	# o mar nao tem fim: a malha segue o jogador, de vertice em vertice para as ondas nao tremerem
	var mid := Vector2(player.position.x, player.position.z).snappedf(0.5)
	sea_material.set_shader_parameter("center", mid)
	for s in _seas:
		var at: Vector2 = mid + s.get_meta("offset")
		s.position.x = at.x
		s.position.z = at.y
	var afloat := boat.get_global_transform_interpolated()
	sea_material.set_shader_parameter("to_boat", afloat.affine_inverse())
	sea_material.set_shader_parameter("boat", Vector3(afloat.origin.x, boat.speed, afloat.origin.z))
	var lead := _leading()
	var big := lead.get_global_transform_interpolated()
	sea_material.set_shader_parameter("to_ship", big.affine_inverse())
	var others := PackedVector4Array()
	for s in _hulls():
		if s != lead:
			var at := s.get_global_transform_interpolated().origin
			others.append(Vector4(at.x, at.z, sin(s.rotation.y), cos(s.rotation.y)))
	others.resize(3)
	sea_material.set_shader_parameter("other_ships", others)
	var spots_ := PackedVector4Array()
	var lays := PackedVector4Array()
	for s: Node3D in ([boat] as Array[Node3D]) + _hulls():
		var t := s.get_global_transform_interpolated()
		var up := t.basis.y.normalized()
		var on := t.origin + up * (Boat.DRAFT if s == boat else 0.0)      # um ponto da linha d'agua
		var fall := Vector2(-up.x, -up.z) / maxf(up.y, 0.3)
		spots_.append(Vector4(on.x, on.z, sin(s.rotation.y), cos(s.rotation.y)))
		lays.append(Vector4(on.y, fall.x, fall.y, 1.0 if s == boat else 2.0))
	spots_.resize(5)
	lays.resize(5)
	sea_material.set_shader_parameter("hug_at", spots_)
	sea_material.set_shader_parameter("hug_lay", lays)
	if player.boat or lead.moored:
		_leave_wake(afloat * Vector3(0, 0, 1.2), boat.speed, false, delta)
	else:
		_leave_wake(big * Vector3(0, 0, -2.5), lead.speed, true, delta)
	Music.place = _song()
	var arms_free := not (player.busy or player.boat or player.standing or player.seated or player.acting or player.ship) and fishing.state == Fishing.S.AWAY and hook.state == Hook.S.AWAY
	held.hold(str(Bag.slots[Bag.hand].id) if arms_free and Bag.hand > 0 and not Bag.slots[Bag.hand].is_empty() else "", (Bag.slots[Bag.hand].get("kgs", [0.0]) as Array).max())
	_spot_t -= delta
	if _spot_t <= 0.0:
		_spot_t = 0.25
		_spot = _dock() if player.boat and not player.busy else {}
	sea_material.set_shader_parameter("fish_spots", spots.for_shader())
	sea_material.set_shader_parameter("rings", _rings())
	var hooked := PackedVector4Array()      # o meu peixe e os dos amigos
	var cells := PackedVector4Array()
	var looks := PackedVector2Array()
	var thrash := PackedFloat32Array()
	var gold := PackedFloat32Array()
	for f in _anglers():
		hooked.append(f.hooked)
		cells.append(Fishing.shade_cell(f.shade_id()))
		looks.append(f.hooked_look)
		thrash.append(f.thrash)
		gold.append(1.0 if Fishing.golden(f.shade_id()) else 0.0)
	hooked.resize(4)
	cells.resize(4)
	looks.resize(4)
	thrash.resize(4)
	gold.resize(4)
	sea_material.set_shader_parameter("hooked", hooked)
	sea_material.set_shader_parameter("hooked_cell", cells)
	sea_material.set_shader_parameter("hooked_look", looks)
	sea_material.set_shader_parameter("thrash", thrash)
	sea_material.set_shader_parameter("hooked_gold", gold)
	sea_material.set_shader_parameter("fish_cells", spots.cells())
	sea_material.set_shader_parameter("swim_time", spots.swim)
	sea_material.set_shader_parameter("fish_rare", spots.rares())
	sea_material.set_shader_parameter("fish_sizes", spots.sizes())
	_light_sea()
	_share_sea(mid, hits)
	_show_island(houses.inside == "" and not lighthouse.inside)
	_boat_hint()


## A musica de agora: a do mar a bordo, a da taverna no salao, e na vila a do dia ou a da noite.
func _song() -> String:
	if menu == null and (player.boat != null or not ship.moored and on_ship):
		return "mar"
	if houses.inside == "jo" and (DayNight.hour > 10.5 or DayNight.hour < 1.0):
		return "taverna"
	return "noite" if day.lamps > 0.5 else "ilha"


## O mar calcula a propria luz (bask em water.gdshaderinc): recebe o sol, a luz ambiente e os seis lampioes mais perto.
func _light_sea() -> void:
	var sun := day.sun
	var c := sun.light_color.srgb_to_linear() * (sun.light_energy if sun.visible else 0.0)
	sea_material.set_shader_parameter("sun_dir", sun.global_basis.z)
	sea_material.set_shader_parameter("sun_light", Vector3(c.r, c.g, c.b))
	c = day.env.ambient_light_color.srgb_to_linear() * day.env.ambient_light_energy
	sea_material.set_shader_parameter("sky_light", Vector3(c.r, c.g, c.b))
	if _sea_lamps.is_empty():
		for o: OmniLight3D in find_children("*", "OmniLight3D", true, false):
			var at := o.global_position
			if at.y < o.omni_range and _shore(at.x, at.z) < o.omni_range and not ship.is_ancestor_of(o) and not lightning.is_ancestor_of(o) and not (menu and menu.is_ancestor_of(o)):
				_sea_lamps.append(o)
	var lit: Array[OmniLight3D] = []
	for s in _hulls():
		lit.append(s._glow)
	for b: Dictionary in lightning.blasts:
		lit.append(b.light)
	lit.append_array(_sea_lamps)
	lit = lit.filter(func(o: OmniLight3D) -> bool: return is_instance_valid(o) and o.is_visible_in_tree() and o.light_energy > 0.01)
	var here := camera.global_position
	lit.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
		return a.global_position.distance_to(here) - a.omni_range < b.global_position.distance_to(here) - b.omni_range)
	var spots_ := PackedVector4Array()
	var glows := PackedVector4Array()
	for o: OmniLight3D in lit.slice(0, 6):
		var at := o.global_position
		var hue := o.light_color.srgb_to_linear() * o.light_energy
		spots_.append(Vector4(at.x, at.y, at.z, o.omni_range))
		glows.append(Vector4(hue.r, hue.g, hue.b, o.omni_attenuation))
	spots_.resize(6)
	glows.resize(6)
	sea_material.set_shader_parameter("lamps_at", spots_)
	sea_material.set_shader_parameter("lamps_glow", glows)


## So as placas de agua com algo em cima usam o shader completo; as outras, o enxuto, com os mesmos valores.
func _share_sea(mid: Vector2, hits: PackedVector4Array) -> void:
	for key in _sea_keys:
		var v: Variant = sea_material.get_shader_parameter(key)
		_quiet_sea.set_shader_parameter(key, v)
		_far_sea.set_shader_parameter(key, v)
	var busy := PackedVector3Array([Vector3(boat.position.x, boat.position.z, 9.0)])      # x, z e ate onde vai
	for s in _hulls():
		busy.append(Vector3(s.position.x, s.position.z, 8.0 if s.moored else 28.0))
	for f: Vector4 in Array(spots.for_shader()) + Array(_rings()):
		if f.w > 0.0:
			busy.append(Vector3(f.x, f.y, f.z + 1.0))
	for f in _anglers():
		if f.hooked.w > 0.0:
			busy.append(Vector3(f.hooked.x, f.hooked.y, 4.0))
	for h in hits:
		if h.w > 0.0:
			busy.append(Vector3(h.x, h.y, 8.0 + 6.5 * h.z))
	for s in _seas:
		var half: Vector2 = s.get_meta("half")
		if half.x > 20.0:
			continue
		var at: Vector2 = mid + s.get_meta("offset")
		var plain := true
		for b in busy:
			var gap := ((Vector2(b.x, b.y) - at).abs() - half).max(Vector2.ZERO)
			if gap.length() < b.z:
				plain = false
				break
		var want := _quiet_sea if plain else sea_material
		if s.material_override != want:
			s.material_override = want


## A mira e as ondinhas do que esta na mao: a vara ou o gancho.
func _rings() -> Array[Vector4]:
	return fishing.rings if hook.state == Hook.S.AWAY else hook.rings


## A minha traineira e as dos amigos.
func _hulls() -> Array[Trawler]:
	return [ship] as Array[Trawler] + Net.ships()


## A minha pesca e as dos amigos.
func _anglers() -> Array[Fishing]:
	var out: Array[Fishing] = [fishing]
	for f: Dictionary in Net.friends.values():
		if is_instance_valid(f.node):
			out.append(f.node._rod)
	return out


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
func _hull_under(p: Vector3) -> Trawler:
	for s in _hulls():
		if s.holds(p):
			return s
	return null


## O mar desenha um rastro so: o da minha traineira ou, com ela parada, o da de um amigo que navega mais perto.
func _leading() -> Trawler:
	var best := ship
	if ship.moored and not player.boat:
		var near := 60.0
		for s in Net.ships():
			var far := s.global_position.distance_to(player.global_position)
			if not s.moored and far < near:
				near = far
				best = s
	if best.get_instance_id() != _lead:
		_lead = best.get_instance_id()
		_wake.clear()
	return best


## De dentro das casas e do farol nao se ve a ilha, 60 m abaixo: nem desenha.
func _show_island(on: bool) -> void:
	if on == _island:
		return
	_island = on
	camera.far = OrbitCamera.FAR if on else 45.0
	for n: Node3D in ([flora, village, shore, shipyard, ground, flotsam] as Array) + _seas:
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


# ------------------------------------------------------------------ terreno
func _shore(x: float, z: float) -> float:  # metros ate a beira; negativo = mar
	return maxf(_main_shore(x, z), lighthouse.islet(x, z))


func _main_shore(x: float, z: float) -> float:
	return (29.0 + noise.get_noise_2d(x / ISLAND, z / ISLAND) * 9.0) * ISLAND - Vector2(x, z).length()


## Na frente do pier o chao e nivelado de lado a lado, senao a rampa entra torta na areia.
func _level_x(x: float, z: float) -> float:
	return lerpf(x, Shore.PIER_X, smoothstep(_south - 10.0, _south - 5.0, z) * (1.0 - smoothstep(2.0, 4.5, absf(x - Shore.PIER_X))))


func height(x: float, z: float) -> float:
	x = _level_x(x, z) if z > _south - 10.0 else x
	var s := _shore(x, z)
	var h := clampf(s * (0.10 if s > 0.0 else 0.16), -2.2, 0.55) + smoothstep(9.0, 12.0, s) * 0.35
	return shore.bridge.flatten(x, z, houses.flatten(x, z, market.flatten(x, z, h + smoothstep(12.0, 20.0, s) * noise.get_noise_2d(x * 1.5 + 90, z * 1.5) * 0.8)))


func _trail_x(z: float) -> float:
	# endireita antes da praia para chegar de frente na rampa do pier, e acaba debaixo dela
	return lerpf(1.2 + 2.0 * sin(z * 0.22), Shore.PIER_X, smoothstep(_south - 19.0, _south - 11.0, z))


## Distancia ate a trilha principal, que vai do pier ate a praca.
func _off_trail(x: float, z: float) -> float:
	return Vector2(x - _trail_x(maxf(z, Market.CENTER.y)), minf(z - Market.CENTER.y, 0.0)).length()


## Ramal reto: sai da porta na direcao dela ate encontrar a trilha.
func _ramal(from: Vector2, out: Vector2) -> Array:
	var p := from
	for i in 400:
		if absf(p.x - _trail_x(p.y)) < 0.3:
			break
		p += out * 0.05
	return [from, p]


## Caminho das palafitas: sai da trilha entre a casa da familia e o estaleiro e passa na escada de cada uma.
const STILT_TRAILS := [
	[Vector2(0.1, 26.0), Vector2(-5.0, 25.0), Vector2(-11.0, 24.2), Vector2(-17.0, 24.6), Vector2(-24.0, 27.6), Vector2(-26.4, 28.9)],
	[Vector2(-17.0, 24.6), Vector2(-22.0, 23.0), Vector2(-25.5, 19.6), Vector2(-31.0, 18.0), Vector2(-36.0, 17.2), Vector2(-40.6, 16.6), Vector2(-41.1, 15.0)],
	[Vector2(-36.0, 17.2), Vector2(-37.3, 12.0), Vector2(-37.6, 8.0), Vector2(-40.0, 6.0), Vector2(-42.6, 5.6), Vector2(-42.6, 4.0)],
]
## Caminhos da vila. Da praca saem o do norte para cada lado do casarao; a volta do oeste passa na capela, na Lia e desce ate o
## caminho das palafitas; a do leste passa na Dra. Helen e nas salinas e desce ate o caminho da ponte. Nao mexem na divisa da grama.
const MEADOW_TRAILS := [
	[Vector2(3.6, -2.6), Vector2(7.6, -6.6), Vector2(13.0, -9.6), Vector2(18.0, -8.6), Vector2(23.0, -6.0), Vector2(29.0, -3.6), Vector2(33.5, -4.0)],
	[Vector2(-1.2, -2.6), Vector2(-5.2, -6.6), Vector2(-10.5, -9.8), Vector2(-14.4, -12.4)],   # ate a capela
	[Vector2(-10.5, -9.8), Vector2(-13.8, -7.0), Vector2(-16.0, -2.0), Vector2(-16.4, 6.0), Vector2(-14.8, 12.0), Vector2(-14.3, 18.0), Vector2(-14.6, 24.4)],
	[Vector2(21.0, -7.0), Vector2(20.4, -1.0), Vector2(18.6, 6.0), Vector2(18.2, 13.0), Vector2(18.4, 19.6)],
	[Vector2(1.6, 20.6), Vector2(6.0, 21.7), Vector2(12.0, 21.7), Vector2(18.4, 19.8), Vector2(23.6, 18.7), Vector2(26.6, 20.6)],   # ate a ponte
	[Vector2(1.2, -8.4), Vector2(1.2, -3.0)],      # porta de cada casa: Abel, Jo, Lorraine, Helen, Lia, Otto, Barlow, Cecily
	[Vector2(-5.5, 1.0), Vector2(-2.0, 0.6)],
	[Vector2(8.4, 0.0), Vector2(4.4, 0.0)],
	[Vector2(15.2, -14.0), Vector2(12.8, -9.6)],
	[Vector2(-18.0, -1.6), Vector2(-16.0, -1.0)],
	[Vector2(-20.7, 18.6), Vector2(-21.2, 23.2)],
	[Vector2(-9.5, 19.1), Vector2(-9.7, 24.3)],
	[Vector2(12.3, 18.5), Vector2(12.2, 21.7)],
	[Vector2(35.8, 29.8), Vector2(37.3, 28.4), Vector2(38.8, 26.4), Vector2(40.6, 24.6), Vector2(42.3, 24.4)],   # na ilhota: da ponte ate o Toby e ate a porta do farol
	[Vector2(35.8, 29.8), Vector2(37.6, 30.4), Vector2(39.3, 30.4)],
]
var _ramals := []


func _path(x: float, z: float) -> float:  # qualquer trilha: nada de planta em cima
	return maxf(maxf(_road(x, z), _beach_trail(x, z)), _forecourt(x, z))


## O calcamento na frente do quadro de pedidos, entre a rua do casarao e a do nordeste.
const FORECOURT := [[Vector2(1.6, -7.0), Vector2(4.4, -7.0), Vector2(6.0, -6.0)], [Vector2(2.2, -5.4), Vector2(5.0, -5.4)]]


func _forecourt(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.8, 1.5, _trail_distance(FORECOURT, x, z))


## Caminho das palafitas: estreito e fraco (marcado de tanto passar), e some antes de chegar na agua.
func _beach_trail(x: float, z: float) -> float:
	var d := minf(_stilt_distance(x, z), _trail_distance(MEADOW_TRAILS, x, z))
	var join := _junction(x, z)   # perto da trilha principal alarga ate quase a largura dela
	d -= 0.25 * _town(x, z)       # rua calcada e um pouco mais larga
	return (1.0 - smoothstep(0.6 + 0.2 * join, 1.3 + 0.2 * join, d)) * smoothstep(1.4, 2.6, _shore(x, z))


func _stilt_distance(x: float, z: float) -> float:
	return _trail_distance(STILT_TRAILS, x, z)


func _trail_distance(trails: Array, x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := INF
	var near := _near_trail(trails, q)
	for i in range(0, near.size(), 2):
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, near[i], near[i + 1])))
	return d


## So os trechos que podem ser o mais perto de alguem neste quadrado de 2 m: a conta da trilha e feita dezenas de milhares de vezes.
var _trail_cells := {}
const TRAIL_CELL := 2.0


func _near_trail(trails: Array, q: Vector2) -> PackedVector2Array:
	var name := 0 if is_same(trails, MEADOW_TRAILS) else 1 if is_same(trails, STILT_TRAILS) else 2
	var cell := Vector3i(floori(q.x / TRAIL_CELL), floori(q.y / TRAIL_CELL), name)
	var known: Variant = _trail_cells.get(cell)
	if known != null:
		return known
	var mid := (Vector2(cell.x, cell.y) + Vector2.ONE * 0.5) * TRAIL_CELL
	var far := PackedFloat32Array()
	var least := INF
	for t: Array in trails:
		for i in t.size() - 1:
			far.append(mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, t[i], t[i + 1])))
			least = minf(least, far[-1])
	var out := PackedVector2Array()
	var n := 0
	for t: Array in trails:
		for i in t.size() - 1:
			if far[n] <= least + TRAIL_CELL * 1.42:     # a diagonal do quadrado
				out.append_array([t[i], t[i + 1]])
			n += 1
	_trail_cells[cell] = out
	return out


## 1 em cima da trilha principal, 0 longe: o caminho das palafitas sai dela forte e vai se apagando.
func _junction(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.8, 11.0, _off_trail(x, z))


func _road(x: float, z: float) -> float:  # trilha que cruza a ilha
	var d := _off_trail(x, z)
	# ramais retos ate a porta do estaleiro e ate a escada das casas no chao
	if _ramals.is_empty():
		_ramals.append(_ramal(shipyard.door, Vector2(shipyard.at.basis.x.x, shipyard.at.basis.x.z).normalized()))
		for r: Array in houses.paths():
			_ramals.append(_ramal(r[0], r[1]))
	var q := Vector2(x, z)
	for r: Array in _ramals:
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, r[0], r[1])) + 0.15)
	d = minf(d - 0.35 * _town(x, z), q.distance_to(Market.CENTER) - 3.9)   # debaixo da praca nao ha grama
	return (1.0 - smoothstep(0.7, 1.5, d)) * smoothstep(0.0, 1.5, _shore(x, z))


## Onde as trilhas sao ruas de pedra: do portal ate um pouco depois da praca. 1 = calcada; na borda faltam pedras.
func _town(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(1.2, -3.0), Vector2(0.4, 20.0)))
	return (1.0 - smoothstep(9.0, 13.0, d)) * (1.0 - smoothstep(22.5, 24.5, z))


## Divisa entre o gramado e a praia do sul: segue o meio do caminho das palafitas e continua ate o mercado.
const BORDER := [Vector2(-31.0, 18.0), Vector2(-25.5, 19.6), Vector2(-22.0, 23.0), Vector2(-17.0, 24.6), Vector2(-11.0, 24.2), Vector2(-5.0, 25.0), Vector2(0.1, 26.0), Vector2(6.0, 26.6), Vector2(20.0, 25.6)]


func _border(x: float) -> float:
	for i in BORDER.size() - 1:
		if x < BORDER[i + 1].x:
			return lerpf(BORDER[i].y, BORDER[i + 1].y, clampf(inverse_lerp(BORDER[i].x, BORDER[i + 1].x, x), 0.0, 1.0))
	return BORDER[-1].y


func _grass(x: float, z: float) -> float:
	# junto do caminho o gramado encosta nele; mais a oeste, onde ele so passa na areia, a grama fica longe
	var near := 1.0 - smoothstep(3.0, 8.0, _stilt_distance(x, z))
	var mid := lerpf(9.6, lerpf(12.5, 5.0, smoothstep(-30.0, -25.0, x)), near)
	return smoothstep(mid - 2.4, mid + 2.4, _shore(x, z)) * (1.0 - smoothstep(-0.8, 0.8, z - _border(x)))


## O que nao muda enquanto o jogo esta aberto: a malha do chao, a colisao dela e o mapa da beira. Voltar para a ilha nao refaz.
static var _land := []


func _land_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := SIZE + 1
	for i in side:
		for j in side:
			var x := float(i) - SIZE / 2.0
			var z := float(j) - SIZE / 2.0
			st.set_color(Color(_grass(x, z), _road(x, z), maxf(_beach_trail(x, z), _forecourt(x, z)), _junction(x, z)))
			st.set_uv(Vector2(_town(x, z), 0.0))
			st.add_vertex(Vector3(x, height(x, z), z))
	for i in SIZE:
		for j in SIZE:
			for k: int in [0, side, side + 1, 0, side + 1, 1]:
				st.add_index(i * side + j + k)
	st.generate_normals()
	return st.commit()


## Distancia ate a beira, de 50 em 50 cm.
func _shore_map() -> ImageTexture:
	var cells := SIZE * 2
	var map := Image.create_empty(cells, cells, false, Image.FORMAT_RH)
	for i in cells:
		for j in cells:
			var x := (i + 0.5) * 0.5 - SIZE * 0.5
			var z := (j + 0.5) * 0.5 - SIZE * 0.5
			map.set_pixel(i, j, Color(_shore(_level_x(x, z), z), 0, 0))
	return ImageTexture.create_from_image(map)


func _terrain() -> void:
	if _land.is_empty():
		var mesh := _land_mesh()
		_land = [mesh, mesh.create_trimesh_shape(), _shore_map()]
	var m := MeshInstance3D.new()
	ground = m
	m.mesh = _land[0]
	ground_mesh = m.mesh
	ground_material.shader = load("res://shaders/terrain.gdshader")
	m.material_override = ground_material
	add_child(m)
	var rock := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	solid.shape = _land[1]
	rock.add_child(solid)
	m.add_child(rock)

	# 120 x 120 m em volta do jogador, com um vertice a cada 50 cm, em blocos: so os que aparecem na tela sao desenhados
	sea_material.shader = load("res://shaders/water.gdshader")
	_quiet_sea.shader = load("res://shaders/water_quiet.gdshader")
	_far_sea.shader = load("res://shaders/water_far.gdshader")
	for u: Dictionary in sea_material.shader.get_shader_uniform_list():
		_sea_keys.append(StringName(u.name))
	var shore_map: ImageTexture = _land[2]
	sea_material.set_shader_parameter("shore_map", shore_map)
	sea_material.set_shader_parameter("shore_span", float(SIZE))
	ground_material.set_shader_parameter("shore_span", float(SIZE))
	ground_material.set_shader_parameter("shore_map", shore_map)
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	plane.subdivide_width = 39
	plane.subdivide_depth = 39
	for i in 36:
		_sea_piece(plane, Vector2(i % 6, i / 6) * 20.0 - Vector2(50, 50))

	# mar ate o horizonte: quatro placas em volta da malha, na mesma altura e sem sobrepor
	for away: Array in [[Vector2(0, -560), Vector2(2120, 1000)], [Vector2(0, 560), Vector2(2120, 1000)],
			[Vector2(-560, 0), Vector2(1000, 120)], [Vector2(560, 0), Vector2(1000, 120)]]:
		var slab := PlaneMesh.new()
		slab.size = away[1]
		_sea_piece(slab, away[0])


func _sea_piece(mesh: Mesh, offset: Vector2) -> void:
	var sea := MeshInstance3D.new()
	sea.mesh = mesh
	sea.position.y = -0.12
	sea.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sea.material_override = _far_sea if offset.length() > 500.0 else sea_material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.layers = Weather.AFLOAT
	sea.extra_cull_margin = 5.0  # as vagas passam da altura da malha
	sea.set_meta("offset", offset)
	sea.set_meta("half", (mesh as PlaneMesh).size * 0.5)
	add_child(sea)
	_quiet_sea.render_priority = -1
	_far_sea.render_priority = -1
	sea_material.render_priority = -1     # antes de chuva, fumaca e vidro: senao a placa de mar mais perto da camera os apaga
	_seas.append(sea)


func _decorate() -> void:
	shore.ground = height
	shore.sea_level = _sea_level
	shore.boat = boat
	shore.islet = lighthouse.center
	add_child(shore)
	shipyard.build(shore)
	add_child(shipyard)
	market.counter = houses.at["lorraine"].translated(Houses.AWAY) * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-1.41, 0, -2.66))
	market.build()
	add_child(market)
	village.ground = height
	village.build(houses)
	add_child(village)
	lighthouse.ground = height
	lighthouse.build()
	add_child(lighthouse)
	houses.build()
	add_child(houses)
	var stems := {}
	for name: String in Houses.HOMES:
		if Houses.HOMES[name].get("kind", "") == "ground":
			var t: Transform3D = houses.at[name]
			var foot := Vector2((t * Vector3(0, 0, 1.1)).x, (t * Vector3(0, 0, 1.1)).z)
			var out := Vector2(t.basis.z.x, t.basis.z.z).normalized()
			stems[name] = _ramal(foot, out) if Houses.HOMES[name].get("path", true) else [foot, foot + out * 2.3]
	mail.place(stems, height)
	mail.build(houses._weathered)
	add_child(mail)
	var blots := PackedVector4Array()
	var dirs := PackedVector2Array()
	for b: Array in shipyard.blots() + lighthouse.blots() + houses.blots():
		blots.append(b[0])
		dirs.append(b[1])
	ground_material.set_shader_parameter("plaza", Market.CENTER)
	ground_material.set_shader_parameter("blots", blots)
	ground_material.set_shader_parameter("blot_dirs", dirs)
	sea_material.set_shader_parameter("foam_map", shore.foam_map)
	sea_material.set_shader_parameter("fish_shade", load("res://assets/textures/fish_shade.png"))
	flora.ground = height
	flora.shore = shore
	flora.trail = func(x: float, z: float) -> float: return maxf(_road(x, z), _beach_trail(x, z))
	flora.bare = func(p: Vector2) -> bool: return _forecourt(p.x, p.y) > 0.01 or p.distance_to(Village.SIGN) < 0.8
	flora.clear_of = village.clear_of
	flora.edge = _road   # pedrinhas so na beira da trilha principal
	flora.meadow = _grass
	flora.keep_out = func(p: Vector2) -> bool: return shipyard.covers(p) or market.covers(p) or lighthouse.covers(p) or houses.covers(p) or mail.covers(p) or village.covers(p)
	add_child(flora)
	sea_material.set_shader_parameter("foam_span", Shore.FOAM_SPAN)


## O fundo, contando as pedras como terra: para a boia e os cardumes.
func _bottom(x: float, z: float) -> float:
	return 0.5 if shore.covers(Vector2(x, z)) or _hulls().any(func(s: Trawler) -> bool: return s.hit(Vector2(x, z)) > 0.0) else height(x, z)


## Onde se pisa: o chao ou o piso do pier.
func _footing(x: float, z: float) -> float:
	return maxf(height(x, z), shore.deck(x, z))


func _can_stand(p: Vector3) -> bool:
	if skipper.below() or shore.bridge.holds(Vector3(p.x, player.position.y, p.z), 0.3) or _hull_under(Vector3(p.x, player.position.y, p.z)):
		return true
	# no piso, so nao pode ir mais para fora: quem esta rente a beirada ainda anda ao longo dela
	if player.position.y > 0.1 and shore.off_deck(p.x, p.z) <= shore.off_deck(player.position.x, player.position.z) + 0.0001:
		return true
	var h := height(p.x, p.z)
	return h > -0.45 or h > _footing(player.position.x, player.position.z)


## Contornar um mourao empurra para o lado: se for para fora do piso e ali for fundo, fica na beirada.
func _hold_back(was: Vector3, now: Vector3) -> Vector3:
	if _hull_under(now) or was.y < 0.1 or height(now.x, now.z) > -0.45 or shore.off_deck(was.x, was.z) > 0.01 or shore.off_deck(now.x, now.z) <= 0.0:
		return now
	var p := shore.onto_deck(now.x, now.z)
	return Vector3(p.x, now.y, p.y)


func _exit_tree() -> void:
	SaveGame.store(self)
	Music.place = "ilha"


func _sea_audio() -> void:
	var waves: AudioStreamOggVorbis = load("res://assets/sea.ogg")
	waves.loop = true
	sea_sound.stream = waves
	sea_sound.bus = Ambience.outside()   # dentro das casas o mar fica abafado
	sea_sound.volume_linear = 0.0
	add_child(sea_sound)
	sea_sound.play()


func _sea_clock() -> float:
	return sea_sound.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


## Altura da agua num ponto: a mesma conta do water.gdshader.
func _sea_level(x: float, z: float) -> float:
	var off := _open_sea(x, z)
	return -0.12 + (_beach(Vector2(x, z)) * (1.0 - off) if off < 1.0 else 0.0) + _swell(x, z, off) + _blast_wave(x, z)


## Ondas da praia: a conta de beach.gdshaderinc, linha por linha.
func _beach(q: Vector2) -> float:
	var so := -0.75 - _shore(_level_x(q.x, q.y), q.y)
	var c := _sea_clock() / 7.0 + 0.05 * sin(q.x * 0.21 + q.y * 0.13) + 0.04 * sin(q.y * 0.31 - q.x * 0.17)
	var r := Vector2(q.y, q.x)
	var run := maxf(_reach(q, floorf(c)) * _surge(fposmod(c, 1.0)), 0.42 * _reach(r, floorf(c + 0.5)) * _surge(fposmod(c + 0.5, 1.0)))
	return lerpf(run, 0.08, smoothstep(1.0, 8.0, so)) + 0.13 * _crest(q, so, c) + 0.06 * _crest(r, so, c + 0.5)


func _reach(q: Vector2, n: float) -> float:
	n = fposmod(n, 8.0)
	return 0.20 + 0.055 * sin(q.x * 0.35 + n * 2.1) + 0.045 * sin(q.y * 0.47 - n * 3.3) + 0.025 * sin((q.x + q.y) * 1.1 + n * 1.7)


func _surge(t: float) -> float:
	return sin(t / 0.4 * PI * 0.5) if t < 0.4 else 0.5 + 0.5 * cos((t - 0.4) / 0.6 * PI)


func _crest(q: Vector2, so: float, c: float) -> float:
	var f := fposmod(c + so / 7.0, 1.0)
	var b := (f if f < 0.5 else f - 1.0) * 7.0
	b /= 0.65 if b < 0.0 else 1.5
	var n := fposmod(floorf(c + so / 7.0 + 0.5), 8.0)
	var size := clampf(0.62 + 0.30 * sin(q.x * 0.42 - n * 2.7) + 0.28 * sin(q.y * 0.38 + n * 1.9), 0.12, 1.1)
	return exp(-b * b) * size * (1.0 - smoothstep(4.0, 10.5, so)) * smoothstep(-0.4, 1.8, so)


func _open_sea(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + 7.0 * sin(x * 0.11 + z * 0.05) + 5.0 * sin(z * 0.17 - x * 0.07)
	return smoothstep(42.0, 155.0, r)


func _swell(x: float, z: float, off: float) -> float:
	var q := Vector2(x + 3.0 * sin(z * 0.071 + x * 0.023), z + 3.0 * sin(x * 0.053 - z * 0.031))
	var h := 0.10 * _wave(q, Vector2(0.62, 0.785), 19.7, 1.15, 0.6) \
		+ 0.14 * _wave(q, Vector2(0.80, 0.60), 13.0, 1.45, 0.0) \
		+ 0.09 * smoothstep(0.0, 0.5, off) * _wave(q, Vector2(0.96, 0.28), 8.3, 1.80, 1.7) \
		+ 0.055 * smoothstep(0.15, 0.7, off) * _wave(q, Vector2(0.45, 0.893), 5.7, 2.15, 4.1) \
		+ 0.032 * smoothstep(0.3, 0.9, off) * _wave(q, Vector2(0.98, -0.199), 3.9, 2.60, 2.3)
	var group := 0.75 + 0.25 * sin(q.x * 0.11 + q.y * 0.047 - _swell_time * 0.3)
	h *= group * off * lerpf(0.4, 4.0, sea_state)
	var k := weather.gale_from(off)
	if k > 0.0:
		h += k * (0.85 + 0.15 * sin(q.x * 0.05 - q.y * 0.03 + _swell_time * 0.21)) * (1.15 * _wave(q, Vector2(0.80, 0.60), 38.0, 1.25, 0.4) \
			+ 0.62 * _wave(q, Vector2(0.35, 0.937), 23.0, 1.62, 2.1) \
			+ 0.32 * _wave(q, Vector2(0.98, 0.199), 12.5, 2.15, 5.0) \
			+ 0.14 * _wave(q, Vector2(0.60, -0.80), 7.5, 2.75, 1.0))
	return h


## A onda redonda de cada raio.
func _blast_wave(x: float, z: float) -> float:
	var h := 0.0
	for b: Dictionary in lightning.blasts:
		var r := Vector2(x, z).distance_to(b.at)
		var a: float = b.age
		var ring := (r - 1.5 - 6.5 * a) / 1.6
		h += 1.1 * exp(-ring * ring - a * 0.75) - 1.3 * exp(-r * r * 0.25 - a * 4.0)
	return h


func _wave(q: Vector2, dir: Vector2, length: float, speed: float, phase: float) -> float:
	return 2.0 * pow(0.5 + 0.5 * sin(q.dot(dir) * TAU / length - _swell_time * speed + phase), 1.6) - 0.78


# ------------------------------------------------------------------ barco
func _moor() -> void:  # encostado no pier, de proa para o mar
	boat.ground = _footing
	boat.hits = func(p: Vector2, yaw: float) -> float: return maxf(shore.hull_hit(p, yaw), _ship_hit(p, yaw))
	boat.blocked = shore.covers
	boat.sea_level = _sea_level
	use_rowboat(rowboat)
	add_child(boat)
	# a traineira fica atravessada na ponta do pier, com o portalo na frente da passarela
	var home := shore._pier * Vector3(1.75, 0, Shore.END + 1.95)
	ship.rider = player
	ship.sea_level = _sea_level
	ship.rough = func(p: Vector3) -> float: return weather.gale_at(p.x, p.z)
	ship.free_water = func(p: Vector2, depth: float) -> bool:
		return height(p.x, p.y) < -depth and not (shore.covers(p, 0.1) or houses.covers(p, 0.0) or shipyard.covers(p)) and _boat_gap(p) > 0.0 and not Net.ships().any(func(s: Trawler) -> bool: return s.hit(p) > 0.0)
	ship.footing = func(p: Vector2) -> float: return _footing(p.x, p.y)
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
	out.append_array(_hulls())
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
	for s in _hulls():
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
	spots.sea_level = _sea_level
	spots.ground = _bottom
	spots.to_shore = func(x: float, z: float) -> float: return -0.75 - _shore(x, z)
	add_child(spots)
	fishing.player = player
	fishing.camera = camera
	fishing.spots = spots
	fishing.sea_level = _sea_level
	fishing.ground = _bottom
	fishing.open_sea = _open_sea
	add_child(fishing)
	flotsam.player = player
	flotsam.sea_level = _sea_level
	flotsam.ground = _bottom
	flotsam.shove = _shove
	flotsam.to_shore = spots.to_shore
	add_child(flotsam)
	hook.player = player
	hook.camera = camera
	hook.flotsam = flotsam
	hook.sea_level = _sea_level
	hook.ground = _bottom
	add_child(hook)
	fishing.hook = hook


## Para onde os cascos empurram o que boia aqui: para o lado, para fora deles.
func _shove(p: Vector2) -> Vector2:
	for s in _hulls():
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
	if _footing(here.x, here.z) < -0.45 and _footing(there.x, there.z) > _footing(here.x, here.z):
		return -side
	return side


## big: o da traineira, mais comprido; ao trocar de barco o rastro recomeca.
func _leave_wake(bow: Vector3, speed: float, big: bool, delta: float) -> void:
	var now := Vector4(bow.x, bow.z, 0.0, smoothstep(0.3, 2.2, speed) * (lerpf(0.7, 1.25, clampf(speed / Trawler.SPEED, 0.0, 1.0)) if big else 1.0))
	if big != _wake_big:
		_wake_big = big
		_wake.clear()
		sea_material.set_shader_parameter("ship_wake", big)
	if _wake.is_empty():
		_wake.resize(16)
		_wake.fill(now)
	for i in range(1, 16):
		_wake[i].z += delta
	_wake[0] = now
	_wake_t += delta
	if _wake_t >= (0.4 if big else 0.12) and speed > 0.15:
		_wake_t = 0.0
		_wake.insert(1, now)
		_wake.resize(16)
	sea_material.set_shader_parameter("wake_path", _wake)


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


func _softness(p: Vector3) -> float:  # areia marca bem, trilha de terra marca pouco, grama e agua nao
	if p.y < -0.10 or _on_deck(p) or market.paved(p) or lighthouse.paved(p):
		return 0.0
	if _path(p.x, p.z) > 0.5:
		if _town(p.x, p.z) > 0.5:
			return 0.0
		return 0.5
	return 1.0 if _grass(p.x, p.z) < 0.45 else 0.0


func _on_deck(p: Vector3) -> bool:
	if shipyard.on_wood(p) or lighthouse.on_wood(p) or houses.on_wood(p) or shore.bridge.holds(p):
		return true
	var d := shore.deck(p.x, p.z)
	if _hull_under(p):
		return true
	return d > -1.0 and p.y > d - 0.15


func _surface(p: Vector3) -> String:
	if _on_deck(p):
		return "madeira"
	if market.paved(p) or lighthouse.paved(p):
		return "pedra"
	if height(p.x, p.z) < -0.12:
		return "agua"
	if _path(p.x, p.z) > 0.5:
		return "pedra" if _town(p.x, p.z) > 0.5 else "terra"
	return "grama" if _grass(p.x, p.z) >= 0.45 else "areia"


# ------------------------------------------------------------------ personagens
func _people() -> void:
	player = Player.new()
	player.look = ModularCharacter.new()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	player.look.apply_config(CharacterPresets.fit(saved if saved is Dictionary else CharacterPresets.ALL["Campo"]))
	# em cima do piso em que parou: pier, ponte ou varanda, e nao no chao debaixo dele
	var floor_y := maxf(_footing(last_position.x, last_position.z), shore.bridge.deck(last_position.x, last_position.z))
	player.position = Vector3(last_position.x, maxf(floor_y, last_position.y) + .05, last_position.z)
	player.can_stand = _can_stand
	player.hold_back = _hold_back
	player.softness = _softness
	player.surface = _surface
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
