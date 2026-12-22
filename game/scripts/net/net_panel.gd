class_name NetPanel
extends CanvasLayer
## O painel "Jogar com amigos" (menu do Esc e placa AMIGOS do menu principal) e os avisos no alto da tela.

const INK := Color("#f6ead2")
const GOLD := Color("#e8c35a")

var _root := Control.new()
var _box := VBoxContainer.new()
var _worlds := VBoxContainer.new()
var _name := LineEdit.new()
var _address := LineEdit.new()
var _toast := Label.new()
var _left := 0.0


func _ready() -> void:
	layer = 11
	process_mode = PROCESS_MODE_ALWAYS
	_root.visible = false
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _back(Color("#241a1ef0"), 16, 26))
	center.add_child(panel)
	_box.add_theme_constant_override("separation", 10)
	_box.custom_minimum_size.x = 380
	panel.add_child(_box)
	_worlds.add_theme_constant_override("separation", 6)
	_name.max_length = 16
	_name.text_changed.connect(Net.rename)
	_address.placeholder_text = "192.168.0.12"
	_address.text_submitted.connect(Net.join)
	_toast.add_theme_stylebox_override("normal", _back(Color("#241a1ecc"), 8, 8))
	_toast.add_theme_font_size_override("font_size", 19)
	_toast.add_theme_color_override("font_color", INK)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 72)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	Net.changed.connect(func() -> void:
		if _root.visible:
			_fill.call_deferred())


static func _back(color: Color, round_: int, margin: int) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = color
	bg.set_corner_radius_all(round_)
	bg.set_content_margin_all(margin)
	return bg


func open() -> bool:
	return _root.visible


func show_panel(on: bool) -> void:
	_root.visible = on
	Net.listen(on)
	if on:
		_name.text = Net.my_name
		if Net.mode == "":
			Net.status = ""
		_fill()


func toast(text: String) -> void:
	_toast.text = text
	_left = 4.5


func _process(delta: float) -> void:
	_left -= delta
	_toast.visible = _left > 0.0 and not _root.visible
	_toast.modulate.a = clampf(_left / 0.5, 0.0, 1.0)


func _fill() -> void:
	var typing: Control = get_viewport().gui_get_focus_owner()
	for keep: Node in [_name, _address, _worlds]:
		if keep.get_parent():
			keep.get_parent().remove_child(keep)
	for n in _box.get_children() + _worlds.get_children():
		n.queue_free()
	_text(_box, "Jogar com amigos", 24, GOLD)
	if not Net.allowed():
		_text(_box, Net.LOCKED, 17)
	elif Net.mode == "":
		_text(_box, "Seu nome", 16, GOLD)
		_box.add_child(_name)
		_button(_box, "Abrir meu mundo", _open)
		_text(_box, "Mundos abertos na rede", 16, GOLD)
		_box.add_child(_worlds)
		if Net.found.is_empty():
			_text(_worlds, "Procurando... O amigo precisa abrir o mundo dele.", 15)
		for f: Dictionary in Net.found.values():
			_button(_worlds, "Mundo de %s  (%d de %d)" % [f.name, f.people, Net.MOST], Net.join.bind(f.address))
		_text(_box, "Ou pelo endereço que aparece na tela do amigo", 16, GOLD)
		var row := HBoxContainer.new()
		_box.add_child(row)
		_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_address)
		_button(row, "Entrar", func() -> void: Net.join(_address.text)).custom_minimum_size.x = 110
	elif Net.mode == "entrando":
		pass
	else:
		_text(_box, "Na ilha", 16, GOLD)
		_text(_box, "%s (você)" % Net.my_name, 18)
		for f: Dictionary in Net.friends.values():
			_text(_box, f.name, 18)
		if Net.mode == "dono":
			_text(_box, "Endereço para os amigos", 16, GOLD)
			var all := Net.addresses()
			_text(_box, "  ou  ".join(all) if not all.is_empty() else "sem rede", 18)
			_button(_box, "Fechar o mundo", func() -> void: Net.leave("Seu mundo está fechado."))
		else:
			_button(_box, "Voltar para o meu mundo", func() -> void: Net.leave("De volta ao seu mundo."))
	if Net.status != "" and Net.allowed():
		_text(_box, Net.status, 16)
	if Net.mode == "entrando":
		_button(_box, "Desistir", func() -> void: Net.leave())
	else:
		_button(_box, "Voltar (Esc)", func() -> void: Music.open_friends(false))
	if typing in [_name, _address] and typing.is_inside_tree():
		typing.grab_focus()


## Abre o mundo; no menu principal, ja comeca a jogar.
func _open() -> void:
	if Net.open() and is_instance_valid(Net.world) and Net.world.menu:
		var menu: MainMenu = Net.world.menu
		Music.open_friends(false)
		menu.play()


func _text(box: Container, text: String, size: int, color := INK) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)


func _button(box: Container, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(pressed)
	box.add_child(b)
	return b
