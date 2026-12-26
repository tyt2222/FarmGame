class_name HouseBuilder
extends RefCounted
## Monta as casas do Homes: modelo, sala, moveis, colisoes, vidros, escada e materiais. Tudo vira filho do Houses, que guarda as salas,
## as portas e as luzes prontas.

var houses: Houses


func _init(owner: Houses) -> void:
	houses = owner


## Todas as casas, por fora e por dentro.
func build() -> void:
	for name: String in Homes.ALL:
		var model: Node3D = load("res://assets/houses/%s.glb" % name).instantiate()
		var h: Dictionary = Homes.ALL[name]
		var t: Transform3D = houses.at[name]
		var ground_home: bool = h.get("kind", "") == "ground"
		var foot := t.origin.y - (h.base as float if ground_home else Houses.ABOVE)
		var walls: Array = ["props", 0.0, h.walls] if h.has("walls") else ["driftwood", 0.0, h.wood]
		var looks := {
			"": ["driftwood", 0.25, (h.wood as Color) * Color(0.78, 0.74, 0.72)],
			"_estacas" if not ground_home else "_pedra": ["driftwood", 0.0, Color(0.80, 0.72, 0.64)] if not ground_home else ["stone", 0.45, Color(1.0, 0.96, 0.9)],
			"_paredes": walls, "_oitao": walls,
			"_piso": ["driftwood", 0.0, Color(1.0, 0.88, 0.76)], "_telhado": [h.get("roof", "props"), h.roof_moss, Color(1, 1, 1), 1.0],
			"_beiral": ["props", 0.0, Color(1, 1, 1)], "_janela": ["props", 0.0, Color(1, 1, 1)], "_porta": [h.get("leaf", "props"), 0.0, Color(1, 1, 1)], "_objetos": ["props", 0.0, Color(1, 1, 1)],
		}
		for part: String in looks:
			if not model.find_child(name + part):   # casa de pedra nao tem oitao nem estrutura de madeira
				continue
			var look: Array = looks[part]
			var m := piece(model, name + part, weathered(look[0], look[1], look[2], foot, look[3] if look.size() > 3 else 0.0), t, houses)
			if part == "_porta":  # abre para dentro, como a do farol
				houses.doors[name] = [m, m.transform, Transform3D(m.transform.basis.rotated(Vector3.UP, deg_to_rad(100.0)), m.transform.origin)]
		surfaces(model, name + "_t_", foot, t, houses)
		_window_light(model, name, t, ground_home)
		if model.find_child(name + "_sal"):   # salinas: sal limpo e agua rasa parada
			piece(model, name + "_sal", weathered("sal", 0.0, Color(1, 1, 1), -100000.0), t, houses)
			var water := ShaderMaterial.new()
			water.shader = load("res://shaders/fountain.gdshader")
			water.set_shader_parameter("still", true)
			piece(model, name + "_agua", water, t, houses)
		if model.find_child(name + "_oleo"):   # barril de tempera do ferreiro
			var oil := ShaderMaterial.new()
			oil.shader = load("res://shaders/oil.gdshader")
			var mid := piece(model, name + "_oleo", oil, t, houses).mesh.get_aabb().get_center()
			oil.set_shader_parameter("middle", Vector2(mid.x, mid.z))
			oil.set_shader_parameter("fire", (h.fire[0][0] as Vector3) - mid)
		if model.find_child(name + "_vidro"):
			piece(model, name + "_vidro", _glass(), t, houses).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: Array in h.get("tanks", []):
			Aquarium.fill(houses, t * Transform3D(Basis.IDENTITY, s[0]), s[1], s[2])
		_drinks(model, name + "_", t, houses)
		if model.find_child(name + "_plantas"):  # vasos e floreiras: a vegetacao do gramado
			piece(model, name + "_plantas", foliage(), t, houses)
		for s: Array in h.get("smoke", []):
			_smoke(t * (s[0] as Vector3), s[1])
		if h.has("flag"):
			_flag(t * Transform3D(Basis.IDENTITY, h.flag[0]), h.flag[1])
		for s: Array in h.get("fire", []):
			LampFlame.burn(houses, t * (s[0] as Vector3), s[1], true)
		make_room(model, name, h, h.wood, Transform3D(t.basis, t.origin + Houses.AWAY))
		if h.has("attic"):
			make_room(model, name + Houses.UPSTAIRS, h.attic, h.wood, Transform3D(t.basis, t.origin + Houses.AWAY + Vector3(0, 45, 0)))
		_collide(name)
		model.free()


