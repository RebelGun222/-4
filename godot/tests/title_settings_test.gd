extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(12.0).timeout.connect(func(): quit(2))

func require(ok: bool, why: String) -> bool:
	if not ok:
		push_error(why)
		quit(1)
	return ok

func key(scene, code: Key, shift := false) -> void:
	var event := InputEventKey.new()
	event.pressed=true
	event.physical_keycode=code
	event.shift_pressed=shift
	scene._input(event)
	scene._unhandled_key_input(event)

func pointer(scene, at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position=scene.get_global_transform_with_canvas()*at
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=pressed
	scene._input(event)

func click(scene, at: Vector2) -> void:
	pointer(scene,at,true)
	pointer(scene,at,false)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	var stamp := "%d-%d"%[OS.get_process_id(),int(Time.get_unix_time_from_system()*1000000.0)]
	scene.save_path="user://qa-title-run-%s.cfg"%stamp
	scene.audio_preferences_path="user://qa-title-audio-%s.cfg"%stamp
	scene.display_preferences_path="user://qa-title-display-%s.cfg"%stamp
	root.add_child(scene)
	scene.set_physics_process(false)
	if not require(scene.has_method("open_title_settings"),"Title menu cannot tune sound or display before a run"): return
	var first: String=scene.core.snapshot()
	var initial_save: String=FileAccess.get_file_as_string(scene.save_path)
	var entry: Vector2=scene.HUB_SETTINGS.get_center()
	pointer(scene,entry,true)
	pointer(scene,Vector2(20,550),false)
	if not require(not scene.title_settings_open,"Dragging off Settings must not open it"): return
	click(scene,entry)
	if not require(scene.title_settings_open and scene.state.mode=="hub" and not scene.paused,"Settings must be an independent title overlay"): return
	var options: Array=scene.TITLE_OPTIONS
	pointer(scene,options[0].get_center(),true)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	pointer(scene,options[0].get_center(),false)
	if not require(scene.master_level==100 and scene.title_settings_open,"Losing focus must cancel a pressed preference"): return
	click(scene,options[0].get_center())
	key(scene,KEY_DOWN)
	key(scene,KEY_ENTER)
	key(scene,KEY_TAB)
	key(scene,KEY_ENTER)
	if not require(scene.master_level==70 and not scene.ambient_enabled and scene.effects_level==70,"Mouse and keyboard must apply all three independent sound controls"): return
	var menu: Vector2=scene.HUB_ACTION.get_center()
	click(scene,menu)
	if not require(scene.state.mode=="hub" and scene.title_settings_open and not scene.fire_pending,"The preference overlay must catch clicks over Start"): return
	key(scene,KEY_T)
	if not require(not scene.map_code_panel.visible,"A title modal must not permit a second modal"): return
	key(scene,KEY_ESCAPE)
	if not require(not scene.title_settings_open and scene.core.snapshot()==first,"Back must leave the original title state unchanged"): return
	key(scene,KEY_T)
	if not require(scene.map_code_panel.visible,"Map code is still accessible after settings"): return
	key(scene,KEY_F10)
	if not require(scene.map_code_panel.visible and not scene.title_settings_open,"Map code must keep focus on F10"): return
	key(scene,KEY_ESCAPE)
	key(scene,KEY_F10)
	if not require(scene.title_settings_open and scene.title_settings_selection==0,"Keyboard opens correctly focused Settings"): return
	key(scene,KEY_TAB,true)
	key(scene,KEY_ENTER)
	if not require(not scene.title_settings_open,"Back stays reachable by reverse Tab"): return
	key(scene,KEY_F10)
	click(scene,options[4].get_center())
	if not require(not scene.title_settings_open,"The visible Back button closes settings"): return
	var prefs := ConfigFile.new()
	if not require(prefs.load(scene.audio_preferences_path)==OK and prefs.get_value("sound","master")==70 and not prefs.get_value("sound","ambient") and prefs.get_value("sound","effects")==70 and FileAccess.get_file_as_string(scene.save_path)==initial_save,"Only the existing audio preference file may be written"): return
	scene.master_level=100
	scene.effects_level=100
	scene.ambient_enabled=true
	scene.load_audio_preferences()
	if not require(scene.master_level==70 and scene.effects_level==70 and not scene.ambient_enabled,"Saved settings must load back through the normal entry point"): return
	key(scene,KEY_ENTER)
	if not require(scene.state.mode=="run" and not scene.fire_pending and not scene.title_settings_open,"Start still works once the overlay is closed"): return
	for path in [scene.audio_preferences_path,scene.display_preferences_path,scene.save_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	scene.queue_free()
	await process_frame
	print("TITLE_SETTINGS_OK: shell, five controls, click cancellation, keys, map focus, preferences, and old Start")
	quit(0)
