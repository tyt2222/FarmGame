extends "res://tests/test.gd"
## Mapa em texto de um pedaco da ilha, para escolher onde construir: tools/dev.py testar mapa/x0,z0,x1,z1. Cada letra e 1 m:
## ~ mar, . areia, , grama, = trilha, # construcao (casas, estaleiro, mercado, farol). Com "altura" depois, os decimetros do chao.


func run() -> void:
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
				line += "~" if h < -0.05 else "=" if world._path(x, z) > 0.5 else "," if world._grass(x, z) > 0.5 else "."
		print("MAPA ", line)
	print("MAPA estaleiro ", world.shipyard.at.origin, " porta ", world.shipyard.door)
	print("MAPA farol ", world.lighthouse.at)
	check(true, "mapa")
