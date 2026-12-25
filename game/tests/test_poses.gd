extends "res://tests/test_pesca.gd"
## Todas as poses do jogo em que a mao segura alguma coisa, medidas quadro a quadro (pose_check.gd): pulso, torcao, cotovelo,
## alcance, partes que se atravessam e trancos. poses/peixe, poses/vara, poses/oficio, poses/barco, poses/clipes: so um grupo;
## um terceiro nome filtra (poses/peixe/robalo). Com --fotos, as poses com defeito no pior quadro (x_), de frente e de
## lado; filtrando, tambem as certas. Depois: dev.py folha poses/peixe.

const PoseCheck := preload("res://tests/pose_check.gd")
const BODIES := {
	"mulher": {},
	"homem": {"shape": {"feminino": 0.0, "robusto": 0.0, "altura": 1.12, "cabeca": 1.025}, "parts": {"cabelo": {"id": "curto"}, "cima": {"id": "camiseta"}, "baixo": {"id": "calca"}}},
}
const STRIKE := {"giro": 0.65, "salto": 0.16}      # o golpe do martelo e rapido de proposito
const THROW := {"giro": 0.85, "salto": 0.16, "pulso": 1.35}      # o arremesso tambem
var _filter := ""
var _bodies: Array = BODIES.keys()


func run() -> void:
	var groups := {"peixe": _held_fish, "vara": _rod_poses, "gancho": _hook_poses, "oficio": _trades, "barco": _helm, "clipes": _clips}
	# peixe-homem: o grupo num corpo so, para dividir em processos
	var only := args[0].get_slice("-", 0) if args else ""
	if only and "-" in args[0]:
		_bodies = [args[0].get_slice("-", 1)]
	_filter = args[1] if args.size() > 1 else ""
	player.set_physics_process(false)
	player.set_process(false)
	if only in ["bambu", "alto"]:      # poses/alto-homem: com as outras partes da vara; so quando se pede
		RodParts.worn = [1, 1, 1] if only == "bambu" else [2, 2, 2]
		await _rod_poses()
	for g: String in groups:
		if only == "" or only == g:
			await groups[g].call()


## Mede uma pose por frames quadros; drive(i) antes de cada um. allow: limites proprios desta pose.
func _try(name: String, look: ModularCharacter, grip: RowGrip, tools: Array, frames: int, drive := Callable(), allow := {}) -> void:
	if _filter and not _filter in name:
		return
	var c := PoseCheck.new(look, grip)
	c.tools = tools
	for i in frames:
		if drive.is_valid():
			drive.call(i)
		await get_tree().process_frame
	c.done()
	var bad := c.faults(allow)
	check(bad.is_empty(), "%s: %s" % [name, "; ".join(bad) if bad else "certo"])
	if DisplayServer.get_name() == "headless" or bad.is_empty() and not _filter:
		return
	var stop: int = c.worst[_first(c, allow)][1] if bad else frames / 2
	for i in stop + 1:
		if drive.is_valid():
			drive.call(i)
		await get_tree().process_frame
	Engine.time_scale = 0.0
	var t := Transform3D(look.global_basis.orthonormalized(), look.global_position)
	var file := ("x_" if bad else "") + name.replace(" ", "_").replace(",", "")
	await photo(file + "_f", t * Vector3(-0.9, 1.35, 2.3), t * Vector3(0, 0.9, 0.05), 42.0)
	await photo(file + "_l", t * Vector3(-2.3, 1.5, 0.5), t * Vector3(0, 0.9, 0.05), 42.0)
	Engine.time_scale = 1.0


func _first(c: PoseCheck, allow: Dictionary) -> String:
	for m: String in PoseCheck.LIMITS:
		if c.worst.has(m) and c.worst[m][0] > allow.get(m, PoseCheck.LIMITS[m][0]):
			return m
	return ""


