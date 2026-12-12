extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func click(scene, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = scene.get_global_transform_with_canvas()*point
	event.pressed = true
	scene._input(event)
	event.pressed = false
	scene._input(event)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://test-defeat-feedback-%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.floor_audio_enabled=false
	if not check(scene.has_method("defeat_feedback"),"No feedback mapper for the defeat report"): return
	var terms := {"melee":"Ближний удар","projectile":"Вражеский снаряд","sluice_rush":"Рывок Сторожа",
		"bell_ring":"Первый звон","bell_echo":"Второй звон","furnace_fissure":"Разлом Печи",
		"floor_trap":"Напольная ловушка","mixed":"Несколько попаданий"}
	for cause in terms:
		var feedback: Array = scene.defeat_feedback({"mode":"dead","defeat_cause":cause})
		if not check(feedback.size()==2 and terms[cause] in feedback[0] and not str(feedback[1]).is_empty(),"Missing advice for "+cause): return
		for line: String in feedback:
			if not check(scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=552.0,"Defeat line overlaps panel edge: "+line): return
	for hidden in [{"mode":"win","defeat_cause":"projectile"},{"mode":"run","defeat_cause":"melee"},{"mode":"dead"},
			{"mode":"dead","defeat_cause":null},{"mode":"dead","defeat_cause":"future"}]:
		if not check(scene.defeat_feedback(hidden).is_empty(),"Do not invent a defeat cause: "+str(hidden)): return
	scene.core.command("start:1A")
	scene.refresh()
	var rank: int = scene.state.rank
	for frame in 2400:
		var movement := Vector2(1,0) if frame<52 else Vector2.ZERO
		scene.core.step(1.0/60.0,movement,Vector2(650,400),false)
		scene.refresh()
		if scene.state.mode=="dead": break
	if not check(scene.state.mode=="dead" and scene.state.hp==0 and scene.state.time>5,"Normal movement must lead to defeat in the first room"): return
	var real_feedback: Array = scene.defeat_feedback(scene.state)
	if not check(real_feedback.size()==2 and scene.state.defeat_cause in ["melee","projectile","mixed"],"Live defeat must reveal an actual first-room hit"): return
	scene.queue_redraw()
	var paths := OS.get_cmdline_user_args()
	if not paths.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if not check(root.get_texture().get_image().save_png(paths[0])==OK,"Real defeat capture failed"): return
	var bank: int = scene.state.bank
	click(scene,scene.DEFEAT_RETRY.get_center())
	if not check(scene.state.mode=="run" and scene.state.seed_text=="000000000000001A" and scene.state.defeat_cause==null
			and scene.state.rank==rank and scene.state.bank==bank and not scene.fire_pending,"Retry reset the cause and kept the code and progression"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	print("DEFEAT_FEEDBACK_OK: live damage, all text, no victory leak, click retry")
	quit(0)
