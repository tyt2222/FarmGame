extends Node3D
## Tela de customizacao. Arraste para girar, roda do mouse para zoom.
## Capturas: godot --path game demo.tscn -- --shots=<pasta>

const SAVE := "user://personagem.json"
const SLOT_LABELS := {"cabelo": "Cabelo", "chapeu": "Chapéu", "barba": "Barba", "rosto": "Óculos", "pescoco": "Pescoço", "cima": "Parte de cima",
	"baixo": "Parte de baixo", "cintura": "Cintura", "pes": "Sapatos", "costas": "Costas"}
const FACE_LABELS := {"eyes": "Olhos", "brows": "Sobrancelhas", "mouth": "Boca", "marks": "Marcas"}
const COLOR_LABELS := {"pele": "Pele", "cabelo": "Cabelo", "olhos": "Olhos"}
const ANIMS := {"parado": "Parado", "andar": "Andar", "correr": "Correr", "acenar": "Acenar", "maos_na_cintura": "Mãos na cintura"}

var hero: ModularCharacter
var cam: Camera3D
var panel: PanelContainer
var rows: VBoxContainer
var yaw := 0.35
var zoom := 3.6
var current_anim := "parado"
var resident := -1            # morador mostrado, na ordem de Residents.ALL
var resident_pick: OptionButton
var resident_about: Label


func _ready() -> void:
	_build_stage()
	hero = ModularCharacter.new()
	hero.apply_config(CharacterPresets.ALL["Campo"])
	add_child(hero)
	_build_ui()
	_refresh_ui()
	_load()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))


func _process(_d: float) -> void:
	hero.rotation.y = yaw
	var t := inverse_lerp(1.4, 4.6, zoom)
	var focus := Vector3(0, lerpf(1.24, 0.80, clampf(t * 1.4, 0, 1)), 0)
	cam.position = focus + Vector3(0, 0.16 * zoom, zoom)
	cam.look_at(focus)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw += e.relative.x * 0.01
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(1.4, zoom - 0.2)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(4.6, zoom + 0.2)


