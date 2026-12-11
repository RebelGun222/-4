extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, message: String) -> void:
	scene.queue_free()
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("update_bell_audio"):
		scene.free()
		push_error("No bell audio connected to the main scene")
		quit(1)
		return
	scene.save_path = "user://bell-audio-test.cfg"
	root.add_child(scene)
	scene.hide()
	scene.set_physics_process(false)
	var emitted: Array[String] = []
	scene.bell_cue.connect(func(cue: String): emitted.append(cue))
	var idle := {"mode":"run","floor":2,"room":4,"enemies":[{"id":8,"ring":null}]}
	var warning := idle.duplicate(true)
	warning.enemies[0].ring = {"active":false}
	var strike := warning.duplicate(true)
	strike.enemies[0].ring.active = true
	var other := strike.duplicate(true)
	other.room += 1
	var later := strike.duplicate(true)
	later.floor = 3
	scene.state = warning
	scene.update_bell_audio(idle)
	await create_timer(0.08).timeout
	scene.update_bell_audio(warning)
	await create_timer(0.08).timeout
	if emitted != ["warning"]: return fail(scene,"Warning must be emitted at its edge, once")
	scene.toggle_pause()
	if not scene.bell_audio.stream_paused or not scene.paused: return fail(scene,"Bell audio ignored pause")
	scene.toggle_pause()
	if scene.bell_audio.stream_paused or scene.paused: return fail(scene,"Bell audio didn't unpause")
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not scene.bell_audio.stream_paused or not scene.paused: return fail(scene,"Bell audio ignored focus loss")
	scene.toggle_pause()
	scene.state = strike
	scene.update_bell_audio(warning)
	await create_timer(0.08).timeout
	scene.update_bell_audio(strike)
	if emitted != ["warning","strike"]: return fail(scene,"Strike must be emitted at its edge, once")
	scene.state = other
	scene.update_bell_audio(warning)
	await create_timer(0.08).timeout
	if scene.bell_audio.playing: return fail(scene,"Boss sound leaked into another room")
	scene.state = later
	scene.update_bell_audio(warning)
	await create_timer(0.08).timeout
	if emitted.size() != 2: return fail(scene,"Bell voice should not play on another floor")
	scene.state = warning
	scene.update_bell_audio(idle)
	await create_timer(0.08).timeout
	scene.state = idle
	scene.update_bell_audio(warning)
	await create_timer(0.08).timeout
	if emitted.size() != 3 or scene.bell_audio.playing: return fail(scene,"Canceled windup must stop without a strike")
	for sample in [scene.bell_warning,scene.bell_strike]:
		if sample.format != AudioStreamWAV.FORMAT_16_BITS or sample.stereo or sample.get_length() < 0.55 or sample.get_length() > 1.7:
			return fail(scene,"Wrong bell audio format or duration")
		var pcm: PackedByteArray = sample.data
		var peak := 0
		for i in range(0,pcm.size(),2):
			peak = maxi(peak,absi(pcm.decode_s16(i)))
		if peak < 6000 or peak > 21000 or pcm.decode_s16(0) != 0 or pcm.decode_s16(pcm.size()-2) != 0:
			return fail(scene,"Bell sample too quiet, too loud or not faded")
	scene.queue_free()
	# Give the mixer a callback to release stopped streams.
	await create_timer(0.15).timeout
	print("Bell audio: warn, strike, pause, focus loss, room change, cancel and PCM verified")
	quit(0)
