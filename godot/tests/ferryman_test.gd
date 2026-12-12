extends SceneTree
const Art = preload("res://art.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func capture(args: PackedStringArray, frame: String) -> bool:
	if args.size()<2 or args[0]!="--capture-ferryman": return true
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(args[1].path_join("ferryman-"+frame+".png"))==OK

func key(code: Key) -> void:
	for pressed in [true,false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = pressed
		root.push_input(ev,true)

func click(scene, at: Vector2) -> void:
	for pressed in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = scene.get_global_transform_with_canvas()*at
		ev.global_position = ev.position
		root.push_input(ev,true)

func wait_for_defeat(scene) -> bool:
	if scene.state.get("hearth_shelter") == null: return false
	scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(480,600),true)
	scene.refresh()
	for tick in range(3600):
		scene.core.step(1.0/60.0,Vector2.ZERO,Vector2.RIGHT,false)
		scene.refresh()
		if scene.state.mode=="dead": return true
	return false

func run() -> void:
	if not Art.SHEETS.has("ferryman"):
		return fail("Expected the new ferryman atlas")
	for clip in ["idle","walk","strike","hurt","death"]:
		var count := 1 if clip=="hurt" else 4
		if Art.count("ferryman",clip)!=count:
			return fail("Missing frame count for "+clip)
	var atlas: Image = Art.SHEETS["ferryman"].get_image()
	var cell := Vector2i(256,256)
	if atlas.get_size()!=cell*4 or not atlas.detect_alpha():
		return fail("Wrong atlas size or missing transparency")
	for row in range(4):
		for col in range(4):
			var tile := atlas.get_region(Rect2i(Vector2i(col,row)*cell,cell))
			var bounds := tile.get_used_rect()
			if bounds.size.x<50 or bounds.size.y<65 or bounds.end.y!=239 or not Rect2i(4,4,248,248).encloses(bounds):
				return fail("Frame footprint or padding is invalid: %d,%d: %s" % [col,row,bounds])

	var scene = load("res://main.tscn").instantiate()
	scene.save_path=""
	scene.audio_preferences_path=""
	root.add_child(scene)
	scene.floor_audio_enabled=false
	scene.set_physics_process(false)
	scene.core.restore(27,0)
	scene.core.command("start:1A")
	scene.refresh()
	for clip in ["idle","walk","strike","hurt"]:
		var offsets: Array = scene.FERRYMAN_GRIPS[clip]
		for frame in offsets.size():
			var local := Vector2i(Vector2(128,128)+offsets[frame]*(256.0/82.0))
			var point := Vector2i(frame,int(Art.ANIMS["ferryman"][clip][0]))*cell+local
			if atlas.get_pixelv(point).a<0.5: return fail("Grip is outside the glove: %s %d" % [clip,frame])
	if scene.ferryman_pose().clip!="idle": return fail("Expected idle")
	var args := OS.get_cmdline_user_args()
	if not await capture(args,"idle"): return fail("Could not capture idle")
	scene.core.step(0.1,Vector2.RIGHT,Vector2(750,400),false)
	scene.clock+=0.1
	scene.refresh()
	if scene.ferryman_pose().clip!="walk": return fail("Expected walk")
	if not await capture(args,"walk"): return fail("Could not capture walk")
	scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(750,400),true)
	scene.clock+=1.0/60.0
	scene.refresh()
	if scene.ferryman_pose().clip!="strike": return fail("Expected attack")
	for tick in range(20):
		scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(750,400),false)
		scene.clock+=1.0/60.0
		scene.refresh()
		if scene.ferryman_pose().frame==2: break
	if scene.ferryman_pose().frame!=2: return fail("Release frame did not appear")
	if not await capture(args,"strike"): return fail("Could not capture release")
	scene.core.command("dash:-1:0")
	scene.refresh()
	var dash: Dictionary = scene.ferryman_pose()
	if dash.clip!="walk" or not dash.flip or is_zero_approx(dash.rotation):
		return fail("Expected dash bank to the left")
	if not await capture(args,"dash"): return fail("Could not capture dash")
	var hurt_seen := false
	var learned_while_alive: bool = not scene.first_combat_seen.is_empty()
	for tick in range(3600):
		scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(750,400),false)
		scene.clock+=1.0/60.0
		scene.refresh()
		if scene.state.mode=="dead": break
		learned_while_alive = learned_while_alive or not scene.first_combat_seen.is_empty()
		if not hurt_seen and scene.ferryman_pose().clip=="hurt":
			hurt_seen=true
			if not await capture(args,"hurt"): return fail("Could not capture damage reaction")
	if not hurt_seen or scene.state.mode!="dead":
		return fail("Test never reached the damage and death states")
	scene.clock+=1.2
	scene.queue_redraw()
	if not await capture(args,"end"): return fail("Could not capture the defeat screen")
	if not "DEFEAT_RETRY" in scene or not scene.has_method("defeat_seed_line"):
		return fail("Missing defeat retry and visible map code")
	var seed := str(scene.state.seed_text)
	var wallet := int(scene.state.bank)
	if not scene.has_method("run_result_lines"):
		return fail("Defeat panel needs a separate earned and total shards report")
	var report: Array = scene.run_result_lines(scene.state)
	if wallet!=27 or report.size()!=2 or not "+0" in report[0] or not ("запасе: %d" % wallet) in report[0] or not "Этаж 1" in report[1]:
		return fail("Ordinary defeat must show zero new shards, reserve and floor")
	var stress: Array = scene.run_result_lines({"mode":"dead","floor":3,"time":3661.9,"rank":20,"bank":999999,"result_award":12})
	if "01:01:01" not in stress[1] or "+12" not in stress[0] or "999999" not in stress[0]:
		return fail("Run report must support large balances and hours")
	for line in stress:
		if scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x > 526.0:
			return fail("Result report must fit even its largest normal values")

	if seed not in scene.defeat_seed_line():
		return fail("Defeat map code should show the exact original seed")
	scene.core.step(0.05,Vector2.ZERO,Vector2.RIGHT,false)
	scene.refresh()
	if scene.run_result_lines(scene.state)!=report:
		return fail("Result time and reserve must not drift after defeat")
	if not learned_while_alive: return fail("The old run must actually have seen a first-fight lesson")
	key(KEY_T)
	if scene.state.mode!="run" or scene.state.seed_text!=seed or int(scene.state.bank)!=wallet:
		return fail("T must start a new run on the same map without duplicate bank rewards")
	if not scene.first_combat_seen.is_empty() or not scene.first_combat_note().is_empty():
		return fail("Retry must reset the combat lessons without changing the map")

	scene.core.step(0.05,Vector2.ZERO,Vector2.RIGHT,false)
	scene.refresh()
	var elapsed: float = scene.state.time
	key(KEY_T)
	if scene.state.time!=elapsed:
		return fail("T must not reset a running fight")
	if not wait_for_defeat(scene): return fail("Could not reach second real defeat")
	click(scene,scene.DEFEAT_RETRY.get_center())
	if scene.state.mode!="run" or scene.state.seed_text!=seed or scene.fire_pending:
		return fail("Click must retry the same map without firing")
	if not wait_for_defeat(scene): return fail("Could not reach third real defeat")
	key(KEY_ENTER)
	if scene.state.mode!="hub": return fail("Enter still returns from defeat")
	key(KEY_T)
	if scene.state.mode!="hub": return fail("Retry must not run from the title")
	key(KEY_ESCAPE)
	scene.core.command("start:"+seed)
	scene.refresh()
	if not wait_for_defeat(scene): return fail("Could not reach defeat for mouse return")
	var before_return := int(scene.state.bank)
	click(scene,scene.menu_action_rect().get_center())
	if scene.state.mode!="hub" or int(scene.state.bank)!=before_return or scene.fire_pending:
		return fail("Defeat Back: mode=%s bank=%d expected=%d fire=%s" % [scene.state.mode,scene.state.bank,before_return,scene.fire_pending])

	print("Ferryman atlas and real defeat verified; retry by T or click, same map, Enter return")
	scene.queue_free()
	await process_frame
	quit(0)
