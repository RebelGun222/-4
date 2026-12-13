extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(10).timeout.connect(func(): quit(1))

func key(code: Key, echo := false) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode=code
	ev.pressed=true
	ev.echo=echo
	root.push_input(ev,true)
	ev=InputEventKey.new()
	ev.physical_keycode=code
	ev.pressed=false
	root.push_input(ev,true)

func mouse(scene, point: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position=scene.get_global_transform_with_canvas()*point
	ev.global_position=ev.position
	ev.pressed=pressed
	ev.button_index=MOUSE_BUTTON_LEFT
	root.push_input(ev,true)

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func verify_gate_states(scene) -> bool:
	if not scene.has_method("room_gate") or not scene.has_method("door_hint") or not scene.has_method("deck_gate_view") or not scene.has_method("lower_gate_view"):
		return false
	var original: Dictionary = scene.state
	var fake := original.duplicate(true)
	fake.room=1
	fake.map.resize(3)
	fake.map[1].doors=[-1,-1,-1,-1]
	fake.map[1].cleared=false
	fake.map[2].locked=true
	fake.keys=0
	scene.state=fake
	var near := [Vector2(480,135),Vector2(895,333),Vector2(480,535),Vector2(65,333)]
	var valid := true
	for d in 4:
		fake.map[1].doors[d]=2
		fake.map[2].doors=[-1,-1,-1,-1]
		fake.map[2].doors[(d+2)%4]=1
		fake.player={"x":near[d].x,"y":near[d].y}
		for status in ["combat","locked","key_ready","open"]:
			fake.map[1].cleared=status!="combat"
			fake.map[2].locked=status!="open"
			fake.keys=1 if status=="key_ready" else 0
			var gate: Dictionary = scene.room_gate(d)
			var edge: Array = scene.minimap_edges(fake.map,{1:Vector2.ZERO,2:near[d]},1,fake.keys)
			var hint: String = scene.door_hint()
			var deck: Dictionary = scene.deck_gate_view(d)
			valid = valid and not deck.is_empty() and deck.get("lip")==scene.GATE_LIPS[d]
			valid = valid and deck.get("outward")==scene.GATE_OUT[d]
			valid = valid and deck.get("span")== (100.0 if d%2==0 else 96.0)
			valid = valid and deck.get("barred")== (status!="open") and deck.get("has_lock")== (status in ["locked","key_ready"])
			valid = valid and deck.get("key_ready")== (status=="key_ready")
			valid = valid and gate.get("status")==status and edge.size()==1 and edge[0].status==status
			valid = valid and not scene.room_gate((d+1)%4).size()
			valid = valid and (not hint.is_empty())==(status in ["locked","key_ready"])
			if status=="locked": valid = valid and "Нужен ключ" in hint
			if status=="key_ready": valid = valid and "сам" in hint
			for depth in [2,3]:
				fake.floor=depth
				var lower: Dictionary = scene.lower_gate_view(d)
				valid=valid and not lower.is_empty() and scene.deck_gate_view(d).is_empty()
				for field in ["lip","outward","span","barred","has_lock","key_ready"]:
					valid=valid and lower.get(field)==deck.get(field)
				valid=valid and lower.get("material")==("salt_stone" if depth==2 else "charred_frame")
				valid=valid and scene.lower_gate_view((d+1)%4).is_empty()
			fake.floor=1
			valid=valid and scene.lower_gate_view(d).is_empty()
		fake.map[1].doors[d]=-1
		valid = valid and scene.deck_gate_view(d).is_empty()
	fake.map[1].doors[0]=2
	fake.map[2].locked=true
	fake.player={"x":480.0,"y":300.0}
	valid=valid and scene.door_hint().is_empty()
	fake.floor=2
	valid = valid and scene.deck_gate_view(0).is_empty()
	fake.floor=3
	valid = valid and scene.deck_gate_view(0).is_empty()
	fake.floor=1
	fake.room=0
	fake.map[0].doors[1]=2
	valid = valid and scene.deck_gate_view(1).is_empty()
	scene.state=original
	return valid

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path=""
	scene.audio_preferences_path=""
	scene.floor_audio_enabled=false
	root.add_child(scene)
	scene.set_physics_process(false)
	key(KEY_TAB)
	if scene.state.mode!="hub" or scene.paused: return fail("Tab disturbed title")
	scene.core.command("start:1A")
	scene.refresh()
	if not verify_gate_states(scene):
		return fail("Room and map must agree about combat, lock, available key and open passage")
	key(KEY_B)
	key(KEY_TAB)
	if not scene.state.book_open or scene.paused: return fail("Chart stole book")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_TAB)
	if not scene.paused: return fail("Tab interfered with existing pause")
	key(KEY_ESCAPE)
	for title in ["Этаж 3 · После боя","Этаж 1 · У очага","Этаж 2 · В бою"]:
		var title_width: float = scene.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		if title_width+15 >= 134: return fail("HUD title crowds Tab shortcut")
	var before: String = scene.core.snapshot()
	var time: float = scene.clock
	key(KEY_TAB)
	if not scene.paused or not ("floor_chart_open" in scene) or not scene.floor_chart_open:
		return fail("Tab did not open floor chart")
	key(KEY_TAB,true)
	key(KEY_F1)
	key(KEY_SPACE)
	key(KEY_Q)
	key(KEY_E)
	key(KEY_R)
	key(KEY_ENTER)
	mouse(scene,scene.PAUSE_RESUME.get_center(),true)
	mouse(scene,scene.PAUSE_RESUME.get_center(),false)
	scene._physics_process(0.2)
	if not scene.floor_chart_open or scene.controls_open or scene.fire_pending or scene.core.snapshot()!=before or scene.clock!=time:
		return fail("Chart leaked keys or mouse into combat")
	var visible: Dictionary = scene.minimap_centers(scene.state.map,int(scene.state.room))
	var bounds: Rect2 = scene.FLOOR_CHART_GRID
	var expanded: Dictionary = scene.map_centers(scene.state.map,int(scene.state.room),bounds,55.0)
	if visible.size() >= scene.state.map.size() or visible.keys()!=expanded.keys():
		return fail("Chart must not reveal undiscovered rooms")
	for p in expanded.values():
		if not bounds.grow(-10).has_point(p): return fail("Chart nodes overflow grid")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(args[0])!=OK: return fail("Chart capture failed")
	key(KEY_ESCAPE)
	if scene.paused or scene.floor_chart_open or scene.fire_pending or scene.core.snapshot()!=before:
		return fail("Esc must resume without changing run snapshot")
	var map_point: Vector2 = scene.minimap_panel().get_center()
	mouse(scene,map_point,true)
	if not scene.floor_chart_open or scene.fire_pending: return fail("Chart click fired a weapon")
	mouse(scene,map_point,false)
	var back: Vector2 = scene.FLOOR_CHART_CLOSE.get_center()
	mouse(scene,back,true)
	if not scene.paused or not scene.floor_chart_open or scene.fire_pending or not scene.suppress_fire:
		return fail("Chart must stay open and block fire while Close is held")
	mouse(scene,back+Vector2(0,90),false)
	if not scene.paused or not scene.floor_chart_open or scene.fire_pending:
		return fail("Dragging out of Close must cancel the pending action")
	mouse(scene,back,true)
	mouse(scene,back,false)
	if scene.paused or scene.floor_chart_open or scene.suppress_fire or scene.fire_pending:
		return fail("Releasing chart Close must resume without a buffered attack")
	key(KEY_TAB)
	scene._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not scene.paused or scene.floor_chart_open: return fail("Focus loss must return to pause, not combat")
	key(KEY_ESCAPE)
	if scene.paused: return fail("Pause no longer resumes after chart")
	key(KEY_TAB)
	key(KEY_TAB)
	if scene.paused or scene.floor_chart_open: return fail("Tab did not close chart")
	print("Floor chart: Tab, clicks, no input leak, fog parity and focus loss verified")
	scene.queue_free()
	await process_frame
	quit(0)
