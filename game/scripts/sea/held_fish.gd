class_name HeldFish
extends Node
## O peixe escolhido na barra: os pequenos pelo rabo, com uma mao so; os grandes acima da cabeca, com as duas. Serve ao jogador e
## aos amigos.

const AT := Vector3(-0.30, 0.80, 0.23)     # a mao que segura o rabo, no espaco do personagem em repouso

var look: ModularCharacter
var id := ""
var _mesh: MeshInstance3D
var _grip := RowGrip.new()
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
	_mesh = Fishing.make_fish(id)
	look.skeleton.add_child(_mesh)
	_place()


func _process(delta: float) -> void:
	if not _mesh:
		return
	_t += delta
	# de vez em quando ainda se debate
	_mesh.set_blend_shape_value(0, sin(_t * 22.0) * 0.7 * maxf(0.0, sin(_t * 1.1) - 0.8) * 5.0)


func _lifts() -> bool:
	return Fishing.kind(id).get("lift", false)


func _size() -> float:
	return maxf(1.05, Fishing.lift_size(id, 0.0))


func _place() -> void:
	var size := 1.05
	if _lifts():
		size = _size()
		var lying := Fishing.laid(id, size, 0.02 * sin(_t * 2.0)).scaled(Vector3.ONE * size)
		_mesh.transform = _body() * Transform3D(lying, Fishing.lift_at(id, size)) * Transform3D(Basis.IDENTITY, -_mesh.get_aabb().get_center())
		return
	_mesh.transform = Fishing.by_tail(id, _body() * AT, Basis.IDENTITY, 0.10 * sin(_t * 4.2), size * Fishing.hang_size(_mesh, id))


## Quanto o tronco se mexeu: o peixe vai com ele, mas gira so a metade.
func _body() -> Transform3D:
	var sk := look.skeleton
	var i := sk.find_bone("chest")
	var rest := sk.get_bone_global_rest(i)
	var now := sk.get_bone_global_pose(i)
	var turn := (now.basis * rest.basis.inverse()).get_rotation_quaternion()
	return Transform3D(Basis(Quaternion.IDENTITY.slerp(turn, 0.5)), now.origin) * Transform3D(Basis.IDENTITY, -rest.origin)


## Depois da animacao: o peixe vai com o corpo, e as maos com ele.
func _hands() -> Dictionary:
	if not _mesh:
		return {}
	_place()
	var t := look.skeleton.global_transform
	if not _lifts():
		return {"R": {"point": t * (_body() * AT), "axis": t.basis.y.normalized(), "thumb": true, "grasp": true, "free": true, "pole": Vector3(0.35, -1.0, -0.7), "fingers": t.basis * Vector3(0.2, 0.1, 1)}}
	return Fishing.lift_grips(look.skeleton, id, _size(), _body())
