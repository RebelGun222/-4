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
	await create_timer(0.15).timeout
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
	var scene = make_scene(meta,prefs)
	scene.core.command("start:1A")
	scene.refresh()
	await create_timer(0.6).timeout
	if not scene.ambient_enabled: return fail(scene,"Ambient should default on")
	var old_save := FileAccess.get_file_as_bytes(meta)
	scene.toggle_pause()
	click(scene,scene.PAUSE_QUIT.get_center())
	if not scene.confirm_quit: return fail(scene,"Quit click should request confirmation")
	click(scene,scene.PAUSE_AMBIENCE.get_center())
	var captures := OS.get_cmdline_user_args()
	if not captures.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(captures[0]) != OK:
			return fail(scene,"Cannot capture the pause window")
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
	if FileAccess.get_file_as_bytes(meta) != old_save:
		return fail(scene,"Toggling ambience overwrote progression save")
	scene.queue_free()
	await create_timer(0.20).timeout
	scene = make_scene(meta,prefs)
	if scene.ambient_enabled:
		return fail(scene,"Mute preference did not survive reopening")
	scene.core.command("start:1A")
	scene.refresh()
	await create_timer(0.15).timeout
	scene.toggle_pause()
	click(scene,scene.PAUSE_AMBIENCE.get_center())
	if not scene.ambient_enabled or not scene.paused:
		return fail(scene,"Second click should enable ambience without closing pause")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	escape = escape.duplicate()
	escape.pressed = false
	root.push_input(escape,true)
	channel = scene.floor_ambience.players[scene.floor_ambience.active] as AudioStreamPlayer
	if scene.paused or scene.fire_pending or channel.stream_paused:
		return fail(scene,"Esc should restore the bed after re-enabling without firing")
	scene.queue_free()
	await create_timer(0.20).timeout
	data.clear()
	data.set_value("sound","ambient","garbage")
	data.save(prefs)
	scene = make_scene(meta,prefs)
	if not scene.ambient_enabled:
		return fail(scene,"Malformed preference should default on")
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
	if scene.ambient_enabled or not scene.audio_preference_error:
		return fail(scene,"Failed save should change only the current session and report it")
	scene.floor_ambience.sync(0)
	scene.queue_free()
	for path in [meta,prefs,blocked]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.20).timeout
	print("Ambient option: actual mute/resume/quit clicks, Esc, persistence and independent Bell verified")
	quit(0)
