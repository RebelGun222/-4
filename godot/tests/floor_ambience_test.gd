extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, message: String) -> void:
	scene.queue_free()
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://ambience-test.cfg"
	scene.enable_floor_audio_in_headless = true
	root.add_child(scene)
	scene.hide()
	scene.set_physics_process(false)
	if not scene.has_method("update_floor_ambience"):
		return fail(scene,"Main scene has no floor ambience")
	var beds: Array = scene.floor_ambience.players
	if beds.size() != 2 or beds[0].playing or beds[1].playing:
		return fail(scene,"Title should have two idle ambient channels")
	var heard: Array[AudioStreamWAV] = []
	for floor in range(1,4):
		scene.state = {"mode":"run","floor":floor,"room":0,"enemies":[]}
		scene.update_floor_ambience()
		var now := beds[scene.floor_ambience.active] as AudioStreamPlayer
		var old := beds[1-scene.floor_ambience.active] as AudioStreamPlayer
		if floor > 1:
			await create_timer(0.08).timeout
			if not now.playing or not old.playing:
				return fail(scene,"Floor switch should crossfade, not cut the old bed")
		await create_timer(0.58).timeout
		if not now.playing or old.playing or now.volume_db > -16.0:
			return fail(scene,"Floor bed did not settle or is too loud")
		var sample := now.stream as AudioStreamWAV
		heard.append(sample)
		scene.state.room = 1
		scene.update_floor_ambience()
		if not now.playing or now.stream != sample or now.get_playback_position() < 0.2:
			return fail(scene,"Same floor should not restart at a door")
		scene.toggle_pause()
		if not now.stream_paused:
			return fail(scene,"Pause should suspend the floor bed")
		scene.toggle_pause()
		if now.stream_paused:
			return fail(scene,"Resume should continue the floor bed")
		scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		if not now.stream_paused:
			return fail(scene,"Focus loss should suspend the floor bed")
		scene.toggle_pause()
		if sample.format != AudioStreamWAV.FORMAT_16_BITS or sample.stereo or sample.loop_mode != AudioStreamWAV.LOOP_FORWARD or sample.loop_end != (sample.data.size() >> 1)-1:
			return fail(scene,"Expected forward looping mono PCM: format %d, stereo %s, loop %d, end %d, bytes %d" % [sample.format,sample.stereo,sample.loop_mode,sample.loop_end,sample.data.size()])
		var pcm: PackedByteArray = sample.data
		var peak := 0
		for i in range(0,pcm.size(),2):
			peak = maxi(peak,absi(pcm.decode_s16(i)))
		if peak < 3500 or peak > 12200 or absi(pcm.decode_s16(pcm.size()-2)-pcm.decode_s16(0)) > 420:
			return fail(scene,"Bed peak or wrap delta outside bound: %d" % peak)
	if heard[0].data == heard[1].data or heard[1].data == heard[2].data or heard[0].data == heard[2].data:
		return fail(scene,"Floors must not reuse the same waveform")
	for mode in ["dead","win","hub","menu"]:
		scene.state.mode = "run"
		scene.update_floor_ambience()
		scene.state.mode = mode
		scene.update_floor_ambience()
		await create_timer(0.05).timeout
		if beds[0].playing or beds[1].playing:
			return fail(scene,"Ambient leaked into %s" % mode)
	scene.queue_free()
	await create_timer(0.15).timeout
	print("Floor ambience: three distinct loops, room continuity, pause/focus, silence and PCM verified")
	quit(0)