func _dress(body: String) -> void:
	var cfg: Dictionary = player.look.get_config().duplicate(true)
	cfg.merge(BODIES[body], true)
	player.look.apply_config(cfg)
	await wait(0.1)


# ------------------------------------------------------------------ grupos
const RARES := ["sardinha:gigante", "pargo:gigante", "robalo:gigante", "atum:gigante", "garoupa:gigante", "moreia:gigante", "espada:gigante", "atum:mini", "palhaco:mini"]
const BIGGEST := ["robalo maior", "atum maior", "garoupa maior", "moreia maior", "dourado maior", "espada maior"]      # o maior de cada


func _held_fish() -> void:
	await put(world.shore._pier * Vector3(0, 0.9, world.shore.END - 0.5))
	player.set_physics_process(false)
	for body: String in _bodies:
		await _dress(body)
		var held := HeldFish.new()
		held.look = player.look
		player.look.add_child(held)
		for id: String in Fishing.FISH.map(func(x: Dictionary) -> String: return x.id) + RARES + BIGGEST:
			var kind := Bag.kind(id.trim_suffix(" maior"))
			held.hold(kind.id, kind.fat * pow(kind.cm[1] * 0.01, 3.0) if id.ends_with(" maior") else 0.0)
			for gait: String in ["parado", "andar", "correr"]:
				player.look.play(gait, 1.0, 0.0)
				await wait(0.1)
				await _try("peixe %s %s %s" % [id, gait, body], player.look, held._grip, [held._mesh], 45)
		held._grip.queue_free()
		if held._mesh:
			held._mesh.queue_free()
		held.queue_free()


func _rod_poses() -> void:
	var f: Fishing = world.fishing
	var s = world.shore
	await put(s._pier * Vector3(0, 0.9, s.END - 0.5))
	player.set_physics_process(false)
	world.camera.yaw = 270.0
	await press("vara")
	var open := Vector3(8.0, 0, -0.5)
	for body: String in _bodies:
		await _dress(body)
		for gait: String in ["parado", "andar", "correr"]:
			f._enter(f.S.READY)
			player.look.play(gait, 1.0, 0.0)
			await wait(0.5)
			await _try("vara no ombro %s %s" % [gait, body], player.look, f._grip, [f._rod], 45)
		var tilts := {"luta": Vector2.ZERO, "luta esquerda": Vector2.LEFT, "luta direita": Vector2.RIGHT, "luta tras": Vector2.DOWN, "luta frente": Vector2.UP}
		var states := {"arma": f.S.CHARGE, "arremessa": f.S.CHARGE, "espera": f.S.WAIT, "morde": f.S.BITE, "recolhe": f.S.REEL}
		for name: String in states:
			hold("pescar", name == "arma")
			_ready_at(f, s, open, states[name])
			await wait(0.0 if name == "arremessa" else 0.1 if name == "morde" else 0.5)
			await _try("vara %s %s" % [name, body], player.look, f._grip, [f._rod], 40, func(_i: int) -> void:
				if name != "arremessa":
					f._t = minf(f._t, 0.6)
					f._to = f._bob_at, THROW if name == "arremessa" else {})
			hold("pescar", false)
		for name: String in tilts:
			_ready_at(f, s, open, f.S.FIGHT)
			var pull: Vector2 = tilts[name]
			for i in 60:
				f._mouse = pull
				await get_tree().process_frame
			await _try("vara %s %s" % [name, body], player.look, f._grip, [f._rod], 60, func(_i: int) -> void:
				f._mouse = pull
				f.tension = 0.4
				f._mood_t = 60.0)
		for id: String in ["sardinha", "robalo", "atum", "espada", "bau"] + RARES:
			_ready_at(f, s, open, f.S.WAIT)
			f._catch = f._choose(id)
			f._enter(f.S.LAND)
			await until(func() -> bool: return f.state == f.S.SHOW, 4.0)
			await _try("mostra %s %s" % [id, body], player.look, f._grip, [f._fish_mesh] if id == "bau" else [f._fish_mesh, f._rod], 90, Callable(), {"giro": 0.6, "peca_chapeu": 0.08, "pulso": 1.15})
			await press("pescar")
			await until(func() -> bool: return f.state == f.S.READY, 4.0)
	f._enter(f.S.AWAY)


