extends Node
## Original synthesized sound set. No copyrighted recordings or external dependencies.
const RATE := 22050
var voices: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var ambience: AudioStreamPlayer

func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	for i in range(6):
		var player := AudioStreamPlayer.new()
		player.volume_db=-12.0
		add_child(player)
		voices.append(player)
	sounds["axe"]=make("axe",0.24,21)
	sounds["heavy"]=make("heavy",0.35,22)
	sounds["staff"]=make("staff",0.29,23)
	sounds["bow"]=make("bow",0.16,24)
	sounds["hit"]=make("hit",0.15,25)
	sounds["dash"]=make("dash",0.18,26)
	sounds["warning"]=make("warning",0.23,27)
	sounds["enemy"]=make("enemy",0.24,28)
	sounds["pickup"]=make("pickup",0.30,29)
	ambience=AudioStreamPlayer.new()
	ambience.stream=make("ambience",4.0,33)
	ambience.volume_db=-22.0
	add_child(ambience)

func set_running(running: bool) -> void:
	if not is_instance_valid(ambience): return
	if running and not ambience.playing: ambience.play()
	elif not running and ambience.playing: ambience.stop()

func play_sound(name: String) -> void:
	if voices.is_empty() or not sounds.has(name): return
	for player in voices:
		if not player.playing:
			player.stream=sounds[name]
			player.play()
			return

func make(kind: String, seconds: float, seed: int) -> AudioStreamWAV:
	var count := int(seconds*RATE)
	var data := PackedByteArray()
	data.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed=seed
	var filtered := 0.0
	for i in range(count):
		var t := float(i)/float(RATE)
		var u := float(i)/float(count)
		var n := rng.randf_range(-1.0,1.0)
		filtered=lerpf(filtered,n,0.12)
		var envelope := minf(1.0,u*30.0)*pow(maxf(0.0,1.0-u),1.8)
		var sample := 0.0
		match kind:
			"axe": sample=(filtered*1.4+n*0.15+sin(TAU*(110.0*t+370.0*t*t))*0.15)*envelope
			"heavy": sample=(sin(TAU*(70.0*t-45.0*t*t))*0.47+filtered*1.2+n*0.16)*envelope
			"staff": sample=(sin(TAU*(370.0*t+920.0*t*t))*0.32+sin(TAU*520.0*t)*0.14+filtered*0.25)*envelope
			"bow": sample=(n*0.38+sin(TAU*(280.0*t-500.0*t*t))*0.29)*envelope
			"hit": sample=(n*0.43+sin(TAU*(95.0*t-130.0*t*t))*0.5)*envelope
			"dash": sample=(filtered*1.5+n*0.1)*envelope
			"warning": sample=(sin(TAU*165.0*t)*0.22+sin(TAU*247.0*t)*0.12)*envelope
			"enemy": sample=(filtered*0.9+sin(TAU*62.0*t)*0.4)*envelope
			"pickup": sample=(sin(TAU*523.0*t)*0.22+sin(TAU*784.0*t)*0.18)*envelope
			"ambience":
				# Integer cycles over the loop length; no discontinuity at its boundary.
				sample=(sin(TAU*52.0*t)*0.18+sin(TAU*55.0*t)*0.10+sin(TAU*37.0*t)*0.07)*(0.65+0.35*cos(TAU*t/4.0))
		data.encode_s16(i*2,int(clampf(sample,-0.98,0.98)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=data
	if kind=="ambience":
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=count
	return stream
