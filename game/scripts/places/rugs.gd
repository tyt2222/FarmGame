class_name Rugs
## Pacote de tapetes prontos, para usar em qualquer lugar: parent.add_child(Rugs.make("persa")). Meio na origem, deitado no chao.
## A lista e a pintura ficam em tools/make_rugs.py; a forma, em tools/build_rugs.py; o pelo, em rug.gdshader.

const PILE := {"nuvem": 0.045, "alvo": 0.040, "uva": 0.040, "mar": 0.050, "lagoa": 0.040, "trancado": 0.022, "ovelha": 0.075}
const FLAT := ["zigue", "medalhao", "listrado", "losangos", "persa"]
const LAYER := 0.0032   # distancia entre as camadas do pelo


static func names() -> Array:
	return FLAT + PILE.keys()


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
