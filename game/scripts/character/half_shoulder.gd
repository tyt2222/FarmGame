class_name HalfShoulder
extends SkeletonModifier3D
## O osso da axila gira metade do que o braco gira, e as formas "erguido_<lado>_<pose>" (tools/raised.py) poem a pele e a roupa no lugar
## conforme ele sobe: sem isso a malha so estica entre o tronco e o braco. Fica sempre por ultimo, depois de tudo que mexe nos bracos.

## Para onde o braco esquerdo aponta em cada forma (x para fora, y para cima, z para a frente): POSES de tools/raised.py, na mesma ordem.
const POSES := [Vector3(0.25, 0.0, 0.97), Vector3(0.29, 0.57, 0.77), Vector3(0.30, 0.74, 0.60), Vector3(0.45, 0.89, 0.10), Vector3(1, 0, 0)]
const NONE := [Vector3(0.559, -0.829, 0.0), Vector3(0.4, -0.7, 0.6), Vector3(0.4, -0.7, -0.6)]      # por aqui o braco esta baixo: forma nenhuma

const LONGER := 0.1      # m que a forma "braco_<lado>" estica o braco: LONGER de tools/raised.py

static var _keys := {}      # malha -> indices das formas, na ordem L0, L1... R4, braco L, braco R (-1: nao tem)

var aims := [Vector3.ZERO, Vector3.ZERO]      # para onde cada braco aponta, no espaco do peito em repouso, para testes
var rolls := [0.0, 0.0]                       # quanto cada um gira em volta de si mesmo, para testes
var _bones := []      # [axila, braco, antebraco, mao] de cada lado


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if _bones.is_empty():
		for side: String in ["L", "R"]:
			_bones.append([RowGrip.find(sk, "axila", side), RowGrip.find(sk, "upperarm", side), RowGrip.find(sk, "forearm", side), RowGrip.find(sk, "hand", side)])
	var want := PackedFloat32Array()
	for k in 2:
		var pair: Array = _bones[k]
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
		aims[k] = sk.get_bone_global_rest(sk.get_bone_parent(pair[1])).basis.get_rotation_quaternion() * (turn * along)
		rolls[k] = angle
		want.append_array(_mix(aims[k] * Vector3(1.0 if k == 0 else -1.0, 1, 1)))
	for pair: Array in _bones:
		var longer := 0.0
		for i: int in [pair[2], pair[3]]:
			longer += sk.get_bone_pose_position(i).length() - sk.get_bone_rest(i).origin.length()
		want.append(maxf(0.0, longer) / LONGER if longer > 0.001 else 0.0)
	_shape(sk, want)


## Quanto de cada forma para um braco que aponta para la: a mais perto manda, e as outras somem aos poucos.
func _mix(aim: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var sum := 0.0
	for list: Array in [POSES, NONE]:
		for d: Vector3 in list:
			var w := 1.0 / pow(aim.angle_to(d) + 0.02, 3.0)
			sum += w
			if list == POSES:
				out.append(w)
	for i in out.size():
		out[i] = smoothstep(0.02, 0.10, out[i] / sum) * out[i] / sum
	return out


func _shape(sk: Skeleton3D, want: PackedFloat32Array) -> void:
	for m in sk.get_children():
		if not m is MeshInstance3D or not m.mesh:
			continue
		if not _keys.has(m.mesh):
			var found := PackedInt32Array()
			for side: String in ["L", "R"]:
				for i in POSES.size():
					found.append(m.find_blend_shape_by_name("erguido_%s_%d" % [side, i]))
			for side: String in ["L", "R"]:
				found.append(m.find_blend_shape_by_name("braco_" + side))
			_keys[m.mesh] = found
		var keys: PackedInt32Array = _keys[m.mesh]
		for i in keys.size():
			if keys[i] >= 0 and absf(m.get_blend_shape_value(keys[i]) - want[i]) > (0.01 if want[i] > 0.0 else 0.0):
				m.set_blend_shape_value(keys[i], want[i])
