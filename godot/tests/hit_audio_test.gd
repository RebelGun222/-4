extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, reason: String) -> void:
	if scene.is_inside_tree(): scene.queue_free()
	else: scene.free()
	push_error(reason)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("update_hit_audio"):
		return fail(scene,"Confirmed combat contacts have no sound")
	scene.enable_hit_audio_in_headless = true
	scene.save_path = "user://contact-audio-test.cfg"
	root.add_child(scene)
	scene.hide()
	scene.set_physics_process(false)
	var events: Array[String] = []
	scene.hit_audio.cued.connect(func(cue: String): events.append(cue))
	var before := {"mode":"run","floor":1,"room":0,"time":0.9,"hits":[],"crates":[{"p":{"x":200,"y":300},"hp":18.0}]}
	var after := before.duplicate(true)
	after.time = 1.0
	scene.state = after
	scene.update_hit_audio(before)
	if not events.is_empty(): return fail(scene,"An empty swing must be quiet")
	after.hits = [{"id":1},{"id":2}]
	scene.update_hit_audio(before)
	scene.update_hit_audio(after)
	if events != ["hit"]: return fail(scene,"Confirmed multi-target hit must coalesce, skinning the same step is quiet")
	var rapid := after.duplicate(true)
	rapid.time = 1.05
	scene.state = rapid
	scene.update_hit_audio(after)
	if events != ["hit"]: return fail(scene,"Contacts inside the gap must not stack")
	var wood := before.duplicate(true)
	wood.time = 1.2
	wood.crates[0].hp = 8.0
	scene.state = wood
	scene.update_hit_audio(rapid)
	if events != ["hit","wood"]: return fail(scene,"A damaged crate needs distinct sound")
	var silent := wood.duplicate(true)
	silent.time = 1.35
	scene.state = silent
	scene.update_hit_audio(wood)
	if events.size() != 2: return fail(scene,"Untouched crate made a sound")
	var next := wood.duplicate(true)
	next.room = 1
	next.time = 1.4
	next.crates=[]
	scene.state = next
	scene.update_hit_audio(wood)
	if events.size() != 2 or scene.hit_audio.player.playing or not scene.hit_audio.pending.is_empty(): return fail(scene,"Old impacts must stop at a room transition")
	next.time = 1.6
	next.hits=[{"id":3}]
	scene.toggle_pause()
	scene.update_hit_audio(wood)
	if events.size() != 2: return fail(scene,"Paused game must not schedule contact")
	scene.toggle_pause()
	var here := next.duplicate(true)
	here.time = 1.55
	here.hits=[]
	scene.update_hit_audio(here)
	if events != ["hit","wood","hit"]: return fail(scene,"Contact after resume should play")
	await create_timer(0.045).timeout
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not scene.hit_audio.player.stream_paused: return fail(scene,"Focus loss should pause playback")
	scene.toggle_pause()
	scene.hit_audio.reset()
	await create_timer(0.16).timeout
	events.clear()
	scene.core.command("start:1A")
	scene.refresh()
	for tick in 1300:
		var live: Dictionary = scene.state
		if live.mode != "run": break
		if events.has("wood") and events.has("hit"): break
		var point: Vector2 = scene.v(live.player)
		var targets: Array = live.crates if not events.has("wood") and not live.crates.is_empty() else live.enemies
		if targets.is_empty(): break
		var aim: Vector2 = scene.v(targets[0].p)
		for target in targets:
			var candidate: Vector2 = scene.v(target.p)
			if point.distance_squared_to(candidate) < point.distance_squared_to(aim): aim = candidate
		var distance: float = point.distance_to(aim)
		var move := point.direction_to(aim) if distance > 57.0 else Vector2.ZERO
		scene.core.step(1.0/60.0,move,aim,distance < 85.0)
		scene.refresh()
	if not events.has("wood") or not events.has("hit"):
		return fail(scene,"Ordinary seed 1A inputs did not cause both Rust contact types: %s" % [events])
	await create_timer(0.045).timeout
	scene.hit_audio.reset()
	await create_timer(0.17).timeout
	scene.queue_free()
	await process_frame
	print("Combat contacts: real hit/wood cues, gap, no duplicates, room transition and focus verified")
	quit(0)
