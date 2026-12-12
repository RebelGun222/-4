extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	# Start the encounter with an ordinary swing away from the enemies.
	scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(480,600),true)
	scene.refresh()
	var caster := {}
	for tick in 65:
		scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(500,300),false)
		scene.refresh()
		for enemy in scene.state.enemies:
			if int(enemy.kind)==1 and enemy.get("windup")!=null:
				caster=enemy
		if not caster.is_empty(): break
	if caster.is_empty() or not scene.state.shots.is_empty():
		return fail("First caster never warned before firing")
	if not scene.has_method("first_combat_note") or not "поперёк" in scene.first_combat_note() or not "Space" in scene.hud_note():
		return fail("First targeted caster windup needs a readable sidestep lesson")
	var marker: Array = scene.ranged_marks(caster)
	if marker.size()!=1:
		return fail("Caster must have one readable line")
	var start: Vector2 = marker[0][0]
	var end: Vector2 = marker[0][1]
	var expected: Vector2 = scene.v(caster.windup.directions[0])
	if not Rect2(37,107,886,452).has_point(end) or start.direction_to(end).dot(expected)<0.999 or start.distance_to(end)>float(caster.windup.reach)+0.01:
		return fail("Warning direction or clipping does not match core data")
	var args := OS.get_cmdline_user_args()
	var capture := args.find("--capture-tell")
	if capture>=0:
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(args[capture+1])!=OK:
			return fail("Could not capture ranged tell")
	scene.toggle_pause()
	if not scene.first_combat_note().is_empty(): return fail("Pause must hide a lesson without changing the run")
	scene.toggle_pause()
	if not "поперёк" in scene.first_combat_note(): return fail("Resume must preserve the remaining lesson time")
	scene.clock+=1.8
	scene.update_first_combat_tip()
	if not scene.first_combat_note().is_empty(): return fail("The same windup must not extend or replay its lesson")
	for tick in 35:
		scene.core.step(1.0/60.0,Vector2.LEFT,Vector2(500,300),false)
		scene.refresh()
		if not scene.state.shots.is_empty():
			var shot: Dictionary = scene.state.shots[0]
			if not shot.hostile or scene.v(shot.v).normalized().dot(expected)<0.999:
				return fail("Moving player changed the launched direction")
			print("Seed 1A: genuine pre-fire marker and matching projectile after sidestep.")
			scene.queue_free()
			await process_frame
			if not await verify_cover(args): return fail("Normal movement behind a crate never blocked a real caster shot")

			quit(0)
			return
	fail("Caster did not release after warning")

func verify_cover(args: PackedStringArray) -> bool:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://crate-cover-test-%d.cfg" % OS.get_process_id()
	scene.enable_hit_audio_in_headless = true
	root.add_child(scene)
	scene.floor_audio_enabled = false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	var events: Array[String] = []
	scene.hit_audio.cued.connect(func(cue: String): events.append(cue))
	var intercepted := false
	for tick in 1000:
		var before: Dictionary = scene.state
		if before.mode != "run" or before.crates.is_empty(): break
		var ranged: Array = before.enemies.filter(func(enemy): return int(enemy.kind)==1)
		if ranged.is_empty(): break
		var caster: Vector2 = scene.v(ranged[0].p)
		var player: Vector2 = scene.v(before.player)
		var behind: Vector2 = scene.v(before.crates[0].p)
		behind += caster.direction_to(behind)*40.0
		var move := player.direction_to(behind) if player.distance_to(behind)>3.5 else Vector2.ZERO
		scene.clock += 1.0/60.0
		scene.core.step(1.0/60.0,move,Vector2(480,600),tick==0)
		scene.refresh()
		if scene.state.get("cover_hits",[]).is_empty(): continue
		if not "Ящик принял" in scene.hud_note() or not scene.effects.any(func(fx): return fx.clip=="impact"):
			push_error("A real blocked shot was missing the cue")
			break
		if not events.has("wood"):
			push_error("A real blocked shot was missing the wood cue")
			break
		intercepted = true
		var flag := args.find("--capture-cover")
		if flag>=0:
			await process_frame
			await RenderingServer.frame_post_draw
			intercepted=root.get_texture().get_image().save_png(args[flag+1])==OK
		print("Live crate cover: seed 1A, real hostile impact, wood sound and short HUD hint")
		break
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	scene.hit_audio.reset()
	scene.queue_free()
	await process_frame
	await create_timer(0.17).timeout
	return intercepted
