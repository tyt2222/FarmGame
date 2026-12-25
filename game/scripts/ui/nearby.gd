class_name Nearby
extends Control
## Quando o E serve para mais de uma coisa ao mesmo tempo (duas pessoas, uma cadeira, uma porta), mostra a lista: a que esta mais na
## frente vem marcada, a roda do mouse ou o R troca, e o clique ja faz. So a marcada fica com a dica (hint), e e ela que ouve o E.
## Roda depois de todos os donos de dica. Coisa nova que responde ao E: um `hint` ("E  fazer isso") nela, o proprio _unhandled_input,
## que so age com hint, e uma linha de join() no world.gd. Quem tem mais de uma opcao de uma vez (Chat) escreve tambem options() e pick().

const ROW := 32.0
const STAY := 0.45             # a marcada so perde para outra bem mais perto (m)

var world
var all: Array = []            # {key, text, at, bias, from}
var _joined := []              # {key, owner, at, bias, alone}
var _picked := ""              # escolhida com a roda: fica ate sair de perto
var _now := ""


func _ready() -> void:
	process_priority = 100
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## key: nome unico. at: onde a coisa esta. bias: quanto parece mais longe (m). alone: com ela, nenhuma outra aparece.
func join(key: String, owner_: Object, at: Callable, bias := 0.0, alone := false) -> void:
	_joined.append({"key": key, "owner": owner_, "at": at, "bias": bias, "alone": alone})


## O que o E faz agora, para a dica de baixo.
func hint() -> String:
	for o: Dictionary in all:
		if o.key == _now:
			return "E  " + str(o.text)
	return ""


func _process(_delta: float) -> void:
	all = _find() if _free() else []
	var keys := all.map(func(o: Dictionary) -> String: return o.key)
	if not _picked in keys:
		_picked = ""
	if all.is_empty():
		_now = ""
	else:
		world.player.quiet = true
		var least := INF
		var best := ""
		for o: Dictionary in all:
			var d := _far(o) - (STAY if o.key == _now else 0.0)
			if d < least:
				least = d
				best = o.key
		_now = _picked if _picked != "" else best
		_apply()
	queue_redraw()


func _free() -> bool:
	return Free.now(world) and not world.backpack.open


## Mais perto e mais na frente vale mais.
func _far(o: Dictionary) -> float:
	var p: Player = world.player
	var to: Vector3 = (o.at - p.global_position) * Vector3(1, 0, 1)
	var front := Vector3(sin(p.look.global_rotation.y), 0, cos(p.look.global_rotation.y))
	return to.length() + 0.9 * (1.0 - front.dot(to.normalized())) + o.get("bias", 0.0)


func _find() -> Array:
	var out := []
	for j: Dictionary in _joined:
		if not str(j.owner.hint).contains("E  "):
			continue
		var mine := []
		if j.owner.has_method("options"):
			mine = j.owner.options()
		else:
			mine = [{"key": j.key, "text": _bare(j.owner.hint), "at": j.at.call()}]
		for o: Dictionary in mine:
			o.merge({"bias": j.bias, "from": j})
		if j.alone:
			return mine
		out.append_array(mine)
	return out


static func _bare(hint: String) -> String:
	return hint.get_slice("E  ", 1)


## So a marcada fica com a dica.
func _apply() -> void:
	var on := {}
	for o: Dictionary in all:
		if o.key == _now:
			on = o.from
			if on.owner.has_method("pick"):
				on.owner.pick(_now)
	for j: Dictionary in _joined:
		if j != on and str(j.owner.hint).contains("E  "):
			j.owner.hint = str(j.owner.hint).get_slice("E  ", 0).strip_edges()


## A linha marcada ja diz o que o E faz: tira isso da dica de baixo.
func trim(text: String) -> String:
	if all.size() < 2:
		return text
	for o: Dictionary in all:
		if o.key == _now:
			text = text.replace("E  " + str(o.text), "")
	return text.strip_edges()


func _input(e: InputEvent) -> void:
	if all.size() < 2 or not is_visible_in_tree():
		return
	var by := 0
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: by = -1
			MOUSE_BUTTON_WHEEL_DOWN: by = 1
			MOUSE_BUTTON_LEFT:
				for i in all.size():
					if _row(i).has_point(e.position):
						_pick(i)
						var go := InputEventAction.new()
						go.action = "acenar"
						go.pressed = true
						get_viewport().set_input_as_handled()
						Input.parse_input_event(go)
						go = go.duplicate()
						go.pressed = false
						Input.parse_input_event(go)
						return
	elif e.is_action_pressed("trocar") and not e.is_echo():
		by = 1
	if by == 0:
		return
	get_viewport().set_input_as_handled()
	var at := 0
	for i in all.size():
		if all[i].key == _now:
			at = i
	_pick(posmod(at + by, all.size()))


## As dicas das outras ja foram apagadas neste quadro: a escolhida recebe a dela de volta.
func _pick(i: int) -> void:
	_picked = all[i].key
	_now = _picked
	Sfx.play(self, "escolha", 0.4)
	var owner_: Object = all[i].from.owner
	if not str(owner_.hint).contains("E  "):
		owner_.hint = (str(owner_.hint) + "     E  " + str(all[i].text)).strip_edges()
	_apply()


# ------------------------------------------------------------------ desenho
func _box() -> Rect2:
	var font := get_theme_default_font()
	var wide := font.get_string_size("roda do mouse ou R troca", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	for o: Dictionary in all:
		wide = maxf(wide, font.get_string_size(o.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 34.0)
	var s := Vector2(wide + 52.0, all.size() * ROW + 44.0)
	return Rect2(Vector2((size.x - s.x) * 0.5, size.y - s.y - (128.0 if world.hint.visible else 86.0)), s)


func _row(i: int) -> Rect2:
	var b := _box()
	return Rect2(b.position + Vector2(12, 11 + i * ROW), Vector2(b.size.x - 24, ROW - 3))


func _draw() -> void:
	if all.size() < 2:
		return
	var font := get_theme_default_font()
	var b := _box()
	Hotbar.tray(self, b)
	for i in all.size():
		var r := _row(i)
		var on: bool = all[i].key == _now
		if on:
			Hotbar.blob(self, r, Vector4(9, 11, 14, 12), Color("#5a4334"), 0.5, i)
			var cap := Rect2(r.position + Vector2(8, 4), Vector2(21, 21))
			Hotbar.blob(self, cap, Vector4(6, 6, 7, 6), Speech.PAPER, 0.3)
			draw_string(font, cap.position + Vector2(5.5, 16.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Speech.LINE)
		draw_string(font, r.position + Vector2(38, 21), all[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Color("#f6ead2"), 1.0 if on else 0.6))
	var tip := "roda do mouse ou R troca"
	draw_string(font, Vector2(b.get_center().x - font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x * 0.5, b.end.y - 15), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Color("#f6ead2"), 0.5))
