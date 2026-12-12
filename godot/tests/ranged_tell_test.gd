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
	for tick in 35:
		scene.core.step(1.0/60.0,Vector2.LEFT,Vector2(500,300),false)
		scene.refresh()
		if not scene.state.shots.is_empty():
			var shot: Dictionary = scene.state.shots[0]
			if not shot.hostile or scene.v(shot.v).normalized().dot(expected)<0.999:
				return fail("Moving player changed the launched direction")
			print("Seed 1A: genuine pre-fire marker and matching projectile after sidestep.")
			quit(0)
			return
	fail("Caster did not release after warning")
