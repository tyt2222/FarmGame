extends AudioStreamPlayer
## Trilha de fundo e menu do Esc (som, video e controles). Autoload: continua ao trocar de cena.

const CONFIG := "user://audio.cfg"
const BASE_DB := -20.0  # volume da musica com o controle em 100%
const SONGS := {"mar": "ocean", "noite": "night", "taverna": "tavern"}     # alem da trilha da ilha, que toca neste no
const FPS := [0, 60, 120, 144]                       # 0 = sem limite
const MSAA := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
const SCALES := [1.0, 0.85, 0.7, 0.5]                # resolucao do 3D em relacao a da tela
const CONTROLS := [["WASD / setas", "correr"], ["Shift", "caminhar"], ["Botão direito", "girar a câmera"], ["Scroll", "zoom"],
	["E", "conversar e acenar"], ["F", "entrar e sair do barco"], ["Q", "pegar e guardar a vara"], ["Clique / Espaço", "jogar e fisgar (segure para puxar)"],
	["B", "arrumar os móveis do barco"], ["C", "personalizar"], ["F9", "trocar o filtro"], ["F11", "tela cheia"], ["Esc", "este menu"]]

var music_level := 1.0
var sea_level := 1.0
var sfx_level := 1.0     # passos, linha, boia e peixe
var fullscreen := false
var vsync := true
var fps := 0              # indices/valores das listas acima
var msaa := 0
var scale_3d := 0
var filter := Filters.START      # o estilo da imagem (Filters.ALL)
var place := "ilha"   # que musica toca: ilha (este no), mar, noite ou taverna. O world.gd diz
var _songs := {}      # nome -> AudioStreamPlayer
var _mix := {}        # nome -> 0 calada, 1 cheia
var _menu := CanvasLayer.new()
var _to_title: Button
var _fresh: Button
var _stuck: Button
var _ink := MeshInstance3D.new()
var _filters := Filters.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # o menu pausa o jogo, a musica nao
	ThemeDB.get_default_theme().default_font = load("res://assets/fonts/fonte.tres")     # a letra do jogo inteiro
	var song: AudioStreamOggVorbis = load("res://assets/music.ogg")
	song.loop = true
	stream = song
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) == OK:
		music_level = cfg.get_value("som", "musica", 1.0)
		sea_level = cfg.get_value("som", "mar", 1.0)
		sfx_level = cfg.get_value("som", "efeitos", cfg.get_value("som", "passos", 1.0))
		fullscreen = cfg.get_value("video", "tela_cheia", false)
		vsync = cfg.get_value("video", "vsync", true)
		fps = clampi(cfg.get_value("video", "fps", 0), 0, FPS.size() - 1)
		msaa = clampi(cfg.get_value("video", "bordas", 0), 0, MSAA.size() - 1)
		filter = cfg.get_value("video", "filtro", "")
		scale_3d = clampi(cfg.get_value("video", "escala", 0), 0, SCALES.size() - 1)
		if not Filters.ALL.has(filter):   # antes dos filtros, 50% ja era o estilo em pixels
			filter = Filters.START if scale_3d == 3 or not cfg.has_section_key("video", "escala") else "Nenhum"
			scale_3d = 0 if scale_3d == 3 else scale_3d
	_songs.ilha = self
	for k: String in SONGS:
		var other: AudioStreamOggVorbis = load("res://assets/%s.ogg" % SONGS[k])
		other.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = other
		add_child(p)
		_songs[k] = p
	for k: String in _songs:
		_mix[k] = 1.0 if k == place else 0.0
	_apply()
	play()
	_make_ink()
	_filters.ink = _ink
	add_child(_filters)
	_apply_video()
	_build_menu()


## Com amigos o jogo segue com o menu aberto: as teclas nao passam para ele.
func _shortcut_input(e: InputEvent) -> void:
	if busy() and e is InputEventKey and not e.is_action("ui_cancel") and e.physical_keycode != KEY_F11:
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		open_menu(not busy())
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F9:
		_next_filter()
		_filters.tell()
		get_viewport().set_input_as_handled()


