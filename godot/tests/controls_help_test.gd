extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(8.0).timeout.connect(func(): quit(1))

func key(code: Key, reverse: bool=false, repeated: bool=false) -> void:
	for pressed in [true,false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.shift_pressed = reverse
		ev.echo = repeated and pressed
		ev.pressed = pressed
		root.push_input(ev,true)

func pointer(scene, point: Vector2, pressed: bool, double_click: bool=false) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.double_click = double_click
	ev.position = scene.get_global_transform_with_canvas()*point
	ev.global_position = ev.position
	root.push_input(ev,true)

func click(scene, point: Vector2) -> void:
	pointer(scene,point,true)
	pointer(scene,point,false)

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
	pointer(scene,scene.PAUSE_QUIT.get_center(),true,true)
	pointer(scene,scene.PAUSE_QUIT.get_center(),false)
	if scene.quitting or not scene.confirm_quit:
		return fail("One OS double-click must not discard the run")
	click(scene,scene.PAUSE_QUIT.get_center())
	if scene.quitting or not scene.confirm_quit:
		return fail("Rapid presses must remain safe even without an OS double-click flag")
	click(scene,scene.PAUSE_CONTROLS.get_center())
	if not scene.controls_open or scene.confirm_quit or scene.fire_pending:
		return fail("Clicking Controls must clear latent quit confirmation")
	click(scene,scene.CONTROLS_BACK.get_center())
	if not scene.paused or scene.controls_open or scene.confirm_quit or scene.fire_pending:
		return fail("Back click must leave only the pause screen open")
	var resume: Vector2 = scene.PAUSE_RESUME.get_center()
	var effects: Vector2 = scene.PAUSE_EFFECTS.get_center()
	var outside := Vector2(270,370)
	pointer(scene,effects,true)
	if scene.effects_level!=100 or not scene.paused:
		return fail("Pause must not perform anything on press")
	pointer(scene,outside,false)
	pointer(scene,outside,true)
	pointer(scene,effects,false)
	pointer(scene,effects,true)
	pointer(scene,resume,false)
	if scene.effects_level!=100 or not scene.paused or scene.fire_pending:
		return fail("Press and release on different surfaces must not change effects or resume")
	pointer(scene,effects,true)
	key(KEY_DOWN)
	pointer(scene,effects,false)
	if scene.effects_level!=100:
		return fail("A keyboard action must cancel a pending pause mouse gesture")
	pointer(scene,effects,true)
	key(KEY_F1)
	pointer(scene,scene.CONTROLS_BACK.get_center(),false)
	if not scene.controls_open or scene.effects_level!=100:
		return fail("Changing overlays while holding the mouse must not activate the newly exposed control")
	key(KEY_ESCAPE)
	print("PAUSE_POINTER_OK: double-click, outside release, control crossing and keyboard cancellation are safe")
	key(KEY_ESCAPE)
	if scene.paused or scene.controls_open or scene.fire_pending or snap!=str(scene.core.snapshot()):
		return fail("Second Esc must resume without firing or changing the game state")
	key(KEY_ESCAPE)
	key(KEY_TAB)
	key(KEY_ENTER)
	if not scene.paused or scene.master_level!=70:
		return fail("Tab and Enter must change Master without resuming the fight")
	key(KEY_DOWN)
	key(KEY_ENTER)
	if scene.ambient_enabled or not scene.paused:
		return fail("Down and Enter must toggle ambience")
	key(KEY_TAB)
	key(KEY_ENTER)
	if scene.effects_level!=70 or not scene.paused:
		return fail("Tab and Enter must change effects")
	key(KEY_TAB)
	key(KEY_ENTER)
	if not scene.controls_open:
		return fail("Enter must open focused Controls")
	key(KEY_ENTER)
	if scene.controls_open or not scene.paused:
		return fail("Enter must dismiss controls without resuming combat")
	key(KEY_DOWN)
	key(KEY_ENTER)
	if not scene.confirm_quit or scene.quitting:
		return fail("First Enter on Quit must only ask for confirmation")
	key(KEY_ENTER,false,true)
	if not scene.confirm_quit or scene.quitting:
		return fail("Held Enter cannot confirm Quit")
	key(KEY_TAB)
	if scene.confirm_quit or scene.quitting:
		return fail("Moving away from Quit must cancel confirmation")
	key(KEY_TAB)
	key(KEY_TAB,true)
	key(KEY_TAB,true)
	key(KEY_UP)
	key(KEY_ENTER)
	if not scene.controls_open or scene.quitting:
		return fail("Reverse Tab and Up must wrap to the expected item")
	key(KEY_ESCAPE)
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	if scene.paused or scene.fire_pending or snap!=str(scene.core.snapshot()):
		return fail("Focused Continue must resume without firing or changing the freeze snapshot")
	key(KEY_TAB)
	key(KEY_ENTER)
	if not scene.floor_chart_open or not scene.paused or scene.fire_pending:
		return fail("Enter in the chart must not activate a hidden pause item")
	key(KEY_TAB)
	if scene.floor_chart_open or scene.paused or scene.fire_pending or scene.state.mode!="run":
		return fail("Tab must still close the chart without firing")
	print("In-game controls: keyboard focus, volume, ambience, modal isolation and safe exit verified")
	scene.queue_free()
	await process_frame
	quit(0)
