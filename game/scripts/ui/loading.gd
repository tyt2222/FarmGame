class_name Cover
extends CanvasLayer
## A pintura que cobre a tela enquanto a ilha e montada (autoload Loading). Ao abrir o jogo ela continua a imagem do Godot
## (boot_splash, a mesma figura) e se desfaz em cima do menu; go() troca de cena por baixo dela.

const PICTURE := "res://assets/ui/abertura.png"      # gravada por: dev.py testar abertura/pintura --fotos

var busy := false
var _face := Control.new()
var _picture: Texture2D
var _t := 0.0


func _ready() -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(PICTURE):
		_picture = load(PICTURE)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_STOP
	_face.draw.connect(_paint)
	add_child(_face)
	_first()


## O jogo acabou de abrir: a ilha fica pronta antes do primeiro quadro.
func _first() -> void:
	await get_tree().process_frame
	var home := get_tree().current_scene
	if home and home.get("menu") != null:
		await get_tree().process_frame
		await _lift(0.7)
	elif not busy:
		visible = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_face.queue_redraw()


func _lift(seconds: float) -> void:
	var fade := create_tween()
	fade.tween_property(_face, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE)
	await fade.finished
	if not busy:
		visible = false


## Cobre a tela, troca de cena e descobre quando a nova ja foi desenhada. O jogo de antes fica parado enquanto isso.
func go(path: String) -> void:
	if busy:
		return
	busy = true
	visible = true
	_face.modulate.a = 0.0
	get_tree().paused = true
	var fade := create_tween()
	fade.tween_property(_face, "modulate:a", 1.0, 0.18)
	await fade.finished
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	_lift(0.4)


func _paint() -> void:
	var size := _face.size
	_face.draw_rect(Rect2(Vector2.ZERO, size), Color("#4a4468"))
	if _picture:      # cobre a tela toda, cortando o que sobra
		var big := _picture.get_size() * maxf(size.x / _picture.get_width(), size.y / _picture.get_height())
		_face.draw_texture_rect(_picture, Rect2((size - big) * 0.5, big), false)
	if not busy:
		return
	var font := _face.get_theme_default_font()
	var text := "Carregando a ilha..."
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var tag := Rect2(size - Vector2(wide + 84.0, 84.0), Vector2(wide + 48.0, 48.0))
	Hotbar.blob(_face, Rect2(tag.position + Vector2(0, 4), tag.size), Vector4(16, 19, 21, 18), Color(0, 0, 0, 0.25), 0.8, 3.0)
	Hotbar.blob(_face, tag, Vector4(16, 19, 21, 18), Speech.PAPER, 0.8, 3.0)
	_face.draw_string(font, tag.position + Vector2(24, 33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#4a2f22"))
