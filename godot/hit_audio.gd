extends Node
## Short original feedback. A confirmed state edge plays at most one contact.
const RATE := 22050
const GAP := 0.085
const BASE_DB := -9.0
signal cued(kind: String)
var player: AudioStreamPlayer
var last_contact := -1.0
var voices: Dictionary = {}
var pending := ""
var suspended := false

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.volume_db = BASE_DB
	add_child(player)
	set_process(false)

func set_mix_gain(gain: float) -> void:
	player.volume_linear = db_to_linear(BASE_DB)*gain

func reset() -> void:
	pending = ""
	suspended = false
	set_process(false)
	player.stop()
	player.stream_paused = false
	last_contact = -1.0

func sync(previous: Dictionary, now: Dictionary, paused: bool) -> void:
	if now.get("mode") != "run" or previous.get("mode") != "run" or now.floor != previous.floor or now.room != previous.room:
		reset()
		return
	var time := float(now.time)
	if paused or time <= float(previous.time) or time-last_contact < GAP:
		return
	var kind := ""
	if not now.get("hits",[]).is_empty():
		kind = "hit"
	elif contacted_wood(previous.get("crates",[]),now.get("crates",[])):
		kind = "wood"
	if kind.is_empty(): return
	last_contact = time
	# Fixed-step catch-up may confirm multiple contacts on the same rendered
	# frame. Keep a single pending contact, preferring the enemy hit cue.
	if pending != "hit": pending = kind
	set_process(not suspended)
	cued.emit(kind)

func suspend(on: bool) -> void:
	suspended = on
	player.stream_paused = on
	set_process(not on and not pending.is_empty())

func _process(_delta: float) -> void:
	set_process(false)
	var kind := pending
	pending = ""
	if kind.is_empty(): return
	if not voices.has(kind): voices[kind] = sample(kind=="wood")
	player.stream = voices[kind]
	player.play()

func contacted_wood(before: Array, now: Array) -> bool:
	if before.is_empty(): return false
	if now.size() < before.size(): return true
	for index in mini(before.size(),now.size()):
		if now[index].p == before[index].p and float(now[index].hp)<float(before[index].hp):
			return true
	return false

static func sample(wood: bool) -> AudioStreamWAV:
	var frames := roundi(RATE * (0.15 if wood else 0.105))
	var bytes := PackedByteArray()
	bytes.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 651982 if wood else 238502
	var low := 0.0
	for i in frames:
		var t := float(i)/RATE
		var n := rng.randf_range(-1.0,1.0)
		low = lerpf(low,n,0.22)
		var transient := ((0.15 if wood else 0.08)*n + 0.18*low)*exp(-65*t)
		var f := 193.0 if wood else 111.0
		var body := (0.24*sin(TAU*f*t)+0.09*sin(TAU*f*1.41*t))*exp((-28.0 if wood else -43.0)*t)
		var attack := minf(t/0.003,1.0)
		var tail := 1.0-smoothstep(0.68,1.0,float(i)/float(frames-1))
		bytes.encode_s16(i*2,roundi(clampf((transient+body)*attack*tail,-0.34,0.34)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
