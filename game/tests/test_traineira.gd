extends "res://tests/test.gd"
## A traineira do jogador: embarcar pela prancha, dirigir, largar o leme no mar, dormir no quarto, atracar e voltar ao pier.


func run() -> void:
	var s: Trawler = world.ship
	var k: Skipper = world.skipper
	var pier: Vector3 = world.shore._pier * Vector3(0.0, 0.6, 9.2)
	var gate := Vector3(0.7, Trawler.DECK, -1.75)
	await put(pier)
	await photo("a_pier")
	check(await walk(s.to_global(Vector3(2.2, 0.6, -1.75))) and await walk(s.to_global(gate)), "subiu a bordo pela prancha")
	check(s.aboard(player.global_position), "esta no conves (y %.2f)" % (s.to_local(player.global_position).y - Trawler.DECK))
	await photo("b_conves")
	await walk(s.to_global(Vector3(-0.39, 0, -0.5)))
	check(await walk(s.to_global(Vector3(-0.39, 0, 0.8))), "entrou na cabine")
	await wait(0.6)
	check(world.hint.text.begins_with("F  pegar o leme"), "dica do leme: " + world.hint.text)
	await photo("c_cabine")
	await press("barco")
	await wait(0.6)
	check(s.steering and not s.moored, "pegou o leme")
	check(k._grip.reach_error < 0.02, "as maos alcancam o leme (faltou %.3f m)" % k._grip.reach_error)
	await photo("d_leme", s.to_global(Vector3(-0.6, 2.1, 0.3)), s.to_global(Vector3(0.05, 1.2, 1.8)), 60.0)
	await photo("d_leme_2", s.to_global(Vector3(0.62, 1.75, 2.2)), s.to_global(Vector3(0, 1.2, 1.85)), 75.0)
	for v: Array in [["n_ponta", Vector3(3.4, 3.2, 5.4)], ["p_popa", Vector3(2.6, 1.3, -6.4)], ["p_popa_baixo", Vector3(2.2, -0.35, -4.9)], ["n_frente", Vector3(0.0, 4.2, 7.0)], ["n_ponta_lado", Vector3(5.6, 1.9, 1.6)], ["n_ponta_cima", Vector3(0.1, 7.5, 2.6)]]:
		await photo(v[0], s.global_transform * (v[1] as Vector3), s.global_transform * (Vector3(0, -0.2, -3.0) if str(v[0]).begins_with("p") else Vector3(0, 1.2, 1.5)), 48.0)
	var from := s.position
	hold("cima")
	await wait(7.0)
	check(s.position.distance_to(from) > 10.0, "navegou %.1f m" % s.position.distance_to(from))
	await photo("e_reto")
	var yaw := s.rotation.y
	hold("direita")
	await wait(3.0)
	check(angle_difference(yaw, s.rotation.y) < -0.8, "virou para a direita")
	var blade: Vector3 = s.global_basis.inverse() * -(s.pieces("guia")[0] as Node3D).global_basis.z
	check(s._churn > 10.0 and blade.x < -0.3, "a helice gira (%.0f rad/s) e a pa do leme vira para a direita (%.2f)" % [s._churn, blade.x])
	await photo("p_leme_virado", s.to_global(Vector3(2.0, 0.9, -5.6)), s.to_global(Vector3(0, -0.1, -3.2)), 40.0)
	await photo("e_mar")
	hold("direita", false)
	hold("cima", false)
	await wait(2.0)
	check(s.gear == 2 and s.speed > Trawler.SPEED * 0.9, "sem segurar nada, segue a toda (%.1f m/s)" % s.speed)
	await photo("e_toda")
	await photo("e_proa", s.to_global(Vector3(4.5, 2.2, 6.0)), s.to_global(Vector3(0, 0.6, 0.8)), 50.0)
	await key(KEY_M)
	await wait(1.0)
	check(world.chart.open and s.speed > Trawler.SPEED * 0.9, "com o mapa aberto o barco continua")
	await photo("e_mapa")
	await key(KEY_M)
	await wait(0.8)
	check(not world.chart.visible and world._screen.visible and player.look.visible, "e fecha")
	await press("baixo")
	check(s.gear == 1, "um toque em S: devagar")
	hold("baixo")
	await wait(1.5)
	check(s.gear == 0, "segurando S para, sem engatar a re")
	hold("baixo", false)
	await wait(6.0)
	check(absf(s.speed) < 0.05, "parou")
	await press("baixo")
	await wait(2.0)
	check(s.gear == -1 and s.speed < -0.5 and s._churn < -3.0, "outro toque: re, e a helice gira ao contrario")
	await press("cima")
	await wait(3.0)
	check(s.gear == 0 and absf(s.speed) < 0.05, "e W volta para o parado")
	check(world.hint.text == "F  largar o leme", "longe do pier so larga o leme")
	await press("barco")
	await wait(0.3)
	check(not player.busy, "largou o leme")
	await _bed(s, k)
	await walk(s.to_global(Vector3(-0.39, 0, -0.5)))
	check(await walk(s.to_global(Vector3(0.2, 0, -1.8))), "anda no conves no mar")
	await wait(3.0)
	check(s.aboard(player.global_position), "o barco leva o jogador junto")
	await photo("h_ancorado")
	var there := s.to_global(Vector3(2.4, 0, -1.75))
	await walk(there, Callable(), 2.0)
	check(s.aboard(player.global_position), "no mar o portalo fica fechado")
	await walk(s.to_global(Vector3(-0.3, 0, -1.7)))
	await walk(s.to_global(Vector3(-0.39, 0, 0.8)))
	await press("barco")
	# de volta ao pier, de um rumo e do outro: encosta com o costado que ja esta virado para ele
	for way: float in [-1.0, 1.0]:
		var who := "proa a oeste" if way < 0.0 else "proa a leste"
		s.position = Vector3(k.berth.pos.x + 2.5, s.position.y, k.berth.pos.y + 9.0)
		s.rotation.y = way * 1.2
		hold("cima")
		await wait(1.5)
		check(world.hint.text == "F  atracar no píer     E  largar o leme", "%s, a dica aparece andando: %s" % [who, world.hint.text])
		hold("cima", false)
		if way < 0.0:
			await press("acenar")
			check(not s.steering and not s.moored and not player.busy, "E larga o leme perto do pier")
			await press("barco")
			await wait(0.5)
		var before := s.rotation.y
		await press("barco")
		check(await until(func() -> bool: return s.moored and not player.busy and world.houses.fade.color.a < 0.05, 1.5), who + ": atracou na hora")
		check(absf(angle_difference(before, s.rotation.y)) < PI * 0.5, who + ": sem dar meia-volta")
		var side: float = s.tied.side
		check(side == way, who + ": prancha do lado do pier")
		await photo("h_pier_%d" % way)
		await photo("h_pier_alto_%d" % way, pier + Vector3(5, 7, 9), pier + Vector3(0, 0, 2), 50.0)
		await walk(s.to_global(Vector3(-0.39, 0, -0.5)))
		await walk(s.to_global(Vector3(side * 0.7, Trawler.DECK, -1.75)))
		await walk(s.to_global(Vector3(side * 2.2, 0.6, -1.75)))
		check(await walk(pier), who + ": desceu no pier")
		if way < 0.0:
			await walk(s.to_global(Vector3(side * 2.2, 0.6, -1.75)))
			await walk(s.to_global(Vector3(side * 0.7, Trawler.DECK, -1.75)))
			await walk(s.to_global(Vector3(-0.39, 0, -0.5)))
			check(await walk(s.to_global(Vector3(-0.39, 0, 0.8))), who + ": subiu de volta")
			await press("barco")
			await wait(0.5)
	# o barco a remo nao atravessa o casco
	check(world._ship_hit(k.berth.pos, 0.0) > 0.0 and world._ship_hit(k.berth.pos + Vector2(0, 5), 0.0) == 0.0, "o casco barra o barco a remo")
	await _beach(s, k)
	# nem ela a areia
	check(not s.fits(Vector2(world.shore._pier.origin.x + 8.0, world.shore._pier.origin.z), 0.0), "nao entra no raso")


