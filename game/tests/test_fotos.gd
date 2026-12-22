extends "res://tests/test.gd"
## Fotos de um lugar: tools/dev.py foto casas/cecily, farol, estaleiro, mercado, pier, ilha. Com hora=21.5 a foto e nessa hora. Com "x,y,z>x,y,z[>fov]" as fotos
## saem desses pontos (no espaco do lugar) em vez dos angulos de sempre.

const OUTSIDE := [["a_frente", Vector3(-4.5, 3.6, 7.5), Vector3(0, 1.0, -1)], ["b_esquerda", Vector3(-8.5, 2.8, -2.0), Vector3(-1.5, 1.6, -2.8)],
	["c_direita", Vector3(8.5, 2.8, -2.0), Vector3(1.5, 1.6, -2.8)], ["d_fundo", Vector3(4.0, 4.5, -14.0), Vector3(0, 1.4, -4)],
	["e_porta", Vector3(0.9, 1.7, 1.4), Vector3(-0.1, 1.0, -1.6)], ["f_cima", Vector3(5.5, 9.0, 5.5), Vector3(0, 0, -2)]]
const INSIDE := [["g_sala", Vector3(6.5, 7.5, -3.0), Vector3(0, 0.6, -3.0)], ["h_sala", Vector3(1.6, 2.6, -0.8), Vector3(-1.4, 1.0, -4.8)]]


func run() -> void:
	var places := {"farol": world.lighthouse.at, "estaleiro": world.shipyard.at, "pier": world.shore._pier, "ponte": world.shore.bridge.at,
		"carpinteiro": world.shipyard.carpenter.look.global_transform}
	for id: String in world.mail.at:
		places["correio/" + id] = world.mail.at[id]
	var where := args[0]
	if where == "personagem":
		await _hero()
		return
	var name := where.trim_prefix("casas/")
	var views: Array = OUTSIDE
	var t := Transform3D.IDENTITY
	if where.begins_with("casas/"):
		t = world.houses.at[name.get_slice("/", 0)]
	elif where == "mercado":
		t = world.market.get("at") if world.market.get("at") else Transform3D(Basis.IDENTITY, world.market.get_child(0).global_position)
	elif places.has(where):
		t = places[where]
	elif where == "traineira":   # ferrugem=0 mostra o barco consertado
		t = world.ship.global_transform
		for a in args:
			if a.begins_with("ferrugem="):
				world.ship.rust = float(a.trim_prefix("ferrugem="))
				world.ship.refresh()
		views = [["a_lado", Vector3(-9.5, 3.6, 3.5), Vector3(0, 1.1, 0)], ["b_proa", Vector3(-5.5, 3.2, 9.0), Vector3(0, 1.1, 0)],
			["c_popa", Vector3(-5.5, 4.2, -8.0), Vector3(0, 0.9, -0.4)], ["d_cima", Vector3(-6.5, 9.0, -1.0), Vector3(0, 0.6, 0)]]
	elif where == "ilha":
		views = [["a_sul", Vector3(0, 26, 52), Vector3(0, 0, 8)], ["b_leste", Vector3(50, 24, 6), Vector3(4, 0, 0)],
			["c_oeste", Vector3(-50, 24, 6), Vector3(-4, 0, 0)], ["d_cima", Vector3(0, 95, 0.1), Vector3.ZERO]]
	else:
		check(false, "lugar desconhecido: " + where)
		return
	if where == "farol":
		views = views.map(func(v: Array) -> Array: return [v[0], v[1] * 2.2, v[2] + Vector3(0, 4.5, 0)])
	var custom := []
	for a in args.slice(1):
		if a.begins_with("hora="):
			DayNight.hour = float(a.trim_prefix("hora="))
			continue
		if not a.contains(">"):
			continue
		var p := a.split(">")
		custom.append(["p%d" % custom.size(), _point(p[0]), _point(p[1]), float(p[2]) if p.size() > 2 else 45.0])
	var room := name.get_slice("/", 1) if where.begins_with("casas/") and name.contains("/") else ""
	if room == "" and custom.is_empty():
		for v: Array in views:
			await photo(v[0], t * v[1], t * v[2])
	elif room == "":
		for v: Array in custom:
			await photo(v[0], t * v[1], t * v[2], v[3])
	if where.begins_with("casas/") and (room != "" or custom.is_empty()):
		var id := name.get_slice("/", 0)
		for r: String in [id, id + world.houses.UPSTAIRS]:
			if world.houses._rooms.has(r) and (room == "" or (room == "sotao") == r.ends_with(world.houses.UPSTAIRS)):
				var at: Transform3D = world.houses._rooms[r].global_transform
				await world.houses._travel(at * Vector3(0, 0.05, -0.8), at.basis * Vector3.FORWARD, r)
				for v: Array in (custom if not custom.is_empty() else INSIDE):
					await photo(v[0] + ("_sotao" if r != id else ""), at * v[1], at * v[2], v[3] if v.size() > 3 else 60.0 if v[0] == "h_sala" else 45.0)
	check(true, "fotos de " + where)


