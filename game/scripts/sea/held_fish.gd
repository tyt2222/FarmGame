class_name HeldFish
extends Node
## O peixe escolhido na barra: os pequenos pelo rabo, com uma mao so; os grandes acima da cabeca, com as duas. Serve ao jogador e
## aos amigos.

const AT := Vector3(-0.33, 0.86, 0.16)     # a mao que segura o rabo, no espaco do personagem em repouso

var look: ModularCharacter
var id := ""
var _mesh: MeshInstance3D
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


func _lifts() -> bool:
	return Fishing.kind(id).get("lift", false)


func _place() -> void:
	var size := smoothstep(0.0, 1.0, _grow) * 0.95 + 0.1
	if _lifts():
		var lying := Fishing.laid(id, size, 0.02 * sin(_t * 2.0)).scaled(Vector3.ONE * size)
		_mesh.transform = _body() * Transform3D(lying, Fishing.lift_at(id, size)) * Transform3D(Basis.IDENTITY, -_mesh.get_aabb().get_center())
		return
	_mesh.transform = Fishing.by_tail(id, _body() * AT, Basis.IDENTITY, 0.10 * sin(_t * 4.2), size * Fishing.hang_size(_mesh))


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
		return {"R": {"point": t * (_body() * AT), "axis": t.basis.y.normalized(), "weight": _grow, "thumb": true, "grasp": true, "fingers": t.basis * Vector3(0.5, 0.1, 1)}}
	var out := Fishing.lift_grips(look.skeleton, id, 1.05, _body())
	for hand: String in out:
		out[hand].weight = _grow
	return out
