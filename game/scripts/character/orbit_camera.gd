class_name OrbitCamera
extends Camera3D
## Camera alta que segue o alvo. Segurar o botao direito e arrastar gira e inclina; o scroll aproxima.

const FAR := 1100.0       # alem do fim do mar, que se desfaz na nevoa do horizonte

@export var target: Node3D
@export var distance := 11.5
@export var distance_min := 4.0
@export var distance_max := 17.0
@export var zoom_step := 1.12  # quanto cada passo do scroll multiplica a distancia
@export var focus_height := 0.2
@export var degrees_per_pixel := 0.225
@export var pitch_min := 32.0
@export var pitch_max := 60.0
@export var smoothing := 22.0

var yaw := 0.0        # graus
var pitch := 45.0
var _yaw_now := 0.0
var _pitch_now := 45.0
var _distance_now := 11.5
var lead := Vector3.ZERO  # desvio do foco, para enquadrar tambem a boia na pesca
var _lead_now := Vector3.ZERO
var closeness := 1.0      # multiplica a distancia por um momento, sem mexer no zoom escolhido
var _press_pos := Vector2.ZERO
var eyes := Callable()     # em primeira pessoa: devolve onde estao os olhos (Chart)
var first := 0.0          # 0 a camera de sempre, 1 nos olhos
var _eyes_at := Transform3D.IDENTITY
var turning := false      # com o botao direito apertado


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF  # anda a cada quadro; interpolada, a imagem treme
	fov = 50.0
	far = FAR
	_yaw_now = yaw
	_pitch_now = pitch
	_distance_now = distance


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed:
			_press_pos = e.position
			turning = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_release()
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var k := 1.0 / zoom_step if e.button_index == MOUSE_BUTTON_WHEEL_UP else zoom_step
		distance = clampf(distance * k, distance_min, distance_max)
	elif e is InputEventMouseMotion and turning:
		yaw -= e.screen_relative.x * degrees_per_pixel
		pitch = clampf(pitch + e.screen_relative.y * degrees_per_pixel, pitch_min, pitch_max)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_release()


func _release() -> void:
	if not turning:
		return
	turning = false
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_inside_tree():
			get_viewport().warp_mouse(_press_pos)


func _process(delta: float) -> void:
	var k := 1.0 - exp(-smoothing * delta)
	_yaw_now = lerpf(_yaw_now, yaw, k)
	_pitch_now = lerpf(_pitch_now, pitch, k)
	_distance_now = lerpf(_distance_now, distance * closeness, 1.0 - exp(-(12.0 if closeness == 1.0 else 4.0) * delta))
	_lead_now = _lead_now.lerp(lead, 1.0 - exp(-3.0 * delta))
	var focus := target.get_global_transform_interpolated().origin + Vector3.UP * focus_height + _lead_now
	var b := Basis.from_euler(Vector3(-deg_to_rad(_pitch_now), deg_to_rad(_yaw_now), 0))
	global_transform = Transform3D(b, focus + b.z * _distance_now)
	first = move_toward(first, 1.0 if eyes.is_valid() else 0.0, delta / 0.4)
	if first > 0.0:
		if eyes.is_valid():
			_eyes_at = eyes.call()
		global_transform = global_transform.interpolate_with(_eyes_at, smoothstep(0.0, 1.0, first))


## Direcao no chao correspondente a um comando da tela (x = direita, y = baixo).
func ground_direction(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, deg_to_rad(_yaw_now))
