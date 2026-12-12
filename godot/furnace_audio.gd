extends AudioStreamPlayer
## Original brick-and-stone Foley. A fork warns twice but hits only once.
signal cued(phase: String)
const RATE := 24000
const LEVEL_DB := -7.0
var normal: AudioStreamWAV
var fork: AudioStreamWAV
var impact: AudioStreamWAV

func _ready() -> void:
	normal=sample(0)
	fork=sample(1)
	impact=sample(2)
	set_effects_gain(1.0)

func set_effects_gain(gain: float) -> void:
	volume_linear=db_to_linear(LEVEL_DB)*clampf(gain,0.0,1.0)

static func phase_at(snapshot: Dictionary) -> String:
	if snapshot.get("mode")!="run" or int(snapshot.get("floor",0))!=3: return ""
	var strike = snapshot.get("arena_strike")
	if strike==null: return ""
	if bool(strike.active): return "impact"
	return "warning_fork" if strike.get("forked",false) else "warning"

func sync(previous: Dictionary,current: Dictionary,paused: bool) -> void:
	if previous.get("mode")!="run" or previous.get("floor")!=current.get("floor") or previous.get("room")!=current.get("room"):
		stop()
		stream_paused=paused
		return
	var phase := phase_at(current)
	if phase==phase_at(previous): return
	if phase.is_empty():
		stop()
		return
	if paused: return
	match phase:
		"warning": stream=normal
		"warning_fork": stream=fork
		"impact": stream=impact
	play()
	cued.emit(phase)

static func heave(t: float, start: float, span: float) -> float:
	var x := (t-start)/span
	if x<0.0 or x>1.0: return 0.0
	return smoothstep(0.0,0.11,x)*(1.0-smoothstep(0.46,1.0,x))

static func sample(kind: int) -> AudioStreamWAV:
	var duration: float = [0.70,0.97,0.37][kind]
	var frames := roundi(RATE*duration)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed=739001+kind*9029
	var crumble := 0.0
	var grit := 0.0
	for n in frames:
		var t := float(n)/RATE
		var x := float(n)/(frames-1)
		var noise := rng.randf_range(-1.0,1.0)
		crumble=lerpf(crumble,noise,0.13)
		grit=lerpf(grit,noise,0.43)
		var stone := 0.18*sin(TAU*(74*t+33*t*t))+0.09*sin(TAU*(189*t+57*t*t))
		var strain := 0.75+0.25*sin(TAU*17.6*t)
		var surface := 0.28*crumble+0.20*(grit-crumble)
		var value := 0.0
		match kind:
			0: value=(stone*strain+surface)*heave(t,0.0,0.70)
			1: value=(stone*strain+surface)*(heave(t,0.0,0.31)+heave(t,0.40,0.52))
			2:
				var low := 0.34*sin(TAU*(93*t-75*t*t))*exp(-11*t)
				var edge := (0.27*(noise-crumble)+0.24*sin(TAU*366.0*t))*exp(-20*t)
				value=(low+edge+0.17*grit*exp(-5*t))*smoothstep(0.0,0.009,t)
		value *= 1.0-smoothstep(0.81,1.0,x)
		pcm.encode_s16(n*2,roundi(clampf(value,-0.69,0.69)*32767))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=pcm
	return wav
