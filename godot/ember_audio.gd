extends AudioStreamPlayer
## Short original foley. Only authoritative, same-room trial edges may play.
signal cued(kind: String)
const RATE := 24000
const BASE_DB := -9.0
var ignition: AudioStreamWAV
var payment: AudioStreamWAV

func _ready() -> void:
	ignition=sample(false)
	payment=sample(true)
	set_effects_gain(1.0)

func set_effects_gain(gain: float) -> void:
	volume_linear=db_to_linear(BASE_DB)*clampf(gain,0.0,1.0)

func sync(previous: Dictionary, now: Dictionary, paused: bool) -> void:
	if now.get("mode")!="run" or previous.get("mode")!="run" or now.get("floor")!=previous.get("floor") or now.get("room")!=previous.get("room"):
		stop()
		stream_paused=paused
		return
	if paused: return
	var before = previous.get("ember_trial_offer")
	var after = now.get("ember_trial_offer")
	if before==null or after==null or before.status==after.status: return
	var cue := ""
	if after.status=="fighting":
		cue="ignite"
		stream=ignition
	elif before.status=="fighting" and after.status=="done":
		cue="paid"
		stream=payment
	else:
		return
	play()
	cued.emit(cue)

static func iron(t: float, pitch: float, decay: float) -> float:
	if t<0.0: return 0.0
	return smoothstep(0.0,0.004,t)*exp(-decay*t)*(0.5*sin(TAU*pitch*t)+0.25*sin(TAU*pitch*1.49*t)+0.16*sin(TAU*pitch*2.63*t))

static func sample(reward: bool) -> AudioStreamWAV:
	var duration := 0.40 if reward else 0.53
	var frames := roundi(RATE*duration)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed=436921
	var grain := 0.0
	for n in frames:
		var t := float(n)/RATE
		var noise := rng.randf_range(-1.0,1.0)
		grain=lerpf(grain,noise,0.21)
		var value: float
		if reward:
			value=0.36*iron(t,570.0,18.0)+0.30*iron(t-0.093,782.0,15.0)
		else:
			var rush := smoothstep(0.035,0.12,t)*(1.0-smoothstep(0.16,0.51,t))
			value=0.56*iron(t,266.0,16.0)+0.21*iron(t-0.064,219.0,24.0)
			value+=rush*(0.39*grain+0.07*(noise-grain)+0.15*sin(TAU*(126.0*t-28.0*t*t)))
		value*=1.0-smoothstep(0.82,1.0,t/duration)
		pcm.encode_s16(n*2,roundi(clampf(value,-0.70,0.70)*32767.0))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=pcm
	return wav
