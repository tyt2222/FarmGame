class_name Bridge
extends RefCounted
## Ponte arqueada do caminho da Tess ate a ilhota do farol: o barco passa por baixo do meio. Quem a monta e o Shore, que ja
## cuida da espuma e do casco nas estacas. Medidas de tools/build_path.py.

const FROM := Vector2(27.6, 19.9)
const TO := Vector2(40.6, 23.6)
const LONG := 13.5
const HIGH := 2.1
const HALF := 0.92
const RAIL := 0.85
const OPEN := 2.3          # ate onde, a partir do meio, o barco passa por baixo

var at := Transform3D.IDENTITY


func place(ground: Callable) -> void:
	var mid := (FROM + TO) * 0.5
	var dir := (TO - FROM).normalized()
	var a := mid - dir * LONG * 0.5
	var b := mid + dir * LONG * 0.5
	var x := Vector3(dir.x, 0, dir.y)
	at = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(mid.x, minf(ground.call(a.x, a.y), ground.call(b.x, b.y)), mid.y))


func _rise(x: float) -> float:
	return HIGH * 0.5 * (1.0 + cos(TAU * x / LONG))


## Piso em trechos retos e um muro invisivel de cada lado, no corrimao.
func collide(body: StaticBody3D) -> void:
	var n := 20
	for i in n:
		var a := Vector3(-LONG * 0.5 + LONG * i / n, 0, 0)
		var b := Vector3(-LONG * 0.5 + LONG * (i + 1) / n, 0, 0)
		a.y = _rise(a.x) + 0.03
		b.y = _rise(b.x) + 0.03
		var tilt := Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x))
		var size := a.distance_to(b) + 0.03
		var mid := (a + b) * 0.5
		_box(body, Transform3D(tilt, mid - tilt.y * 0.1), Vector3(size, 0.2, HALF * 2.0))
		for s: float in [-1.0, 1.0]:
			_box(body, Transform3D(tilt, mid + Vector3(0, 0.55, s * RAIL)), Vector3(size, 1.1, 0.1))


func _box(body: StaticBody3D, where: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	c.shape = box
	c.transform = at * where
	body.add_child(c)


## Altura do piso neste ponto, ou -INF fora dele.
func deck(x: float, z: float, margin := 0.0) -> float:
	var q := at.affine_inverse() * Vector3(x, 0, z)
	if absf(q.x) > LONG * 0.5 or absf(q.z) > HALF + margin:
		return -INF
	return at.origin.y + _rise(q.x) + 0.03


## Alguem nesta altura esta em cima dela (e nao passando por baixo)?
func holds(p: Vector3, margin := 0.0) -> bool:
	return p.y > deck(p.x, p.z, margin) - 0.5 and deck(p.x, p.z, margin) > -1.0


## Quanto o ponto esta debaixo da parte baixa, onde o barco nao cabe; 0 = fora dela.
func low(p: Vector2, margin := 0.0) -> float:
	var q := at.affine_inverse() * Vector3(p.x, 0, p.y)
	if absf(q.x) > LONG * 0.5 + margin or absf(q.x) < OPEN - margin:
		return 0.0
	return maxf(minf(HALF + margin - absf(q.z), absf(q.x) - OPEN + margin), 0.0)