func _bed(s: Trawler, k: Skipper) -> void:
	await walk(s.to_global(Vector3(-0.2, 0, 0.85)))
	check(world.hint.text.ends_with("E  descer"), "dica do alcapao: " + world.hint.text)
	await press("acenar")
	check(await until(func() -> bool: return k.below() and not k._busy, 5.0), "desceu para o quarto")
	await photo("f_quarto")
	var at: Vector3 = Skipper.ROOM_AT
	await photo("f_quarto_2", at + Vector3(1.2, 2.6, 0.6), at + Vector3(-0.4, 0.4, -2.0), 65.0)
	await photo("f_quarto_3", at + Vector3(-1.0, 2.4, 0.4), at + Vector3(0.9, 0.6, -2.4), 65.0)
	DayNight.hour = 22.0
	var day := DayNight.day
	check(await walk(at + Skipper.BED + Vector3(0.05, 0, 0)), "chega ao lado da cama")
	await wait(0.2)
	check(world.hint.text == "E  dormir", "dica de dormir: " + world.hint.text)
	await press("acenar")
	check(await until(func() -> bool: return not k._busy, 6.0), "acordou")
	check(DayNight.day == day + 1 and absf(DayNight.hour - 7.0) < 0.2, "de manha: " + DayNight.clock())
	await walk(at + Skipper.LADDER)
	check(world.hint.text == "E  subir", "dica de subir")
	await press("acenar")
	check(await until(func() -> bool: return world.houses.inside == "" and not k._busy, 5.0), "subiu")
	check(s.in_cabin(player.global_position), "de volta na cabine")
	await photo("g_cabine")


