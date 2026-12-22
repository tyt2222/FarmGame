class_name Mailboxes
extends Node3D
## Uma caixa de correio por casa, na cor da porta, no comeco do desvio que sai do caminho principal. Modelo de tools/build_path.py.

const COLORS := {"marina": 5, "jonah": 6, "rook": 3, "barlow": 5, "cecily": 3, "ben": 5, "lia": 6, "toby": 4, "bea": 5, "tess": 3, "otto": 2, "lorraine": 4, "helen": 6, "ignatius": 4, "jo": 6, "abel": 4}
## [comeco do desvio, para onde ele vai, quanto anda nele, quanto sai para o lado]. As casas que nao estao aqui tem um ramal
## reto ate a trilha (houses.paths) e a caixa se acha sozinha.
const SPOTS := {
	"marina": [Vector2(-17.0, 24.6), Vector2(-24.0, 27.6), 2.4, 1.6],
	"jonah": [Vector2(-36.0, 17.2), Vector2(-40.6, 16.6), 2.6, -1.5],
	"rook": [Vector2(-37.6, 8.0), Vector2(-40.0, 6.0), 1.5, -1.5],
	"tess": [Vector2(0.0, 20.6), Vector2(6.0, 21.2), 2.6, -1.7],
	"toby": [Vector2(41.7, 23.9), Vector2(42.5, 24.5), 0.6, 1.7],
	"bea": [Vector2(23.0, -6.0), Vector2(29.0, -3.6), 4.2, -1.5],
	"lorraine": [Vector2(8.6, 22.0), Vector2(8.6, 20.9), 1.9, -4.1],
	"helen": [Vector2(9.5, -12.4), Vector2(9.5, -13.8), 2.1, 3.5],
	"ignatius": [Vector2(-3.0, -14.8), Vector2(-6.5, -15.4), 2.2, 1.7],
}

var at := {}   # nome -> do modelo para o mundo


## stems: nome -> [porta, encontro com a trilha] das casas de ramal reto.
func place(stems: Dictionary, ground: Callable) -> void:
	for name: String in COLORS:
		var s: Array = SPOTS.get(name, [])
		if s.is_empty():
			var stem: Array = stems[name]
			s = [stem[1], stem[0], clampf((stem[0] as Vector2).distance_to(stem[1]) - 1.2, 0.9, 2.4), 1.6]
		var dir := ((s[1] as Vector2) - (s[0] as Vector2)).normalized()
		var p: Vector2 = s[0] + dir * float(s[2]) + dir.orthogonal() * float(s[3])
		at[name] = Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(p.x, ground.call(p.x, p.y), p.y))


func build(material: Callable) -> void:
	var model: Node3D = load("res://assets/path.glb").instantiate()
	var body := StaticBody3D.new()
	add_child(body)
	for name: String in at:
		var t: Transform3D = at[name]
		for part: Array in [["correio_poste", "driftwood", Color(1.0, 0.92, 0.82)], ["correio_caixa_%d" % COLORS[name], "props", Color(1, 1, 1)]]:
			var from: MeshInstance3D = model.find_child(part[0])
			var m := MeshInstance3D.new()
			m.mesh = from.mesh
			m.material_override = material.call(part[1], 0.0, part[2], t.origin.y)
			m.transform = t * from.transform
			add_child(m)
		var c := CollisionShape3D.new()
		c.shape = CylinderShape3D.new()
		(c.shape as CylinderShape3D).radius = 0.2
		(c.shape as CylinderShape3D).height = 1.4
		c.position = t.origin + Vector3(0, 0.7, 0)
		body.add_child(c)
	model.free()


func covers(p: Vector2, margin := 0.5) -> bool:
	for name: String in at:
		var o: Vector3 = at[name].origin
		if p.distance_to(Vector2(o.x, o.z)) < 0.3 + margin:
			return true
	return false
