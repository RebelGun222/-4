extends Node
## Quiet pressure in iron, then a dry puff. Each grate owns one stereo voice.
signal cued(side: int, phase: String)

const RATE := 24000
const LEVEL_DB := -11.0
var players: Array[AudioStreamPlayer] = []
var samples: Array[AudioStreamWAV] = []
var last_time := -1.0
var pending: Array[int] = [-1,-1]
var suspended := false

func _ready() -> void:
	for side in 2:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
		samples.append(sample(side,false))
		samples.append(sample(side,true))
	set_effects_gain(1.0)
	set_process(false)

func set_effects_gain(gain: float) -> void:
	for player in players:
		player.volume_linear = db_to_linear(LEVEL_DB)*clampf(gain,0.0,1.0)

func stop_all() -> void:
	pending.fill(-1)
	set_process(false)
	for player in players:
		player.stop()
	last_time = -1.0

func suspend(on: bool) -> void:
	suspended=on
	set_process(not on and pending.any(func(i): return i>=0))
	for player in players:
		player.stream_paused=on

func sync(previous: Dictionary, current: Dictionary, paused: bool) -> void:
	var after = current.get("ash_vents")
	var before = previous.get("ash_vents")
	if current.get("mode")!="run" or current.get("floor")!=3 or after==null or before==null or previous.get("mode")!="run" or previous.get("floor")!=3 or previous.get("room")!=current.get("room"):
		if last_time>=0.0: stop_all()
		return
	var moment := float(current.get("time",0.0))
	if paused or moment<=float(previous.get("time",0.0)) or moment<=last_time: return
	last_time=moment
	for side in 2:
		var phase := str(after[side].phase)
		if phase == str(before[side].phase): continue
		if phase not in ["warning","active"]:
			pending[side]=-1
			players[side].stop()
			continue
		pending[side]=2*side+int(phase=="active")
		cued.emit(side,phase)
	set_process(not suspended and pending.any(func(i): return i>=0))

func _process(_delta: float) -> void:
	set_process(false)
	for side in 2:
		if pending[side]<0: continue
		var player := players[side]
		player.stream=samples[pending[side]]
		pending[side]=-1
		player.play()

static func sample(side: int, release: bool) -> AudioStreamWAV:
	var span := 0.47 if release else 0.38
	var frames := roundi(RATE*span)
	var pcm := PackedByteArray()
	pcm.resize(frames*4)
	var rng := RandomNumberGenerator.new()
	rng.seed=136529+side*131+int(release)*411
	var low := 0.0
	var air := 0.0
	for i in frames:
		var t := float(i)/RATE
		var x := float(i)/(frames-1)
		var noise := rng.randf_range(-1.0,1.0)
		low=lerpf(low,noise,0.08)
		air=lerpf(air,noise,0.33)
		var value: float
		if release:
			var onset := smoothstep(0.0,0.021,t)
			var gust := (0.43*air+0.13*low)*exp(-5.0*t)
			var throat := 0.22*sin(TAU*(146.0*t-51.0*t*t))*exp(-12.0*t)
			var tick := 0.105*sin(TAU*421.0*t)*exp(-32.0*t)
			value=(gust+throat+tick)*onset
		else:
			var swell := smoothstep(0.0,0.70,x)
			var tremor := 0.77+0.23*sin(TAU*21.0*t)
			var strain := 0.18*sin(TAU*(172.0*t+172.0*t*t))+0.08*sin(TAU*(306.0*t+58.0*t*t))
			value=(strain*tremor+0.18*(air-low))*swell
		var s := clampf(value*(1.0-smoothstep(0.78,1.0,x)),-0.55,0.55)*32767.0
		var far := 0.53*s
		pcm.encode_s16(i*4,roundi(s if side==0 else far))
		pcm.encode_s16(i*4+2,roundi(far if side==0 else s))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.stereo=true
	wav.data=pcm
	return wav
