extends Node
## Footfalls derive only from walked distance between real fixed-step snapshots.
const RATE := 22050
const BASE_DB := -21.0
const STRIDE := 54.0
const HEAD_START := 14.0
signal cued(material: String)
var player: AudioStreamPlayer
var allow_playback := true
var pending := ""
var travel := HEAD_START
var idle := 0.0
var alternate := 0
var samples := {}

func _ready() -> void:
	player=AudioStreamPlayer.new()
	player.volume_db=BASE_DB
	add_child(player)
	set_process(false)

func set_mix_gain(gain: float) -> void:
	player.volume_linear=db_to_linear(BASE_DB)*gain

func reset() -> void:
	pending=""
	travel=HEAD_START
	idle=0.0
	player.stop()
	set_process(false)

func sync(before: Dictionary, after: Dictionary, material: String, blocked: bool) -> void:
	if blocked or before.get("mode")!="run" or after.get("mode")!="run" or before.floor!=after.floor or before.room!=after.room:
		reset()
		return
	var delta := float(after.time)-float(before.time)
	if delta<=0.0: return
	var a := Vector2(float(before.player.x),float(before.player.y))
	var b := Vector2(float(after.player.x),float(after.player.y))
	var distance := a.distance_to(b)
	# The core walks at 210 units/s. A dash, boundary relocation or another
	# discontinuity is not several very fast steps.
	if delta>0.12 or distance>delta*220.0+0.75 or float(after.dash)>float(before.dash)+0.02:
		reset()
		return
	if distance<=0.05:
		idle+=delta
		if idle>=0.16: travel=HEAD_START
		return
	idle=0.0
	travel+=distance
	if travel<STRIDE: return
	travel=fmod(travel,STRIDE)
	cued.emit(material)
	if not allow_playback: return
	pending=material
	set_process(true)

func _process(_delta: float) -> void:
	set_process(false)
	var material := pending
	pending=""
	if material.is_empty(): return
	var slot := material+str(alternate)
	if not samples.has(slot): samples[slot]=sample(material,alternate)
	alternate=1-alternate
	player.stream=samples[slot]
	player.play()

static func sample(material: String, variant: int) -> AudioStreamWAV:
	var profile := 0
	match material:
		"stone": profile=1
		"salt": profile=2
		"ash": profile=3
	var length: float = [0.143,0.11,0.126,0.104][profile]
	var root: float = [105.0,176.0,129.0,74.0][profile]+float(variant)*11.0
	var rng := RandomNumberGenerator.new()
	rng.seed=49281+profile*521+variant*769
	var count := roundi(length*RATE)
	var buffer := PackedByteArray()
	buffer.resize(count*2)
	var low := 0.0
	var slow := 0.0
	for i in count:
		var t := float(i)/RATE
		var noise := rng.randf_range(-1.0,1.0)
		low=lerpf(low,noise,0.20)
		slow=lerpf(slow,low,0.18)
		var body := (0.30*sin(TAU*root*t)+0.105*sin(TAU*root*1.83*t))*exp(-[30.0,43.0,57.0,47.0][profile]*t)
		var contact := 0.0
		match profile:
			0: contact=0.18*low*exp(-40.0*t)+0.055*sin(TAU*318.0*t)*exp(-52.0*t)
			1: contact=0.26*(noise-low)*exp(-92.0*t)+0.12*sin(TAU*393.0*t)*exp(-65.0*t)
			2: contact=0.24*noise*exp(-35.0*t)*(0.58+0.42*sin(TAU*61.0*t))
			3: contact=0.24*slow*exp(-28.0*t)+0.09*low*exp(-42.0*t)
		var attack := minf(t/0.003,1.0)
		var tail := 1.0-smoothstep(0.60,1.0,float(i)/float(count-1))
		buffer.encode_s16(2*i,roundi(clampf((body+contact)*attack*tail,-0.48,0.48)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.data=buffer
	return stream
