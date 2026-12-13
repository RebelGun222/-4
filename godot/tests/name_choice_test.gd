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
	if not scene.has_method("book_route_card"): return fail("Both Book choices need a visible route preview")
	var unchanged: String = scene.core.snapshot()
	for action in ["burn","return"]:
		var card: Dictionary = scene.book_route_card(action)
		var expected := Vector2.UP if action=="burn" else Vector2.RIGHT
		var caption := "Соляной обход" if action=="burn" else "Короткий настил"
		if card.direction!=expected or card.route!=caption or card.when!="После боя":
			return fail("Book preview must describe the real exit from the hearth after combat")
		var box: Rect2 = scene.BOOK_BURN if action=="burn" else scene.BOOK_RETURN
		var split_at: float = box.size.x-210.0
		for line in card.lines:
			if 54.0+scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x >= split_at:
				return fail("Reward copy overlaps the direction preview")
	if unchanged!=scene.core.snapshot(): return fail("Preview changed the actual choice or opened a gate")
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
	if "B" not in scene.hud_note(): return fail("Deferring must keep the prompt to revisit the book")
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
	if not scene.pier_bridge_view().has("fold"):
		return fail("The Book has no projected bridge movement yet")
	if not is_zero_approx(float(scene.pier_bridge_view().fold)):
		return fail("Burn must not move the bridge")
	if "+20%" not in scene.hearth_shelter_note() or "обход" not in scene.hearth_shelter_note():
		return fail("Burn must be confirmed at the hearth with its reward and exit")
	if not is_equal_approx(float(scene.state.current_damage),damage*1.2) or scene.state.map[0].doors[1]!=old_exit:
		return fail("Mouse burn must keep detour and apply exactly the original damage bonus")
	if not args.is_empty() and not await capture(args[0].get_base_dir().path_join("hearth-burn.png")): return fail("Hearth confirmation capture failed")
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
	if "справа" not in scene.hearth_shelter_note() or "настил" not in scene.hearth_shelter_note():
		return fail("Return must confirm the shortcut at the hearth")
	if scene.state.map[0].doors[1]!=3 or not is_equal_approx(float(scene.state.current_damage),damage):
		return fail("Mouse return must lower the existing shortcut and apply no combat bonus")
	var bridge: Dictionary = scene.pier_bridge_view()
	if not bridge.lowered or bridge.passable or not is_zero_approx(float(bridge.fold)):
		return fail("A new shortcut must start visually raised without removing the combat lock")
	if not args.is_empty() and not await capture(args[0].get_base_dir().path_join("bridge-raised.png")): return fail("Bridge start capture failed")
	scene.refresh()
	if not is_zero_approx(float(scene.pier_bridge_view().fold)):
		return fail("Refreshing may not snap the projected bridge open")
	for i in 9: scene._physics_process(0.05)
	var folding := float(scene.pier_bridge_view().fold)
	if folding<=0.17 or folding>=0.77:
		return fail("The leaf must spend time between its two end positions")
	if not args.is_empty() and not await capture(args[0].get_base_dir().path_join("bridge-moving.png")): return fail("Bridge in motion capture failed")
	key(KEY_ESCAPE)
	scene._physics_process(0.05)
	if not scene.paused or scene.pier_bridge_view().fold!=folding:
		return fail("Pause must freeze the bridge in place")
	key(KEY_ESCAPE)
	for i in 20: scene._physics_process(0.05)
	if not is_equal_approx(float(scene.pier_bridge_view().fold),1.0) or scene.pier_bridge_view().passable:
		return fail("The motion may not reopen or lock the passage by itself")
	if int(scene.state.map[0].doors[1])!=3 or int(scene.state.map[3].doors[3])!=0 or scene.state.hearth_shelter==null:
		return fail("The fold must not change route or start combat")
	if not args.is_empty() and not await capture(args[0].get_base_dir().path_join("bridge-down.png")): return fail("Bridge finish capture failed")
	print("BRIDGE_FOLD_OK: return projects raised, middle and flat; pause froze; topology stayed linked")

	key(KEY_B)
	if scene.state.book_open: return fail("Committed choice must not reopen")
	mouse(scene,Vector2(480,225),true)
	mouse(scene,Vector2(480,225),false)
	scene._physics_process(0.033)
	if not scene.hearth_shelter_note().is_empty(): return fail("Confirmation must not cover combat tips")
	print("NAME_ROUTE_PREVIEW_OK: directions and pre-fight consequences")
	print("Name choice: mouse burn, return and defer; drag, shortcuts and double-click cannot leak")
	scene.queue_free()
	await process_frame
	quit(0)
