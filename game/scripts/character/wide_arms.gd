class_name WideArms
extends SkeletonModifier3D
## Em corpo robusto os bracos abrem um pouco: as animacoes foram feitas no corpo magro, e a mao entrava no quadril.

const OPEN := {"maos_na_cintura": 0.24}      # rad com robusto = 1
const USUAL := 0.07
const SHIFT := {"feminino": -0.013, "robusto": 0.014}      # m que o ombro vai para fora em cada corpo: pelo osso, e nao pela malha, para valer com o braco em qualquer posicao

var look: ModularCharacter
var _open := USUAL


func _process_modification_with_delta(delta: float) -> void:
	var wide: float = look.shape.robusto
	var out := float(look.shape.feminino) * SHIFT.feminino + wide * SHIFT.robusto
	for side: String in ["L", "R"]:
		var i := RowGrip.find(get_skeleton(), "upperarm", side)
		var chest_rest := get_skeleton().get_bone_global_rest(get_skeleton().get_bone_parent(i)).basis
		get_skeleton().set_bone_pose_position(i, get_skeleton().get_bone_rest(i).origin + chest_rest.inverse() * Vector3(out if side == "L" else -out, 0, 0))
	if wide <= 0.0 or not look.anim:
		return
	_open = move_toward(_open, OPEN.get(str(look.anim.current_animation), USUAL), delta * 0.4)
	var angle := wide * _open
	var sk := get_skeleton()
	var chest := sk.find_bone("chest")
	var front := (sk.get_bone_global_pose(chest).basis * sk.get_bone_global_rest(chest).basis.inverse()).z.normalized()
	for side: String in ["L", "R"]:
		var i := sk.find_bone("upperarm." + side)
		if i < 0:
			i = sk.find_bone("upperarm_" + side)
		var p := sk.get_bone_global_pose(i)
		p.basis = Basis(front, angle if side == "L" else -angle) * p.basis
		sk.set_bone_global_pose(i, p)
