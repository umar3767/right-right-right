extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	var bench=preload("res://benchmark.gd").new()
	app.add_child(bench)
	bench.run(app)