func _hook_poses() -> void:
	var h: Hook = world.hook
	var s = world.shore
	await put(s._pier * Vector3(0, 0.9, s.END - 0.5))
	player.set_physics_process(false)
	world.camera.yaw = 180.0
	h._enter(h.S.READY)
	for body: String in _bodies:
		await _dress(body)
		for gait: String in ["parado", "andar", "correr"]:
			player.look.play(gait, 1.0, 0.0)
			await wait(0.5)
			await _try("gancho na mao %s %s" % [gait, body], player.look, h._grip, [h._mesh], 45)
		hold("pescar")
		h._enter(h.S.CHARGE)
		await wait(0.4)
		await _try("gancho gira %s" % body, player.look, h._grip, [h._mesh], 45)
		hold("pescar", false)
		await _try("gancho arremessa %s" % body, player.look, h._grip, [], 40, Callable(), THROW)
		for pull: bool in [false, true]:
			hold("pescar", pull)
			h._at = s._pier * Vector3(0, 0, s.END + 9.0)
			h._thrown = true
			h._enter(h.S.OUT)
			await wait(0.6)
			await _try("gancho %s %s" % ["puxa" if pull else "espera", body], player.look, h._grip, [], 80)
		hold("pescar", false)
		h._enter(h.S.READY)
	h.put_away()


func _ready_at(f: Fishing, s, open: Vector3, state: int) -> void:
	_school(f, s, "robalo", false, open)
	f._catch = f._choose("robalo")
	f._bite_in = 60.0
	f._nibbles.clear()
	f._enter(state)
	f._mood_t = 60.0
	f._face(f._bob_at - player.look.global_position, 1.0, 50.0)


## Cada morador em cada trabalho que a agenda da para ele.
func _trades() -> void:
	var spot := Vector3(0, world.height(0, 27) + 0.02, 27)
	await put(spot + Vector3(-6, 0, 0))
	player.set_physics_process(false)
	var cycle := {"martelar": 60, "rodo": 180, "mexer": 105, "costurar": 126, "pescar": 60}
	for who: String in Routines.ALL:
		var acts := {}
		for key: String in Routines.ALL[who]:
			if Routines.ALL[who][key] is Array:
				for step: Array in Routines.ALL[who][key]:
					var place: Dictionary = Routines.PLACES.get(str(step[1]).get_slice(":", 0), {})
					if place.get("act", "") in Villager.TOOLS:
						acts[place.act] = true
		for act: String in acts:
			var v := Villager.new()
			v.crowd = world.villagers
			v.id = who
			world.add_child(v)
			v.settle({"key": "", "pos": spot, "yaw": 0.0, "act": act, "hidden": false, "work": null, "inside": false, "home": "", "door": ""})
			await wait(0.3)
			v._t = 0.0
			await _try("%s %s" % [act, who], v.look, v._grip, _meshes(v._tools.get(act)), cycle[act], func(i: int) -> void: v._t = i / 60.0, STRIKE if act == "martelar" else {})
			v.queue_free()
	var c: Carpenter = world.shipyard.carpenter
	world.villagers.plans["Ben Hale"] = "estaleiro"
	c.set_working(true)
	c.set_process(false)
	c._raised = 1.0
	await _try("martelar Ben Hale", c.look, c._grip, [c._hammer], 58, func(i: int) -> void: c._pose_hammer(i / 60.0 / Carpenter.SWING, true), STRIKE)
	c.set_process(true)
	c._go(1)
	await wait(1.2)
	await _try("andar com o martelo Ben Hale", c.look, c._grip, [c._hammer], 60)
	c.listen_to = player
	await wait(1.5)
	await _try("ouvir com o martelo Ben Hale", c.look, c._grip, [c._hammer], 60)
	c.listen_to = null
	var m: Fishmonger = _find(world, "Fishmonger")
	if m:
		var room: Transform3D = world.houses._rooms["lorraine"].global_transform
		await world.houses._travel(room * Vector3(0, 0.05, -0.8), room.basis * Vector3.FORWARD, "lorraine")
		world.villagers.process_mode = Node.PROCESS_MODE_DISABLED      # senao ela some: so aparece com o jogador na loja
		m.set_working(true)
		m.show_shop(true)
		m.look.play("parado")
		await wait(0.2)
		await _try("limpar peixe Lorraine Pike", m.look, m._grip, [m._knife], 450)