func open_menu(open: bool) -> void:
	_menu.visible = open
	_fresh.text = "Começar de novo"
	_fresh.visible = not Net.online()
	_stuck.visible = is_instance_valid(Net.world) and Net.world.is_inside_tree() and Net.world.menu == null
	_to_title.visible = load("res://scripts/world.gd").started
	Net.panel.show_panel(false)
	hold()
	if not open:
		_save()


## O painel de jogar com amigos, no lugar deste menu.
func open_friends(open: bool) -> void:
	_menu.visible = false
	Net.panel.show_panel(open)
	hold()


## Algum menu na frente do jogo?
func busy() -> bool:
	return _menu.visible or Net.panel.open()


## O menu para o jogo, a nao ser com o mundo aberto ou visitando um amigo.
func hold() -> void:
	var shared: bool = Net.online() and is_instance_valid(Net.world) and Net.world.menu == null
	get_tree().paused = busy() and not shared


## Pede um segundo clique antes de apagar o jogo salvo.
func _new_game() -> void:
	if _fresh.text == "Começar de novo":
		_fresh.text = "Apagar o jogo salvo?"
		return
	open_menu(false)
	SaveGame.wipe()
	load("res://scripts/world.gd").last_position = Vector3(0, 0, 4)
	load("res://scripts/world.gd").started = false
	Loading.go("res://world.tscn")


func _toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	_apply_video()
	_save()
	_refresh()


func _next_filter() -> void:
	filter = Filters.after(filter)
	_apply_video()
	_save()
	_refresh()


## Os botoes do menu mostram a opcao atual.
func _refresh() -> void:
	for b in _menu.find_children("*", "Button", true, false):
		if b.has_meta("text"):
			b.text = b.get_meta("text").call()


## Tela cheia usa a resolucao do monitor; a escala so reduz o desenho 3D, a interface continua nitida.
func _apply_video() -> void:
	var mode := DisplayServer.window_get_mode()
	var full := mode in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen != full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = FPS[fps]
	get_viewport().msaa_3d = MSAA[msaa]
	_filters.menu_scale = SCALES[scale_3d]
	_filters.use(filter)


## O traco em volta das coisas: um quadro que o shader cola na frente de qualquer camera.
func _make_ink() -> void:
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/pixel_ink.gdshader")
	mat.render_priority = -100      # antes do mar e de tudo o que e transparente
	quad.material = mat
	_ink.mesh = quad
	_ink.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	_ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.layers = 1 << 19           # fora do mapa de alturas da chuva
	_ink.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ink)


## Troca suave de uma para outra; o tema do mar recomeca a cada passeio, as outras continuam de onde pararam.
func _process(delta: float) -> void:
	var moved := false
	for k: String in _songs:
		var to := 1.0 if k == place else 0.0
		if _mix[k] == to:
			continue
		moved = true
		var p: AudioStreamPlayer = _songs[k]
		if to > 0.0:
			if p.stream_paused:
				p.stream_paused = false
			elif not p.playing:
				p.play()
		_mix[k] = move_toward(_mix[k], to, delta / 2.5)
		if _mix[k] == 0.0:
			if k == "mar":
				p.stop()
			else:
				p.stream_paused = true
	if moved:
		_apply()


func _apply() -> void:
	var full := db_to_linear(BASE_DB) * music_level
	for k: String in _songs:
		(_songs[k] as AudioStreamPlayer).volume_linear = full * sin(_mix[k] * PI * 0.5)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("som", "musica", music_level)
	cfg.set_value("som", "mar", sea_level)
	cfg.set_value("som", "efeitos", sfx_level)
	cfg.set_value("video", "tela_cheia", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "fps", fps)
	cfg.set_value("video", "bordas", msaa)
	cfg.set_value("video", "escala", scale_3d)
	cfg.set_value("video", "filtro", filter)
	cfg.save(CONFIG)


