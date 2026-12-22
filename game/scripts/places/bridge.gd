class_name Bridge
extends RefCounted
## Ponte arqueada do caminho da Tess ate a ilhota do farol: o barco passa por baixo do meio. Quem a monta e o Shore, que ja
## cuida da espuma e do casco nas estacas. Medidas de tools/build_path.py.

const FROM := Vector2(26.8, 20.8)
const TO := Vector2(35.7, 29.7)
const LONG := 13.5
const HIGH := 1.5
const HALF := 0.92
const RAIL := 0.85
const OPEN := 2.3          # ate onde, a partir do meio, o barco passa por baixo

var at := Transform3D.IDENTITY   # em pe, mas acompanha a diferenca de altura entre as duas pontas
var _ends: Array[Vector3] = []   # x, altura, z: o chao nivelado em cada ponta


## Antes do terreno, que depois nivela as pontas com flatten().
func place(ground: Callable) -> void:
	var mid := (FROM + TO) * 0.5
	var dir := (TO - FROM).normalized()
	var a := mid - dir * LONG * 0.5
	var b := mid + dir * LONG * 0.5
	var ha: float = ground.call(a.x, a.y)
	var hb: float = ground.call(b.x, b.y)
	at = Transform3D(Basis(Vector3(dir.x, (hb - ha) / LONG, dir.y), Vector3.UP, Vector3(-dir.y, 0, dir.x)), Vector3(mid.x, (ha + hb) * 0.5, mid.y))
	_ends = [Vector3(a.x, ha, a.y), Vector3(b.x, hb, b.y)]


## O chao plano na entrada e na saida: inclinado, ele cobria as tabuas de um lado so.
func flatten(x: float, z: float, y: float) -> float:
	for e in _ends:
		y = lerpf(e.y, y, smoothstep(1.5, 2.6, Vector2(x - e.x, z - e.z).length()))
	return y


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
		a = at * a
		b = at * b
		var along := (b - a).normalized()
		var tilt := Basis(along, at.basis.z.cross(along), at.basis.z)
		var size := a.distance_to(b) + 0.03
		var mid := (a + b) * 0.5
		_box(body, Transform3D(tilt, mid - tilt.y * 0.1), Vector3(size, 0.2, HALF * 2.0))
		for s: float in [-1.0, 1.0]:
			_box(body, Transform3D(tilt, mid + Vector3(0, 0.55, 0) + at.basis.z * s * RAIL), Vector3(size, 1.1, 0.1))


func _box(body: StaticBody3D, where: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	c.shape = box
	c.transform = where
	body.add_child(c)


## Altura do piso neste ponto, ou -INF fora dele.
func deck(x: float, z: float, margin := 0.0) -> float:
	var q := at.affine_inverse() * Vector3(x, 0, z)
	if absf(q.x) > LONG * 0.5 or absf(q.z) > HALF + margin:
		return -INF
	return (at * Vector3(q.x, _rise(q.x) + 0.03, q.z)).y


## Alguem nesta altura esta em cima dela (e nao passando por baixo)?
func holds(p: Vector3, margin := 0.0) -> bool:
	return p.y > deck(p.x, p.z, margin) - 0.5 and deck(p.x, p.z, margin) > -1.0


## Quanto o ponto esta debaixo da parte baixa, onde o barco nao cabe; 0 = fora dela.
func low(p: Vector2, margin := 0.0) -> float:
	var q := at.affine_inverse() * Vector3(p.x, 0, p.y)
	if absf(q.x) > LONG * 0.5 + margin or absf(q.x) < OPEN - margin:
		return 0.0
	return maxf(minf(HALF + margin - absf(q.z), absf(q.x) - OPEN + margin), 0.0)
