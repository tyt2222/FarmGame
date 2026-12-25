class_name Filters
extends CanvasLayer
## Os filtros da imagem, por baixo da interface: o jogador troca no menu do Esc ou com F9. O Music guarda a escolha e chama use().
## Cada um diz a resolucao do 3D (lines: linhas de altura; scale: fracao da tela; nada: a do menu), o traco (pixel_ink) e o shader da tela.

const ALL := {
	"Nenhum": {},
	"Pixel": {"scale": 0.5, "ink": [0.52, Color(0.030, 0.014, 0.022)]},
	"Retrô": {"lines": 360.0, "ink": [0.62, Color(0.045, 0.014, 0.060)], "screen": "filter_retro"},
	"Aquarela": {"ink": [0.40, Color(0.060, 0.030, 0.035)], "screen": "filter_paint"},
	"Miniatura": {"screen": "filter_toy"},
}
const START := "Pixel"

var now := START
var ink: MeshInstance3D
var _sheet := ColorRect.new()
var _tag := Label.new()
var _tag_layer := CanvasLayer.new()
var _focus := 0.55
var menu_scale := 1.0    # a "Resolucao do 3D" do menu


func _ready() -> void:
	layer = -1
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_tag_layer.layer = 9
	add_child(_tag_layer)
	_tag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tag.position.y = 26
	_tag.add_theme_font_size_override("font_size", 24)
	_tag.add_theme_color_override("font_color", Color("#f6ead2"))
	_tag.add_theme_constant_override("outline_size", 10)
	_tag.add_theme_color_override("font_outline_color", Color("#241a1e"))
	_tag.modulate.a = 0.0
	_tag_layer.add_child(_tag)
	get_tree().root.size_changed.connect(func() -> void: use(now))


static func after(name: String) -> String:
	var names := ALL.keys()
	return names[(names.find(name) + 1) % names.size()]


## Este filtro decide a resolucao do 3D, e nao a opcao do menu?
static func own_size(name: String) -> bool:
	return ALL[name].has("scale") or ALL[name].has("lines")


func use(name: String) -> void:
	now = name
	var f: Dictionary = ALL[name]
	var view := get_tree().root
	var size: float = f.get("scale", menu_scale)
	if f.has("lines"):   # pixel sempre do mesmo tamanho e inteiro: 2 na tela de 720, 3 na de 1080
		size = 1.0 / maxf(roundf(view.size.y / (f.lines as float)), 1.0)
	view.scaling_3d_scale = size
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST if own_size(name) else Viewport.SCALING_3D_MODE_BILINEAR
	ink.visible = f.has("ink")
	if ink.visible:
		var mat := (ink.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("dark", f.ink[0])
		mat.set_shader_parameter("tone", Vector3(f.ink[1].r, f.ink[1].g, f.ink[1].b))
	_sheet.visible = f.has("screen")
	if _sheet.visible:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % f.screen)
		mat.set_shader_parameter("grain", 1.0 / size)
		if f.screen == "filter_paint":
			mat.set_shader_parameter("noise_tex", load("res://assets/textures/grain.png"))
		_sheet.material = mat


## O nome do filtro no alto da tela, por um instante.
func tell() -> void:
	_tag.text = "Filtro: " + now
	_tag.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(_tag, "modulate:a", 0.0, 0.5)


## A miniatura deixa nitido o lugar de quem joga.
func _process(delta: float) -> void:
	if now != "Miniatura":
		return
	var to := 0.55
	var cam := get_viewport().get_camera_3d()
	var player = Net.world.get("player") if is_instance_valid(Net.world) else null
	if cam and is_instance_valid(player) and player is Node3D and player.is_inside_tree():
		var at: Vector3 = player.global_position + Vector3.UP * 0.8
		if not cam.is_position_behind(at):
			to = clampf(cam.unproject_position(at).y / get_viewport().get_visible_rect().size.y, 0.3, 0.8)
	_focus = lerpf(_focus, to, 1.0 - exp(-4.0 * delta))
	(_sheet.material as ShaderMaterial).set_shader_parameter("focus", _focus)
