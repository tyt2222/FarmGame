class_name HeldFish
extends Node
## O peixe escolhido na barra, carregado nos bracos. Serve ao jogador e aos amigos.

const AT := Vector3(0, 0.82, 0.33)     # meio do peixe, no espaco do personagem em repouso

var look: ModularCharacter
var id := ""
var _mesh: MeshInstance3D
var _middle := Vector3.ZERO
var _long := 0.4
var _grip := RowGrip.new()
var _grow := 0.0
var _t := 0.0


func _ready() -> void:
	_grip.grips = _hands
	_grip.active = false
	look.skeleton.add_child(_grip)


func hold(fish: String) -> void:
	if fish == id:
		return
	id = fish
	if _mesh:
		_mesh.queue_free()
		_mesh = null
	_grip.active = id != ""
	if id == "":
		return
	_mesh = Fishing.make_part("peixe_" + id)
	var box := _mesh.get_aabb()
	_middle = box.get_center()
	_long = box.size.y
	_grow = 0.0
	look.skeleton.add_child(_mesh)
	_place()


func _process(delta: float) -> void:
	if not _mesh:
		return
	_t += delta
	_grow = minf(1.0, _grow + delta / 0.25)
	# de vez em quando ainda se debate
	_mesh.set_blend_shape_value(0, sin(_t * 22.0) * 0.7 * maxf(0.0, sin(_t * 1.1) - 0.8) * 5.0)


func _place() -> void:
	var sk := look.skeleton
	var i := sk.find_bone("chest")
	var moved := sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()
	var turn := Fishing.swim_basis(Vector3(-1, 0.10, 0).normalized()) * Basis(Vector3.UP, -0.25)
	var size := smoothstep(0.0, 1.0, _grow) * 1.05 + 0.1
	_mesh.transform = moved * Transform3D(turn.scaled(Vector3.ONE * size), AT) * Transform3D(Basis.IDENTITY, -_middle)


## Depois da animacao: o peixe vai com o tronco e as maos, por baixo dele.
func _hands() -> Dictionary:
	if not _mesh:
		return {}
	_place()
	var t := look.skeleton.global_transform * _mesh.transform
	var face := look.skeleton.global_transform.basis.orthonormalized()
	var out := {}
	for hand: String in ["R", "L"]:
		var side := (1.0 if hand == "R" else -1.0) * minf(_long * 0.26, 0.15)
		out[hand] = {"point": t * (_middle + Vector3(0, side, 0)) + face * Vector3(0, -0.05, -0.05), "axis": face.x, "weight": _grow, "fingers": face * Vector3(0, 1, 0.35)}
	return out
