extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(25.0).timeout.connect(func(): quit(1))

func fail(scene: Node, reason: String) -> void:
	scene.free()
	push_error(reason)
	quit(1)

func frame(scene: Node, name: String) -> bool:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return true
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(args[0].path_join(name+".png")) == OK

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("cover_visual_state"):
		return fail(scene,"Cover must show damage before it breaks")
	if not scene.has_method("cover_material_view"):
		return fail(scene,"Destructible cover still uses the generic atlas")
	var files := {}
	var feet := Vector2(160,280)
	for floor_number in range(1,4):
		var view: Dictionary = scene.cover_material_view(feet,floor_number)
		var art: Texture2D = view.texture
		var whole: Rect2 = view.whole
		var debris: Rect2 = view.debris
		if art.resource_path in files or not art.resource_path.begins_with("res://assets/cover_"):
			return fail(scene,"Each floor needs its own timber, not a tinted duplicate")
		files[art.resource_path]=true
		if art.get_width()<2*whole.size.x or art.get_height()<2*whole.size.y or art.get_image().detect_alpha()==Image.ALPHA_NONE:
			return fail(scene,"Cover needs a high-resolution transparent silhouette")
		if whole.get_center().x!=feet.x or whole.end.y!=feet.y or whole.size!=Vector2(56,62) or debris.size.y>=whole.size.y/2.0:
			return fail(scene,"Material changed the old cover alignment or debris reads as cover")
	for row in [[18.0,0],[17.0,1],[7.0,1],[6.0,2],[1.0,2]]:
		if scene.cover_visual_state(row[0])!=row[1]: return fail(scene,"Incorrect cover wear at HP %s" % row[0])
	scene.save_path="user://cover-wear-test-%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	# This is a visual-only fixture; do not start a loop just before quitting.
	scene.floor_audio_enabled=false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	var crates: Array = scene.state.crates
	if crates.size()!=2 or float(crates[0].hp)!=18.0: return fail(scene,"Seed 1A changed its opening cover")
	var aim: Vector2 = scene.v(crates[0].p)
	var other: Vector2 = scene.v(crates[1].p)
	if not await frame(scene,"01-whole"): return fail(scene,"Intact cover capture failed")
	var saw_split := false
	var saw_break := false
	for tick in 420:
		var state: Dictionary = scene.state
		if state.mode!="run": return fail(scene,"Run ended before reaching the crate")
		var here: Vector2 = scene.v(state.player)
		var distance := here.distance_to(aim)
		scene.core.step(1.0/60.0,here.direction_to(aim) if distance>63.0 else Vector2.ZERO,aim,distance<80.0)
		scene.refresh()
		var target: Dictionary = {}
		var neighbor: Dictionary = {}
		for c in scene.state.crates:
			var pos: Vector2 = scene.v(c.p)
			if pos==aim: target=c
			if pos==other: neighbor=c
		if neighbor.is_empty() or scene.cover_visual_state(float(neighbor.hp))!=0:
			return fail(scene,"Untouched cover inherited damage")
		if not saw_split and not target.is_empty() and float(target.hp)<18.0:
			saw_split=true
			if scene.cover_visual_state(float(target.hp))==0:
				return fail(scene,"Real axe hit left the damaged crate intact visually")
			# Let the ordinary slash finish, so the damaged boards aren't obscured.
			for delay in 17:
				scene.core.step(1.0/60.0,Vector2.ZERO,aim,false)
				scene.refresh()
			if not scene.state.crates.any(func(c): return scene.v(c.p)==aim and float(c.hp)<18.0):
				return fail(scene,"Damaged cover disappeared before the next attack")
			if not await frame(scene,"02-split"): return fail(scene,"Split cover capture failed")
		elif saw_split and target.is_empty():
			saw_break=true
			for delay in 17:
				scene.core.step(1.0/60.0,Vector2.ZERO,aim,false)
				scene.refresh()
			if not scene.broken.has(aim):
				return fail(scene,"Broken board trace vanished before the slash finished")
			if not await frame(scene,"03-broken"): return fail(scene,"Broken cover capture failed")
			break
	if not saw_split or not saw_break: return fail(scene,"Real run did not damage and break the same cover")
	# Accept an ordinary defeat, then use the real retry action and the same seed.
	for tick in 3600:
		if scene.state.mode!="run": break
		scene.core.step(1.0/60.0,Vector2.ZERO,aim,false)
		scene.refresh()
	if scene.state.mode!="dead": return fail(scene,"No ordinary defeat before retry")
	scene.core.command("retry")
	scene.refresh()
	if scene.state.crates.size()!=2 or scene.cover_visual_state(float(scene.state.crates[0].hp))!=0:
		return fail(scene,"Fresh run inherited cover damage")
	scene.free()
	await process_frame
	print("COVER_WEAR_OK: thresholds, ordinary axe hit, cover destroyed; other crate and restart start intact")
	quit(0)
