class_name HeldFish
extends Node
## O peixe escolhido na barra: os pequenos pelo rabo, com uma mao so; os grandes acima da cabeca, com as duas. Serve ao jogador e
## aos amigos.

const AT := Vector3(-0.30, 0.80, 0.23)     # a mao que segura o rabo, no espaco do personagem em repouso

var look: ModularCharacter
var id := ""
var _cm := 0.0
var _mesh: MeshInstance3D
var _grip := RowGrip.new()


func _ready() -> void:
	_grip.grips = _hands
	_grip.active = false
	look.skeleton.add_child(_grip)


## kg: o peso dele, que da o tamanho; sem ele, o do meio da especie.
func hold(fish: String, kg := 0.0) -> void:
	var cm := Fish.length_of(fish, kg) if fish != "" else 0.0
	if fish == id and cm == _cm:
		return
	id = fish
	_cm = cm
	if _mesh:
		_mesh.queue_free()
		_mesh = null
	_grip.active = id != ""
	if id == "":
		return
	_mesh = FishModel.make_fish(id)
	look.skeleton.add_child(_mesh)
	_place()


func _lifts() -> bool:
	return Fish.kind(id).get("lift", false)


func _size() -> float:
	return FishModel.lift_size(id, _cm)


func _place() -> void:
	if _lifts():
		var size := _size()
		var lying := FishModel.laid(id, size).scaled(Vector3.ONE * size)
		_mesh.transform = _body() * Transform3D(lying, FishModel.lift_at(id, size)) * Transform3D(Basis.IDENTITY, -_mesh.get_aabb().get_center())
		return
	_mesh.transform = FishModel.by_tail(id, _body() * AT, Basis.IDENTITY, 0.0, FishModel.hang_size(id, _cm, 0.58))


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
	return FishModel.lift_grips(look.skeleton, id, _size(), _body())
