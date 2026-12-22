extends "res://tests/test.gd"
## A semana dos moradores: vendas abertas no horario, folgas, noite em casa, todos chegam aonde vao e ninguem anda dentro de parede.

var crowd


func run() -> void:
	crowd = world.villagers
	check(await until(func() -> bool: return crowd.ready_to_walk, 10.0), "a grade de caminhos fica pronta")
	check(crowd.all.size() == 20, "os 20 moradores estao na ilha")
	if args.has("fotos"):
		await _photos()
		return
	if not args.has("sentar"):      # moradores/rotina e moradores/sentar: cada metade sozinha, para rodar as duas ao mesmo tempo
		await _shops()
		await _nights()
		_ways()
		await _day()
		await _greet()
	if not args.has("rotina"):
		await _tavern()
		await _sit()


func _at(day: int, hour: float) -> void:
	DayNight.day = day
	DayNight.hour = hour
	await wait(0.1)


func _shops() -> void:
	await _at(0, 9.5)
	check(world.clock._day == 0, "o relogio mostra segunda")
	check(world.market.fishmonger.on and not world.market.fishmonger.visible and world.shipyard.carpenter.visible, "segunda de manha Lorraine e Ben trabalham")
	check(not crowd.all["Lorraine Pike"].visible, "nao ha duas Lorraines")
	check(crowd.all["Otto Brandt"].visible and crowd.all["Otto Brandt"]._act == "martelar", "Otto na forja")
	check(not Routines.open("Jo Marsh", 0, 15.0) and Routines.open("Jo Marsh", 1, 15.0), "a taverna fecha na segunda")
	await _at(6, 9.5)
	check(not world.market.fishmonger.on and not world.shipyard.carpenter.visible, "domingo ninguem trabalha")
	await _at(2, 9.5)
	check(crowd.all["Gaspard Vane"].visible, "Gaspard vem na quarta")
	await _at(3, 9.5)
	check(not crowd.all["Gaspard Vane"].visible, "e nao vem na quinta")
	for name: String in Routines.SHOPS:
		var days := 0
		for d in 7:
			days += int(Routines.open(name, d, 14.0) or Routines.open(name, d, 10.0))
		check(days >= 2 and days <= 6, "%s abre %d dias por semana" % [name, days])


func _nights() -> void:
	var late := []
	for name: String in Routines.ALL:
		var who: Dictionary = Routines.ALL[name]
		if who.mora != "" and who.dorme > Houses.BEDTIME[who.mora] + 0.35:
			late.append(name)
	check(late.is_empty(), "ninguem fica de pe com a casa apagada %s" % [late])
	await _at(4, 4.0)
	var out := []
	for name: String in crowd.all:
		if crowd.all[name].visible or crowd.all[name].walking:
			out.append(name)
	check(out.is_empty(), "as 4h todos dormem %s" % [out])


## Todos os caminhos da semana, conferidos no chao: fora das portas e varandas ninguem atravessa nada.
func _ways() -> void:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ask := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.18
	cap.height = 0.9
	ask.shape = cap
	ask.collision_mask = 1
	ask.exclude = [player.get_rid()]
	var seen := {}
	var bad := {}
	var slow := []
	var count := 0
	var total := 0
	var road := 0
	for name: String in Routines.ALL:
		for d in 7:
			var before := "cama" if Routines.ALL[name].mora != "" else "barco_dele"
			var plan: Array = Routines.ALL[name][Routines.ALL[name].dias[d]]
			for i in plan.size():
				var key := "%s %s %s" % [name, before, plan[i][1]]
				if not seen.has(key):
					seen[key] = true
					var a: Dictionary = crowd.spot(name, before, false)
					var b: Dictionary = crowd.spot(name, plan[i][1], false)
					var legs: Array = crowd.route(a, b, name)
					var way: PackedVector3Array = crowd.way(a, b, Routines.ALL[name].get("livre", false))
					count += 1
					var hours: float = crowd.distance(legs) / crowd.all[name].pace / DayNight.HOUR
					var stay: float = (plan[i + 1][0] if i + 1 < plan.size() else Routines.ALL[name].dorme) - plan[i][0]
					if hours > stay - 0.2:
						slow.append("%s: %.1f h" % [key, hours])
					for p in way:
						if not Routines.ALL[name].get("livre", false) and p.distance_to(way[0]) > 4.0 and p.distance_to(way[-1]) > 4.0:
							total += 1
							road += int(crowd.on_road(p.x, p.z) > 0.35)
						if (a.door != "" and p.distance_to(a.stem[0]) < 1.4) or (b.door != "" and p.distance_to(b.stem[0]) < 1.4):
							continue
						ask.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.85, 0))
						if not space.intersect_shape(ask, 1).is_empty():
							bad.get_or_add(Vector2(snappedf(p.x, 1.0), snappedf(p.z, 1.0)), key)
				before = plan[i][1]
	check(crowd.lost.is_empty(), "%d caminhos, todos chegam %s" % [count, crowd.lost])
	check(bad.is_empty(), "nenhum caminho atravessa parede, cerca ou movel %s" % [bad])
	check(road > total * 0.85, "quem nao corta caminho segue as ruas (%d%%)" % (100 * road / total))
	check(slow.is_empty(), "da tempo de ir e ficar %s" % [slow])


