extends "res://tests/test.gd"
## Dois jogos ao mesmo tempo: este abre o mundo e lanca outro, escondido, que entra nele ("visita"). Os dois se avisam por
## arquivos na pasta de saida. A rede anda no tempo de verdade: aqui o jogo nao corre mais que o relogio.

var _clock := 0.0
var _born := 0
var _guest := false


func _process(delta: float) -> void:
	if _born == 0:
		_born = Time.get_ticks_msec()
	_clock += delta
	var early := _clock * 1000.0 - (Time.get_ticks_msec() - _born)
	if early > 0.0:
		OS.delay_msec(int(early))
	elif early < -200.0:      # atrasou carregando: nao tenta alcancar
		_clock -= early / 1000.0


func mark(what: String) -> void:
	FileAccess.open("%s/%s.aviso" % [out, what], FileAccess.WRITE).store_string("ok")


func told(what: String, limit := 30.0) -> bool:
	return await until(func() -> bool: return FileAccess.file_exists("%s/%s.aviso" % [out, what]), limit)


func _number(file: String) -> float:
	return FileAccess.get_file_as_string("%s/%s.txt" % [out, file]).to_float()


func _write(file: String, text: String) -> void:
	FileAccess.open("%s/%s.txt" % [out, file], FileAccess.WRITE).store_string(text)


func run() -> void:
	_guest = not args.is_empty() and args[0] == "visita"
	world.use_rowboat(true)
	if _guest:
		await _visit()
	else:
		await _host()


