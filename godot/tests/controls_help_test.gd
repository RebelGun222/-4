extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(8.0).timeout.connect(func(): quit(1))

func key(code: Key) -> void:
	for pressed in [true,false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = pressed
		root.push_input(ev,true)

func click(scene, point: Vector2) -> void:
	for pressed in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = scene.get_global_transform_with_canvas()*point
		ev.global_position = ev.position
		root.push_input(ev,true)

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = ""
	scene.audio_preferences_path = ""
	root.add_child(scene)
	scene.set_physics_process(false)
	key(KEY_F1)
	if scene.state.mode!="hub" or scene.paused: return fail("F1 must leave the title screen alone")
	scene.core.command("start:1A")
	scene.refresh()
	key(KEY_B)
	key(KEY_F1)
	if not scene.state.book_open or scene.paused: return fail("F1 must not steal the name book")
	key(KEY_ESCAPE)
	var snap: String = str(scene.core.snapshot())
	key(KEY_F1)
	if not ("controls_open" in scene) or not scene.paused or not scene.controls_open:
		return fail("F1 must open controls and freeze the ongoing run")
	scene._physics_process(0.05)
	key(KEY_Q)
	key(KEY_SPACE)
	key(KEY_E)
	click(scene,scene.PAUSE_RESUME.get_center())
	if not scene.controls_open or scene.fire_pending or snap!=str(scene.core.snapshot()):
		return fail("Controls must swallow gameplay and hidden pause clicks")
	for row in scene.CONTROLS_ROWS:
		var key_width: float = scene.font.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		var desc_width: float = scene.font.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		if scene.CONTROLS_KEY_X+key_width+12.0>scene.CONTROLS_DESC_X or scene.CONTROLS_DESC_X+desc_width+18.0>scene.CONTROLS_PANEL.end.x:
			return fail("Controls labels must fit both columns with breathing room")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(args[0])!=OK:
			return fail("Controls capture failed")
	key(KEY_ESCAPE)
	if not scene.paused or scene.controls_open or scene.fire_pending:
		return fail("First Esc returns to pause, not to the running fight")
	click(scene,scene.PAUSE_QUIT.get_center())
	if not scene.confirm_quit: return fail("Quit confirmation did not open")
	click(scene,scene.PAUSE_CONTROLS.get_center())
	if not scene.controls_open or scene.confirm_quit or scene.fire_pending:
		return fail("Clicking Controls must clear latent quit confirmation")
	click(scene,scene.CONTROLS_BACK.get_center())
	if not scene.paused or scene.controls_open or scene.confirm_quit or scene.fire_pending:
		return fail("Back click must leave only the pause screen open")
	key(KEY_ESCAPE)
	if scene.paused or scene.controls_open or scene.fire_pending or snap!=str(scene.core.snapshot()):
		return fail("Second Esc must resume without firing or changing the game state")
	print("In-game controls: F1, Esc, click, frozen combat, name book and quit confirmation verified")
	scene.queue_free()
	await process_frame
	quit(0)