func _window_light(model: Node3D, name: String, t: Transform3D, ground_home: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/lit.gdshader")
	piece(model, name + "_escuro", mat, t, houses)
	var o := OmniLight3D.new()
	o.light_color = Color("#ffb05a")
	o.omni_range = 5.0
	o.position = t * Vector3(0, 1.9, -0.5 if ground_home else -0.7)
	o.visible = false
	houses.add_child(o)
	houses.windows[name] = [mat, o]


## Fumaca de chamine: um volume desenhado no smoke.gdshader.
func _smoke(from: Vector3, size: float) -> void:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/smoke.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 3.0
	m.transform = Transform3D(Basis.from_scale(Vector3(3.4, 5.2, 1.0) * size), from)
	houses.add_child(m)


## Bandeira presa no mastro por cima (at: a ponta de cima, no mastro), balancando no flag.gdshader.
func _flag(at_: Transform3D, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(size.x * 0.5, -size.y * 0.5, 0)
	quad.subdivide_width = 20
	quad.subdivide_depth = 4
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/flag.gdshader")
	m.material_override = mat
	m.extra_cull_margin = 0.5
	m.transform = at_
	houses.add_child(m)


## Uma sala de dentro (name + "_int_..." no modelo), escondida ate alguem entrar.
func make_room(model: Node3D, name: String, h: Dictionary, wood: Color, where: Transform3D) -> void:
	var room := Node3D.new()
	room.transform = where
	room.visible = false
	houses.add_child(room)
	houses.rooms[name] = room
	var inner := {"_int_parede": h.get("inner", ["driftwood", wood * Color(1.02, 1.0, 0.98)]), "_int_piso": ["driftwood", Color(1.0, 0.86, 0.72)],
		"_int_moveis": ["driftwood", Color(1.08, 0.96, 0.84)], "_int_pano": ["props", Color(1, 1, 1)]}
	for part: String in inner:
		if not model.find_child(name + part):
			continue
		var look: Array = inner[part]
		piece(model, name + part, weathered(look[0], 0.0, look[1], -100000.0), Transform3D.IDENTITY, room)  # sem sujeira de chao
	surfaces(model, name + "_int_t_", -100000.0, Transform3D.IDENTITY, room)
	piece(model, name + "_int_janela", _window(), Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_vao"):
		var frame := ShaderMaterial.new()
		frame.shader = load("res://shaders/window.gdshader")
		frame.set_shader_parameter("albedo_tex", load("res://assets/textures/props.png"))
		frame.set_shader_parameter("room", h.room)
		piece(model, name + "_int_vao", frame, Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_caldo"):
		var stew := ShaderMaterial.new()
		stew.shader = load("res://shaders/stew.gdshader")
		var pot := piece(model, name + "_int_caldo", stew, Transform3D.IDENTITY, room)
		var mid := pot.mesh.get_aabb().get_center()
		stew.set_shader_parameter("middle", Vector2(mid.x, mid.z))
	if model.find_child(name + "_int_banho"):   # a agua e a espuma da banheira
		var bath := ShaderMaterial.new()
		bath.shader = load("res://shaders/bath.gdshader")
		var tub := piece(model, name + "_int_banho", bath, Transform3D.IDENTITY, room)
		var mid := tub.mesh.get_aabb().get_center()
		bath.set_shader_parameter("middle", Vector2(mid.x, mid.z))
	if model.find_child(name + "_int_pedra"):
		piece(model, name + "_int_pedra", weathered("stone", 0.0, Color(1.0, 0.96, 0.9), -100000.0), Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_porta"):  # abre para fora, para nao bater em quem sai; atras dela so ha nevoa
		var leaf := piece(model, name + "_int_porta", weathered(h.get("leaf", "props"), 0.0, Color(1, 1, 1), -100000.0), Transform3D.IDENTITY, room)
		houses.inner_doors[name] = [leaf, leaf.transform, Transform3D(leaf.transform.basis.rotated(Vector3.UP, deg_to_rad(-100.0)), leaf.transform.origin), _doorway(room)]
	_drinks(model, name + "_int_", Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_agua"):   # a agua das bacias
		var wash := ShaderMaterial.new()
		wash.shader = load("res://shaders/fountain.gdshader")
		wash.set_shader_parameter("still", true)
		wash.set_shader_parameter("indoor", true)
		wash.set_shader_parameter("grain", 5.0)
		piece(model, name + "_int_agua", wash, Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_chama"):
		LampFlame.candles(room, (model.find_child(name + "_int_chama") as MeshInstance3D).mesh)
	for s: Array in h.get("tanks_in", []):
		Aquarium.fill(room, Transform3D(Basis.IDENTITY, s[0]), s[1], s[2])
	for s: Array in h.get("fire_in", []):
		LampFlame.burn(room, s[0], s[1])
	if h.has("hole"):
		_stairwell(h.hole, room)
	Rugs.lay(name, room)
	_furnish(h, room)


func _collide(name: String) -> void:
	var h: Dictionary = Homes.ALL[name]
	var t: Transform3D = houses.at[name]
	if h.get("kind", "") == "ground":
		_collide_ground(name)
		return
	var deck: Vector2 = h.deck
	var b: Vector3 = h.body
	var body := StaticBody3D.new()
	houses.add_child(body)
	var back := b.y - 0.15           # onde o guarda-corpo dos lados volta ate a quina da casa
	var fw := deck.x
	for s: Array in [
			[Vector3(0, -0.75, -deck.y * 0.5), Vector3(fw * 2.0, 1.5, deck.y)],                              # piso, cheio por baixo
			[Vector3(0, 1.2, -(b.y + b.z) * 0.5), Vector3(b.x * 2.0 + 0.12, 2.4, b.z - b.y + 0.12)],          # casa
			[Vector3(0, 0.5, -0.06), Vector3(fw * 2.0, 1.0, 0.1)],                                          # guarda-corpo da frente
			[Vector3(-fw + 0.06, 0.5, -back * 0.5), Vector3(0.1, 1.0, back)],                               # esquerda
			[Vector3(fw - 0.06, 0.5, -(Houses.STAIR.y + 0.1 + back) * 0.5), Vector3(0.1, 1.0, back - Houses.STAIR.y - 0.1)],  # direita
			[Vector3(-(fw + b.x) * 0.5, 0.5, -back), Vector3(fw - b.x, 1.0, 0.1)],                          # voltas ate a casa
			[Vector3((fw + b.x) * 0.5, 0.5, -back), Vector3(fw - b.x, 1.0, 0.1)]] + h.porch:
		block(body, t * Transform3D(Basis.IDENTITY, s[0]), s[1])
	# escada: uma rampa por baixo dos degraus, do piso ate dentro da areia
	var run := Houses.STAIR.z * Houses.STEP.x
	var drop := Houses.STAIR.z * Houses.STEP.y
	var a := atan2(drop, run)
	var n := Vector3(sin(a), cos(a), 0)
	var along := Vector3(cos(a), -sin(a), 0)
	var length := Vector2(run, drop).length() + 1.0  # continua 1 m para dentro da areia: nada de degrau no pe da escada
	var top := Vector3(fw, 0, -(Houses.STAIR.x + Houses.STAIR.y) * 0.5)  # rente ao piso no topo
	block(body, t * Transform3D(Basis(Vector3(0, 0, 1), -a), top + along * length * 0.5 - n * 0.1), Vector3(length, 0.2, Houses.STAIR.y - Houses.STAIR.x))


## Casa no chao: piso da varanda e casa ate dentro da terra, guarda-corpo com o vao da escada e a rampa dos degraus.
func _collide_ground(name: String) -> void:
	var h: Dictionary = Homes.ALL[name]
	var t: Transform3D = houses.at[name]
	var b: Vector3 = h.body
	var w := b.x
	var right := [Vector3(w - 0.06, 0.5, -(b.y - 0.12) * 0.5), Vector3(0.1, 1.0, b.y - 0.12)]
	if h.has("annex"):   # no lugar do guarda-corpo da direita, o piso do terraco
		var r: Rect2 = h.annex
		right = [Vector3(r.get_center().x, -0.5, -r.get_center().y), Vector3(r.size.x, 1.0, r.size.y)]
	var body := StaticBody3D.new()
	houses.add_child(body)
	for s: Array in [
			[Vector3(0, -0.5, -b.y * 0.5), Vector3(w * 2.0, 1.0, b.y)],                                         # varanda
			[Vector3(0, 0.7, -(b.y + b.z) * 0.5), Vector3(w * 2.0 + 0.12, 3.4, b.z - b.y + 0.12)],              # casa
			[Vector3(-(w + 0.92) * 0.5, 0.5, -0.06), Vector3(w - 0.92, 1.0, 0.1)],                             # guarda-corpo da frente
			[Vector3((w + 0.92) * 0.5, 0.5, -0.06), Vector3(w - 0.92, 1.0, 0.1)],
			[Vector3(-(w - 0.06), 0.5, -(b.y - 0.12) * 0.5), Vector3(0.1, 1.0, b.y - 0.12)],                   # lados
			right] + h.porch:
		block(body, t * Transform3D(Basis.IDENTITY, s[0]), s[1])
	# degraus: rampa por baixo, do piso da varanda ate dentro da terra
	var a := atan2(h.base, 1.28)
	var along := Vector3(0, -sin(a), cos(a))
	var n := Vector3(0, cos(a), sin(a))
	var length := Vector2(1.28, h.base).length() + 1.0
	block(body, t * Transform3D(Basis(Vector3(1, 0, 0), a), along * length * 0.5 - n * 0.1), Vector3(1.4, 0.2, length))


## A sala de dentro: escuro em volta, luz de lampiao, trofeu na parede e as colisoes.
static func _furnish(h: Dictionary, room: Node3D) -> void:
	var r: Vector3 = h.room
	var void_ := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 20.0
	sphere.height = 40.0
	sphere.flip_faces = true
	void_.mesh = sphere
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("#070b10")
	void_.material_override = dark
	void_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	void_.position = Vector3(0, 2, -r.y * 0.5)
	room.add_child(void_)
	for l: Array in h.lights:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = Color("#ffc98a")
		o.light_energy = l[1]
		o.omni_range = l[2]
		o.shadow_enabled = l[1] > 1.0
		room.add_child(o)
	if h.trophy != null:  # peixe no quadro da parede do fundo (no modelo o corpo vai da boca para -Y e o dorso para +X)
		var fish := MeshInstance3D.new()
		fish.mesh = Market.fish("atum")
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/part.gdshader")
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/fish.png"))
		mat.set_shader_parameter("tint", Vector3(1, 1, 1))
		fish.material_override = mat
		var size := 0.78 / fish.mesh.get_aabb().size.y  # quase o quadro todo, que cabe entre as janelas
		fish.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)).scaled(Vector3.ONE * size), (h.trophy as Vector3) - Vector3(0.39, 0, 0))
		room.add_child(fish)
	var body := StaticBody3D.new()
	room.add_child(body)
	var floors := [[Vector3(0, -0.25, -r.y * 0.5), Vector3(r.x * 2.0 + 0.4, 0.5, r.y + 0.4)]]
	if h.has("hole"):  # o piso em volta do vao da escada
		var o: Rect2 = h.hole
		var mid := -o.get_center().y
		floors = [[Vector3(0, -0.25, -o.position.y * 0.5), Vector3(r.x * 2.0, 0.5, o.position.y)],
			[Vector3(0, -0.25, -(o.end.y + r.y) * 0.5), Vector3(r.x * 2.0, 0.5, r.y - o.end.y)],
			[Vector3((o.position.x - r.x) * 0.5, -0.25, mid), Vector3(o.position.x + r.x, 0.5, o.size.y)],
			[Vector3((o.end.x + r.x) * 0.5, -0.25, mid), Vector3(r.x - o.end.x, 0.5, o.size.y)]]
	for s: Array in floors + [
			[Vector3(0, 1.3, -r.y - 0.1), Vector3(r.x * 2.0 + 0.4, 2.6, 0.2)],           # paredes
			[Vector3(0, 1.3, 0.1), Vector3(r.x * 2.0 + 0.4, 2.6, 0.2)],
			[Vector3(-r.x - 0.1, 1.3, -r.y * 0.5), Vector3(0.2, 2.6, r.y)],
			[Vector3(r.x + 0.1, 1.3, -r.y * 0.5), Vector3(0.2, 2.6, r.y)]] + h.inside:
		block(body, Transform3D(Basis.IDENTITY, s[0]), s[1])
	if h.has("ramp"):  # escada de dentro: rampa por baixo dos degraus, entrando um pouco no piso
		var top: Vector3 = h.ramp[0]
		var a := atan2(h.ramp[3], h.ramp[1])
		var length := Vector2(h.ramp[1], h.ramp[3]).length() + 0.3
		block(body, Transform3D(Basis(Vector3(0, 0, 1), -a), top + Vector3(cos(a), -sin(a), 0) * length * 0.5 - Vector3(sin(a), cos(a), 0) * 0.1), Vector3(length, 0.2, h.ramp[2]))


## Nevoa escura atras da porta de dentro, como a do farol: uma caixa vista so por dentro. Some com a porta fechada.
static func _doorway(room: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 2.0, 1.4)
	box.flip_faces = true
	m.mesh = box
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 local;
varying vec3 eye;
void vertex() { local = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	// so aparece pelo vao da porta, olhando da sala: de fora, com a parede sumida, seria uma caixa preta no ar
	vec2 hole = mix(eye, local, (-0.699 - eye.z) / (local.z - eye.z)).xy;
	if (local.z < -0.699 || eye.z > -0.7 || abs(hole.x) > 0.5 || hole.y > 0.97) discard;
	float near_door = (1.0 - smoothstep(-0.7, 0.3, local.z)) * (1.0 - smoothstep(-1.0, 0.6, local.y));
	ALBEDO = mix(vec3(0.012, 0.016, 0.02), vec3(0.07, 0.075, 0.08), near_door);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0.99, 0.7)
	m.visible = false
	room.add_child(m)
	return m


## Nevoa no vao da escada: uma tampa invisivel no nivel do piso que escurece o que esta embaixo dela, quanto mais fundo mais.
static func _stairwell(hole: Rect2, room: Node3D) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = hole.size
	m.mesh = plane
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float top;
void vertex() { top = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y; }
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float down = top - (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).y;
	ALBEDO = vec3(0.012, 0.016, 0.02);
	ALPHA = smoothstep(0.1, 1.25, down);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(hole.get_center().x, -0.03, -hole.get_center().y)
	room.add_child(m)


## Pecas <casa>_t_<textura> e <casa>_int_t_<textura>: cada uma usa a textura do proprio nome (docs/texturas.md).
func surfaces(model: Node3D, prefix: String, foot: float, where: Transform3D, parent: Node3D) -> void:
	for from: Node in model.find_children(prefix + "*", "MeshInstance3D"):
		var tex := str(from.name).trim_prefix(prefix)
		var mat: Material = weathered(tex, 0.0, Color(1, 1, 1), foot)
		if tex in ["lucio", "comidas", "objetos", "cartazes", "armarinho", "fogao", "ferraria", "sucata"]:   # desenho miudo: precisa de todos os pixels
			(mat as ShaderMaterial).set_shader_parameter("chunk", 1.0)
		if tex == "ferraria":   # sem a terra clara do pe das paredes: a ancora encosta no chao
			(mat as ShaderMaterial).set_shader_parameter("foot", -100000.0)
		if tex == "fish":   # folha mais alta que as outras
			(mat as ShaderMaterial).set_shader_parameter("chunk", 0.5)
		if tex == "vitral" and parent != houses:   # de dentro o vitral brilha com a luz de fora
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			glow.albedo_texture = load("res://assets/textures/vitral.png")
			mat = glow
			houses.stained.append(glow)
		parent.set_meta("t_" + tex, piece(model, str(from.name), mat, where, parent))


## Canecas e garrafas: o vidro e o que ha dentro dele.
static func _drinks(model: Node3D, prefix: String, where: Transform3D, parent: Node3D) -> void:
	for k: Array in [["liquido", "drink"], ["copo", "glass"]]:
		if not model.find_child(prefix + k[0]):
			continue
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % k[1])
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/props.png"))
		var m := piece(model, prefix + k[0], mat, where, parent)
		if k[1] == "glass":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Janela de dentro: nevoa escura, como atras da porta.
static func _window() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/view.gdshader")
	return m


## Vidraca do laboratorio: quase so o brilho.
static func _glass() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.95, 0.98, 0.1)
	mat.roughness = 0.08
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 1   # por cima da agua dos aquarios
	return mat


static func foliage() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plant.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage.png"))
	mat.set_shader_parameter("bend", 0.0)   # planta de vaso fica parada
	mat.set_shader_parameter("pace", 1.2)
	return mat


static func weathered(tex: String, moss: float, tint: Color, foot: float, patches := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/shore.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	mat.set_shader_parameter("moss_tex", load("res://assets/textures/moss.png"))
	mat.set_shader_parameter("moss", moss)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("patches", patches)
	mat.set_shader_parameter("chunk", 2.0)
	mat.set_shader_parameter("foot", foot)
	return mat


static func piece(model: Node3D, part: String, mat: Material, where: Transform3D, parent: Node3D) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.material_override = mat
	m.transform = where * from.transform
	parent.add_child(m)
	return m


static func block(body: StaticBody3D, where: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	c.transform = where
	body.add_child(c)
