extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func click(scene: Node2D, at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = scene.get_global_transform_with_canvas() * at
		ev.global_position = ev.position
		root.push_input(ev,true)

func key(code: Key) -> void:
	for pressed in [true,false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = pressed
		root.push_input(ev,true)

func effects_gain(scene, expected: float) -> bool:
	return is_equal_approx(scene.bell_audio.volume_linear,expected) and is_equal_approx(scene.hit_audio.player.volume_linear,db_to_linear(-9.0)*expected) and is_equal_approx(scene.ember_audio.volume_linear,db_to_linear(-9.0)*expected)

func master_gain(expected: float) -> bool:
	var bus := AudioServer.get_bus_index("Master")
	return AudioServer.is_bus_mute(bus) if expected == 0.0 else not AudioServer.is_bus_mute(bus) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)),expected)

func fail(scene: Node, label: String) -> void:
	scene.queue_free()
	push_error(label)
	quit(1)

func make_scene(meta: String, prefs: String):
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = meta
	scene.audio_preferences_path = prefs
	scene.enable_floor_audio_in_headless = true
	root.add_child(scene)
	scene.set_physics_process(false)
	return scene

func verify_quit(window_close: bool) -> void:
	var scene = make_scene("", "")
	scene.core.command("start:1A")
	scene.refresh()
	if window_close:
		print("Native close signal reached the viewport")
		create_timer(0.50).timeout.connect(func(): fail(scene,"Native close did not exit"))
		root.close_requested.emit()
		return
	scene.toggle_pause()
	click(scene,scene.PAUSE_QUIT.get_center())
	if not scene.confirm_quit:
		return fail(scene,"First quit click must not exit")
	# Quit separates physical gestures by wall time even when a headless
	# test's simulated SceneTree clock advances faster than that clock.
	var ready_at := Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<ready_at: await process_frame
	print("Pause quit confirmation reached second click")
	create_timer(0.50).timeout.connect(func(): fail(scene,"Second quit click did not exit"))
	click(scene,scene.PAUSE_QUIT.get_center())

