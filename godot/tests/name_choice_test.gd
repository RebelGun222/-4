extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(10).timeout.connect(func(): quit(1))

func key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode=code
	ev.pressed=true
	root.push_input(ev,true)

func mouse(scene, point: Vector2, pressed: bool, double := false) -> void:
	var ev := InputEventMouseButton.new()
	ev.position=scene.get_global_transform_with_canvas()*point
	ev.global_position=ev.position
	ev.pressed=pressed
	ev.double_click=double
	ev.button_index=MOUSE_BUTTON_LEFT
	root.push_input(ev,true)

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func capture(path: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(path)==OK

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path=""
	scene.audio_preferences_path=""
	root.add_child(scene)
	scene.floor_audio_enabled=false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	key(KEY_B)
	if not scene.state.book_open: return fail("B must open the first book")
	if not ("BOOK_BURN" in scene): return fail("Book offers no pointer choices")
	var burn: Vector2 = scene.BOOK_BURN.get_center()
	var restore: Vector2 = scene.BOOK_RETURN.get_center()
	var defer: Vector2 = scene.BOOK_DEFER.get_center()
	mouse(scene,burn,false)
	mouse(scene,burn,true)
	mouse(scene,restore,false)
	mouse(scene,Vector2(480,110),true)
	mouse(scene,burn,false)
	key(KEY_TAB)
	key(KEY_F1)
	if not scene.state.book_open or scene.paused or scene.state.name_fate!="found":
		return fail("Release-only, drag or unrelated input must not choose a fate")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not await capture(args[0]): return fail("Book capture failed")
	mouse(scene,defer,true)
	if not scene.state.book_open: return fail("Book action must wait for release")
	mouse(scene,defer,false)
	if scene.state.book_open or scene.state.name_fate!="found" or scene.fire_pending:
		return fail("Mouse defer must leave fate undecided without triggering attack")
	key(KEY_B)
	mouse(scene,burn,true)
	key(KEY_ESCAPE)
	mouse(scene,burn,false)
	if scene.state.book_open or scene.state.name_fate!="found" or scene.fire_pending:
		return fail("Esc must cancel the pressed choice")
	key(KEY_B)
	var before: int = scene.state.release_id
	var damage: float = scene.state.current_damage
	var old_exit: int = scene.state.map[0].doors[1]
	mouse(scene,burn,true)
	mouse(scene,burn,false)
	mouse(scene,burn,true,true)
	mouse(scene,burn,false)
	scene._physics_process(0.033)
	if scene.state.book_open or scene.state.name_fate!="burn" or scene.state.release_id!=before or scene.state.attacking:
		return fail("Burn click/optional second click must not fire, and must pick burn")
	if not is_equal_approx(float(scene.state.current_damage),damage*1.2) or scene.state.map[0].doors[1]!=old_exit:
		return fail("Mouse burn must keep detour and apply exactly the original damage bonus")
	scene.queue_free()
	await process_frame
	scene=load("res://main.tscn").instantiate()
	scene.save_path=""
	scene.audio_preferences_path=""
	root.add_child(scene)
	scene.floor_audio_enabled=false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	key(KEY_B)
	mouse(scene,restore,true)
	mouse(scene,restore,false)
	if scene.state.book_open or scene.state.name_fate!="return" or scene.fire_pending:
		return fail("Return click must choose return without triggering attack")
	if scene.state.map[0].doors[1]!=3 or not is_equal_approx(float(scene.state.current_damage),damage):
		return fail("Mouse return must lower the existing shortcut and apply no combat bonus")
	key(KEY_B)
	if scene.state.book_open: return fail("Committed choice must not reopen")
	print("Name choice: mouse burn, return and defer; drag, shortcuts and double-click cannot leak")
	scene.queue_free()
	await process_frame
	quit(0)
