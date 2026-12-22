class_name LegPin
extends SkeletonModifier3D
## Prende os pes onde o jogo mandar (subir e descer do barco), dobrando joelho e quadril.

## lado ("L"/"R") -> tornozelo, no espaco global
var feet := func() -> Dictionary: return {}


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	var all: Dictionary = feet.call()
	for side: String in all:
		var up := _bone(sk, "thigh", side)
		var low := _bone(sk, "shin", side)
		var foot := _bone(sk, "foot", side)
		var a := sk.get_bone_global_pose(up)
		var b := sk.get_bone_global_pose(low)
		var la := sk.get_bone_global_rest(up).origin.distance_to(sk.get_bone_global_rest(low).origin)
		var lb := sk.get_bone_global_rest(low).origin.distance_to(sk.get_bone_global_rest(foot).origin)
		var dir: Vector3 = inv * (all[side] as Vector3) - a.origin
		var d := clampf(dir.length(), absf(la - lb) + 0.02, la + lb - 0.002)
		dir = dir.normalized()
		var pole := Vector3(0.12 if side == "L" else -0.12, 0.0, 1.0).slide(dir).normalized()  # joelho para a frente
		var k := (la * la - lb * lb + d * d) / (2.0 * d)
		var knee := a.origin + dir * k + pole * sqrt(maxf(0.0, la * la - k * k))
		a.basis = _aim(a.basis, b.origin - a.origin, knee - a.origin)
		sk.set_bone_global_pose(up, a)
		b = sk.get_bone_global_pose(low)
		b.basis = _aim(b.basis, sk.get_bone_global_pose(foot).origin - b.origin, a.origin + dir * d - knee)
		sk.set_bone_global_pose(low, b)
		var c := sk.get_bone_global_pose(foot)
		c.basis = sk.get_bone_global_rest(foot).basis  # sola reta
		sk.set_bone_global_pose(foot, c)


func _bone(sk: Skeleton3D, part: String, side: String) -> int:
	var i := sk.find_bone(part + "." + side)
	return i if i >= 0 else sk.find_bone(part + "_" + side)


func _aim(b: Basis, from: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(from.normalized(), to.normalized())) * b
