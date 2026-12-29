extends SceneTree
# Check a regular menu exit with radio playback, including mixer cleanup in
# the outer log check. The command-line --quit-after forced quit bypasses UI.
func _initialize():
	run.call_deferred()

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.pref.music=2
	await create_timer(0.6).timeout
	if not app.radio.playing:
		printerr("FAIL radio is not playing")
		quit(1)
		return
	print("menu exit with radio")
	app.ui.action("quit")
	await create_timer(2.0).timeout
	printerr("FAIL quit timeout")
	quit(1)
