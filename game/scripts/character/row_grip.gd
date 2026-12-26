class_name RowGrip
extends SkeletonModifier3D
## Leva as maos ate os cabos dos remos, qualquer que seja a altura do personagem.

const PALM := 0.045  # do pulso ao centro do punho fechado
const HOLLOW := Vector2(0.065, 0.054)  # com "grasp": do pulso ao vao da mao fechada, para os dedos e para a palma (HOLLOW de new_body.py)

## lado ("L"/"R") -> {point, axis, weight?, shrug? (m que o ombro pode subir), stretch? (m que o braco pode esticar, por igual, depois do ombro), grasp? (a mao fecha em volta do cabo; menos que 1: espalmada, em concha), thumb?, fingers?, pole? (para onde vai o cotovelo; x: para fora), free? (a mao gira em volta do cabo ate alinhar com o antebraco), bend? (rad que o pulso pode dobrar; o resto cede como em slant), slant? (rad que o cabo pode passar torto pela mao, para nao quebrar o pulso), fist? (quanto fecha, mesmo sem peso)} no espaco global: onde a mao segura, a direcao do cabo, quanto obedece e se a largura da mao vai para +axis e para onde apontam os dedos (senao, para longe do ombro)
var grips := func() -> Dictionary: return {}
## Inclina o corpo antes das maos: osso -> Vector2(para a frente, giro para a esquerda dele) ou Vector3 (e quanto cai para a direita dele), em graus. Os ossos de cima acompanham
var body := func() -> Dictionary: return {}
## Depois de cada mao: lado, onde ela estaria com peso 1 e onde ficou, no espaco global. Para prender uma ferramenta nela.
var held := Callable()
var _twists := {}         # lado -> giro da mao em volta do antebraco no quadro anterior
var _closed := {}         # lado -> quanto a mao esta fechada
var fists := {}          # lado -> centro do punho no espaco do peito em repouso, para testes
var wrist_bend := {}     # lado -> quanto o pulso dobra (rad), para testes
var turned := {}         # lado -> giro da mao, para testes
var reach_error := 0.0  # quanto faltou para alcancar o cabo (m), para testes


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	var bend: Dictionary = body.call()
	for part: String in ["spine", "chest", "head"]:
		if bend.has(part):
			var i := sk.find_bone(part)
			var p := sk.get_bone_global_pose(i)
			var side: float = bend[part].z if bend[part] is Vector3 else 0.0
			p.basis = Basis(Vector3.BACK, deg_to_rad(side)) * Basis(Vector3.UP, deg_to_rad(bend[part].y)) * Basis(Vector3.RIGHT, deg_to_rad(bend[part].x)) * p.basis
			sk.set_bone_global_pose(i, p)
	var chest := sk.find_bone("chest")
	var to_rest := sk.get_bone_global_rest(chest) * sk.get_bone_global_pose(chest).affine_inverse()
	var all: Dictionary = grips.call()
	reach_error = 0.0
	for side: String in _closed.keys():
		if not all.get(side, {}).has("grasp"):
			_close(sk, side, 0.0)
	for side: String in all:
		var up := find(sk, "upperarm", side)
		var fore := find(sk, "forearm", side)
		var hand := find(sk, "hand", side)
		var point: Vector3 = inv * (all[side].point as Vector3)
		var axis: Vector3 = (inv.basis * (all[side].axis as Vector3)).normalized()
		var a := sk.get_bone_global_pose(up)
		var b := sk.get_bone_global_pose(fore)
		var c := sk.get_bone_global_pose(hand)
		var free := [sk.get_bone_pose_rotation(up), sk.get_bone_pose_rotation(fore), sk.get_bone_pose_rotation(hand)]
		# o braco parte do repouso, e nao da animacao: senao herdava a torcao dela e a pele do ombro torcia junto
		sk.set_bone_pose_rotation(up, sk.get_bone_rest(up).basis.get_rotation_quaternion())
		sk.set_bone_pose_rotation(fore, sk.get_bone_rest(fore).basis.get_rotation_quaternion())
		a = sk.get_bone_global_pose(up)
		b = sk.get_bone_global_pose(fore)
		var la := sk.get_bone_global_rest(up).origin.distance_to(sk.get_bone_global_rest(fore).origin)
		var lb := sk.get_bone_global_rest(fore).origin.distance_to(sk.get_bone_global_rest(hand).origin)
		# a mao fica atravessada no cabo, apontando do ombro para ele
		var toward: Vector3 = inv.basis * (all[side].fingers as Vector3) if all[side].has("fingers") else point - a.origin
		if toward.normalized().slide(axis).length() < 0.05:   # dedos ao longo do cabo nao dizem para onde a palma vira
			toward = point - a.origin
		var to := toward.slide(axis).normalized()
		var grasp := float(all[side].get("grasp", 0.0))
		var hollow := to * PALM
		var slant: float = all[side].get("slant", 0.0)
		var spins: bool = all[side].get("free", false)
		var most: float = all[side].get("bend", PI)
		var again := 4 if spins or slant > 0.0 or most < PI else 1
		var straight := to
		var shaft := axis
		var dir := Vector3.ZERO
		var d := 0.0
		var elbow := Vector3.ZERO
		var most_up: float = all[side].get("shrug", 0.0) * all[side].get("weight", 1.0)      # a soma de todas as passadas
		var most_long: float = all[side].get("stretch", 0.0) * all[side].get("weight", 1.0)
		for round in again:
			if round > 0:      # a mao cede para o lado do antebraco, e o cabo passa inclinado por ela
				var arm_dir := (a.origin + dir * d - elbow).normalized()
				if spins and arm_dir.slide(shaft).length() > 0.15:      # em volta do cabo, a mao vira para onde o antebraco aponta
					straight = arm_dir.slide(shaft).normalized()
				var bent := straight.angle_to(arm_dir)
				to = straight.slerp(arm_dir, clampf(maxf(slant, bent - most) / maxf(bent, 0.001), 0.0, 1.0))
				axis = shaft.slide(to).normalized()
			if grasp > 0.0:      # com thumb a largura da mao segue axis, e a palma fica certa
				hollow = to * HOLLOW.x + to.cross(axis) * HOLLOW.y * lerpf(0.4, 1.0, grasp) * (1.0 if side == "L" else -1.0)
			var wrist := point - hollow
			dir = wrist - a.origin
			var lack := minf(dir.length() - (la + lb - 0.002), most_up)
			if lack > 0.0:      # o ombro sobe com o braco
				most_up -= lack
				a.origin += dir.normalized() * lack
				sk.set_bone_global_pose(up, a)
				b = sk.get_bone_global_pose(fore)
				dir = wrist - a.origin
			var more := minf(dir.length() - (la + lb - 0.002), most_long)
			if more > 0.0:      # a malha acompanha pela forma "braco_<lado>" (half_shoulder.gd)
				most_long -= more
				var k_long := (la + lb + more) / (la + lb)
				la *= k_long
				lb *= k_long
				sk.set_bone_pose_position(fore, sk.get_bone_rest(fore).origin.normalized() * la)
				sk.set_bone_pose_position(hand, sk.get_bone_rest(hand).origin.normalized() * lb)
				b = sk.get_bone_global_pose(fore)
			d = clampf(dir.length(), absf(la - lb) + 0.01, la + lb - 0.002)
			lack = dir.length() - d
			dir = dir.normalized()
			# cotovelo para baixo e para fora
			var out := 1.0 if side == "L" else -1.0
			var bow: Vector3 = all[side].get("pole", Vector3(0.75, -1.0, -0.25))
			var aside := Vector3(out * bow.x, bow.y, bow.z)
			var pole := (to_rest.basis.inverse() * aside if all[side].has("pole") else aside).slide(dir).normalized()
			var k := (la * la - lb * lb + d * d) / (2.0 * d)
			elbow = a.origin + dir * k + pole * sqrt(maxf(0.0, la * la - k * k))
			if round == again - 1:
				reach_error = maxf(reach_error, lack * all[side].get("weight", 1.0))
		var end := a.origin + dir * d
		fists[side] = to_rest * (end + hollow)
		a.basis = _aim(a.basis, b.origin - a.origin, elbow - a.origin)
		sk.set_bone_global_pose(up, a)
		b = sk.get_bone_global_pose(fore)
		b.basis = _aim(b.basis, sk.get_bone_global_pose(hand).origin - b.origin, end - elbow)
		sk.set_bone_global_pose(fore, b)
		c = sk.get_bone_global_pose(hand)
		var rest := sk.get_bone_global_rest(hand).basis
		var width := Vector3(0, 0, 1)  # largura da mao na pose de repouso: e ela que corre ao longo do cabo
		var along := axis if all[side].get("thumb", false) or (c.basis * rest.inverse() * width).dot(axis) > 0.0 else -axis
		var from := Basis(rest.y.normalized(), width, rest.y.normalized().cross(width))
		c.basis = Basis(to, along, to.cross(along)) * from.inverse() * rest
		# o antebraco gira junto metade do que a mao gira, como de verdade: nada de pulso torcido
		var pose := sk.get_bone_global_pose(fore)
		var set_ := (sk.get_bone_global_rest(fore).basis.inverse() * rest).get_rotation_quaternion()
		var spun := (pose.basis.inverse() * c.basis).get_rotation_quaternion() * set_.inverse()
		var last: float = _twists.get(side, 0.0)      # perto de meia volta, continua para o lado em que ja estava girando
		var twist := wrapf(2.0 * atan2(spun.y, spun.w), last - PI, last + PI)
		if absf(twist) > PI * 1.25:
			twist = wrapf(twist, -PI, PI)
		_twists[side] = twist
		pose.basis = pose.basis * Basis(Vector3.UP, twist * 0.5)
		sk.set_bone_global_pose(fore, pose)
		# so o giro: pela pose global, uma sobra minima de arredondamento fazia o Godot recusar o giro da mao naquele quadro
		var arm := sk.get_bone_global_pose(sk.get_bone_parent(hand)).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(hand, arm.inverse() * c.basis.get_rotation_quaternion())
		wrist_bend[side] = to.angle_to(end - elbow)
		turned[side] = c.basis.get_rotation_quaternion()
		var weight: float = all[side].get("weight", 1.0)
		if grasp > 0.0:
			_close(sk, side, all[side].get("fist", weight * grasp))
		var firm := sk.get_bone_global_pose(hand)
		if weight < 1.0:
			for i in 3:
				var bone: int = [up, fore, hand][i]
				sk.set_bone_pose_rotation(bone, (free[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bone), weight))
			var loose := sk.get_bone_global_pose(hand)
			fists[side] = to_rest * (loose.origin + loose.basis.y.normalized() * PALM)
		if held.is_valid():
			held.call(side, (sk.global_transform * firm).orthonormalized(), (sk.global_transform * sk.get_bone_global_pose(hand)).orthonormalized())


## Fecha a mao do corpo (chave de forma punho_L ou punho_R).
func _close(sk: Skeleton3D, side: String, k: float) -> void:
	k = 0.0 if k < 0.15 else k
	if is_equal_approx(_closed.get(side, 0.0), k):
		return
	_closed[side] = k
	for m in sk.get_children():
		if m is MeshInstance3D:
			var i: int = m.find_blend_shape_by_name("punho_" + side)
			if i >= 0:
				m.set_blend_shape_value(i, k)


static func find(sk: Skeleton3D, part: String, side: String) -> int:
	var i := sk.find_bone(part + "." + side)
	return i if i >= 0 else sk.find_bone(part + "_" + side)


func _aim(b: Basis, from: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(from.normalized(), to.normalized())) * b
