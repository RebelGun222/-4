extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func make(time: float, a: String, b: String, room := 2) -> Dictionary:
	return {"mode":"run","floor":3,"room":room,"time":time,"ash_vents":[{"phase":a},{"phase":b}]}

func ear(wav: AudioStreamWAV) -> Vector2:
	var energy := Vector2.ZERO
	var pcm := wav.data
	for i in range(0,pcm.size(),4):
		energy.x+=absf(pcm.decode_s16(i))
		energy.y+=absf(pcm.decode_s16(i+2))
	return energy

func measure(capture: AudioEffectCapture) -> Vector2:
	var peak := Vector2.ZERO
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak.x=maxf(peak.x,absf(frame.x))
		peak.y=maxf(peak.y,absf(frame.y))
	return peak

func mixer(audio: Node) -> bool:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"VentQA")
	var capture := AudioEffectCapture.new()
	capture.buffer_length=0.65
	AudioServer.add_bus_effect(bus,capture)
	for player in audio.players: player.bus="VentQA"
	await create_timer(0.08).timeout
	capture.clear_buffer()
	var idle := make(2.0,"idle","idle")
	audio.set_effects_gain(1.0)
	audio.sync(idle,make(2.1,"warning","idle"),false)
	await create_timer(0.31).timeout
	var left := measure(capture)
	audio.stop_all()
	await create_timer(0.08).timeout
	capture.clear_buffer()
	audio.sync(idle,make(2.2,"idle","active"),false)
	await create_timer(0.30).timeout
	var right := measure(capture)
	audio.stop_all()
	audio.set_effects_gain(0.0)
	await create_timer(0.08).timeout
	capture.clear_buffer()
	audio.sync(idle,make(2.3,"warning","idle"),false)
	await create_timer(0.30).timeout
	var off := measure(capture)
	audio.stop_all()
	await create_timer(0.08).timeout
	AudioServer.remove_bus(bus)
	print("ASH_VENT_MIX: left=%s right=%s muted=%s" % [left,right,off])
	return left.x>0.025 and left.y>0.01 and left.x>left.y*1.65 and right.y>0.025 and right.x>0.01 and right.y>right.x*1.65 and maxf(off.x,off.y)<0.0005

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not check("ash_vent_audio" in scene,"The independently timed vents have no audio"):
		scene.free()
		return
	scene.audio_preferences_path="user://ash-voice-test-%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	scene.set_physics_process(false)
	var audio = scene.ash_vent_audio
	var calls: Array[String] = []
	audio.cued.connect(func(side: int, phase: String): calls.append("%d:%s" % [side,phase]))
	var idle := make(1.0,"idle","idle")
	var warning := make(1.1,"warning","idle")
	var rush := make(1.2,"active","warning")
	var after := make(1.3,"idle","active")
	audio.sync({},idle,false)
	audio.sync(idle,warning,false)
	audio.sync(idle,warning,false)
	if not check(calls==["0:warning"],"Duplicate snapshot must not replay a warning"): return
	await process_frame
	await process_frame
	var left: AudioStreamWAV = audio.players[0].stream
	var left_energy := ear(left)
	if not check(left.stereo and left_energy.y>0 and left_energy.x>left_energy.y*1.65,"Left warning needs audible stereo with mono compatibility"): return
	audio.sync(warning,rush,false)
	await process_frame
	await process_frame
	var right: AudioStreamWAV = audio.players[1].stream
	var right_energy := ear(right)
	if not check(calls==["0:warning","0:active","1:warning"] and audio.players[0].stream!=left
		and right_energy.x>0 and right_energy.y>right_energy.x*1.65,
		"Right warning must overlap the left release in a separate channel"): return
	audio.suspend(true)
	audio.sync(rush,after,true)
	if not check(calls.size()==3 and audio.players.all(func(p): return p.stream_paused),"Pause should freeze sounds and ignore new edges"): return
	audio.suspend(false)
	audio.sync(rush,after,false)
	if not check(calls.back()=="1:active","The right release must play after resume"): return
	scene.effects_level=0
	scene.apply_effects_gain()
	if not check(audio.players.all(func(p): return p.volume_linear<0.001),"Effects at 0% must mute both vents"): return
	var outside := make(1.4,"idle","idle",3)
	outside.erase("ash_vents")
	audio.sync(after,outside,false)
	if not check(audio.players.all(func(p): return not p.playing) and audio.pending == [-1,-1],"Leaving the vent room must stop both sounds"): return
	if "--capture-mix" in OS.get_cmdline_user_args():
		if not check(await mixer(audio),"Mixer did not output independent left, right and mute signals"): return
	audio.stop_all()
	await create_timer(0.16).timeout
	scene.queue_free()
	await process_frame
	print("ASH_VENT_AUDIO_TEST_OK: stereo, separate players, duplicate guard, pause, mute and room teardown")
	quit(0)
