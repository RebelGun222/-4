extends SceneTree
const Arena = preload("res://final_arena.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return fail("Pass the fixture directory from the Rust arena tests")
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	var defaults: Dictionary = scene.state.duplicate(true)
	for i in ["warning","impact"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(args[0].path_join(i+".json")))
		if not data is Dictionary: return fail("Invalid Rust arena fixture: "+i)
		var snapshot: Dictionary = defaults.duplicate(true)
		snapshot.merge(data,true)
		scene.state=snapshot
		var mark: Dictionary = scene.state.arena_strike
		if scene.floor_visual_id()!="underfloor" or scene.state.arena_lanes.size()!=4 or mark.segments.size()!=3:
			return fail("Unexpected arena layout")
		var player: Vector2 = scene.v(scene.state.player)
		if not mark.segments.any(func(r): return Arena.world_rect(r).has_point(player)):
			return fail("Player position outside all displayed damage areas")
		for span in mark.segments:
			for lane in scene.state.arena_lanes:
				if float(lane.h)>float(lane.w) and Arena.world_rect(span).intersects(Arena.world_rect(lane)):
					return fail("A perpendicular salt lane falls inside the damaged area")
		if bool(mark.active)!=(i=="impact") or float(scene.state.hp)!=(88.0 if i=="impact" else 100.0):
			return fail("Warning/impact does not match damage")
		scene.queue_redraw()
		if args.size()>=2:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(args[1].path_join("arena-"+i+".png"))!=OK:
				return fail("Could not capture "+i)
	print("Final arena UI matches real Rust warning and impact fixtures; both salt gaps are safe.")
	quit(0)
