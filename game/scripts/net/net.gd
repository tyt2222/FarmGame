extends Node
## Jogar com amigos na mesma rede (autoload: continua ao trocar de cena). Quem abre o mundo manda na hora, e com ela nos
## moradores; cada um simula o proprio personagem e a propria traineira e conta aos outros onde esta (RATE vezes por segundo).
## O barco a remo e um so, de quem estiver nele. Quem visita nao grava nada: o mundo dele volta como estava.

const VERSION := 7
const PORT := 24680            # o jogo (UDP)
const CALL_PORT := 24681       # o aviso de "mundo aberto" na rede
const MOST := 4                # pessoas por mundo
const RATE := 20.0
const NAME_SIZE := 16
const SEA := Vector2(Shore.PIER_X, 76.0)     # onde os amigos chegam
const CLEAR := 8.0
const LOCKED := "Termine a chegada na ilha e receba o seu barco para jogar com amigos."
## O que cada um conta: t relogio, at lugar (sala, farol ou "" na ilha), f em que barco pisa (0 nenhum, -1 a remo, ou o dono da
## traineira), p e y posicao e rumo nesse barco, a e v animacao, s traineira, w pintura e conserto dela, m moveis no conves dela, k prancha, b barco a remo, r vara, h peixe (na vara ou nos bracos), c e n assento, o cardume em que pesca.
const TOLD := {"t": TYPE_FLOAT, "at": TYPE_STRING, "f": TYPE_INT, "p": TYPE_VECTOR3, "y": TYPE_FLOAT, "a": TYPE_STRING, "v": TYPE_FLOAT,
	"s": TYPE_PACKED_FLOAT32_ARRAY, "k": TYPE_PACKED_FLOAT32_ARRAY, "b": TYPE_PACKED_FLOAT32_ARRAY, "r": TYPE_PACKED_FLOAT32_ARRAY,
	"h": TYPE_STRING, "c": TYPE_STRING, "n": TYPE_INT, "w": TYPE_INT, "m": TYPE_PACKED_FLOAT32_ARRAY, "o": TYPE_INT}
const SIZES := {"s": [6], "k": [0, 4], "b": [0, 8], "r": [0, Fishing.TOLD]}

signal changed                 # gente, mundos achados ou aviso

var world                      # world.gd, ou null fora da ilha
var mode := ""                 # "" sozinho, "entrando", "dono" ou "visita"
var my_name := "Jogador"
var friends := {}              # id -> {name, look, berth: onde chegou, node: Friend ou null}
var found := {}                # mundos abertos na rede: numero -> {name, people, address, seen}
var status := ""
var panel := NetPanel.new()
var _mine := {}                # o meu mundo, guardado enquanto visito: {data, day, hour, place}
var _arrival := {}             # como comeca a visita: {day, hour, at}
var _helm := false             # acabou de chegar: ja no leme
var _landing := 0.0             # segundos em que ainda se desvia de quem parou no lugar da chegada
var _tell := 0.0
var _tick := 0.0
var _call := 0.0
var _wait := 0.0
var _caller: PacketPeerUDP
var _ear: PacketPeerUDP
var _number := 0
var _rest := {}                # onde o dono do mundo diz que esta o barco a remo


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_physics_priority = -20     # antes dos barcos
	_number = randi()
	var cfg := ConfigFile.new()
	if cfg.load(Music.CONFIG) == OK:
		my_name = clean_name(cfg.get_value("rede", "nome", my_name))
	add_child(panel)
	multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, VERSION, my_name, _my_look(), Story.step))
	multiplayer.connection_failed.connect(func() -> void: leave("Não consegui chegar nesse mundo."))
	multiplayer.server_disconnected.connect(func() -> void: leave.call_deferred("O mundo do amigo fechou." if mode == "visita" else status))
	multiplayer.peer_connected.connect(func(id: int) -> void: _patience(id))
	multiplayer.peer_disconnected.connect(_gone)


func _exit_tree() -> void:
	_hang_up()