# ------------------------------------------------------------------ cenario
func _mesh(mesh: Mesh, pos: Vector3, color: Color, tex := "plain", uv := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = load("res://assets/textures/%s.png" % tex)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.uv1_scale = Vector3.ONE * uv
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	add_child(m)
	return m


func _disc(r: float, h: float, y: float, color: Color, tex: String, sides := 8) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.02
	c.height = h
	c.radial_segments = sides
	_mesh(c, Vector3(0, y, 0), color, tex, 4.0).rotation.y = PI / sides


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2a1f33")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c9b2cf")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_color = Color("#ffe2b8")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 12.0
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-25, 205, 0)
	rim.light_color = Color("#c79bff")
	rim.light_energy = 0.30
	add_child(rim)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(16, 12)
	_mesh(floor_mesh, Vector3(0, -0.07, 0), Color("#3d4a38"), "cloth", 12.0)
	_disc(1.02, 0.05, -0.045, Color("#b9804a"), "wood")
	_disc(0.94, 0.05, -0.035, Color("#8a3f52"), "cloth")
	_disc(0.62, 0.05, -0.025, Color("#ead9b0"), "cloth")

	# cortina ao fundo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 90
	for i in n:
		for k in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
			var f: int = i + k[0]
			st.set_uv(Vector2(f * 0.25, k[1] * 4))
			st.add_vertex(Vector3(-9 + 18.0 * f / n, k[1] * 5.0 - 0.1, -2.6 + 0.10 * sin(f * 1.4) + 0.05 * sin(f * 0.5)))
	st.generate_normals()
	var cur := _mesh(st.commit(), Vector3.ZERO, Color("#5b4068"), "cloth")
	(cur.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED

	cam = Camera3D.new()
	cam.fov = 30
	cam.h_offset = 0.42
	add_child(cam)


# ------------------------------------------------------------------ interface
func _button(text: String, fn: Callable, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(fn)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	return b


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var theme := Theme.new()
	theme.default_font_size = 15
	for k in [["normal", "#3a4a5e"], ["hover", "#4a5f79"], ["pressed", "#d98e4a"], ["focus", "#00000000"]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(k[1])
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(6)
		theme.set_stylebox(k[0], "Button", sb)
		theme.set_stylebox(k[0], "OptionButton", sb)
	panel = PanelContainer.new()
	panel.theme = theme
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#1d2733e8")
	bg.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", bg)
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -410
	layer.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	var grid := GridContainer.new()
	grid.columns = 4
	col.add_child(grid)
	for p: String in CharacterPresets.ALL:
		_button(p, func() -> void: _load_config(CharacterPresets.ALL[p]), grid)
	if not Letter.fresh:
		_build_residents(col)
	var bar := HBoxContainer.new()
	col.add_child(bar)
	_button("Aleatório", func() -> void: _load_config(CharacterPresets.random()), bar)
	if Letter.fresh:
		_welcome(layer, theme)
	else:
		_button("Salvar", _save, bar)
		_button("Carregar", _load, bar)
		_button("Jogar", _play, bar)
	var an := OptionButton.new()
	for a: String in ANIMS:
		an.add_item(ANIMS[a])
	an.item_selected.connect(func(i: int) -> void: _set_anim(ANIMS.keys()[i]))
	col.add_child(an)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	sc.add_child(rows)


## Na primeira vez: o convite no alto, o Pronto embaixo do personagem e, depois dele, a carta.
func _welcome(layer: CanvasLayer, theme: Theme) -> void:
	for t: Array in [["Crie seu personagem", 40, 26, "#f6ead2"], ["Arraste para girar.\nRoda do mouse: zoom.\nNa ilha, a tecla C volta aqui.", 18, 82, "#d9c3a5"]]:
		var l := Label.new()
		l.text = t[0]
		l.position = Vector2(36, t[2])
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", Color(t[3]))
		layer.add_child(l)
	var ready := Button.new()
	ready.name = "Pronto"
	ready.text = "Pronto!"
	ready.theme = theme
	ready.add_theme_font_size_override("font_size", 24)
	ready.add_theme_stylebox_override("normal", theme.get_stylebox("pressed", "Button"))
	ready.custom_minimum_size = Vector2(220, 54)
	layer.add_child(ready)
	ready.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 36)
	ready.pressed.connect(func() -> void:
		var letter := Letter.new()
		letter.closing = "Ir para a ilha"
		letter.closed.connect(func() -> void:
			Letter.keep()
			_play())
		add_child(letter))


## Moradores da ilha: escolhe na lista ou passa um por um com as setas.
func _build_residents(col: Control) -> void:
	var h := HBoxContainer.new()
	col.add_child(h)
	_button("<", func() -> void: _show_resident(resident - 1 if resident >= 0 else -1), h).size_flags_horizontal = Control.SIZE_FILL
	resident_pick = OptionButton.new()
	resident_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n: String in Residents.ALL:
		resident_pick.add_item(n)
	resident_pick.select(-1)
	resident_pick.text = "Moradores"
	resident_pick.item_selected.connect(_show_resident)
	h.add_child(resident_pick)
	_button(">", func() -> void: _show_resident(resident + 1), h).size_flags_horizontal = Control.SIZE_FILL
	resident_about = Label.new()
	resident_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resident_about.hide()
	col.add_child(resident_about)


func _show_resident(i: int) -> void:
	resident = posmod(i, Residents.ALL.size())
	var who: Dictionary = Residents.ALL.values()[resident]
	resident_pick.select(resident)
	resident_about.text = who.quem + {"loja": " · vende", "casavel": " · casável"}.get(who.tipo, "")
	resident_about.show()
	hero.apply_config(who)      # o morador aparece como ele e; so o corpo do jogador e fixo
	_refresh_ui()


func _load_config(cfg: Dictionary) -> void:
	hero.apply_config(CharacterPresets.fit(cfg))
	_refresh_ui()


func _set_anim(a: String) -> void:
	current_anim = a
	hero.play(a)


func _save() -> void:
	FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify(CharacterPresets.fit(hero.get_config()), "\t"))


func _load() -> void:
	if FileAccess.file_exists(SAVE):
		_load_config(JSON.parse_string(FileAccess.get_file_as_string(SAVE)))


func _play() -> void:
	_save()
	get_tree().change_scene_to_file("res://world.tscn")


func _title(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color("#f0b878"))
	rows.add_child(l)


func _cycle_row(label: String, value: String, step: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	rows.add_child(h)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = 112
	h.add_child(l)
	var prev := _button("<", step.bind(-1), h)
	prev.size_flags_horizontal = Control.SIZE_FILL
	var v := Label.new()
	v.text = value
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_text = true
	v.tooltip_text = value
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(v)
	var next := _button(">", step.bind(1), h)
	next.size_flags_horizontal = Control.SIZE_FILL
	return h


func _swatch(c: Color, fn: Callable, parent: Control) -> void:
	var b := ColorPickerButton.new()
	b.color = c
	b.edit_alpha = false
	b.custom_minimum_size = Vector2(26, 26)
	b.color_changed.connect(fn)
	parent.add_child(b)


func _refresh_ui() -> void:
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	_title("Rosto")
	for s: String in FACE_LABELS:
		var id: String = hero.face[s]
		_cycle_row(FACE_LABELS[s], id.capitalize(), func(d: int) -> void:
			var o := ModularCharacter.options(s)
			hero.set_face(s, o[posmod(o.find(hero.face[s]) + d, o.size())])
			_refresh_ui())
	var h := HBoxContainer.new()
	rows.add_child(h)
	for c: String in COLOR_LABELS:
		var l := Label.new()
		l.text = COLOR_LABELS[c]
		h.add_child(l)
		_swatch(Color(hero.colors[c]), func(v: Color) -> void: hero.set_color(c, v), h)
	_title("Peças")
	for s: String in SLOT_LABELS:
		var id: String = hero.parts[s].id if hero.parts.has(s) else ""
		var text: String = ModularCharacter.item_info(s, id).label if id else "Nenhum"
		var row := _cycle_row(SLOT_LABELS[s], text, func(d: int) -> void:
			var o := [""] + ModularCharacter.options(s)
			hero.equip(s, o[posmod(o.find(id) + d, o.size())])
			_refresh_ui())
		if id:
			for i in hero.parts[s].colors.size():
				_swatch(Color(hero.parts[s].colors[i]), func(v: Color) -> void: hero.set_part_color(s, i, v), row)
	_title("Corpo")
	for k in [["feminino", "Feminino", 0.0, 1.0]]:
		var r := HBoxContainer.new()
		rows.add_child(r)
		var l := Label.new()
		l.text = k[1]
		l.custom_minimum_size.x = 112
		r.add_child(l)
		var sl := HSlider.new()
		sl.min_value = k[2]
		sl.max_value = k[3]
		sl.step = 0.01
		sl.value = hero.shape[k[0]]
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.value_changed.connect(func(v: float) -> void: hero.set_shape(k[0], v))
		r.add_child(sl)


# ------------------------------------------------------------------ capturas
func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _shots(dir: String) -> void:
	seed(5)
	await get_tree().create_timer(0.5).timeout
	await _snap(dir + "/ui.png")
	panel.hide()
	hero.hide()
	cam.h_offset = 0
	zoom = 5.0
	var line := []
	var names: Array = CharacterPresets.ALL.keys()
	for i in names.size():
		var c := ModularCharacter.new()
		c.apply_config(CharacterPresets.ALL[names[i]])
		add_child(c)
		c.position = Vector3((i - 3.5) * 0.66, 0, 0)
		line.append(c)
	for view in [["frente", 0.0, "parado"], ["lado", 0.75, "parado"], ["costas", PI + 0.4, "parado"], ["andar", 1.2, "andar"], ["correr", 1.2, "correr"], ["acenar", 0.2, "acenar"], ["cintura", 0.2, "maos_na_cintura"]]:
		for c: ModularCharacter in line:
			c.rotation.y = view[1]
			c.play(view[2])
		await get_tree().create_timer(0.66).timeout
		await _snap("%s/%s.png" % [dir, view[0]])
	for c: ModularCharacter in line:
		c.play("parado")
		c.rotation.y = 0.3
	for k in 4:
		for c: ModularCharacter in line:
			c.apply_config(CharacterPresets.random())
		await get_tree().create_timer(0.3).timeout
		await _snap("%s/rand%d.png" % [dir, k])
	get_tree().quit()