func _find(n: Node, kind: String) -> Node:
	if n.get_script() and n.get_script().get_global_name() == kind:
		return n
	for c in n.get_children():
		var got := _find(c, kind)
		if got:
			return got
	return null


func _meshes(tool: Node) -> Array:
	var out: Array = []
	if tool and tool is MeshInstance3D:
		out.append(tool)
	if tool:
		for c in tool.get_children():
			if not c is Node3D or not c.top_level:      # a bancada nao esta na mao
				out.append_array(_meshes(c))
	return out.filter(func(m: Node) -> bool: return not m.name in ["linha", "boia"])


## Leme da traineira, com gente de alturas diferentes, e os remos do bote.
func _helm() -> void:
	for who: String in ["Rook", "Toby Finch", "Ben Hale"]:
		if not Residents.ALL.has(who):
			continue
		var s: Trawler = world.ship
		var look := ModularCharacter.new()
		s.add_child(look)
		look.apply_config(Residents.ALL[who])
		look.position = Trawler.HELM
		look.play("parado")
		var grip := RowGrip.new()
		grip.grips = s.grips
		look.skeleton.add_child(grip)
		await wait(0.5)
		await _try("leme %s" % who, look, grip, [], 120, func(i: int) -> void: s._wheel = sin(i * TAU / 120.0))
		look.queue_free()
	# remando de verdade, com quem joga
	world.use_rowboat(true)
	var b: Boat = world.boat
	player.set_physics_process(true)
	player.set_process(true)
	await put(b.side_point(world._boarding_side()) + Vector3.UP * 0.1)
	await press("barco")
	await until(func() -> bool: return player.boat != null and not player.busy, 10.0)
	await wait(1.0)
	for place: String in ["mar aberto", "junto ao pier"]:
		if place == "mar aberto":
			b.position = Vector3(6.0, b.position.y, 75.0)
		else:
			b._tight = [1.0, 1.0]
			b.blocked = func(_at: Vector2) -> bool: return true
		await wait(1.0)
		for way: String in ["cima", "direita"]:
			hold(way)
			await wait(1.0)
			await _try("remar %s %s" % [way, place], player.look, b._grip, [], 150)
			hold(way, false)


## As animacoes sem nada na mao.
func _clips() -> void:
	var spot := Vector3(0, world.height(0, 27) + 0.02, 27)
	for who: String in ["Rook", "Otto", "Marina"]:
		var full: String = Residents.ALL.keys().filter(func(n: String) -> bool: return n.begins_with(who))[0]
		var look := ModularCharacter.new()
		world.add_child(look)
		look.position = spot
		look.apply_config(Residents.ALL[full])
		for clip: String in ["parado", "andar", "correr", "acenar", "maos_na_cintura", "sentado", "sentado_cadeira", "sentado_banqueta"]:
			look.play(clip, 1.0, 0.0)
			await wait(0.1)
			if clip == "correr" and who == "Otto":      # morador nao corre
				continue
			await _try("%s %s" % [clip, who], look, null, [], 60, Callable(), {"braco_corpo": 0.08 if clip == "maos_na_cintura" else 0.03, "parado": true})
		look.queue_free()