func _host() -> void:
	load("res://scripts/story/story.gd").step = "ben"
	check(not Net.open() and Net.mode == "", "sem o barco nao abre o mundo")
	Net.rename("Dono")
	load("res://scripts/story/story.gd").step = "livre"
	check(Net.open(), "abre o mundo")
	DayNight.day = 1
	DayNight.hour = 10.0
	Music.open_menu(true)
	check(not get_tree().paused, "com o mundo aberto o menu nao para o jogo")
	Music.open_friends(true)
	await photo("a_painel")
	Music.open_menu(false)
	world.ship.moor({})      # o proprio dono parado bem onde os amigos chegam
	world.ship.position = Vector3(Net.SEA.x, world.ship.position.y, Net.SEA.y)
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--log-file", out + "/visita.txt", "-s", "res://tests/run.gd", "--", "rede", out, "visita"])
	check(await until(func() -> bool: return Net.friends.size() == 1, 50.0), "o amigo entra")
	if Net.friends.is_empty():
		return
	var id: int = Net.friends.keys()[0]
	check(Net.friends[id].name == "Visita", "com o nome dele")
	check(await until(func() -> bool: return is_instance_valid(Net.friends[id].node) and Net.friends[id].node.sailed, 30.0), "a traineira dele aparece")
	var f: Friend = Net.friends[id].node
	var came: Vector2 = Net.friends[id].berth
	check(came.distance_to(Net.SEA) >= Net.CLEAR and f.ship.position.distance_to(world.ship.position) > 6.0, "com o lugar da chegada ocupado, ele chega ao lado")
	# e se alguem ocupar o novo lugar enquanto a ilha dele carrega
	world.ship.position = f.ship.position + Vector3(1, 0, 0)
	mark("tapou")
	check(await until(func() -> bool: return f.ship.position.distance_to(world.ship.position) > 6.0, 4.0), "e se tapam depois, ele desvia")
	var set_out: Vector3 = f.ship.position
	await told("navegou")
	check(f.ship.position.distance_to(set_out) > 3.0, "e anda (%.1f m)" % f.ship.position.distance_to(set_out))
	check(await until(func() -> bool: return f.ship.rust == 0.0 and f.ship.paints.casco == Refit.COATS.coral.colors.casco, 3.0) and world.ship.rust == 1.0, "com a pintura dele")
	check(f.ship.print_id == "rali" and f.ship.paints.cabine == Refit.TINS.menta[1], "a estampa e a cabine tambem")
	check(await until(func() -> bool: return f._deck.size() == 1, 3.0) and f._deck[0].id == "cadeira", "e a cadeira no conves dele")
	check(f.here and f.look.global_position.distance_to(f.ship.global_transform * Trawler.HELM) < 0.15, "com ele no leme")
	await photo("b_traineira", f.ship.position + Vector3(6, 5, 7), f.ship.position + Vector3.UP)
	await put(f.ship.global_transform * Vector3(0, Trawler.DECK + 0.1, -2.0))
	mark("carona")
	var from: Vector3 = f.ship.position
	await told("levou")
	check(f.ship.position.distance_to(from) > 2.0 and f.ship.holds(player.global_position), "da para ir de carona no conves dele")
	var spot := Vector3(2.0, 0, 8.0)
	spot.y = world.height(spot.x, spot.z) + 0.05
	await put(spot)
	mark("terra")
	await told("chegou")
	await wait(0.4)
	check(f.here and f.look.global_position.distance_to(spot + Vector3(1.5, 0, 0)) < 0.4, "a pe ele esta onde diz")
	await photo("c_juntos", spot + Vector3(1.0, 2.2, 4.5), spot + Vector3(0.8, 0.8, 0), 40.0)
	mark("corre")
	check(await until(func() -> bool: return f.look._anim == "correr", 5.0), "e corre")
	await told("casa")
	check(await until(func() -> bool: return not f.here and not f.look.visible, 3.0), "dentro de uma casa ele some daqui")
	mark("sai")
	await told("remando", 40.0)
	check(Net.rower() == id and world.boat.rower == f.look, "ele rema o barco da ilha")
	var began: Vector3 = world.boat.position
	await wait(2.5)
	check(world.boat.position.distance_to(began) > 1.0, "e o barco anda aqui tambem (%.1f m)" % world.boat.position.distance_to(began))
	await photo("d_remo", world.boat.position + Vector3(3, 3, 3), world.boat.position + Vector3.UP * 0.5)
	await put(world.boat.side_point(1.0))
	check(not world._near_boat(), "ocupado, o barco nao e meu")
	mark("vara")
	await told("pescando")
	await wait(0.6)
	check(f._rod._rod.visible and f._rod._bob_at.distance_to(world.boat.position) < 14.0, "a vara dele aparece")
	await photo("e_vara", world.boat.position + Vector3(3, 2.5, 3), world.boat.position + Vector3.UP * 0.8)
	await told("ceu")
	check(Weather.storm_forced == 1.0, "a visita chama a tempestade e ela vem para todos")
	check(absf(_number("vagas") - world.sea.swell_time) < 1.0, "com as mesmas vagas (%.2f s de diferenca)" % (_number("vagas") - world.sea.swell_time))
	var same := 0
	var theirs: Array = JSON.parse_string(FileAccess.get_file_as_string(out + "/cardumes.txt"))
	for t: Array in theirs:
		for s: Dictionary in world.spots._all():
			if s.id == int(t[0]) and s.pos.distance_to(Vector2(t[1], t[2])) < 0.05 and s.kind == t[3] and s.rare == t[4]:
				same += 1
	check(theirs.size() >= 3 and same >= theirs.size() - 1, "os cardumes sao os mesmos (%d de %d)" % [same, theirs.size()])
	await told("briga")
	await wait(0.5)
	check(f._rod.state == Fishing.S.FIGHT and f._rod.hooked.w > 0.5 and f._rod.shade_id() == "atum", "vejo o amigo brigando com o atum dele")
	check(f._rod.hooked.w > 0.0 and world.sea.material.get_shader_parameter("hooked")[1].w > 0.5, "e o vulto na agua")
	var shoal: Dictionary = {}
	for s: Dictionary in world.spots._all():
		if s.id == f.shoal():
			shoal = s
	check(not shoal.is_empty() and shoal.by, "o cardume fica enquanto ele pesca")
	await photo("f_briga", world.boat.position + Vector3(4, 4, 4), f._rod._bob_at)
	var left: int = shoal.get("fish", 0)
	mark("viu")
	await told("pegou")
	await wait(0.3)
	check(shoal.get("fish", 0) == left - 1, "o peixe que ele tira sai do cardume de todos")
	mark("solta")
	await told("voltou")
	await wait(0.6)
	f = Net.friends[id].node
	var gate: Vector3 = world.shore._pier * Vector3(0, 0, -6.0)
	var back: bool = f.look.global_position.distance_to(gate) < 1.5 if FileAccess.get_file_as_string(out + "/vaga.txt") == "livre" else f.ship.holds(f.look.global_position)
	check(f.here and back, "preso, ele volta para a entrada do pier (ou para o barco, com a vaga ocupada) sem sair do meu mundo (%s, %s, esperava %s; barco %s)" % [f.here, f.look.global_position, gate, f.ship.position])
	Net.order_sky(-1.0, -1.0)
	DayNight.advance(5.0)
	await told("hora")
	Net.leave("fim")
	check(not get_tree().paused and Net.friends.is_empty() and world.boat.rower == null, "fechar o mundo solta o amigo e o barco")
	await told("fim")
	var log := FileAccess.get_file_as_string(out + "/visita.txt")
	for line in log.split("\n"):
		if line.begins_with("OK") or line.begins_with("FALHOU") or "ERROR" in line and not ("leaked" in line or "resources still" in line or "ObjectDB" in line):
			print("   visita: " + line)
	check(FileAccess.get_file_as_string(out + "/fim.aviso") == "ok" and not "FALHOU" in log and not "SCRIPT ERROR" in log, "do lado da visita tudo certo")