## Uma manha de verdade, sem pular a hora: saem de casa e chegam ao trabalho andando.
func _day() -> void:
	await _at(0, 7.2)
	var ben: Villager = crowd.all["Ben Hale"]
	check(not ben.visible, "antes da hora Ben esta em casa")
	var steps := [0.0, ben.position]
	await wait(1.0)
	var walked := await until(func() -> bool:
		steps[0] = maxf(steps[0], ben.position.distance_to(steps[1]) if ben.walking and ben.visible else 0.0)
		steps[1] = ben.position
		return world.shipyard.carpenter.visible, 75.0)
	check(walked, "Ben sai de casa e chega ao estaleiro andando")
	check(crowd.all["Otto Brandt"]._act == "martelar" or crowd.all["Otto Brandt"].walking, "Otto abre a forja")
	DayNight.hour = 16.95
	await wait(0.2)
	check(world.shipyard.carpenter.visible, "as 17h Ben ainda trabalha")
	check(await until(func() -> bool: return not world.shipyard.carpenter.visible and ben.visible and ben.walking, 40.0), "e depois vai embora a pe")


func _greet() -> void:
	await _at(6, 12.0)
	var v: Villager = crowd.all["Father Ignatius"]
	check(v.visible and not v.walking, "domingo o padre fica na praca")
	await put(v.position + Vector3(-0.9, 0.1, 0.9))
	var yaw: float = v.look.rotation.y
	await wait(1.5)
	check(absf(angle_difference(yaw, v.look.rotation.y)) < 0.05 and str(v.look.anim.current_animation) != "acenar", "ninguem se vira nem acena para o jogador")
	await _at(1, 9.6)
	var shop: Transform3D = world.houses._rooms["lorraine"].global_transform
	await world.houses._travel(shop * Vector3(0, 0.05, -0.8), shop.basis * Vector3.FORWARD, "lorraine")
	await wait(0.2)
	var fm = world.market.fishmonger
	var q: Vector3 = shop.affine_inverse() * fm.look.global_position
	check(fm.visible and q.distance_to(Vector3(-2.19, 0, -2.54)) < 0.1, "Lorraine atende atras do balcao, dentro da loja %s" % q)


## Quem chega a taverna entra pela porta e anda ate a mesa; no balcao so a Marina.
func _tavern() -> void:
	await _at(1, 18.4)
	var t: Transform3D = world.houses._rooms["jo"].global_transform
	await world.houses._travel(t * Vector3(2.0, 0.05, -5.0), t.basis * Vector3.BACK, "jo")
	var ben: Villager = crowd.all["Ben Hale"]
	check(await until(func() -> bool: return ben.visible and ben.walking, 70.0), "Ben entra pela porta da taverna")
	check(ben.position.distance_to(t * Vector3(0, 0, -0.1)) < 0.5, "e aparece junto dela, nao na mesa")
	check(await until(func() -> bool: return not ben.walking and ben.sitting >= 1.0, 15.0), "anda ate a mesa e senta")
	await _at(1, 20.0)
	await wait(0.3)
	var at_bar := []
	for name: String in crowd.all:
		var v: Villager = crowd.all[name]
		if v.visible and (t.affine_inverse() * v.position).distance_to(Vector3(1.56, 0.4, -2.4)) < 1.2:
			at_bar.append(name)
	check(at_bar == ["Marina Cole"], "no balcao so a Marina %s" % [at_bar])
	await _at(0, 20.0)
	await wait(0.2)
	check(crowd.all.values().all(func(v: Villager) -> bool: return not v.visible or v.id == "Jo Marsh"), "na segunda, folga da Jo, ninguem vai a taverna")
	await world.houses._travel(Vector3(0, world.height(0, 4) + 0.1, 4), Vector3.BACK, "")


