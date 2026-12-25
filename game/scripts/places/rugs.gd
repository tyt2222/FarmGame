class_name Rugs
## Pacote de tapetes prontos, para usar em qualquer lugar: parent.add_child(Rugs.make("persa")). Meio na origem, deitado no chao.
## A lista e a pintura ficam em tools/make_rugs.py; a forma, em tools/build_rugs.py; o pelo, em rug.gdshader.

const PILE := {"nuvem": 0.045, "alvo": 0.040, "uva": 0.040, "mar": 0.050, "lagoa": 0.040, "trancado": 0.022, "ovelha": 0.075}
const FLAT := ["zigue", "medalhao", "listrado", "losangos", "persa"]
## Os tapetes de cada sala (o nome de Houses._rooms): [tapete, x, z na sala, giro em graus, tamanho].
const ROOMS := {
	"marina": [["nuvem", -0.15, -1.95, 0.0, 0.9]],
	"jonah": [["mar", -0.45, -1.52, 0.0, 0.85]],
	"rook": [["trancado", -0.5, -1.5, 0.0, 0.85]],
	"barlow": [["zigue", 0.0, -0.92, 0.0, 0.8]],
	"bea": [["listrado", 1.55, -3.95, 90.0, 0.75]],
	"ben": [["losangos", -0.21, -4.2, 0.0, 0.8]],
	"cecily": [["medalhao", -1.75, -2.2, 90.0, 0.95]],
	"cecily_sotao": [["mar", -0.2, -2.05, 0.0, 1.0]],
	"helen": [["uva", 0.55, -3.2, 0.0, 1.15]],
	"helen_sotao": [["lagoa", 0.1, -1.95, 0.0, 1.0]],
	"ignatius": [["persa", 0.15, -6.95, 0.0, 0.75]],
	"jo_sotao": [["listrado", 0.0, -2.1, 0.0, 0.9]],
	"lia": [["uva", 0.55, -2.9, 0.0, 1.45]],
	"lorraine": [["trancado", 0.0, -1.0, 0.0, 0.75]],
	"lorraine_sotao": [["medalhao", 0.1, -1.95, 0.0, 0.9]],
	"otto": [["ovelha", 1.4, -4.35, 90.0, 0.75]],
	"tess": [["losangos", -1.45, -3.0, 0.0, 0.8]],
	"toby": [["alvo", -1.2, -2.5, 0.0, 1.25]],
	"abel_sotao": [["persa", -0.9, -1.4, 0.0, 0.85]],
}
const LAYER := 0.0032   # distancia entre as camadas do pelo


static func names() -> Array:
	return FLAT + PILE.keys()


static func lay(room_name: String, room: Node3D) -> void:
	for r: Array in ROOMS.get(room_name, []):
		var rug := make(r[0])
		rug.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(r[3])).scaled(Vector3.ONE * (r[4] as float)), Vector3(r[1], 0.003, r[2]))
		room.add_child(rug)


static func make(name: String) -> Node3D:
	var pack: Node = load("res://assets/rugs.glb").instantiate()
	var mesh: Mesh = (pack.find_child(name) as MeshInstance3D).mesh
	pack.free()
	var tex: Texture2D = load("res://assets/textures/tapete_%s.png" % name)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/rug.gdshader")
	mat.set_shader_parameter("albedo_tex", tex)
	if not PILE.has(name):
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		return m
	var pile: float = PILE[name]
	var count := clampi(roundi(pile / LAYER), 8, 22)
	mat.set_shader_parameter("pile", pile)
	mat.set_shader_parameter("layers", float(count))
	mat.set_shader_parameter("per_metre", Vector2(80.0 / tex.get_width(), 80.0 / tex.get_height()))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	var fur := MultiMeshInstance3D.new()
	fur.multimesh = mm
	fur.material_override = mat
	fur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fur.extra_cull_margin = 0.1
	return fur
