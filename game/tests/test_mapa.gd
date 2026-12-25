extends "res://tests/test.gd"
## Mapa em texto de um pedaco da ilha, para escolher onde construir: tools/dev.py testar mapa/x0,z0,x1,z1. Cada letra e 1 m:
## ~ mar, . areia, , grama, = trilha, # construcao (casas, estaleiro, mercado, farol). Com "altura" depois, os decimetros do chao.


func run() -> void:
	if not args.is_empty() and args[0] == "vagas":
		_vacant()
		return
	var r := (args[0] if args.size() > 0 else "-40,-40,40,45").split(",")
	for z in range(int(r[1]), int(r[3]) + 1):
		var line := "%4d " % z
		for x in range(int(r[0]), int(r[2]) + 1):
			var p := Vector2(x, z)
			var h: float = world.height(x, z)
			if args.size() > 1:
				line += "%4d" % roundi(h * 10.0)
			elif world.shipyard.covers(p) or world.market.covers(p) or world.lighthouse.covers(p) or world.houses.covers(p):
				line += "#"
			else:
				line += "~" if h < -0.05 else "=" if world.terrain.path(x, z) > 0.5 else "," if world.terrain.grass(x, z) > 0.5 else "."
		print("MAPA ", line)
	print("MAPA estaleiro ", world.shipyard.at.origin, " porta ", world.shipyard.door)
	print("MAPA farol ", world.lighthouse.at)
	check(true, "mapa")


## mapa/vagas: onde cabe uma arvore. Digito = metros livres (ate 9) entre o ponto do gramado e o predio, a trilha (conta em dobro)
## ou a arvore mais perto; "p" palmeira, "T" arvore.
func _vacant() -> void:
	var f: Flora = world.flora
	for z in range(-34, 37):
		var line := "%4d " % z
		for x in range(-38, 39):
			var p := Vector2(x, z)
			var mark := ""
			for q in f.palms:
				if Vector2(q.x, q.z).distance_to(p) < 0.71:
					mark = "p"
			for t: Array in Flora.TREES:
				if (t[0] as Vector2).distance_to(p) < 0.71:
					mark = "T"
			if mark:
				line += mark
			elif f.keep_out.call(p):
				line += "#"
			elif f.trail.call(p.x, p.y) > 0.2:
				line += "="
			elif world.height(x, z) < 0.1:
				line += "~"
			else:
				var free := 9.0
				for r in range(1, 10):
					for k in 16:
						var q := p + Vector2.from_angle(k * TAU / 16.0) * r
						if f.keep_out.call(q):
							free = minf(free, r)
						if f.trail.call(q.x, q.y) > 0.05:
							free = minf(free, r * 2)
				line += (str(int(free)) if free >= 2.0 else ".") if world.terrain.grass(x, z) > 0.5 else ":"
		print("MAPA ", line)
	for name: String in world.houses.at:
		var t: Transform3D = world.houses.at[name]
		print("MAPA casa %s em %.1f, %.1f, porta para %.1f, %.1f" % [name, t.origin.x, t.origin.z, t.basis.z.x, t.basis.z.z])
	check(true, "vagas")
