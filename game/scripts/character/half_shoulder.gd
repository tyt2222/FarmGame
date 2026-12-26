class_name HalfShoulder
extends SkeletonModifier3D
## O osso da axila gira metade do que o braco gira: com o braco erguido, a pele e a manga dobram em duas etapas e nao murcham na junta.
## Fica sempre por ultimo, depois de tudo que mexe nos bracos (INTERNAL_MODE_BACK).

var _bones := []      # [axila, braco] de cada lado


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if _bones.is_empty():
		for side: String in ["L", "R"]:
			_bones.append([RowGrip.find(sk, "axila", side), RowGrip.find(sk, "upperarm", side)])
	for pair: Array in _bones:
		var rest := sk.get_bone_rest(pair[1])
		var now := sk.get_bone_pose(pair[1])
		var was := rest.basis.get_rotation_quaternion()
		var turn := now.basis.get_rotation_quaternion() * was.inverse()
		# primeiro para onde o braco aponta, depois o giro em volta dele: metade de cada um, sempre pelo caminho mais curto
		var along := (was * Vector3.UP).normalized()
		var swing := Quaternion(along, (turn * along).normalized())
		var roll := swing.inverse() * turn
		var angle := wrapf(2.0 * atan2(Vector3(roll.x, roll.y, roll.z).dot(along), roll.w), -PI, PI)
		var half := Quaternion.IDENTITY.slerp(swing, 0.5) * Quaternion(along, angle * 0.5)
		sk.set_bone_pose_position(pair[0], rest.origin.lerp(now.origin, 0.5))
		sk.set_bone_pose_rotation(pair[0], half * was)
