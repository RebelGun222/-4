extends Node
## Two channels at most: room changes keep the playhead, floor changes trade beds.
const FLOOR_DB := [-20.0, -21.0, -22.0]
const FADE_SECONDS := 0.36
const SILENT_DB := -72.0
const AMBIENCE_SAMPLES := [
	preload("res://assets/ambience/boardwalk.wav"),
	preload("res://assets/ambience/salt.wav"),
	preload("res://assets/ambience/underfloor.wav"),
]
var players: Array[AudioStreamPlayer] = []
var active := -1
var floor_number := 0
var elapsed := FADE_SECONDS
var fading_start_gain := 0.0
var suspended := false
var start_pending := false

func _ready() -> void:
	for i in 2:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		players.append(channel)
		channel.volume_db = SILENT_DB
	set_process(false)

func sync(floor_id: int) -> void:
	if floor_id == floor_number: return
	floor_number = floor_id
	if floor_id < 1 or floor_id > AMBIENCE_SAMPLES.size():
		for channel in players:
			channel.stop()
			channel.stream_paused = false
			channel.stream = null
			channel.volume_db = SILENT_DB
		active = -1
		start_pending = false
		set_process(false)
		return
	fading_start_gain = db_to_linear(players[active].volume_db) if active >= 0 else 0.0
	active = 1 if active == 0 else 0
	var channel := players[active]
	channel.stop()
	channel.stream = AMBIENCE_SAMPLES[floor_id-1]
	channel.volume_db = SILENT_DB
	# Defer audio start to a frame that can actually mix it. A quick exit
	# or an already-muted next floor never needs to allocate playback.
	start_pending = true
	elapsed = 0.0
	set_process(not suspended)

func suspend(on: bool) -> void:
	suspended = on
	for channel in players:
		channel.stream_paused = on
	set_process(not on and active >= 0 and elapsed < FADE_SECONDS)

func _process(delta: float) -> void:
	if start_pending:
		players[active].play()
		start_pending = false
	elapsed = minf(FADE_SECONDS,elapsed + delta)
	var f := elapsed/FADE_SECONDS
	var gain := db_to_linear(FLOOR_DB[floor_number-1])
	players[active].volume_db = maxf(SILENT_DB,linear_to_db(gain*f))
	var fading := players[1-active]
	if fading.playing and f < 1.0:
		fading.volume_db = maxf(SILENT_DB,linear_to_db(fading_start_gain*(1.0-f)))
	if f >= 1.0:
		fading.stop()
		set_process(false)

func _exit_tree() -> void:
	for channel in players:
		channel.stop()
