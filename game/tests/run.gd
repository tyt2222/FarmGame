extends SceneTree
## Roda um teste: godot --path game -s res://tests/run.gd -- <nome> <pasta das fotos> [argumentos]. Use tools/dev.py, que
## faz isso sem janela na tela, sem som e com um save separado do seu.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var script: GDScript = load("res://tests/test_%s.gd" % args[0])
	if not script or not script.can_instantiate():   # erro de escrita: nao espera o tempo acabar
		quit(1)
		return
	var t: Node = script.new()
	t.out = args[1]
	t.args = args.slice(2)
	root.add_child(t)
	await process_frame
	await t.start()
	await t.run()
	print("FIM %d %d" % [t.passed, t.failed])
	quit(1 if t.failed else 0)
