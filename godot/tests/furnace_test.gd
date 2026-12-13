extends SceneTree
const Art := preload("res://art.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.floor_audio_enabled=false
	scene.hit_audio_enabled=false
	scene.set_physics_process(false)
	if scene.enemy_sheet({"kind":3},3)!="furnace" or not Art.SHEETS.has("furnace"):
		return fail("Final boss must use its new furnace atlas")
	var atlas: Image = Art.SHEETS.furnace.get_image()
	for i in range(16):
		var tile := atlas.get_region(Rect2i(Vector2i(i%4,int(float(i)/4.0))*256,Vector2i(256,256)))
		var bounds := tile.get_used_rect()
		if bounds.end.y!=239 or bounds.size.x<70 or bounds.size.y<65 or not Rect2i(4,4,248,248).encloses(bounds):
			return fail("Invalid frame shape "+str(i)+": "+str(bounds))
	var e := {"kind":3,"id":9,"hit":0.0,"windup":null}
	if scene.furnace_pose(e,{},null).clip!="idle":
		return fail("Idle pose does not use furnace")
	if scene.furnace_pose(e,{"moving":true},null).clip!="walk":
		return fail("Walk pose does not use furnace")
	e.windup={"duration":0.55,"remaining":0.04}
	if scene.furnace_pose(e,{},null).clip!="cast":
		return fail("Ranged anticipation not synchronized")
	e.windup=null
	e.hit=0.1
	if scene.furnace_pose(e,{},null).clip!="hurt":
		return fail("Hurt frame missing")
	e.hit=0.0
	if Art.progress_frame("furnace","death",1.0)!=1:
		return fail("The final collapse frame is not held")
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return fail("Expected exact Rust arena snapshots")
	scene.core.command("start:1A")
	scene.refresh()
	var defaults: Dictionary = scene.state.duplicate(true)
	if not scene.has_method("update_furnace_audio"):
		return fail("Missing Furnace sound driven by attack snapshots")

	if not scene.has_method("furnace_hall_heat") or scene.furnace_hall_heat()!=-1.0:
		return fail("Final chamber panorama must be exclusive to the Furnace")

	if not verify_exit_cue(scene,defaults,args[0]): return
	for stage in ["warning","impact"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(args[0].path_join(stage+".json")))
		if not data is Dictionary: return fail("Missing Rust state "+stage)
		var snapshot: Dictionary = defaults.duplicate(true)
		snapshot.merge(data,true)
		scene.state=snapshot
		if scene.furnace_hall_heat()!=1.0 or scene.FurnaceHall.BOUNDS.end.y>108.0 or scene.FurnaceHall.PANORAMA.get_width()<960:
			return fail("Furnace panorama must stay behind the rear wall, not the salt or attacks")
		var pose: Dictionary = scene.furnace_pose(snapshot.enemies[0],{},snapshot.arena_strike)
		if pose.clip!="slam" or (int(pose.frame)>=2)!=(stage=="impact"):
			return fail("Animation does not line up with floor impact")
		scene.queue_redraw()
		if args.size()==2:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(args[1].path_join("furnace-"+stage+".png"))!=OK:
				return fail("Could not capture "+stage)
	var live: Dictionary = scene.state.duplicate(true)
	var target: int = int(live.room)
	scene.state.map[target].cleared=true
	scene.state.enemies=[]
	scene.update_visuals(live)
	if not is_equal_approx(scene.furnace_hall_heat(),1.0):
		return fail("Cooling must start on the actual defeat edge")
	scene.clock+=0.425
	if not is_equal_approx(scene.furnace_hall_heat(),0.5):
		return fail("Chamber light must fade after defeating the Furnace")
	scene.clock+=0.5
	if scene.furnace_hall_heat()!=0.0:
		return fail("Empty Furnace arena must cool all the way")
	scene.state.room=0
	if scene.furnace_hall_heat()!=-1.0: return fail("Panorama must not leak to other rooms on floor three")
	scene.state=live.duplicate(true)
	if args.size()==2:
		var boss: Dictionary = scene.state.enemies[0]
		var feet: Vector2 = scene.v(boss.p)
		var size: Vector2 = scene.enemy_size("furnace")
		if absf(scene.enemy_center("furnace",feet,size).y+size.y*(239.0/256.0-0.5)-feet.y-8.0)>0.01:
			return fail("Feet anchor mismatch")
		scene.state.enemies=[]
		scene.state.arena_strike=null
		scene.state.map[int(scene.state.room)].cleared=true
		scene.clock=1.1
		scene.corpses=[{"sheet":"furnace","p":feet,"started":0.0,"duration":1.1,"flip":false}]
		scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(args[1].path_join("furnace-collapse.png"))!=OK:
			return fail("Could not capture collapsed furnace fixture")
	if not await verify_audio(scene,defaults,args[0]): return
	scene.queue_free()
	await create_timer(0.18).timeout
	print("Furnace poses, floor warning and impact agree with the core snapshots")
	quit(0)

func audio_state(defaults: Dictionary, directory: String, file: String) -> Dictionary:
	var state := defaults.duplicate(true)
	var fixture = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join(file+".json")))
	if not fixture is Dictionary: return {}
	state.merge(fixture,true)
	return state

func deny(label: String) -> bool:
	fail(label)
	return false

