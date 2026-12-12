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
	scene.floor_audio_enabled = false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	var defaults: Dictionary = scene.state.duplicate(true)
	for i in ["warning","impact","vertical-warning","fork-warning","fork-impact"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(args[0].path_join(i+".json")))
		if not data is Dictionary: return fail("Invalid Rust arena fixture: "+i)
		var snapshot: Dictionary = defaults.duplicate(true)
		snapshot.merge(data,true)
		scene.state=snapshot
		var mark: Dictionary = scene.state.arena_strike
		var forked: bool = i.begins_with("fork-")
		var impact: bool = i.ends_with("impact")
		if scene.floor_visual_id()!="underfloor" or scene.state.arena_lanes.size()!=4 or bool(mark.vertical)!=(i=="vertical-warning") or bool(mark.get("forked",false))!=forked or mark.segments.size() != (6 if forked else 3):
			return fail("Unexpected arena layout")
		var player: Vector2 = scene.v(scene.state.player)
		if not mark.segments.any(func(r): return Arena.world_rect(r).has_point(player)):
			return fail("Player position outside all displayed damage areas")
		for span in mark.segments:
			for lane in scene.state.arena_lanes:
				if Arena.world_rect(span).intersects(Arena.world_rect(lane)):
					return fail("A perpendicular salt lane falls inside the damaged area")
		if bool(mark.active)!=impact or (i!="vertical-warning" and float(scene.state.hp)!=(88.0 if impact else 100.0)):
			return fail("Warning/impact does not match damage")
		if not mark.active:
			var danger := scene.hud_note() as String
			if not danger.begins_with("Две трещины." if forked else "Пол трещит."):
				return fail("The dangerous floor needs an explicit escape cue")
			var old = snapshot.player
			for pos in [Vector2(271,380),Vector2(300,260),Vector2(688.99,480),Vector2(475,231)]:
				snapshot.player = {"x":pos.x,"y":pos.y}
				if not scene.hud_note().begins_with("Соль держит."):
					return fail("Standing on an actual salt lane must acknowledge safety")
				if 32+scene.font.get_string_size(scene.hud_note(),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x >= scene.FINAL_BOSS_PANEL.position.x:
					return fail("Shelter hint overlaps the boss bar")
			for pos in [Vector2(329,380),Vector2(689,380),Vector2(475,289),Vector2(475,483)]:
				snapshot.player = {"x":pos.x,"y":pos.y}
				var lane: Vector2 = pos
				var expected := ("Две трещины." if forked else "Пол трещит.") if mark.segments.any(func(r): return Arena.world_rect(r).has_point(lane)) else ("Здесь трещины" if forked else "За полосой")
				if not scene.hud_note().begins_with(expected):
					return fail("The upper-exclusive edge or unprotected ground is not salt")
			snapshot.player = old
			var early: Dictionary = mark.duplicate(true)
			early.remaining = early.duration
			var late: Dictionary = mark.duplicate(true)
			late.remaining = 0.0
			if Arena.shelter_strength(late) <= Arena.shelter_strength(early):
				return fail("Shelter must become clearer as the fissure approaches")
		elif not scene.hud_note().begins_with("Обе полосы треснули." if forked else "Печь расколола пол."):
			return fail("Impact must stop advising the player to leave the warning area")
		scene.queue_redraw()
		if args.size()>=2:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(args[1].path_join("arena-"+i+".png"))!=OK:
				return fail("Could not capture "+i)
			if i=="warning":
				var old = snapshot.player
				snapshot.player = {"x":300.0,"y":380.0}
				scene.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(args[1].path_join("arena-salt-shelter.png"))!=OK:
					return fail("Could not capture salt shelter")
				snapshot.player = old
	print("Final arena UI matches Rust: single and double bands, salt, edges and real impact.")
	quit(0)
