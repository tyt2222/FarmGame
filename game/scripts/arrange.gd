class_name Arrange
extends CanvasLayer
## Modo de arrumar (debug, F3): clicar num enfeite e arrastar, girar, mudar o tamanho ou apagar.
## Cada mudanca vai para res://ajustes.json e e reaplicada quando o jogo abre, ate ser passada para o codigo.

const FILE := "res://ajustes.json"
const HELP := "MODO DE ARRUMAR (F3 sai)\nclique e arraste: mover    R / T: girar    Z / X: menor / maior\nDelete: apagar    Backspace: desfazer o item    botao direito: camera    WASD: andar"

var world: Node3D
var on := false
var props := {}          # chave -> {nome, pivot, parts: [[no, indice, transform original]]}
var edits := {}          # chave -> {nome, de, para, giro, escala, apagado}
var _sel := ""
var _drag := false
var _grab := Vector3.ZERO
var _label := Label.new()
var _box := MeshInstance3D.new()


func _ready() -> void:
	layer = 20
	_label.position = Vector2(12, 12)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.2, 0.28)
	mat.no_depth_test = true
	_box.mesh = BoxMesh.new()
	_box.material_override = mat
	_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child.call_deferred(_box)
	_box.visible = false
	visible = false
	_collect()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if saved is Dictionary:
		edits = saved
		for key: String in edits:
			if props.has(key):
				_apply(key)


## Junta os nos marcados no grupo "prop"; multimesh conta cada copia como um item.
func _collect() -> void:
	for n: Node in get_tree().get_nodes_in_group("prop"):
		if n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			for i in mmi.multimesh.instance_count:
				var t := mmi.global_transform * mmi.multimesh.get_instance_transform(i)
				_add(n.get_meta("prop"), t, n, i, t)
		else:
			var m := n as MeshInstance3D
			_add(m.get_meta("prop"), m.get_meta("pivot", m.global_transform), m, -1, m.global_transform)


func _add(prop: String, pivot: Transform3D, node: Node3D, index: int, original: Transform3D) -> void:
	var key := "%s@%.2f,%.2f" % [prop, pivot.origin.x, pivot.origin.z]
	if not props.has(key):
		props[key] = {"nome": prop, "pivot": pivot, "parts": []}
	props[key].parts.append([node, index, original])


func _state(key: String) -> Dictionary:
	if not edits.has(key):
		var p: Vector3 = props[key].pivot.origin
		edits[key] = {"nome": props[key].nome, "de": [p.x, p.z], "para": [p.x, p.z], "giro": 0.0, "escala": 1.0, "apagado": false}
	return edits[key]


func _now(key: String) -> Transform3D:
	var pivot: Transform3D = props[key].pivot
	var e: Dictionary = edits.get(key, {})
	if e.is_empty():
		return pivot
	var x: float = e.para[0]
	var z: float = e.para[1]
	var y: float = pivot.origin.y + world.height(x, z) - world.height(pivot.origin.x, pivot.origin.z)
	return Transform3D((Basis(Vector3.UP, deg_to_rad(e.giro)) * pivot.basis).scaled(Vector3.ONE * float(e.escala)), Vector3(x, y, z))


func _apply(key: String) -> void:
	var gone: bool = edits.get(key, {}).get("apagado", false)
	var move: Transform3D = _now(key) * (props[key].pivot as Transform3D).affine_inverse()
	for part: Array in props[key].parts:
		var t: Transform3D = move * (part[2] as Transform3D)
		if gone:
			t = t.scaled_local(Vector3.ONE * 0.0001)
		if part[1] < 0:
			(part[0] as Node3D).global_transform = t
		else:
			var mmi := part[0] as MultiMeshInstance3D
			mmi.multimesh.set_instance_transform(part[1], mmi.global_transform.affine_inverse() * t)


func _save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(edits, "\t"))


## O item sob o mouse; entre varios atravessados pelo raio, o menor (a flor ganha da palmeira).
func _pick(from: Vector3, dir: Vector3) -> String:
	var best := ""
	var best_size := INF
	for key: String in props:
		if edits.get(key, {}).get("apagado", false):
			continue
		for part: Array in props[key].parts:
			var t: Transform3D
			var box: AABB
			if part[1] < 0:
				t = (part[0] as MeshInstance3D).global_transform
				box = (part[0] as MeshInstance3D).mesh.get_aabb()
			else:
				var mmi := part[0] as MultiMeshInstance3D
				t = mmi.global_transform * mmi.multimesh.get_instance_transform(part[1])
				box = mmi.multimesh.mesh.get_aabb()
			var inv := t.affine_inverse()
			if box.grow(0.05).intersects_ray(inv * from, inv.basis * dir) == null:
				continue
			var size := (t.basis * box.size).length()
			if size < best_size:
				best = key
				best_size = size
	return best


## Onde o raio do mouse bate no chao.
func _ground_at(mouse: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var from := cam.project_ray_origin(mouse)
	var dir := cam.project_ray_normal(mouse)
	var d := 0.0
	while d < 200.0:
		var p := from + dir * d
		if p.y <= world.height(p.x, p.z):
			return p
		d += 0.05
	return from + dir * d


func _toggle() -> void:
	on = not on
	visible = on
	world.hotbar.visible = not on
	world.backpack.visible = not on
	_sel = ""
	_drag = false
	_mark()


func _mark() -> void:
	_label.text = HELP + ("" if _sel == "" else "\nselecionado: " + str(props[_sel].nome))
	_box.visible = on and _sel != ""
	if not _box.visible:
		return
	var part: Array = props[_sel].parts[0]
	var box: AABB
	var t: Transform3D
	if part[1] < 0:
		box = (part[0] as MeshInstance3D).mesh.get_aabb()
		t = (part[0] as MeshInstance3D).global_transform
	else:
		var mmi := part[0] as MultiMeshInstance3D
		box = mmi.multimesh.mesh.get_aabb()
		t = mmi.global_transform * mmi.multimesh.get_instance_transform(part[1])
	_box.global_transform = t * Transform3D(Basis.IDENTITY.scaled(box.size), box.get_center())


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_F3 and not e.echo:
		if on or (not is_instance_valid(world.menu) and not world.player.boat):
			_toggle()
		get_viewport().set_input_as_handled()
		return
	if not on:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var cam := get_viewport().get_camera_3d()
			_sel = _pick(cam.project_ray_origin(e.position), cam.project_ray_normal(e.position))
			_drag = _sel != ""
			if _drag:
				_grab = _now(_sel).origin - _ground_at(e.position)
		else:
			if _drag and edits.has(_sel):
				_save()
			_drag = false
		_mark()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and _drag:
		var to := _ground_at(e.position) + _grab
		_state(_sel).para = [to.x, to.z]
		_apply(_sel)
		_mark()
	elif e is InputEventKey and e.pressed and _sel != "":
		match e.physical_keycode:
			KEY_R: _state(_sel).giro -= 7.5
			KEY_T: _state(_sel).giro += 7.5
			KEY_Z: _state(_sel).escala /= 1.06
			KEY_X: _state(_sel).escala *= 1.06
			KEY_DELETE: _state(_sel).apagado = true
			KEY_BACKSPACE: edits.erase(_sel)
			_: return
		_apply(_sel)
		_save()
		if e.physical_keycode == KEY_DELETE:
			_sel = ""
		_mark()
		get_viewport().set_input_as_handled()