func _build_menu() -> void:
	_menu.layer = 10
	_menu.visible = false
	add_child(_menu)
	var shade := ColorRect.new()  # escurece o jogo e segura os cliques
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(center)
	var panel := PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#241a1ef0")
	bg.set_corner_radius_all(10)
	bg.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", bg)
	center.add_child(panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	panel.add_child(columns)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	columns.add_child(box)
	_title(box, "Vídeo")
	_option(box, func() -> String: return "Tela cheia: %s" % ("sim" if fullscreen else "não"), _toggle_fullscreen)
	_option(box, func() -> String: return "V-Sync: %s" % ("sim" if vsync else "não"), func() -> void: vsync = not vsync)
	_option(box, func() -> String: return "Limite de FPS: %s" % (str(FPS[fps]) if fps else "sem limite"), func() -> void: fps = (fps + 1) % FPS.size())
	_option(box, func() -> String: return "Suavizar bordas: %s" % ["não", "2x", "4x"][msaa], func() -> void: msaa = (msaa + 1) % MSAA.size())
	_option(box, func() -> String: return "Resolução do 3D: %s" % ("a do filtro" if Filters.own_size(filter) else "%d%%" % roundi(SCALES[scale_3d] * 100)), func() -> void: scale_3d = (scale_3d + 1) % SCALES.size())
	_option(box, func() -> String: return "Filtro: %s" % filter, _next_filter)
	_title(box, "Som")
	_slider(box, "Música", music_level, func(v: float) -> void:
		music_level = v
		_apply())
	_slider(box, "Mar e natureza", sea_level, func(v: float) -> void: sea_level = v)
	_slider(box, "Efeitos", sfx_level, func(v: float) -> void: sfx_level = v)
	_button(box, "Voltar (Esc)", func() -> void: open_menu(false))
	_button(box, "Jogar com amigos", func() -> void: open_friends(true))
	_stuck = _button(box, "Estou preso!", func() -> void: Net.world.unstuck())
	_fresh = _button(box, "", _new_game)
	_to_title = _button(box, "Menu principal", func() -> void:
		open_menu(false)
		Net.leave("", false)
		load("res://scripts/world.gd").started = false
		Loading.go("res://world.tscn"))
	_button(box, "Sair do jogo", func() -> void:
		_save()
		get_tree().quit())

	var help := VBoxContainer.new()
	help.add_theme_constant_override("separation", 8)
	columns.add_child(help)
	_title(help, "Controles")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 6)
	help.add_child(grid)
	for line: Array in CONTROLS:
		for k in 2:
			var label := Label.new()
			label.text = line[k]
			label.add_theme_color_override("font_color", Color("#e8c35a") if k == 0 else Color("#f6ead2"))
			grid.add_child(label)


func _title(box: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#e8c35a"))
	box.add_child(label)


func _button(box: VBoxContainer, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.x = 260
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(pressed)
	box.add_child(b)
	return b


## Botao que troca de opcao a cada clique e mostra a atual.
func _option(box: VBoxContainer, text: Callable, change: Callable) -> void:
	var b := _button(box, text.call(), change)
	b.set_meta("text", text)
	if change not in [_toggle_fullscreen, _next_filter]:  # estes ja aplicam e gravam
		b.pressed.connect(func() -> void:
			_apply_video()
			_save())
	b.pressed.connect(func() -> void: b.text = text.call())


func _slider(box: VBoxContainer, title: String, value: float, changed: Callable) -> void:
	var label := Label.new()
	label.add_theme_color_override("font_color", Color("#f6ead2"))
	label.text = "%s  %d%%" % [title, roundi(value * 100)]
	box.add_child(label)
	var s := HSlider.new()
	s.custom_minimum_size.x = 260
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.focus_mode = Control.FOCUS_NONE  # as setas continuam andando com o personagem
	s.value_changed.connect(func(v: float) -> void:
		label.text = "%s  %d%%" % [title, roundi(v * 100)]
		changed.call(v))
	box.add_child(s)
