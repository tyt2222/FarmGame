extends "res://tests/test.gd"
## Criar coisas: a aba da mochila (na mao), a mesa de trabalho do quarto velho e do reformado, a venda do Ben, a isca na pesca, o save.


func run() -> void:
	var b: Backpack = world.backpack
	var w: Crafting = b.crafting
	Refit.restore({})
	Furniture.restore({})
	Bag.restore({"ferramentas": ["vara", "gancho"]})
	await until(func() -> bool: return world.villagers.ready_to_walk, 10.0)
	for r: Dictionary in Crafting.ALL:
		check(Items.icons.has(r.id) and Crafting.title(r.id) != "" and r.needs.keys().all(func(id: String) -> bool: return Items.exists(id) and Items.icons.has(id)), "receita completa: " + str(r.id))
	# na mao, em terra
	await key(KEY_TAB)
	await _tap(b._tab_at(Backpack.CRAFT).get_center())
	check(b.open and w.visible and not w.near, "a aba Criar abre")
	check(b._tab_at(0).position.x > b._panel().position.x + 6.0 and b._tab_at(Backpack.TABS.size() - 1).end.x < b._panel().end.x - 6.0, "as abas cabem em cima da mochila")
	b.show_page(0)
	await wait(0.4)
	await photo("a_mochila")
	b.show_page(Backpack.CRAFT)
	await wait(0.4)
	await photo("a_vazia")
	await _make("isca")
	check(Bag.stuff("isca") == 0 and w._said.begins_with("Falta"), "sem material avisa: " + w._said)
	Bag.add("sardinha", 0.05)
	Bag.stow("madeira", 40)
	Bag.stow("pregos", 20)
	Bag.stow("corda", 3)
	await _make("isca")
	check(Bag.stuff("isca") == 3 and Bag.count("sardinha") == 0, "uma sardinha da tres iscas")
	await _make("caixote")
	check(Furniture.owned("caixote") == 1 and Bag.stuff("madeira") == 37 and Bag.stuff("pregos") == 18, "o caixote vai para os moveis do barco")
	check(w.list.size() == 3 and not w.list.any(func(r: Dictionary) -> bool: return r.get("bench", false)), "longe da mesa so aparece o que se faz na mao")
	w.craft(Crafting.ALL.filter(func(r: Dictionary) -> bool: return r.id == "cadeira")[0])
	check(Furniture.owned("cadeira") == 0 and Bag.stuff("madeira") == 37, "e a cadeira nao sai")
	await _make("bancada", false)
	await wait(0.4)
	await photo("b_na_mao")
	await key(KEY_TAB)
	# a mochila cheia nao perde material
	var kept: Array = Bag.slots.duplicate(true)
	Bag.slots = Bag._empty()
	for i in range(Bag.TOOLS, Bag.SLOTS):
		Bag.slots[i] = {"id": "madeira", "n": 1}
	Bag.slots[5] = {"id": "sardinha", "kgs": [0.05, 0.06]}
	check(not Crafting.make(Crafting.ALL[0]) and Bag.count("sardinha") == 2, "mochila cheia: nao gasta a sardinha")
	Bag.slots = kept
	# o quarto velho
	await _down()
	await photo("c_quarto_velho")
	await photo("c_mesa", Skipper.ROOM_AT + Vector3(0.9, 1.7, 0.0), Skipper.ROOM_AT + Vector3(-1.5, 0.6, -0.7), 50.0)
	await _to_bench()
	check(world.hint.text.contains("E  criar"), "perto da mesa: " + world.hint.text)
	await press("acenar")
	await wait(0.4)
	check(b.open and b.page == Backpack.CRAFT and w.near, "E abre a aba, com as receitas da mesa")
	await _make("cadeira")
	check(Furniture.owned("cadeira") == 1 and w._said.contains("reforma"), "faz a cadeira: " + w._said)
	check(w.list.size() == Crafting.ALL.size(), "e na mesa aparece tudo")
	await photo("d_na_mesa")
	# muitas receitas: a grade rola
	for i in 40:
		w.book = w.book + [{"id": Crafting.ALL[i % 7].id, "needs": {"madeira": 1}, "about": ""}]
	w._sort()
	await wait(0.2)
	await photo("d_muitas")
	for i in 30:
		await _tap(w.global_position + w.cell(w._top * Crafting.COLUMNS).get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	check(w._top == 6 and w._at_cell(w.cell(46).get_center()) == 46 and w._at_cell(w.cell(3).get_center()) == -1, "a roda do mouse vai ate a ultima fileira (%d)" % w._top)
	await photo("d_rolada")
	await _tap(w.global_position + w._bar().position + Vector2(4, 3))
	check(w._top == 0, "e a barra volta ao comeco")
	w.book = Crafting.ALL
	w._sort()
	await key(KEY_TAB)
	# depois da reforma ela continua, e e um movel como os outros
	Refit.done = {"casco": true, "quarto": true}
	world.skipper._furnish()
	var mine := Furniture.there(false).filter(func(p: Dictionary) -> bool: return p.id == "bancada")
	check(mine.size() == 1 and Furniture.fits(mine[0]) and Furniture.owned("bau") == 1, "a mesa e o bau continuam no quarto reformado")
	world.skipper._furnish()
	check(Furniture.owned("bancada") == 1, "e nao vem outra")
	await _down()
	await _to_bench()
	check(world.hint.text.contains("B  arrumar") and world.hint.text.contains("E  criar"), "e responde ao E: " + world.hint.text)
	await photo("e_quarto_novo")
	world.decorate.stow(mine[0])
	await wait(0.2)
	check(not w.near and Furniture.stored.bancada == 1, "guardada, nao serve")
	# no conves, com um caixote e um barril
	Furniture.keep("barril")
	Furniture.stored.bancada = 0
	var back := {"id": "bancada", "pos": Vector2(0.0, -9.0), "yaw": 0.0, "deck": true}
	back.pos = Furniture.inside(back)
	check(back.pos.y - 0.31 < -3.05, "encosta na popa (%.2f)" % (back.pos.y - 0.31))
	Furniture.placed.append(back)
	var side := {"id": "caixote", "pos": Vector2(9.0, -9.0), "yaw": 0.0, "deck": true}
	side.pos = Furniture.inside(side)
	side.pos = Furniture.inside(side)
	Furniture.placed.append(side)
	world.decorate.build()
	var ship: Trawler = world.ship
	DayNight.hour = 11.0
	await world.houses.travel(ship.to_global(Vector3(0, Trawler.DECK + 0.05, -1.2)), Vector3.LEFT, "")
	await wait(0.5)
	for eye: Array in [["f_popa", Vector3(0.6, 3.0, -0.9), Vector3(0, 0.6, -2.9)], ["f_cima", Vector3(0, 4.6, -2.4), Vector3(0, 0.5, -2.5)], ["f_fora", Vector3(2.4, 1.3, -5.0), Vector3(0.6, 0.4, -3.0)], ["f_quina", Vector3(-1.0, 1.9, -4.6), Vector3(-1.0, 0.4, -3.0)]]:
		await photo(eye[0], ship.to_global(eye[1]), ship.to_global(eye[2]), 50.0)
	var code := Furniture.tell_deck()
	check(code.size() == 8 and Furniture.GOODS[int(code[0])] == "bancada", "os amigos veem a mesa no conves")
	for id: String in ["caixote", "barril", "bancada"]:
		var node := Furniture.make(id, world.houses)
		world.add_child(node)
		var box := AABB()
		for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(node.global_transform.affine_inverse() * m.global_transform * m.get_aabb())
		check(absf(box.position.y) < 0.03 and box.size.y < Furniture.KINDS[id].tall + 0.08, "%s de pe no chao (%.2f a %.2f)" % [id, box.position.y, box.end.y])
		node.free()
	# save
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"f": Furniture.store(), "b": Bag.store()}))
	Furniture.restore({})
	Bag.restore({})
	Furniture.restore(saved.f)
	Bag.restore(saved.b)
	check(Furniture.owned("bancada") == 1 and Furniture.owned("caixote") == 2 and Furniture.given and Bag.stuff("isca") == 3 and Bag.stuff("corda") == 3, "tudo volta do save")
	# a isca
	var f: Fishing = world.fishing
	var plain := 0.0
	var fast := 0.0
	f._spot = f.spots.spots[0]
	for i in 60:
		f._baited = false
		f._plan_bite()
		plain += f._bite_in / 60.0
		f._baited = true
		f._plan_bite()
		fast += f._bite_in / 60.0
	check(fast < plain * 0.75, "com isca morde antes (%.1f s e %.1f s)" % [fast, plain])
	f._spot = {}
	# o que o mar da
	var got := {"corda": 0, "pregos": 0}
	for i in 40:
		for k: String in Flotsam.KINDS:
			for id: String in got:
				got[id] += Flotsam.loot(k)[id]
	check(got.corda > 40 and got.pregos > 40, "o mar da corda e pregos (%s)" % got)


func _down() -> void:
	await world.houses.travel(Skipper.ROOM_AT + Skipper.LADDER, Vector3.LEFT, Skipper.ROOM)
	await wait(0.5)


func _to_bench() -> void:
	var at := Skipper.ROOM_AT
	await walk(at + Vector3(0.3, 0, -0.9))
	await walk(at + Vector3(-0.85, 0, -0.65), func() -> bool: return world.backpack.crafting.hint != "")
	await wait(0.2)


func _make(id: String, go := true) -> void:
	var w: Crafting = world.backpack.crafting
	for i in w.list.size():
		if w.list[i].id == id:
			await _tap(w.global_position + w.cell(i).get_center())
	check(w.chosen == id, "escolhe " + id)
	if go:
		await _tap(w.global_position + w.button().get_center())
	await wait(0.15)


func _tap(at: Vector2, with := MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = with
		e.pressed = down
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await wait(0.05)
