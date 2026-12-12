extends AudioStreamPlayer
## Original procedural Foley, one voice for the wooden gate and its rush.
signal cued(phase: String)
const RATE := 24000
const LEVEL_DB := -8.0
var warning: AudioStreamWAV
var rush: AudioStreamWAV

func _ready() -> void:
	warning = sample(false)
	rush = sample(true)
	set_effects_gain(1.0)

func set_effects_gain(gain: float) -> void:
	volume_linear = db_to_linear(LEVEL_DB)*clampf(gain,0.0,1.0)

static func phase_at(snapshot: Dictionary) -> String:
	if snapshot.get("mode")!="run" or int(snapshot.get("floor",0))!=1:
		return ""
	for enemy in snapshot.get("enemies",[]):
		var charge = enemy.get("charge")
		if int(enemy.get("kind",0))==2 and charge!=null:
			return str(charge.phase)
	return ""

func sync(previous: Dictionary, current: Dictionary, paused: bool) -> void:
	if previous.get("mode")!="run" or previous.get("floor")!=current.get("floor") or previous.get("room")!=current.get("room"):
		stop()
		stream_paused = paused
		return
	var phase := phase_at(current)
	var before := phase_at(previous)
	if phase==before: return
	if phase.is_empty():
		stop()
		return
	if paused or phase=="recovery": return
	if phase not in ["warning","rush"]: return
	stream = warning if phase=="warning" else rush
	play()
	cued.emit(phase)

static func sample(released: bool) -> AudioStreamWAV:
	var duration := 0.36 if released else 0.70
	var frames := roundi(RATE*duration)
	var pcm := PackedByteArray()
	pcm.resize(2*frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 89496 if released else 52883
	var body := 0.0
	var grit := 0.0
	for n in frames:
		var t := float(n)/RATE
		var x := float(n)/(frames-1)
		var noise := rng.randf_range(-1.0,1.0)
		body = lerpf(body,noise,0.065)
		grit = lerpf(grit,noise,0.23)
		var value := 0.0
		if released:
			var drop := sin(TAU*(133.0*t-101.0*t*t))*0.22*exp(-7.6*t)
			var water := 0.44*(grit-body)+0.55*body+0.10*(noise-grit)
			value = (drop+water)*smoothstep(0.0,0.032,t)
		else:
			var tension := TAU*(110.0*t+18.0*t*t)
			var strain := 0.50+0.50*sin(TAU*(4.0*t+3.6*t*t)-1.1)
			var beam := 0.22*sin(tension)+0.12*sin(2.74*tension+1.1*sin(TAU*5.7*t))
			value = (beam*(0.35+0.65*strain)+0.28*(grit-body)*strain)*smoothstep(0.0,0.034,t)
		value *= 1.0-smoothstep(0.69,1.0,x)
		pcm.encode_s16(n*2,roundi(clampf(value,-0.7,0.7)*32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = pcm
	return wav