func _sit() -> void:
	await _at(6, 5.5)
	var shot := false
	var seat: Dictionary = Seats.of(world, "praca")[2]
	await put(seat.top + Vector3(sin(seat.yaw), 0, cos(seat.yaw)) * 0.8)
	check(world.hint.text == "E  sentar", "perto do banco da para sentar (%s)" % world.hint.text)
	await press("acenar")
	var jump := 0.0
	var turned := false
	var last: Vector3 = player.position
	for i in 260:
		await get_tree().physics_frame
		jump = maxf(jump, player.position.distance_to(last))
		last = player.position
		if world.sitting._sit.phase == SitDown.P.DOWN and not turned:
			turned = absf(angle_difference(player.look.rotation.y, seat.yaw)) < 0.2
		if world.sitting._sit.phase == SitDown.P.DOWN and world.sitting._sit._k > 0.5 and not shot:
			shot = true
			await photo("sentando", player.position + Basis(Vector3.UP, seat.yaw) * Vector3(2.6, 0.7, 0.6), player.position + Vector3.UP * 0.6)
			last = player.position
		if world.sitting._sit.phase == SitDown.P.SEATED:
			break
	check(jump < 0.08, "anda ate o banco sem saltar (%.2f m num quadro)" % jump)
	check(turned, "so desce depois de virar de costas para o banco")
	check(player.seated and Vector2(player.position.x - seat.top.x, player.position.z - seat.top.z).length() < 0.05, "E senta no banco")
	check(not crowd.seat_free("praca", 2), "o lugar fica ocupado para os moradores")
	await photo("sentado", player.position + Vector3(2.0, 1.6, -2.2), player.position + Vector3.UP * 0.6)
	hold("baixo")
	await until(func() -> bool: return not player.seated, 3.0)
	hold("baixo", false)
	check(not player.seated and not player.busy and crowd.seat_free("praca", 2), "andar levanta")


func _photos() -> void:
	for f: Array in [["seg_forja", 0, 10.0, "Otto Brandt"], ["seg_defumador", 1, 10.0, "Tess Smokewell"], ["seg_salinas", 0, 10.0, "Bea Salter"],
			["seg_pesca", 0, 8.0, "Grandpa Jonah"], ["seg_costura", 0, 10.6, "Clara Barlow"], ["seg_banco", 0, 12.3, "Grandpa Jonah"], ["qua_tenda", 2, 10.0, "Gaspard Vane"],
			["seg_pier", 0, 10.0, "Ross Barlow"], ["seg_andando", 0, 8.1, "Jake Fenwick"], ["dom_praca", 6, 12.2, "Father Ignatius"], ["seg_varrer", 0, 8.0, "Father Ignatius"]]:
		if args.size() > 1 and not f[0] in args:
			continue
		await _at(f[1], f[2])
		await wait(1.2)
		var v: Villager = crowd.all[f[3]]
		var b := Basis(Vector3.UP, v.look.rotation.y)
		var at := v.position + Vector3.UP * 0.75
		await photo(f[0], at + b * (Vector3(-2.2, 1.4, -1.6) if f[0] == "seg_defumador" else Vector3(1.9, 1.0, 2.6)), at, 42.0)
	for f: Array in [["missa", 6, 10.4, "ignatius", Vector3(2.6, 2.6, -5.2), Vector3(-0.4, 0.5, -1.6)], ["peixaria", 1, 11.0, "lorraine", Vector3(1.3, 1.9, -1.2), Vector3(-1.9, 0.75, -2.4)], ["peixaria_2", 0, 9.0, "lorraine", Vector3(-0.1, 1.5, -2.6), Vector3(-2.0, 0.85, -2.5)],
			["taverna", 1, 20.0, "jo", Vector3(3.2, 3.6, -0.3), Vector3(-0.6, 0.4, -2.6)], ["balcao", 1, 20.0, "jo", Vector3(3.3, 1.9, -0.5), Vector3(1.8, 0.6, -2.2)],
			["casa_barlow", 0, 19.0, "barlow", Vector3(3.0, 2.5, -0.6), Vector3(-0.8, 0.5, -3.4)]]:
		if args.size() > 1 and not f[0] in args:
			continue
		await _at(f[1], f[2])
		var at: Transform3D = world.houses._rooms[f[3]].global_transform
		await world.houses._travel(at * Vector3(0, 0.05, -0.8), at.basis * Vector3.FORWARD, f[3])
		await wait(0.6)
		await photo(f[0], at * f[4], at * f[5], 62.0)
	check(true, "fotos dos moradores")