func online() -> bool:
	return mode in ["dono", "visita"]


func visiting() -> bool:
	return mode == "visita"


## Terminou a introducao e recebeu o barco?
func allowed() -> bool:
	return Story.step == Story.FREE


static func clean_name(text: String) -> String:
	var out := text.strip_edges().strip_escapes().left(NAME_SIZE).strip_edges()
	return out if out != "" else "Jogador"


func rename(text: String) -> void:
	my_name = clean_name(text)
	var cfg := ConfigFile.new()
	cfg.load(Music.CONFIG)
	cfg.set_value("rede", "nome", my_name)
	cfg.save(Music.CONFIG)


func _say(text: String) -> void:
	status = text
	if text != "":
		panel.toast(text)
	changed.emit()


# ------------------------------------------------------------------ abrir, entrar e sair
func open() -> bool:
	if mode != "":
		return false
	if not allowed():
		_say(LOCKED)
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MOST * 2) != OK:      # sobra lugar para dizer "esta cheio" a quem chegar depois
		_say("Já há um mundo aberto neste computador.")
		return false
	multiplayer.multiplayer_peer = peer
	mode = "dono"
	_caller = PacketPeerUDP.new()
	_caller.set_broadcast_enabled(true)
	_call = 0.0
	listen(false)
	Music.hold()
	_say("Seu mundo está aberto para os amigos.")
	return true


func join(address: String) -> void:
	if mode != "":
		return
	if not allowed():
		_say(LOCKED)
		return
	address = address.strip_edges()
	if not address.is_valid_ip_address():
		_say("Esse endereço não vale. Ele é parecido com 192.168.0.12.")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		_say("Não consegui chegar nesse mundo.")
		return
	multiplayer.multiplayer_peer = peer
	mode = "entrando"
	_wait = 8.0
	status = "Procurando o mundo..."
	changed.emit()


## Fecha o meu mundo ou sai do mundo do amigo. go_home: volta para a minha ilha agora.
func leave(why := "", go_home := true) -> void:
	if mode == "":
		return
	var away := mode == "visita"
	_hang_up()
	mode = ""
	for id: int in friends.keys():
		_forget(id)
	_rest = {}
	if away:      # o ceu dele fica la
		Weather.forced = -1.0
		Weather.storm_forced = -1.0
	if _on_island():
		world.boat.led = {}
	Music.hold()
	_say(why)
	if away and go_home and _on_island():
		_reload()


func _hang_up() -> void:
	if multiplayer and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_caller = null


func _reload() -> void:
	Music.open_menu(false)
	get_tree().paused = false
	load("res://scripts/world.gd").started = true
	get_tree().change_scene_to_file.call_deferred("res://world.tscn")


## Quem conecta e nao se apresenta e mandado embora; e a rede aguenta os segundos em que a ilha carrega.
func _patience(id: int) -> void:
	var link: ENetPacketPeer = (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id if mode == "dono" else 1)
	if link:
		link.set_timeout(0, 15000, 30000)
	if mode == "dono":
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if mode == "dono" and not friends.has(id):
				_drop(id))


func _drop(id: int) -> void:
	if mode == "dono" and id in multiplayer.get_peers():
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)