## O personagem de frente, de lado e de costas, num canto aberto da praia.
func _hero() -> void:
	await put(Vector3(0, world.height(0, 27) + 0.05, 27))
	await wait(0.4)
	var look: ModularCharacter = world.player.look
	var t := Transform3D(look.global_basis.orthonormalized(), look.global_position)
	for v: Array in [["a_frente", Vector3(0, 1.0, 3.4)], ["b_lado", Vector3(2.4, 1.2, 2.4)], ["c_costas", Vector3(-1.4, 1.2, -3.1)]]:
		await photo(v[0], t * v[1], t * Vector3(0, 0.72, 0), 28.0)
	# cada visual pronto numa animacao, para ver se a pele fura a roupa
	var looks: Dictionary = load("res://scripts/character/presets.gd").ALL
	var clips := ["andar", "correr", "acenar", "maos_na_cintura", "sentado", "pescar_fisgar"]
	world.player.set_physics_process(false)
	world.player.set_process(false)
	var i := 0
	if args.has("roupas"):   # misturas que mais apertam: alca, cinto e gola por cima de outra peca
		looks = looks.duplicate()
		looks["Mistura 1"] = _mix("Campo", {"cintura": "cinto", "costas": "mochila", "pes": "tenis"})
		looks["Mistura 2"] = _mix("Vovó", {"baixo": "macacao", "costas": "mochila", "pes": "sandalias"})
		looks["Mistura 3"] = _mix("Estudante", {"baixo": "macacao", "pes": "botas"})
		looks["Mistura 4"] = _mix("Mecânica", {"cima": "explorador", "costas": "mochila", "baixo": "bermuda", "pes": "sandalias"})
	if args.has("moradores"):
		looks = Residents.ALL
	for name: String in looks:
		look.apply_config(looks[name])
		look.play(clips[i % clips.size()], 1.0, 0.0)
		await wait(0.23)
		look.anim.pause()
		if args.has("moradores"):
			if " so=" in " " + " ".join(args) and not args.has("so=%s" % name.get_slice(" ", 0)):
				i += 1
				continue
			look.play("parado", 1.0, 0.0)
			await wait(0.1)
			var up := Vector3(0, 1.28 * float(looks[name].shape.altura), 0)   # cabeca de perto: cabelo, orelha, barba e chapeu
			for v: Array in [["a", Vector3(0.9, 0.1, 1.5)], ["b", Vector3(1.75, 0.1, 0.0)], ["c", Vector3(-1.0, 0.2, -1.45)]]:
				await photo("m%02d_%s" % [i, v[0]], t * (up + v[1]), t * up, 27.0)
			await photo("m%02d" % i, t * Vector3(0.9, 1.0, 3.6), t * Vector3(0, 0.80, 0), 28.0)
			i += 1
			continue
		if args.has("roupas"):   # parado e de perto, para ver costuras e texturas
			look.play("parado", 1.0, 0.0)
			await wait(0.1)
			await photo("r%02d_a" % i, t * Vector3(0.9, 0.85, 2.3), t * Vector3(0, 0.55, 0), 27.0)
			await photo("r%02d_b" % i, t * Vector3(-0.9, 0.85, -2.3), t * Vector3(0, 0.55, 0), 27.0)
			await photo("r%02d_ombro" % i, t * Vector3(0.55, 1.25, 1.35), t * Vector3(0, 0.84, 0), 25.0)
			await photo("r%02d_ombro_2" % i, t * Vector3(-0.55, 1.3, -1.35), t * Vector3(0, 0.84, 0), 25.0)
			await photo("r%02d_pes" % i, t * Vector3(0.7, 0.65, 1.3), t * Vector3(0, 0.14, 0), 24.0)
			for clip: String in ["correr", "sentado", "acenar"]:
				look.play(clip, 1.0, 0.0)
				await wait(0.2)
				await photo("r%02d_%s" % [i, clip], t * Vector3(1.7, 1.0, 2.4), t * Vector3(0, 0.62, 0), 30.0)
			i += 1
			continue
		await photo("v%02d_a" % i, t * Vector3(1.7, 1.1, 2.6), t * Vector3(0, 0.68, 0), 30.0)
		await photo("v%02d_b" % i, t * Vector3(-1.7, 1.1, -2.6), t * Vector3(0, 0.68, 0), 30.0)
		i += 1
	check(true, "fotos do personagem")


func _mix(base: String, swap: Dictionary) -> Dictionary:
	var c: Dictionary = CharacterPresets.ALL[base].duplicate(true)
	for slot: String in swap: c.parts[slot] = {"id": swap[slot]}
	c.parts.erase("pescoco")
	return c


func _point(s: String) -> Vector3:
	var n := s.split(",")
	return Vector3(float(n[0]), float(n[1]), float(n[2]))