func _visit() -> void:
	var story: GDScript = load("res://scripts/story/story.gd")
	Net.my_name = "Visita"
	story.step = "ben"
	Net.join("127.0.0.1")
	check(Net.mode == "" and Net.status == Net.LOCKED, "sem o barco nao da para entrar")
	story.step = "livre"
	Net.listen(true)
	check(await until(func() -> bool: return not Net.found.is_empty(), 5.0), "acha o mundo aberto na rede")
	Net.join("127.0.0.1")
	story.step = "ben"      # quem burlar a tela ainda e barrado pelo dono
	await until(func() -> bool: return Net.mode == "", 8.0)
	check(Net.status == Net.LOCKED, "o dono tambem confere (%s)" % Net.status)
	story.step = "livre"
	DayNight.day = 3
	DayNight.hour = 15.0
	var home: Vector3 = world.last_position
	var before: int = world.get_instance_id()
	Net.join("127.0.0.1")
	check(await until(func() -> bool: return Net.visiting() and is_instance_valid(Net.world) and Net.world.get_instance_id() != before, 30.0), "entra no mundo do amigo")
	world = Net.world
	player = world.player
	await wait(1.0)
	check(DayNight.day == 1 and absf(DayNight.hour - 10.0) < 1.0, "na hora dele (%s)" % DayNight.clock())
	check(world.ship.steering and Net.friends[1].name == "Dono", "chega no leme da propria traineira")
	check(world.ship.fits(Vector2(world.ship.position.x, world.ship.position.z), world.ship.rotation.y), "em agua livre")
	await told("tapou")
	Net._landing = 3.0
	await wait(2.0)
	hold("cima")
	await wait(3.5)
	Refit.done = {"casco": true, "quarto": true}      # consertou e pintou: o dono ve
	Refit.look = Refit.with("cabine", "menta")
	Refit.look.conjunto = "coral"
	Refit.look.estampa = "rali"
	Furniture.stored = {}
	Furniture.placed.append({"id": "cadeira", "pos": Vector2(0.4, -1.2), "yaw": 0.5, "deck": true})
	mark("navegou")
	await told("carona")
	await wait(1.5)
	mark("levou")
	hold("cima", false)
	world.skipper.leave_helm()
	await told("terra")
	await put(Vector3(3.5, world.height(3.5, 8.0) + 0.05, 8.0))
	var f: Friend = Net.friends[1].node
	check(f.here and f.look.global_position.distance_to(player.global_position) < 2.5, "ve o dono do mundo ao lado")
	mark("chegou")
	await told("corre")
	hold("cima")
	await wait(1.2)
	hold("cima", false)
	var t: Transform3D = world.houses.at["marina"]
	await put(t * Vector3(0, 0.1, -0.9))
	await press("acenar")
	check(await until(func() -> bool: return world.houses.inside == "marina", 4.0), "entra numa casa")
	mark("casa")
	await told("sai")
	await until(func() -> bool: return not world.houses.moving, 3.0)
	await press("acenar")
	await until(func() -> bool: return world.houses.inside == "" and not world.houses.moving, 4.0)
	await put(world.boat.side_point(world._boarding_side()) + Vector3.UP * 0.1)
	await press("barco")
	check(await until(func() -> bool: return player.boat != null and not player.busy, 12.0), "senta no barco a remo")
	hold("cima")
	await wait(1.0)
	mark("remando")
	await told("vara")
	hold("cima", false)
	await wait(1.0)
	await key(KEY_Q)
	check(await until(func() -> bool: return world.fishing.state == Fishing.S.READY, 5.0), "pega a vara")
	mark("pescando")
	Net.order_sky(-1.0, 1.0)
	check(await until(func() -> bool: return Weather.storm_forced == 1.0, 3.0), "a tempestade pedida volta do dono")
	check(await until(func() -> bool: return world.spots._known.size() >= 3, 8.0), "ouve os cardumes do dono")
	_write("cardumes", JSON.stringify(world.spots._known.values().map(func(s: Dictionary) -> Array: return [s.id, s.pos.x, s.pos.y, s.kind, s.rare])))
	_write("vagas", str(world.sea.swell_time))
	mark("ceu")
	var fishing: Fishing = world.fishing
	fishing._spot = world.spots._known.values()[0]
	fishing._spot.held = true
	fishing._catch = fishing._choose("atum")
	fishing._thrown = true
	fishing._bob_at = world.boat.position + Vector3(5, 0, 0)
	fishing._enter(Fishing.S.FIGHT)
	mark("briga")
	await told("viu")
	check(fishing.state == Fishing.S.FIGHT, "ainda na briga")
	fishing._enter(Fishing.S.LAND)
	mark("pegou")
	await told("solta")
	var was: int = world.get_instance_id()
	var dock: Dictionary = world.skipper.berth
	var clear: bool = world.ship.fits(dock.pos, dock.yaw)
	print("a vaga esta livre: %s; barco a remo a %.1f m dela" % [clear, world._boat_gap(dock.pos)])
	_write("vaga", "livre" if clear else "ocupada")
	world.unstuck()
	check(await until(func() -> bool: return is_instance_valid(Net.world) and Net.world.get_instance_id() != was, 30.0) and Net.visiting(), "estou preso: volta sem sair do mundo do amigo")
	world = Net.world
	player = world.player
	await wait(1.0)
	mark("voltou")
	check(await until(func() -> bool: return DayNight.hour > 14.9, 8.0), "a hora pula junto com a dele (%s)" % DayNight.clock())
	mark("hora")
	var there: int = world.get_instance_id()
	check(await until(func() -> bool: return Net.mode == "" and is_instance_valid(Net.world) and Net.world.get_instance_id() != there, 30.0), "o mundo fecha e a visita volta para casa")
	await wait(0.5)
	check(DayNight.day == 3 and absf(DayNight.hour - 15.0) < 1.0, "no dia e na hora em que estava (%s)" % DayNight.clock())
	check(Net.world.player.global_position.distance_to(home) < 1.5 and not Net.world.on_ship, "e no mesmo lugar")
	mark("fim")
