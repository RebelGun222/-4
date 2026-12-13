extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, message: String) -> void:
	scene.queue_free()
	push_error(message)
	quit(1)

func advance(scene, direction: Vector2, ticks: int) -> void:
	for n in ticks:
		scene.core.step(1.0/60.0,direction,Vector2(400,250),false)
		scene.refresh()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path=""
	scene.audio_preferences_path=""
	if not "footsteps" in scene:
		return fail(scene,"Missing movement-bound material footsteps")
	root.add_child(scene)
	scene.set_physics_process(false)
	var cues: Array[String] = []
	scene.footsteps.cued.connect(func(kind: String): cues.append(kind))
	scene.core.command("start:1A")
	scene.refresh()
	advance(scene,Vector2.ZERO,40)
	if not cues.is_empty(): return fail(scene,"Standing at the hearth cannot play steps")
	advance(scene,Vector2.LEFT,25)
	if cues != ["timber"]: return fail(scene,"Real movement must trigger a measured first timber step")
	advance(scene,Vector2.RIGHT,25)
	if cues.size()!=3 or not cues.all(func(v): return v=="timber"):
		return fail(scene,"Distance cadence is incorrect")
	var previous: Dictionary = scene.state.duplicate(true)
	scene.core.command("dash:-1:0")
	scene.refresh()
	if cues.size()!=3: return fail(scene,"Dash cannot be counted as several normal steps")
	scene.toggle_pause()
	scene._physics_process(0.1)
	if cues.size()!=3 or not scene.footsteps.pending.is_empty():
		return fail(scene,"Pause must discard the pending footfall")
	scene.toggle_pause()
	advance(scene,Vector2.ZERO,20)
	if cues.size()!=3: return fail(scene,"Resume while stationary must not play a queued step")
	var fixture: Dictionary = {"mode":"run","floor":1,"room":0,"time":1.0,"player":{"x":100,"y":100},"dash":0.0}
	var synth: Dictionary = fixture.duplicate(true)
	synth.time=1.02
	synth.room=1
	synth.player.x=310
	scene.footsteps.sync(fixture,synth,"timber",false)
	if cues.size()!=3: return fail(scene,"A doorway relocation must not sound like walking")
	synth.room=0
	synth.player.x=102
	scene.footsteps.sync(fixture,synth,"timber",true)
	if cues.size()!=3: return fail(scene,"Paused movement cannot play a step")
	var materials: Array[String] = ["timber","stone","salt","ash"]
	var buffers := {}
	for material in materials:
		var snd: AudioStreamWAV = scene.Footsteps.sample(material,0)
		var alt: AudioStreamWAV = scene.Footsteps.sample(material,1)
		var resource: PackedByteArray = snd.data
		var peak := 0
		for i in resource.size()/2: peak=maxi(peak,absi(resource.decode_s16(2*i)))
		if snd.get_length()<0.075 or snd.get_length()>0.18 or peak<2200 or peak>16500 or resource.decode_s16(resource.size()-2)!=0 or resource==alt.data:
			return fail(scene,"Original footstep quality gate failed: "+material)
		buffers[hash(resource)]=true
	if buffers.size()!=4: return fail(scene,"Four material signals must be acoustically distinct")
	# A render-only snapshot tests material selection, without touching Rust.
	scene.state.map[0].kind=2
	if scene.footstep_surface(Vector2(280,270))!="stone" or scene.footstep_surface(Vector2(550,290))!="timber":
		return fail(scene,"The flush forge stone and boards require different steps")
	scene.state.floor=2
	if scene.footstep_surface(Vector2(480,320))!="salt": return fail(scene,"Salt cellar footstep missing")
	scene.state.floor=3
	if scene.footstep_surface(Vector2(480,320))!="ash": return fail(scene,"Undercroft footstep missing")
	scene.effects_level=0
	scene.apply_effects_gain()
	if scene.footsteps.player.volume_linear>0.0001: return fail(scene,"Effects mute must also mute steps")
	scene.effects_level=70
	scene.apply_effects_gain()
	if not is_equal_approx(scene.footsteps.player.volume_linear,db_to_linear(scene.Footsteps.BASE_DB)*0.7):
		return fail(scene,"Footsteps must follow the same effects preference")
	scene.state=previous
	scene.queue_free()
	await process_frame
	print("MATERIAL_FOOTSTEPS_OK: distance, idle, dash, pause, door, four surfaces and effects gain")
	quit(0)
