extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, reason: String) -> void:
	scene.free()
	push_error(reason)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not ResourceLoader.exists("res://sluice_charge.gd"):
		return fail(scene,"No visual warning for the Sluice Guard")
	var fx = load("res://sluice_charge.gd")
	var mark := {"origin":{"x":300.0,"y":250.0},"end":{"x":525.0,"y":250.0},"aim":{"x":1.0,"y":0.0},"half_width":27.0,"phase":"warning","duration":0.75,"remaining":0.73}
	var area: PackedVector2Array = fx.polygon(Vector2(300,250),Vector2(525,250),27.0)
	if area.size() != 4 or not Geometry2D.is_point_in_polygon(Vector2(412,276),area) or Geometry2D.is_point_in_polygon(Vector2(412,278),area):
		return fail(scene,"Warning boundaries disagree with the 27 px corridor")
	var guard := {"id":10,"kind":2,"hit":0.0,"charge":mark,"ring":null,"melee":null}
	if scene.guard_pose("gatekeeper",guard,{}).frame != 0:
		return fail(scene,"Missing windup pose")
	mark.remaining = 0.1
	if scene.guard_pose("gatekeeper",guard,{}).frame != 1:
		return fail(scene,"Missing braced charge pose")
	mark.phase = "rush"
	if scene.guard_pose("gatekeeper",guard,{}).frame != 2:
		return fail(scene,"Missing rush pose")
	if fx.recovery_open(mark): return fail(scene,"Active rush must not show counter opportunity")
	mark.phase = "recovery"
	if not fx.recovery_open(mark): return fail(scene,"Recovery needs a distinct counter cue")
	mark.remaining=0.0
	if fx.recovery_open(mark): return fail(scene,"Expired recovery must clear its cue")
	mark.remaining=0.5
	if scene.guard_pose("gatekeeper",guard,{}).clip != "hurt":
		return fail(scene,"Missing exposed recovery pose")
	var title_width: float = scene.font.get_string_size("Контрудар +25%",HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	if title_width+157.0+10.0>scene.overlay.boss_panel(Rect2(0,0,960,704)).size.x:
		return fail(scene,"Counter hint overflows boss HUD")
	if not scene.has_method("update_sluice_audio"):
		return fail(scene,"Missing charge audio tied to real phase transitions")
	if not await verify_audio(scene):
		return
	scene.queue_free()
	await create_timer(0.17).timeout
	print("Sluice Guard: corridor, poses and audio edges verified")
	quit(0)

func audio_fail(scene: Node, label: String) -> bool:
	scene.queue_free()
	push_error(label)
	quit(1)
	return false

func verify_audio(scene: Node) -> bool:
	scene.save_path = "user://sluice-audio-test-%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	scene.hide()
	scene.set_physics_process(false)
	var notes: Array[String] = []
	scene.sluice_audio.cued.connect(func(cue: String): notes.append(cue))
	var idle := {"mode":"run","floor":1,"room":6,"enemies":[{"kind":2,"charge":null}]}
	var warn := idle.duplicate(true)
	warn.enemies[0].charge = {"phase":"warning"}
	var rush := warn.duplicate(true)
	rush.enemies[0].charge.phase="rush"
	scene.state=warn
	scene.update_sluice_audio(idle)
	scene.update_sluice_audio(warn)
	if notes!=["warning"] or not scene.sluice_audio.playing:
		return audio_fail(scene,"Warning must play once on the phase edge")
	scene.toggle_pause()
	if not scene.sluice_audio.stream_paused: return audio_fail(scene,"Pause ignored")
	scene.toggle_pause()
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not scene.sluice_audio.stream_paused: return audio_fail(scene,"Focus loss ignored")
	scene.toggle_pause()
	scene.ambient_enabled=false
	scene.apply_ambient_pause()
	if scene.sluice_audio.stream_paused: return audio_fail(scene,"Ambient toggle muted the threat sound")
	scene.effects_level=40
	scene.apply_effects_gain()
	if not is_equal_approx(scene.sluice_audio.volume_linear,db_to_linear(-8.0)*0.4):
		return audio_fail(scene,"Sluice volume must follow Effects")
	scene.state=rush
	scene.update_sluice_audio(warn)
	scene.update_sluice_audio(rush)
	if notes!=["warning","rush"]: return audio_fail(scene,"Rush must not double play")
	var other := rush.duplicate(true)
	other.room=5
	scene.state=other
	scene.update_sluice_audio(rush)
	if scene.sluice_audio.playing: return audio_fail(scene,"Rush leaked into another room")
	scene.state=warn
	scene.update_sluice_audio(idle)
	scene.state=idle
	scene.update_sluice_audio(warn)
	if notes!=["warning","rush","warning"] or scene.sluice_audio.playing:
		return audio_fail(scene,"Canceled warning must stop without a rush")
	for sample in [scene.sluice_audio.warning,scene.sluice_audio.rush]:
		var pcm: PackedByteArray = sample.data
		var peak := 0
		for i in range(0,pcm.size(),2): peak=maxi(peak,absi(pcm.decode_s16(i)))
		if sample.stereo or sample.get_length()<0.28 or sample.get_length()>0.75 or peak<4000 or peak>25000 or pcm.decode_s16(0)!=0 or pcm.decode_s16(pcm.size()-2)!=0:
			return audio_fail(scene,"Sluice PCM has an invalid envelope, peak or length")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	return true
