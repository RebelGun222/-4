extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(12.0).timeout.connect(func(): quit(1))

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok

func sample(depth: int) -> bool:
	var args := OS.get_cmdline_user_args()
	var flag := args.find("--capture-floors")
	if flag < 0: return true
	if flag + 1 >= args.size(): return false
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(args[flag+1].path_join("floor-%d.png" % depth)) == OK

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	if not check(scene.has_method("floor_visual_id"), "Every run floor needs its own visual profile"):
		return
	var initial: Dictionary = scene.state.duplicate(true)
	var initial_snapshot: String = str(scene.core.snapshot())
	var expected := ["pier","salt","underfloor"]
	for depth in [1,2,3]:
		# Render-only fixture. The engine is not advanced or unlocked artificially.
		scene.state = initial.duplicate(true)
		scene.state.floor = depth
		scene.queue_redraw()
		if not check(scene.floor_visual_id() == expected[depth-1], "Wrong material profile on floor %d" % depth):
			return
		if not check(scene.state.map == initial.map and str(scene.core.snapshot()) == initial_snapshot, "The look must not change core room state"):
			return
		if not check(await sample(depth), "Failed to render floor %d" % depth):
			return
	scene.refresh()
	if not check(scene.floor_visual_id() == "pier" and scene.is_watchhouse(), "Refresh restores the actual scene"):
		return
	print("Three floor visual profiles verified. Lower floors are render fixtures, not completed runs.")
	quit(0)
