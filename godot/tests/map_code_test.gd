extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(12.0).timeout.connect(func(): quit(1))

func key(code: Key, symbol: int = 0, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = symbol
	event.ctrl_pressed = ctrl
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func pointer(scene, local: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = scene.get_global_transform_with_canvas() * local
	event.pressed = down
	root.push_input(event, true)

func click(scene, local: Vector2) -> void:
	pointer(scene,local,true)
	pointer(scene,local,false)

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok

func sample(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or args[0] != "--capture-map-code":
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[1].path_join(name)) == OK,"Map code capture failed")

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.floor_audio_enabled = false
	await process_frame
	key(KEY_T)
	var field := scene.get_node_or_null("MapCode/Code") as LineEdit
	if not check(field != null and field.is_visible_in_tree() and field.has_focus(), "Title T must open a focused map code field"):
		return
	await sample("map-code.png")
	for invalid in ["", " \t ", "+1", "0x1f", "1 2", "ABC00000000000000", "７"]:
		field.text = invalid
		key(KEY_ENTER)
		if not check(scene.state.mode == "hub" and field.is_visible_in_tree() and field.has_focus() and scene.get_node("MapCode/Error").visible, "Invalid map code must not start or lose focus: %s" % invalid):
			return
	await sample("map-code-error.png")
	field.clear()
	key(KEY_A,97)
	key(KEY_B,98)
	if not check(field.text == "ab" and not scene.get_node("MapCode/Error").visible,"Typing must fill the field and clear the previous error"):
		return
	key(KEY_ESCAPE)
	if not check(scene.state.mode == "hub" and not field.is_visible_in_tree(),"Escape should close the form without quitting"):
		return
	click(scene, Vector2(180,518))
	if not check(field.is_visible_in_tree() and field.has_focus() and field.text == "ab","Title click should open and restore the draft"):
		return
	click(scene,Vector2(544,417))
	if not check(scene.state.mode == "hub" and not field.is_visible_in_tree(),"Back button should close the form"):
		return
	key(KEY_T)
	field.text = "  ffffffffffffffff  \t"
	click(scene, Vector2(385,417))
	if not check(scene.state.mode == "run" and scene.state.seed_text == "FFFFFFFFFFFFFFFF" and not scene.fire_pending and not field.is_visible_in_tree(),"Click must preserve all 64 seed bits and not attack"):
		return
	key(KEY_T)
	if not check(not field.is_visible_in_tree() and scene.state.seed_text == "FFFFFFFFFFFFFFFF","T must not open form in a run"):
		return
	key(KEY_C,0,true)
	if not check(not scene.get("map_code_copied"), "Copy must not work on the arena keyboard"): return
	key(KEY_TAB)
	if not check(scene.floor_chart_open and scene.has_method("copy_current_map_code"),"The floor chart must offer a copy action"): return
	var button: Vector2 = scene.FLOOR_CHART_COPY.get_center()
	var before: String = scene.core.snapshot()
	pointer(scene,button,true)
	if not check(not scene.map_code_copied,"Copy must wait for release"): return
	pointer(scene,button+Vector2(-160,0),false)
	if not check(not scene.map_code_copied and scene.floor_chart_open,"Dragging off Copy must cancel"): return
	click(scene,button)
	if not check(scene.map_code_copied and scene.floor_chart_open and scene.core.snapshot()==before and not scene.fire_pending,"Copy must freeze the same run with no attack"): return
	if DisplayServer.get_name()!="headless":
		if not check(DisplayServer.clipboard_get()=="FFFFFFFFFFFFFFFF","Real clipboard must preserve all 64 map bits"): return
	await sample("chart-code-copied.png")
	key(KEY_ESCAPE)
	if not check(not scene.map_code_copied,"Closing chart must clear copy receipt"): return
	key(KEY_TAB)
	key(KEY_C,0,true)
	if not check(scene.map_code_copied and scene.core.snapshot()==before,"Ctrl+C must copy without advancing the game"): return
	key(KEY_ESCAPE)
	scene.queue_free()
	await process_frame
	var fresh = load("res://main.tscn").instantiate()
	root.add_child(fresh)
	fresh.floor_audio_enabled = false
	await process_frame
	key(KEY_T)
	if DisplayServer.get_name()!="headless":
		key(KEY_V,0,true)
		var fresh_field := fresh.get_node("MapCode/Code") as LineEdit
		if not check(fresh_field.text=="FFFFFFFFFFFFFFFF","Menu paste must insert exactly the recently copied seed"): return
		key(KEY_ENTER)
		if not check(fresh.state.seed_text=="FFFFFFFFFFFFFFFF","Pasting the copied map must start that exact map"): return
		fresh.queue_free()
		await process_frame
		fresh = load("res://main.tscn").instantiate()
		root.add_child(fresh)
		fresh.floor_audio_enabled=false
		await process_frame
		key(KEY_T)
	key(KEY_0,48)
	key(KEY_ENTER)
	if not check(fresh.state.mode == "run" and fresh.state.seed_text == "0000000000000000","Physical Enter must submit the typed zero code"):
		return
	fresh.queue_free()
	await process_frame
	var random = load("res://main.tscn").instantiate()
	root.add_child(random)
	random.floor_audio_enabled = false
	await process_frame
	key(KEY_T)
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	if not check(random.state.mode == "run" and str(random.state.seed_text).length() == 16,"Ordinary Enter after cancellation must still start normally"):
		return
	print("Shared map code: exact u64, errors, native typing, submit, cancel and ordinary start")
	quit(0)