@rpc("any_peer", "reliable")
func _hello(version: int, who: String, look: String, step: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != "dono" or friends.has(id):
		return
	var no := ""
	if version != VERSION:
		no = "Os dois jogos precisam estar na mesma versão."
	elif step != Story.FREE:
		no = LOCKED
	elif friends.size() >= MOST - 1:
		no = "Esse mundo está cheio."
	if no != "":
		_refused.rpc_id(id, no)
		get_tree().create_timer(0.5).timeout.connect(_drop.bind(id))
		return
	who = clean_name(who)
	var at := arrival()
	var all := {1: [my_name, _my_look()]}
	for other: int in friends:
		all[other] = [friends[other].name, friends[other].look]
		_joined.rpc_id(other, id, who, look)
	_welcome.rpc_id(id, DayNight.day, DayNight.hour, at, all)
	_meet(id, who, look, at)
	_say("%s chegou na ilha." % who)


@rpc("authority", "reliable")
func _refused(why: String) -> void:
	leave.call_deferred(why.left(120))


@rpc("authority", "reliable")
func _welcome(day: int, hour: float, at: Vector2, all: Dictionary) -> void:
	if mode != "entrando":
		return
	if _on_island():
		SaveGame.store(world)
		_mine = {"data": SaveGame.data.duplicate(true), "day": DayNight.day, "hour": DayNight.hour, "place": world.last_position}
	SaveGame.away = true
	mode = "visita"
	_arrival = {"day": day, "hour": clampf(hour, 0.0, 23.99), "at": at if at.is_finite() else SEA}
	for id: Variant in all:
		if id is int and all[id] is Array and all[id].size() == 2:
			_meet(id, clean_name(str(all[id][0])), str(all[id][1]), Vector2.INF)
	_say("Você está no mundo de %s." % (friends[1].name if friends.has(1) else "um amigo"))
	_reload()


@rpc("authority", "reliable")
func _joined(id: int, who: String, look: String) -> void:
	_meet(id, clean_name(who), look, Vector2.INF)
	_say("%s chegou na ilha." % friends[id].name)


## Mudou de roupa na tela de personagem.
@rpc("any_peer", "reliable")
func _dressed(look: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if friends.has(id) and friends[id].look != look:
		friends[id].look = look
		if is_instance_valid(friends[id].node):
			friends[id].node.dress(look)


func _meet(id: int, who: String, look: String, at: Vector2) -> void:
	friends[id] = {"name": who, "look": look, "berth": at, "node": null}
	changed.emit()


func _gone(id: int) -> void:
	if not friends.has(id):
		return
	var who: String = friends[id].name
	_forget(id)
	if online() and id != 1:
		_say("%s foi embora." % who)


func _forget(id: int) -> void:
	var f: Friend = friends[id].node if is_instance_valid(friends[id].node) else null
	friends.erase(id)
	if f:
		f.farewell()
		f.queue_free()


func _my_look() -> String:
	var path: String = load("res://scripts/world.gd").SAVE
	if _on_island():
		return JSON.stringify(world.player.look.get_config())
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else JSON.stringify(CharacterPresets.ALL["Campo"])


# ------------------------------------------------------------------ a ilha
func _on_island() -> bool:
	return is_instance_valid(world) and world.is_inside_tree()


## A ilha acabou de abrir (world.gd): numa visita comeca chegando pelo mar; na volta, o meu mundo como estava.
func settle(island: Node) -> void:
	world = island
	if mode == "visita" and not _arrival.is_empty():
		DayNight.day = _arrival.day
		DayNight.hour = _arrival.hour
		var at: Vector2 = _arrival.at
		SaveGame.data = {"passo": Story.FREE, "lugar": [0.0, 4.0], "barco": [at.x, at.y, PI, false], "a_bordo": true}
		_arrival = {}
		_helm = true
	elif mode != "visita" and not _mine.is_empty():
		SaveGame.data = _mine.data
		DayNight.day = _mine.day
		DayNight.hour = _mine.hour
		world.last_position = _mine.place
		_mine = {}
	if mode != "visita":
		SaveGame.away = false


## Quem chega aparece no mar, ao sul do pier, de proa para a ilha, no primeiro lugar sem barco nenhum por perto.
func arrival() -> Vector2:
	var taken: Array[Vector2] = []
	for f: Dictionary in friends.values():
		if not is_instance_valid(f.node) or not f.node.sailed:      # ainda carregando: guarda o lugar dele
			taken.append(f.berth)
	if _on_island():
		taken.append(Vector2(world.boat.position.x, world.boat.position.z))
		for s: Trawler in ships() + ([world.ship] if mode == "dono" else []):
			taken.append(Vector2(s.position.x, s.position.z))
	for row in 4:
		for x: float in [0.0, -9.0, 9.0, -18.0, 18.0, -27.0, 27.0]:
			var p := SEA + Vector2(x, row * 9.0)
			if not taken.any(func(q: Vector2) -> bool: return q.distance_to(p) < CLEAR) and (not _on_island() or world.ship.fits(p, PI)):
				return p
	return SEA


## Com a ilha pronta.
func ready_to_play() -> void:
	if online():
		_dressed.rpc(_my_look())
	if _helm:
		_helm = false
		_landing = 4.0
		world.skipper.take_helm()


## As traineiras dos amigos.
func ships() -> Array[Trawler]:
	var out: Array[Trawler] = []
	for f: Dictionary in friends.values():
		if is_instance_valid(f.node) and f.node.sailed:
			out.append(f.node.ship)
	return out


func ship_of(id: int) -> Trawler:
	if id == multiplayer.get_unique_id():
		return world.ship
	return friends[id].node.ship if friends.has(id) and is_instance_valid(friends[id].node) else null


## De quem e a traineira em que este ponto esta; 0 = nenhuma.
func deck_of(p: Vector3) -> int:
	if world.ship.holds(p):
		return multiplayer.get_unique_id()
	for id: int in friends:
		if is_instance_valid(friends[id].node) and friends[id].node.sailed and friends[id].node.ship.holds(p):
			return id
	return 0


## Quem esta no barco a remo; 0 = nenhum amigo.
func rower() -> int:
	for id: int in friends:
		if is_instance_valid(friends[id].node) and friends[id].node.rowing:
			return id
	return 0


func _physics_process(delta: float) -> void:
	if not online() or not _on_island():
		return
	if _landing > 0.0:      # alguem parou ali enquanto a ilha carregava
		_landing -= delta
		var mine: Trawler = world.ship
		var here := Vector2(mine.position.x, mine.position.z)
		if ships().any(func(s: Trawler) -> bool: return here.distance_to(Vector2(s.position.x, s.position.z)) < CLEAR - 2.0):
			var free := arrival()
			mine.position = Vector3(free.x, mine.position.y, free.y)
			mine.reset_physics_interpolation()
	var p: Player = world.player
	var by := rower()
	if p._going and by != 0 and by < multiplayer.get_unique_id():      # os dois foram para o barco ao mesmo tempo
		p.stay()
	if p.boat or p._going:
		world.boat.led = {}
	elif by == 0:
		world.boat.led = _rest if mode == "visita" else {}


func _process(delta: float) -> void:
	if mode == "entrando":
		_wait -= delta
		if _wait <= 0.0:
			leave("Ninguém respondeu nesse endereço.")
	if _ear:
		_hear_calls()
	if mode == "dono":
		_call -= delta
		if _call <= 0.0:
			_call = 1.0
			_shout()
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.5
			var b := PackedFloat32Array()
			if _on_island() and world.rowboat:
				b = [world.boat.position.x, world.boat.position.z, world.boat.rotation.y]
			_clock.rpc(DayNight.day, DayNight.hour, b, PackedFloat32Array([Weather.forced, Weather.storm_forced, world._swell_time if _on_island() else -1.0]))
			if _on_island() and world.menu == null:
				_shoals.rpc(world.spots.tell())
	if not online() or not _on_island():
		return
	for id: int in friends:
		if not is_instance_valid(friends[id].node):
			var f := Friend.new()
			f.world = world
			f.id = id
			f.who = friends[id].name
			f.dress(friends[id].look)
			friends[id].node = f
			world.add_child(f)
	_tell -= delta
	if _tell <= 0.0 and world.menu == null:
		_tell = maxf(_tell + 1.0 / RATE, 0.0)
		_state.rpc(_about_me())


@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _clock(day: int, hour: float, b: PackedFloat32Array, sky: PackedFloat32Array) -> void:
	if mode != "visita":
		return
	if absf((day * 24.0 + hour) - (DayNight.day * 24.0 + DayNight.hour)) > 0.012:
		DayNight.day = day
		DayNight.hour = clampf(hour, 0.0, 23.99)
	_rest = {"pos": Vector2(b[0], b[1]), "yaw": b[2], "speed": 0.0} if b.size() == 3 else {}
	if sky.size() == 3 and is_finite(sky[0]) and is_finite(sky[1]) and is_finite(sky[2]):
		Weather.obey(sky[0], sky[1])
		if sky[2] >= 0.0 and _on_island():      # as mesmas vagas: acerta aos poucos, ou de uma vez se esta longe
			var late: float = sky[2] - world._swell_time
			world._swell_time += late if absf(late) > 2.0 else late * 0.2


# ------------------------------------------------------------------ ceu, raios e cardumes
## Chuva e tempestade chamadas pelas teclas: quem manda e o dono do mundo; a visita pede.
func order_sky(falls: float, gales: float) -> void:
	if mode == "visita":
		_ask_sky.rpc_id(1, falls, gales)
	else:
		Weather.obey(falls, gales)


@rpc("any_peer", "reliable")
func _ask_sky(falls: float, gales: float) -> void:
	if mode == "dono" and friends.has(multiplayer.get_remote_sender_id()) and is_finite(falls) and is_finite(gales):
		Weather.obey(falls, gales)


## A visita adiantou o relogio (F4): pede ao dono.
@rpc("any_peer", "reliable")
func _ask_hours(hours: float) -> void:
	if mode == "dono" and friends.has(multiplayer.get_remote_sender_id()) and is_finite(hours):
		DayNight.advance(clampf(hours, 0.0, 24.0))


func tell_strike(at: Vector2) -> void:
	if online():
		_struck.rpc(at)


@rpc("any_peer", "reliable")
func _struck(at: Vector2) -> void:
	if friends.has(multiplayer.get_remote_sender_id()) and at.is_finite() and _on_island() and world.menu == null \
			and world.weather.gale > 0.05 and at.distance_to(world.weather.place()) < 110.0:
		world.lightning.strike(at)


## Os cardumes sao do dono do mundo (FishSpots).
@rpc("authority", "unreliable_ordered", "call_remote", 3)
func _shoals(all: PackedFloat32Array) -> void:
	if mode == "visita" and _on_island() and not Array(all).any(func(v: float) -> bool: return not is_finite(v)):
		world.spots.hear(all)


func took_fish(shoal: int) -> void:
	_took.rpc_id(1, shoal)


@rpc("any_peer", "reliable")
func _took(shoal: int) -> void:
	if mode == "dono" and friends.has(multiplayer.get_remote_sender_id()) and _on_island():
		world.spots.taken(shoal)


func claim_rare(shoal: int) -> void:
	_claimed.rpc_id(1, shoal)


@rpc("any_peer", "reliable")
func _claimed(shoal: int) -> void:
	if mode == "dono" and friends.has(multiplayer.get_remote_sender_id()) and _on_island():
		world.spots.claimed(shoal)


# ------------------------------------------------------------------ o que cada um conta
func _about_me() -> Dictionary:
	var p: Player = world.player
	var look := p.look
	var s: Trawler = world.ship
	var out := {"t": Time.get_ticks_msec() * 0.001, "at": world.houses.inside, "f": 0, "p": look.global_position, "y": look.global_rotation.y,
		"a": look._anim, "v": look.anim.get_playing_speed() if look.anim.is_playing() else 1.0,
		"s": PackedFloat32Array([s.position.x, s.position.z, s.rotation.y, s.speed, 1.0 if s.steering else 0.0, s._want.x]),
		"k": PackedFloat32Array(), "b": PackedFloat32Array(), "r": world.fishing.tell(), "h": world.fishing.caught() if world.fishing.state != Fishing.S.AWAY else world.held.id, "c": "", "n": 0, "w": Refit.code(), "m": Furniture.tell_deck(), "o": int(world.fishing._spot.get("id", 0))}
	if s.moored and not s.tied.is_empty():
		var end: Vector3 = s.tied.end
		out.k = PackedFloat32Array([s.tied.side, end.x, end.y, end.z])
	if world.houses.inside == Skipper.ROOM:      # cada barco tem o seu quarto
		out.at = Skipper.ROOM + str(multiplayer.get_unique_id())
	elif world.lighthouse.inside:
		out.at = "farol"
	if p.boat:
		out.f = -1
		out.p = look.position
		out.y = look.rotation.y
	elif out.at == "":
		out.f = deck_of(p.global_position)
		var deck := ship_of(out.f) if out.f != 0 else null
		if deck:
			out.p = deck.to_local(look.global_position)
			out.y = look.global_rotation.y - deck.rotation.y
	if p.boat or p._going:
		var b: Boat = world.boat
		out.b = PackedFloat32Array([b.position.x, b.position.z, b.rotation.y, b.speed, b.stow, 1.0 if b.rower else 0.0, b._want.x, b._want.y])
	if world.sitting.seated:
		out.c = world.sitting._place
		if out.c in [Seats.DECK, "sala " + Skipper.ROOM]:      # cada barco tem as suas cadeiras
			out.c += str(multiplayer.get_unique_id())
		out.n = world.sitting._k
	return out


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _state(s: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if friends.has(id) and is_instance_valid(friends[id].node) and _makes_sense(s):
		friends[id].node.hear(s)


static func _makes_sense(s: Dictionary) -> bool:
	for k: String in TOLD:
		if typeof(s.get(k)) != TOLD[k]:
			return false
	for k: String in SIZES:
		if not s[k].size() in SIZES[k]:
			return false
		for v: float in s[k]:
			if not is_finite(v):
				return false
	if s.m.size() % 4 != 0 or s.m.size() > Furniture.MOST * 4:
		return false
	for v: float in s.m:
		if not is_finite(v):
			return false
	return (s.p as Vector3).is_finite() and is_finite(s.y) and is_finite(s.t) and is_finite(s.v)


# ------------------------------------------------------------------ achar mundos na rede
## Enderecos deste computador na rede da casa.
static func addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		var n := a.split(".")
		if n.size() == 4 and (a.begins_with("192.168.") or a.begins_with("10.") or (n[0] == "172" and int(n[1]) >= 16 and int(n[1]) <= 31)):
			out.append(a)
	return out


func _shout() -> void:
	var text := JSON.stringify({"saltwick": VERSION, "mundo": my_name, "gente": friends.size() + 1, "numero": _number}).to_utf8_buffer()
	var to := PackedStringArray(["255.255.255.255", "127.0.0.1"])
	for a in addresses():
		to.append(a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + ".255")
	for a in to:
		_caller.set_dest_address(a, CALL_PORT)
		_caller.put_packet(text)


## Procura mundos abertos enquanto o painel esta na tela.
func listen(on: bool) -> void:
	found.clear()
	if _ear:
		_ear.close()
		_ear = null
	if on and mode == "":
		_ear = PacketPeerUDP.new()
		if _ear.bind(CALL_PORT) != OK:
			_ear = null


func _hear_calls() -> void:
	var now := Time.get_ticks_msec()
	var news := false
	while _ear.get_available_packet_count() > 0:
		var raw := _ear.get_packet()
		var json := JSON.new()      # e nao parse_string, que reclama no registro do que nao entende
		if raw.size() > 300 or json.parse(raw.get_string_from_utf8()) != OK or not json.data is Dictionary:
			continue
		var d: Dictionary = json.data
		if d.get("saltwick") != float(VERSION) or not d.get("mundo") is String or not d.get("gente") is float or not d.get("numero") is float:
			continue
		var n := int(d.numero)
		if found.has(n):      # chega por mais de um caminho: vale o primeiro endereco
			news = news or found[n].people != int(d.gente)
			found[n].people = int(d.gente)
			found[n].seen = now
		elif found.size() < 8:
			found[n] = {"name": clean_name(d.mundo), "people": int(d.gente), "address": _ear.get_packet_ip(), "seen": now}
			news = true
	for n: int in found.keys():
		if now - found[n].seen > 4000:
			found.erase(n)
			news = true
	if news:
		changed.emit()