func run() -> void:
	var probe := (load("res://main.tscn") as PackedScene).instantiate()
	var exists := "audio_preferences_path" in probe
	probe.free()
	if not exists:
		push_error("Missing independent audio preference")
		quit(1)
		return
	var keys := OS.get_cmdline_user_args()
	if "--quit-confirmation" in keys or "--window-close" in keys:
		verify_quit("--window-close" in keys)
		return
	var token := str(OS.get_process_id())
	var meta := "user://floor-option-meta-" + token + ".cfg"
	var prefs := "user://floor-option-audio-" + token + ".cfg"
	var data := ConfigFile.new()
	data.set_value("meta","bank",77)
	data.set_value("meta","rank",2)
	if data.save(meta) != OK:
		push_error("Could not create save test fixture")
		quit(1)
		return
	data.clear()
	data.set_value("sound","ambient",true)
	data.set_value("sound","effects",100)
	data.save(prefs)
	var scene = make_scene(meta,prefs)
	if not "PAUSE_MASTER" in scene or not master_gain(1.0):
		return fail(scene,"Legacy sound files need an independent master volume defaulting to full")
	scene.core.command("start:1A")
	scene.refresh()
	await create_timer(0.6).timeout
	if not scene.ambient_enabled: return fail(scene,"Ambient should default on")
	var old_save := FileAccess.get_file_as_bytes(meta)
	scene.toggle_pause()
	click(scene,scene.PAUSE_QUIT.get_center())
	if not scene.confirm_quit: return fail(scene,"Quit click should request confirmation")
	click(scene,scene.PAUSE_AMBIENCE.get_center())
	if scene.ambient_enabled or scene.confirm_quit or not scene.paused or scene.fire_pending:
		return fail(scene,"Mute click must clear quit confirmation without firing or resuming")
	click(scene,scene.PAUSE_RESUME.get_center())
	var channel := scene.floor_ambience.players[scene.floor_ambience.active] as AudioStreamPlayer
	if scene.paused or scene.fire_pending or not channel.stream_paused:
		return fail(scene,"Resume after mute must leave the bed suspended without striking")
	var idle: Dictionary = scene.state
	scene.state = {"mode":"run","floor":2,"room":0,"enemies":[{"ring":null}]}
	var before: Dictionary = scene.state.duplicate(true)
	scene.state.enemies[0].ring = {"active":false}
	scene.update_bell_audio(before)
	scene.state = idle
	await create_timer(0.08).timeout
	if not scene.bell_audio.playing or scene.bell_audio.stream_paused:
		return fail(scene,"Muting ambience muted the Bell")
	scene.bell_audio.stop()
	if not "PAUSE_EFFECTS" in scene:
		return fail(scene,"Missing independent effects volume control")
	if not effects_gain(scene,1.0):
		return fail(scene,"A legacy settings file must keep full effects")
	var game_before: String = str(scene.core.snapshot())
	key(KEY_M)
	key(KEY_V)
	if not effects_gain(scene,1.0) or not master_gain(1.0):
		return fail(scene,"M must not change sound from the active run")
	scene.toggle_pause()
	click(scene,scene.PAUSE_QUIT.get_center())
	click(scene,scene.PAUSE_EFFECTS.get_center())
	if not effects_gain(scene,0.7) or scene.confirm_quit or not scene.paused or scene.fire_pending:
		return fail(scene,"Effects click must reduce hit and Bell volume without firing or exiting")
	click(scene,scene.PAUSE_QUIT.get_center())
	click(scene,scene.PAUSE_MASTER.get_center())
	if not master_gain(0.7) or not effects_gain(scene,0.7) or scene.confirm_quit or not scene.paused or scene.fire_pending:
		return fail(scene,"Master click must adjust the mix without altering effects or the paused game")
	var captures := OS.get_cmdline_user_args()
	if not captures.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(captures[0]) != OK:
			return fail(scene,"Cannot capture the pause window")
	key(KEY_F1)
	key(KEY_M)
	key(KEY_V)
	if not scene.controls_open or not effects_gain(scene,0.7) or not master_gain(0.7):
		return fail(scene,"M must not change sound while the controls sheet is open")
	key(KEY_ESCAPE)
	key(KEY_V)
	if not master_gain(0.4) or not effects_gain(scene,0.7):
		return fail(scene,"Pause V must step master only")
	key(KEY_V)
	if not master_gain(0.0) or not effects_gain(scene,0.7):
		return fail(scene,"Master mute must keep the separate stream gains")
	key(KEY_M)
	if not effects_gain(scene,0.4):
		return fail(scene,"Pause M must step to 40%")
	key(KEY_M)
	if not effects_gain(scene,0.0) or not channel.stream_paused or game_before != str(scene.core.snapshot()):
		return fail(scene,"Mute effects must preserve the separate ambient choice and frozen game")
	if FileAccess.get_file_as_bytes(meta) != old_save:
		return fail(scene,"Toggling ambience overwrote progression save")
	scene.queue_free()
	await create_timer(0.20).timeout
	scene = make_scene(meta,prefs)
	if scene.ambient_enabled or not effects_gain(scene,0.0) or not master_gain(0.0):
		return fail(scene,"Both muted preferences should survive reopening")
	scene.core.command("start:1A")
	scene.refresh()
	await create_timer(0.15).timeout
	scene.toggle_pause()
	click(scene,scene.PAUSE_AMBIENCE.get_center())
	if not scene.ambient_enabled or not scene.paused or not effects_gain(scene,0.0):
		return fail(scene,"Second click should enable ambience only without closing pause")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	escape = escape.duplicate()
	escape.pressed = false
	root.push_input(escape,true)
	channel = scene.floor_ambience.players[scene.floor_ambience.active] as AudioStreamPlayer
	if scene.paused or scene.fire_pending or channel.stream_paused or not effects_gain(scene,0.0):
		return fail(scene,"Esc should restore the bed, keep effects muted and not fire")
	scene.toggle_pause()
	key(KEY_M)
	key(KEY_V)
	if not effects_gain(scene,1.0) or not master_gain(1.0):
		return fail(scene,"Effects and master must independently wrap to full")
	scene.floor_ambience.sync(0)
	scene.queue_free()
	await create_timer(0.20).timeout
	data.clear()
	data.set_value("sound","ambient","garbage")
	data.set_value("sound","effects",615)
	data.set_value("sound","master","70")
	data.save(prefs)
	scene = make_scene(meta,prefs)
	if not scene.ambient_enabled or not effects_gain(scene,1.0) or not master_gain(1.0):
		return fail(scene,"Malformed preferences should default on")
	scene.queue_free()
	await process_frame
	var blocked := "user://floor-option-dir-" + token
	if DirAccess.make_dir_absolute(ProjectSettings.globalize_path(blocked)) != OK:
		push_error("Cannot create prefs failure fixture")
		quit(1)
		return
	scene = make_scene(meta,blocked)
	scene.core.command("start:1A")
	scene.refresh()
	scene.toggle_pause()
	click(scene,scene.PAUSE_AMBIENCE.get_center())
	click(scene,scene.PAUSE_EFFECTS.get_center())
	click(scene,scene.PAUSE_MASTER.get_center())
	if scene.ambient_enabled or not effects_gain(scene,0.7) or not master_gain(0.7) or not scene.audio_preference_error:
		return fail(scene,"Failed save should change only the current session and report it")
	scene.floor_ambience.sync(0)
	scene.queue_free()
	for path in [meta,prefs,blocked]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.20).timeout
	print("Audio options: independent master, ambience and effects, levels, modal isolation, pause clicks and persistence verified")
	quit(0)
