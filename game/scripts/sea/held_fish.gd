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
	var sk := look.skeleton
	var size := smoothstep(0.0, 1.0, _grow) * 0.95 + 0.1
	if _lifts():
		var lying := Fishing.swim_basis(Vector3(-1, 0.02 * sin(_t * 2.0), 0).normalized()).scaled(Vector3.ONE * size)
		_mesh.transform = Transform3D(lying, Fishing.lift_at(id, size)) * Transform3D(Basis.IDENTITY, -_mesh.get_aabb().get_center())
		return
	_mesh.transform = Fishing.by_tail(_mesh, _tail_hand(), Basis.IDENTITY, 0.10 * sin(_t * 4.2), size * Fishing.hang_size(_mesh))


## A mao direita, que vai com o tronco.
func _tail_hand() -> Vector3:
	var sk := look.skeleton
	var i := sk.find_bone("chest")
	return sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * AT


## Depois da animacao: o peixe vai com o corpo, e as maos com ele.
func _hands() -> Dictionary:
	if not _mesh:
		return {}
	_place()
	var t := look.skeleton.global_transform
	if not _lifts():
		return {"R": {"point": t * _tail_hand(), "axis": t.basis.y.normalized(), "weight": _grow, "fingers": t.basis * Vector3(0.5, 0.1, 1)}}
	var out := Fishing.lift_grips(look.skeleton, id, 1.0)
	for hand: String in out:
		out[hand].weight = _grow
	return out