## Em varias praias em volta da ilha, chegando de proa: encosta de lado, poe a prancha e da para descer e voltar.
func _beach(s: Trawler, k: Skipper) -> void:
	var done := 0
	for deg: float in [20.0, 60.0, 125.0, 155.0, 200.0, 250.0, 300.0, 340.0]:
		var dir := Vector2.from_angle(deg_to_rad(deg))
		var r := 30.0
		while world.terrain.shore(dir.x * r, dir.y * r) > -7.0:
			r += 0.5
		s.position = Vector3(dir.x * r, 0, dir.y * r)
		s.rotation.y = atan2(-dir.x, -dir.y)
		var t := Time.get_ticks_usec()
		var spot: Dictionary = k._find_spot()
		print("   praia %d (%.1f ms): %s" % [deg, (Time.get_ticks_usec() - t) * 0.001, "sem lugar" if spot.is_empty() else "prancha de %.1f m" % (Vector2(spot.plank.end.x, spot.plank.end.z).distance_to(spot.pos) - 1.4)])
		if spot.is_empty():
			continue
		done += 1
		if done > 1:
			continue
		s.moor({})
		await put(s.to_global(Trawler.HELM + Vector3.UP * 0.05))
		await press("barco")
		await wait(0.8)
		check(world.hint.text.begins_with("F  atracar na praia"), "dica de atracar na praia: " + world.hint.text)
		await press("barco")
		check(await until(func() -> bool: return s.moored and not player.busy, 8.0), "atracou na praia")
		await wait(0.8)
		await photo("i_praia")
		await walk(s.to_global(Vector3(-0.39, 0, -0.5)))
		var side := signf(s.to_local(spot.plank.end).x)
		await walk(s.to_global(Vector3(side * 0.7, 0, -1.75)))
		check(await walk(spot.plank.end) and not s.aboard(player.global_position), "desceu na praia pela prancha")
		await photo("j_desceu")
		check(await walk(s.to_global(Vector3(side * 0.7, 0, -1.75))) and s.aboard(player.global_position), "subiu de volta")
	check(done >= 6, "da para atracar em %d de 8 praias" % done)
