class_name OrbitCamera
extends Camera3D
## Camera alta que segue o alvo. Segurar o botao direito e arrastar gira e inclina.

@export var target: Node3D
@export var distance := 11.5
@export var focus_height := 0.2
@export var degrees_per_pixel := 0.225
@export var pitch_min := 32.0
@export var pitch_max := 78.0
@export var smoothing := 22.0

var yaw := 0.0        # graus
var pitch := 45.0
var _yaw_now := 0.0
var _pitch_now := 45.0
var _press_pos := Vector2.ZERO


func _ready() -> void:
	fov = 50.0
	far = 160.0
	_yaw_now = yaw
	_pitch_now = pitch


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed:
			_press_pos = e.position
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_release()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.screen_relative.x * degrees_per_pixel
		pitch = clampf(pitch + e.screen_relative.y * degrees_per_pixel, pitch_min, pitch_max)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_release()


func _release() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_inside_tree():
			get_viewport().warp_mouse(_press_pos)


func _process(delta: float) -> void:
	var k := 1.0 - exp(-smoothing * delta)
	_yaw_now = lerpf(_yaw_now, yaw, k)
	_pitch_now = lerpf(_pitch_now, pitch, k)
	var focus := target.get_global_transform_interpolated().origin + Vector3.UP * focus_height
	var b := Basis.from_euler(Vector3(-deg_to_rad(_pitch_now), deg_to_rad(_yaw_now), 0))
	global_transform = Transform3D(b, focus + b.z * distance)


## Direcao no chao correspondente a um comando da tela (x = direita, y = baixo).
func ground_direction(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, deg_to_rad(_yaw_now))
