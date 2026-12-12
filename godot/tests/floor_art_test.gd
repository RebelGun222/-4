extends SceneTree

const Lower = preload("res://lower_floors.gd")

func _initialize() -> void:
	call_deferred("run")
	create_timer(12.0).timeout.connect(func(): quit(1))

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok

func sample(depth: int, postfix: String = "") -> bool:
	var args := OS.get_cmdline_user_args()
	var flag := args.find("--capture-floors")
	if flag < 0: return true
	if flag + 1 >= args.size(): return false
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(args[flag+1].path_join("floor-%d%s.png" % [depth,postfix])) == OK

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	if not check(scene.has_method("floor_visual_id"), "Every run floor needs its own visual profile"):
		return
	var initial: Dictionary = scene.state.duplicate(true)
	var lower = Lower.new()
	if not check(lower.has_method("sluice_bounds") and lower.has_method("sluice_glints"), "Salt needs isolated animated water beyond the north wall"):
		return
	var channels: Array[Rect2] = lower.call("sluice_bounds",2)
	if not check(channels.size() == 2 and lower.call("sluice_bounds",1).is_empty() and lower.call("sluice_bounds",3).is_empty(), "Only Salt has the two sluices"):
		return
	var first: Array[Vector4] = lower.call("sluice_glints",0.0)
	var next: Array[Vector4] = lower.call("sluice_glints",0.35)
	if not check(first.size() >= 8 and first.size() == next.size() and first != next and first == lower.call("sluice_glints",0.0), "Run time must animate deterministic sluice ripples"):
		return
	for channel in channels:
		if not check(channel.end.y <= 77 and not channel.intersects(Rect2(421,0,118,110)) and not Lower.WALKABLE.intersects(channel), "Water must not overlap a door or the arena"):
			return
	for phase in [first,next]:
		for line in phase:
			var start := Vector2(line.x,line.y)
			var end := Vector2(line.z,line.w)
			if not check(channels.any(func(c): return c.has_point(start) and c.has_point(end)), "Every glint stays within its own channel"):
				return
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
		if depth == 2 and OS.get_cmdline_user_args().has("--capture-floors"):
			scene.state.time = 0.35
			scene.queue_redraw()
			if not check(await sample(depth,"-next"), "Failed to render next Salt phase"):
				return
	scene.refresh()
	if not check(scene.floor_visual_id() == "pier" and scene.is_watchhouse(), "Refresh restores the actual scene"):
		return
	print("Three floor visual profiles verified. Lower floors are render fixtures, not completed runs.")
	quit(0)