func verify_exit_cue(scene: Node, defaults: Dictionary, directory: String) -> bool:
	if not scene.has_method("furnace_escape_target"):
		return deny("Fissure warning does not yet offer a local escape cue")
	for key in ["warning","vertical-warning","fork-warning"]:
		var data := audio_state(defaults,directory,key)
		if data.is_empty(): return deny("Missing exit-cue fixture "+key)
		scene.state=data
		var tested := 0
		for x in range(54,907,13):
			for y in range(124,547,11):
				var hero := Vector2(x,y)
				var danger: bool = data.arena_strike.segments.any(func(span): return scene.FinalArena.world_rect(span).has_point(hero))
				scene.state.player={"x":x,"y":y}
				var exit: Variant = scene.furnace_escape_target()
				if not danger:
					if exit!=null: return deny("Cue appears when already safe")
					continue
				tested+=1
				if not exit is Vector2 or hero.distance_to(exit)>90.0 or hero==exit:
					return deny("Blocked or needlessly far exit at %s (%s)" % [hero,key])
				if exit.x<54.0 or exit.x>906.0 or exit.y<124.0 or exit.y>546.0:
					return deny("Cue would send the hero against a wall")
				if data.arena_strike.segments.any(func(span): return scene.FinalArena.world_rect(span).grow(6.0).has_point(exit)):
					return deny("Cue leads toward another fissure or leaves no safe margin")
		if tested<100: return deny("Not enough actual danger samples on "+key)
		var raw = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join(key+".json")))
		scene.state.player=raw.player
		if scene.furnace_escape_target()==null: return deny("Warning is missing at the live fixture position")
		scene.paused=true
		if scene.furnace_escape_target()!=null: return deny("Cue must stay hidden under pause")
		scene.paused=false
		scene.state.arena_strike.active=true
		if scene.furnace_escape_target()!=null: return deny("A finished impact must not issue a new direction")
		scene.state.arena_strike=null
		if scene.furnace_escape_target()!=null: return deny("Cue leaked beyond the attack")
	print("FURNACE_ESCAPE_GEOMETRY_OK: three live core fixtures, dry space, walls, and fork")
	return true

func verify_audio(scene: Node, defaults: Dictionary, directory: String) -> bool:
	var warn := audio_state(defaults,directory,"warning")
	var impact := audio_state(defaults,directory,"impact")
	var fork := audio_state(defaults,directory,"fork-warning")
	var fork_impact := audio_state(defaults,directory,"fork-impact")
	var idle := warn.duplicate(true)
	idle.arena_strike=null
	var heard: Array[String] = []
	scene.furnace_audio.cued.connect(func(cue: String): heard.append(cue))
	scene.state=warn
	scene.update_furnace_audio(idle)
	scene.update_furnace_audio(warn)
	if heard!=["warning"] or not scene.furnace_audio.playing:
		return deny("One normal warning must be sounded once")
	scene.toggle_pause()
	if not scene.furnace_audio.stream_paused: return deny("Furnace audio ignored pause")
	scene.toggle_pause()
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not scene.furnace_audio.stream_paused: return deny("Furnace audio ignored lost focus")
	scene.toggle_pause()
	scene.ambient_enabled=false
	scene.apply_ambient_pause()
	if scene.furnace_audio.stream_paused: return deny("Turning off ambience must not silence the warning")
	scene.effects_level=40
	scene.apply_effects_gain()
	if not is_equal_approx(scene.furnace_audio.volume_linear,db_to_linear(-7.0)*0.4):
		return deny("Furnace cue must follow Effects")
	scene.state=impact
	scene.update_furnace_audio(warn)
	scene.update_furnace_audio(impact)
	scene.state=idle
	scene.update_furnace_audio(impact)
	scene.state=fork
	scene.update_furnace_audio(idle)
	if heard!=["warning","impact","warning_fork"] or scene.furnace_audio.stream!=scene.furnace_audio.fork:
		return deny("Forked cracks must use their distinct warning")
	scene.state=fork_impact
	scene.update_furnace_audio(fork)
	if heard!=["warning","impact","warning_fork","impact"]:
		return deny("Forked impact should sound once, not twice")
	var transition := fork_impact.duplicate(true)
	transition.room=0
	scene.state=transition
	scene.update_furnace_audio(fork_impact)
	if scene.furnace_audio.playing: return deny("The sound leaked to an adjacent room")
	scene.state=fork
	scene.update_furnace_audio(idle)
	scene.state=idle
	scene.update_furnace_audio(fork)
	if heard.size()!=5 or scene.furnace_audio.playing: return deny("Canceled warning must not play impact")
	for sound in [scene.furnace_audio.normal,scene.furnace_audio.fork,scene.furnace_audio.impact]:
		var pcm: PackedByteArray = sound.data
		var peak := 0
		for i in range(0,pcm.size(),2): peak=maxi(peak,absi(pcm.decode_s16(i)))
		if sound.stereo or sound.get_length()<0.32 or sound.get_length()>1.10 or peak<4000 or peak>25000 or pcm.decode_s16(0)!=0 or pcm.decode_s16(pcm.size()-2)!=0:
			return deny("Incorrect peak, fade or duration of the Furnace PCM")
	print("Furnace audio: normal pressure, double warning, impact, pause and cancellation verified")
	return true
