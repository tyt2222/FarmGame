class_name Seats
## Todo lugar de sentar: bancos da praca e as cadeiras, bancos e bancadas de cada casa. Os moradores e o jogador (Sitting) usam a
## mesma lista, e o Villagers sabe quem esta em qual. Posicoes no espaco da casa, iguais as dos modelos em tools/houses: [x, altura do
## assento, z, para onde olha (x, z)].

const N := Vector2(0, -1)      # para o fundo da sala
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
## Por dentro. Na taverna: 0 a 7 nas mesas, 8 a 11 nas banquetas do balcao; na capela: 0 a 11 nos bancos.
const INSIDE := {
	"jo": [[-2.55, 0.47, -0.99, E], [-1.15, 0.47, -0.99, W], [-2.55, 0.47, -1.51, E], [-1.15, 0.47, -1.51, W], [-2.0, 0.47, -3.09, E], [-0.6, 0.47, -3.09, W], [-2.0, 0.47, -3.61, E], [-0.6, 0.47, -3.61, W],
		[1.56, 0.66, -1.48, E], [1.56, 0.66, -2.12, E], [1.56, 0.66, -2.76, E], [1.56, 0.66, -3.4, E]],
	"ignatius": [[-1.2, 0.495, -1.62, N], [1.2, 0.495, -1.62, N], [-2.1, 0.495, -1.62, N], [2.1, 0.495, -1.62, N], [-1.2, 0.495, -2.57, N], [1.2, 0.495, -2.57, N],
		[-2.1, 0.495, -2.57, N], [2.1, 0.495, -2.57, N], [-1.2, 0.495, -3.52, N], [1.2, 0.495, -3.52, N], [-2.1, 0.495, -3.52, N], [2.1, 0.495, -3.52, N], [0.15, 0.47, -7.84, N]],
	"barlow": [[-1.4, 0.47, -2.0, E], [0.2, 0.47, -2.0, W], [-0.6, 0.47, -2.9, S]],
	"cecily": [[-1.75, 0.51, -1.95, Vector2(-1, -0.15)], [2.45, 0.50, -2.35, S], [2.45, 0.50, -0.65, N]],
	"ben": [[0.73, 0.47, -2.55, E], [2.17, 0.47, -2.55, W]],
	"bea": [[-0.7, 0.5, -1.88, N], [0.35, 0.5, -3.2, S]],
	"helen": [[-1.75, 0.47, -0.63, N], [-1.65, 0.5, -1.97, S], [2.48, 0.5, -1.5, E]],
	"lorraine": [[2.5, 0.47, -0.83, N], [2.5, 0.47, -2.47, S]], "lorraine_sotao": [[-1.35, 0.47, -1.0, S]], "helen_sotao": [[1.35, 0.47, -1.0, S]],
	"otto": [[-0.25, 0.47, -2.4, E], [1.26, 0.47, -2.25, W]],
	"tess": [[0.85, 0.5, -2.3, W]],
	"toby": [[-1.6, 0.51, -2.35, Vector2(-1, -0.1)], [2.22, 0.5, -1.55, E]],
	"jonah": [[-1.7, 0.505, -2.85, S], [0.6, 0.46, -1.3, N]],
	"marina": [[1.2, 0.48, -1.58, N], [1.2, 0.48, -3.02, S]],
	"lia": [[-2.93, 0.505, -1.3, E], [0.484, 0.5, -2.766, Vector2(0.349, -0.937)]],
	"abel": [[-2.05, 0.5, -2.45, S], [-2.5, 0.47, -0.62, N], [-1.6, 0.47, -0.62, N]], "abel_sotao": [[-1.15, 0.518, -1.75, Vector2(-0.15, 1)]],
}
## Do lado de fora: varandas e, na taverna, as banquetas das mesas de barril.
const PORCH := {
	"jonah": [[-1.28, 0.445, -0.93, S]], "barlow": [[1.45, 0.45, -1.4, S]], "bea": [[1.65, 0.45, -1.02, S]], "cecily": [[-1.75, 0.51, -0.82, S], [1.32, 0.45, -1.25, S]],
	"tess": [[1.3, 0.45, -1.14, S]], "toby": [[1.4, 0.45, -1.28, S]], "lia": [[3.264, 0.5, -1.693, Vector2(0.722, -0.692)]],
	"jo": [[-2.35, 0.47, -1.2, S], [-1.6, 0.47, -1.2, S], [5.542, 0.03, -1.835, Vector2(-0.92, 0.39)], [4.061, 0.03, -2.015, Vector2(0.8, 0.6)], [4.654, 0.03, -0.645, Vector2(0.11, -0.99)],
		[5.542, 0.03, -5.635, Vector2(-0.92, 0.39)], [4.061, 0.03, -5.815, Vector2(0.8, 0.6)], [4.654, 0.03, -4.445, Vector2(0.11, -0.99)]],
}
const BENCH := 0.465           # assento dos bancos da praca

const DECK := "conves"         # as cadeiras no conves da traineira do jogador

static var _all := {}


## Os assentos de um lugar ("praca", "sala jo", "fora jo") no mundo: [{top, yaw}].
static func of(world, place: String) -> Array:
	return all(world).get(place, [])


static func all(world) -> Dictionary:
	if _all.get("mundo") != world.get_instance_id():
		_all = {"mundo": world.get_instance_id(), "praca": []}
		for a: float in Village.BENCHES:
			var q: Vector2 = world.village._bench(a)
			var t := Transform3D(Basis(Vector3.UP, atan2(-cos(deg_to_rad(a)), -sin(deg_to_rad(a)))), Vector3(q.x, world.village.ground.call(q.x, q.y), q.y))
			for side: float in [-0.38, 0.38]:
				_all.praca.append({"top": t * Vector3(side, BENCH, -0.02), "yaw": t.basis.get_euler().y, "pose": "sentado_cadeira"})
		for home: String in INSIDE:
			_all["sala " + home] = _place((world.houses._rooms[home] as Node3D).global_transform, INSIDE[home])
		for home: String in PORCH:
			_all["fora " + home] = _place(world.houses.at[home], PORCH[home])
	if Refit.done.has("quarto"):      # as cadeiras que o jogador pos no quarto do barco
		_all["sala " + Skipper.ROOM] = Furniture.seats()
		_all[DECK] = Furniture.deck_seats(world.ship)
	return _all


static func _place(t: Transform3D, list: Array) -> Array:
	return list.map(func(s: Array) -> Dictionary:
		var d := t.basis * Vector3(s[3].x, 0, s[3].y)
		return {"top": t * Vector3(s[0], s[1], s[2]), "yaw": atan2(d.x, d.z), "pose": "sentado_banqueta" if s[1] > 0.6 else "sentado_cadeira"})


## Onde fica o personagem para o quadril encostar no assento.
static func hips(top: Vector3, tall: float) -> Vector3:
	return top + Vector3.UP * (Boat.HIP - 0.386 * tall)
