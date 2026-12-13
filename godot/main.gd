extends Node2D

const Art = preload("res://art.gd")
const LowerFloors = preload("res://lower_floors.gd")
const DeepDressing = preload("res://deep_dressing.gd")
const EmberBrazier = preload("res://ember_brazier.gd")
const EmberAudio = preload("res://ember_audio.gd")
const FloorTrap = preload("res://floor_trap.gd")
const FloorExit = preload("res://floor_exit.gd")
const FinalArena = preload("res://final_arena.gd")
const FurnaceHall = preload("res://furnace_hall.gd")
const DetourStory = preload("res://detour_story.gd")
const FurnaceStory = preload("res://furnace_story.gd")
const KilnLedger = preload("res://kiln_ledger.gd")
const BellRing = preload("res://bell_ring.gd")
const FloorAmbience = preload("res://floor_ambience.gd")
const HitAudio = preload("res://hit_audio.gd")
const Footsteps = preload("res://footsteps.gd")
const BellVoice = preload("res://bell_voice.gd")
const SluiceAudio = preload("res://sluice_audio.gd")
const FurnaceAudio = preload("res://furnace_audio.gd")
const AshVentAudio = preload("res://ash_vent_audio.gd")
const SluiceCharge = preload("res://sluice_charge.gd")
const NameEpilogues = preload("res://name_epilogues.gd")
const SURFACE_ART: Texture2D = preload("res://assets/surface_epilogue.webp")
const DEEP_FOES := ["salt_breaker","salt_weigher","kiln_hound","ash_mourner"]
const CoverWear = preload("res://cover_wear.gd")
const PierSupplies = preload("res://pier_supplies.gd")
const FloodedStreet = preload("res://flooded_street.gd")
const WideWorld = preload("res://wide_world.gd")
const GOLD := Color("#d9ad64")
const PALE := Color("#e8dac0")
const RED := Color("#b9474b")
const GREEN := Color("#7db79a")
const INK := Color("#13181d")
const ROOM_OFFSET_Y := 52.0
const MINIMAP_PANEL := Rect2(775,8-ROOM_OFFSET_Y,161,111)
const FLOOR_CHART_PANEL := Rect2(142,80,676,510)
const FLOOR_CHART_GRID := Rect2(164,159,463,347)
const FLOOR_CHART_CLOSE := Rect2(310,531,340,42)
const FLOOR_CHART_COPY := Rect2(638,488,164,34)
const FINAL_BOSS_PANEL := Rect2(634,580,302,48)
const FERRYMAN_CELL_SIZE := Vector2(82,82)
const DARYA_SPRITE: Texture2D = preload("res://assets/darya_forge.webp")
const DARYA_HEIGHT := 66.0
const SMITH_SPRITE: Texture2D = preload("res://assets/forgekeeper.webp")
const SMITH_HEIGHT := 71.0
const SALT_WORKSHOP: Texture2D = preload("res://assets/salt_workshop.webp")
const ASH_WORKSHOP: Texture2D = preload("res://assets/ash_workshop.webp")
# Grip points are relative to the 82px rendered sprite center.
const FERRYMAN_GRIPS := {
	"idle": [Vector2(12.5,4.8),Vector2(11.5,4.5),Vector2(13.1,6.1),Vector2(12.8,4.8)],
	"walk": [Vector2(17.3,2.6),Vector2(11.2,2.9),Vector2(13.8,4.2),Vector2(9.0,4.2)],
	"strike": [Vector2(14.7,3.8),Vector2(-18.6,-8.6),Vector2(28.8,-13.8),Vector2(15.1,1.6)],
	"hurt": [Vector2(16.7,-9.6)],
}
# Grip positions in the three 256 px weapon cells, in axe, staff, crossbow order.
const WEAPON_GRIPS := [Vector2(76,195),Vector2(85,184),Vector2(91,161)]
const WEAPON_AXES := [-1.12,-1.06,-0.87]

var core
var state: Dictionary = {}
var font := ThemeDB.fallback_font
var last_bank := -1
var last_rank := -1
var save_path := "user://watch.cfg"
var clock: float = 0.0
var sluice_lift_started := -1.0
var mode_started: float = 0.0
var cover_hint_until := -1.0
var ember_receipt_until := -1.0
var ember_receipt := ""
var first_combat_tip := ""
var first_combat_tip_until := -1.0
var pier_fold_started := -1.0
var first_combat_seen := {}
var kiln_ledger_open := false
var forge_reply_speaker := ""
var forge_reply_message := ""
var furnace_cooling_started := -1.0
var hero_action: String = ""
var hero_started: float = 0.0
var hero_duration: float = 0.0
var hero_moving: bool = false
var dash_from := Vector2.ZERO
var dash_to := Vector2.ZERO
var enemy_actions: Dictionary = {}
var corpses: Array = []
var effects: Array = []
var broken: Array = []
var damage_numbers: Array = []
var hit_sparks: Array = []
var smoke_ticks: int = -1
var debug_hitboxes: bool = false
var paused := false
var controls_open := false
var floor_chart_open := false
var fire_pending := false
var keyboard_attack_held := false
var keyboard_attack_pending := false
var suppress_fire := false
const EPILOGUE_PANEL := Rect2(57,105,505,432)
const EPILOGUE_RETRY := Rect2(82,430,250,45)
const EPILOGUE_COPY := Rect2(351,430,186,45)
const MENU_ACTION := Rect2(82,488,455,35)
const DEFEAT_RETRY := Rect2(82,350,290,48)
const DEFEAT_COPY := Rect2(465,313,171,30)
var map_code_copied := false
var result_pressed := ""
const DEFEAT_RETURN := Rect2(388,350,248,48)
const HUB_ACTION := Rect2(67,434,328,58)
const HUB_MAP_CODE := Rect2(67,500,222,37)
const HUB_SETTINGS := Rect2(302,500,167,37)
const TITLE_SETTINGS_PANEL := Rect2(300,111,360,480)
const TITLE_OPTIONS := [Rect2(340,210,280,40),Rect2(340,263,280,40),Rect2(340,316,280,40),
	Rect2(340,369,280,40),Rect2(340,482,280,34)]
var title_settings_open := false
var title_settings_selection := 0
var title_settings_pressed := -1
var title_settings_entry_pressed := false
const MAP_PANEL := Rect2(275,177,410,286)
var map_code_panel: Control
var map_code_field: LineEdit
var map_code_error: Label
const NAME_HEARTH := Vector2(480,400)
const HEARTH_CANDLES := NAME_HEARTH+Vector2(48,5)
const PIER_FOLD_SECONDS := 1.02
const HEARTH_LABEL := Rect2(365,440,230,33)
var hearth_press := false
var book_opened_by_pointer := false
const BOOK_PANEL := Rect2(126,113,708,390)
const BOOK_BURN := Rect2(150,241,660,62)
const BOOK_RETURN := Rect2(150,314,660,83)
const BOOK_DEFER := Rect2(340,430,280,44)
var book_press := ""
var book_click_rect := Rect2()

const PAUSE_PANEL := Rect2(298,130,364,503)
const PAUSE_RESUME := Rect2(340,195,280,44)
const PAUSE_MASTER := Rect2(340,250,280,40)
const PAUSE_AMBIENCE := Rect2(340,300,280,40)
const PAUSE_EFFECTS := Rect2(340,350,280,40)
const PAUSE_CONTROLS := Rect2(340,401,280,41)
const VOLUME_LEVELS := [100,70,40,0]
const PAUSE_QUIT := Rect2(340,453,280,46)
const PAUSE_DISPLAY := Rect2(340,544,280,42)
enum PauseAction {RESUME, MASTER, AMBIENCE, EFFECTS, CONTROLS, QUIT, DISPLAY}
const PAUSE_BUTTONS := [PAUSE_RESUME,PAUSE_MASTER,PAUSE_AMBIENCE,PAUSE_EFFECTS,PAUSE_CONTROLS,PAUSE_QUIT,PAUSE_DISPLAY]
const PAUSE_FOCUS_COLOR := Color("#a4d0c9")
var pause_selection: int = PauseAction.RESUME
const CONTROLS_BACK := Rect2(340,502,280,43)
const CONTROLS_PANEL := Rect2(220,118,520,451)
const CONTROLS_KEY_X := 256.0
const CONTROLS_DESC_X := 410.0
const CONTROLS_ROWS := [
	["WASD / стрелки","Идти"],
	["ЛКМ / J","Атака: курсор / последний шаг"],
	["Space","Рывок"],
	["E","Подобрать оружие / усилить удар"],
	["G","Кузница: темп · Жаровня: отвар"],
	["R","Перезарядить арбалет"],
	["Q","Выпить отвар"],
	["B / F","Прочитать лист / поговорить"],
	["Tab","Карта текущего этажа"],
]
const PAUSE_NO_BUTTON := -1
const PAUSE_CONTROLS_BACK := -2
const PAUSE_CHART_CLOSE := -3
const PAUSE_CHART_COPY := -4
const QUIT_MOUSE_GAP_MS := 320
var pause_pressed := PAUSE_NO_BUTTON
var quit_armed_at := 0
var confirm_quit := false
var quitting := false

signal bell_cue(cue: String)
var bell_audio: AudioStreamPlayer
var bell_warning: AudioStreamWAV
var bell_strike: AudioStreamWAV
var sluice_audio: SluiceAudio
var furnace_audio: FurnaceAudio
var ash_vent_audio: AshVentAudio
var ember_audio: EmberAudio
var floor_ambience: FloorAmbience
# Headless gameplay fixtures have no audio audience. Mixer tests opt in.
var enable_floor_audio_in_headless := false
var floor_audio_enabled := true
var enable_hit_audio_in_headless := false
var hit_audio_enabled := true
var hit_audio: HitAudio
var footsteps: Footsteps
var ambient_enabled := true
var effects_level := 100
var master_level := 100
var audio_preferences_path := "user://audio.cfg"
var audio_preference_error := false
var display_preferences_path := "user://display.cfg"
var display_preference_error := false
var window_return_size := Vector2i.ZERO
var window_return_mode := Window.MODE_WINDOWED

func _ready() -> void:
	get_window().title = "Подпечье"
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT
	get_window().size_changed.connect(fit_world_width)
	fit_world_width()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not Art.validate():
		get_tree().quit(1)
		return
	if not ClassDB.class_exists("WatchCore"):
		push_error("WatchCore GDExtension missing. Build Rust library first.")
		get_tree().quit(1)
		return
	core = ClassDB.instantiate("WatchCore")
	build_map_code_form()
	bell_audio = AudioStreamPlayer.new()
	add_child(bell_audio)
	sluice_audio = SluiceAudio.new()
	add_child(sluice_audio)
	furnace_audio=FurnaceAudio.new()
	add_child(furnace_audio)
	ash_vent_audio=AshVentAudio.new()
	add_child(ash_vent_audio)
	ember_audio=EmberAudio.new()
	add_child(ember_audio)
	floor_audio_enabled = DisplayServer.get_name() != "headless" or enable_floor_audio_in_headless
	floor_ambience = FloorAmbience.new()
	add_child(floor_ambience)
	hit_audio_enabled = DisplayServer.get_name() != "headless" or enable_hit_audio_in_headless
	hit_audio = HitAudio.new()
	add_child(hit_audio)
	footsteps=Footsteps.new()
	footsteps.allow_playback=DisplayServer.get_name()!="headless"
	add_child(footsteps)
	bell_warning = BellVoice.sample(false)
	bell_strike = BellVoice.sample(true)
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(quit_after_audio)
	if "--smoke-test" in OS.get_cmdline_user_args():
		smoke_ticks = 0
		core.command("start")
	else:
		var cfg := ConfigFile.new()
		if cfg.load(save_path) == OK:
			core.restore(int(cfg.get_value("meta", "bank", 0)), int(cfg.get_value("meta", "rank", 0)))
		load_audio_preferences()
		load_display_choice()
	refresh()

func refresh() -> void:
	var parsed = JSON.parse_string(core.snapshot())
	if not parsed is Dictionary:
		return
	var previous: Dictionary = state
	state = parsed
	update_pier_fold(previous)
	update_sluice_lift(previous)
	if state.get("mode")!="run" or previous.get("mode")!="run" or state.get("floor")!=previous.get("floor") or state.get("room")!=previous.get("room"):
		clear_keyboard_attack()
	var last_trial = previous.get("ember_trial_offer")
	var this_trial = state.get("ember_trial_offer")
	if this_trial == null:
		ember_receipt_until=-1.0
		ember_receipt=""
	elif last_trial != null and last_trial.status=="fighting" and this_trial.status=="done":
		ember_receipt=str(state.message)
		ember_receipt_until=clock+2.2
	if state.get("forge_speaker") != forge_reply_speaker or state.get("message") != forge_reply_message or state.get("floor")!=previous.get("floor") or state.get("room")!=previous.get("room"):
		forge_reply_speaker=""
		forge_reply_message=""
	if not state.get("book_open"):
		book_press=""
		book_opened_by_pointer=false
	if hearth_press and not hearth_action_available(): hearth_press=false
	if kiln_ledger_open and not kiln_ledger_near(): kiln_ledger_open=false
	if state.get("mode")!="run": book_click_rect=Rect2()
	if state.get("mode")!="run":
		pause_pressed=PAUSE_NO_BUTTON
		paused=false
		controls_open=false
		floor_chart_open=false
		confirm_quit=false
		fire_pending=false
	if previous.get("mode")!=state.get("mode"):
		if title_settings_open: close_title_settings()
		title_settings_entry_pressed=false
		map_code_copied=false
		result_pressed=""
	position.y = ROOM_OFFSET_Y if state.mode=="run" else 32.0
	update_visuals(previous)
	update_bell_audio(previous)
	update_sluice_audio(previous)
	update_furnace_audio(previous)
	ash_vent_audio.sync(previous,state,paused)
	ember_audio.sync(previous,state,paused)
	update_hit_audio(previous)
	var material := footstep_surface(v(state.player)) if state.get("mode")=="run" else ""
	footsteps.sync(previous,state,material,paused or bool(state.get("book_open",false)))
	update_floor_ambience()
	if smoke_ticks < 0 and (int(state.bank) != last_bank or int(state.rank) != last_rank):
		last_bank = int(state.bank)
		last_rank = int(state.rank)
		var cfg := ConfigFile.new()
		cfg.set_value("meta","bank",last_bank)
		cfg.set_value("meta","rank",last_rank)
		cfg.save(save_path)
	queue_redraw()

func fit_world_width() -> void:
	var wide := maxf(0.0,(get_viewport_rect().size.x-WideWorld.W)*0.5)
	position.x=wide
	queue_redraw()

func read_display_choice() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(display_preferences_path)!=OK: return false
	var stored = cfg.get_value("video","fullscreen",false)
	return stored if stored is bool else false

func save_display_choice(fullscreen: bool) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(display_preferences_path)
	cfg.set_value("video","fullscreen",fullscreen)
	return cfg.save(display_preferences_path)==OK

func is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func load_display_choice() -> void:
	if DisplayServer.get_name()=="headless": return
	# Engine video flags are not consistently exposed to the project in 4.4.
	if "--force-windowed" in OS.get_cmdline_user_args():
		get_window().mode=Window.MODE_WINDOWED
		return
	if read_display_choice() and not is_fullscreen():
		window_return_size=get_window().size
		get_window().mode=Window.MODE_FULLSCREEN

func restore_window_size() -> void:
	var window := get_window()
	if window.mode==Window.MODE_WINDOWED and window_return_size.x>0 and window_return_size.y>0:
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen).size
		var target := window_return_size
		if usable.x>0 and usable.y>0: target=target.min(usable)
		window.size=target

func toggle_display_choice() -> void:
	if DisplayServer.get_name()=="headless": return
	var window := get_window()
	if is_fullscreen():
		window.mode=window_return_mode
		restore_window_size.call_deferred()
	else:
		window_return_size=window.size
		window_return_mode=Window.MODE_MAXIMIZED if window.mode==Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
		window.mode=Window.MODE_FULLSCREEN
	display_preference_error=not save_display_choice(is_fullscreen())
	fire_pending=false
	confirm_quit=false
	suppress_fire=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	queue_redraw()

func load_audio_preferences() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(audio_preferences_path) != OK: cfg.clear()
	var enabled = cfg.get_value("sound","ambient",true)
	ambient_enabled = enabled if enabled is bool else true
	var stored = cfg.get_value("sound","effects",100)
	effects_level = int(stored) if stored is int and stored in VOLUME_LEVELS else 100
	stored = cfg.get_value("sound","master",100)
	master_level = int(stored) if stored is int and stored in VOLUME_LEVELS else 100
	apply_effects_gain()
	apply_master_gain()

func toggle_ambient_preference() -> void:
	ambient_enabled = not ambient_enabled
	apply_ambient_pause()
	save_audio_preferences()

func cycle_effects_preference() -> void:
	var step := VOLUME_LEVELS.find(effects_level)
	effects_level = VOLUME_LEVELS[(step+1)%VOLUME_LEVELS.size()]
	apply_effects_gain()
	save_audio_preferences()
	queue_redraw()

func cycle_master_preference() -> void:
	var step := VOLUME_LEVELS.find(master_level)
	master_level = VOLUME_LEVELS[(step+1)%VOLUME_LEVELS.size()]
	apply_master_gain()
	save_audio_preferences()
	queue_redraw()

func apply_master_gain() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if master_level == 0:
		AudioServer.set_bus_mute(bus,true)
	else:
		AudioServer.set_bus_volume_db(bus,linear_to_db(float(master_level)*0.01))
		AudioServer.set_bus_mute(bus,false)

func save_audio_preferences() -> void:
	var cfg := ConfigFile.new()
	cfg.load(audio_preferences_path)
	cfg.set_value("sound","ambient",ambient_enabled)
	cfg.set_value("sound","effects",effects_level)
	cfg.set_value("sound","master",master_level)
	audio_preference_error = cfg.save(audio_preferences_path) != OK
	confirm_quit = false

func apply_effects_gain() -> void:
	var gain := float(effects_level)*0.01
	bell_audio.volume_linear = gain
	sluice_audio.set_effects_gain(gain)
	furnace_audio.set_effects_gain(gain)
	ash_vent_audio.set_effects_gain(gain)
	ember_audio.set_effects_gain(gain)
	hit_audio.set_mix_gain(gain)
	footsteps.set_mix_gain(gain)

func apply_ambient_pause() -> void:
	floor_ambience.suspend(paused or not ambient_enabled)

func footstep_surface(at: Vector2) -> String:
	match int(state.get("floor",0)):
		1:
			# This inset is the paving depicted in forge_oak_deck.webp.
			if upper_deck_role()=="forge" and Rect2(38,108,381,294).has_point(at): return "stone"
			return "timber"
		2: return "salt"
		3: return "ash"
	return ""

func update_hit_audio(previous: Dictionary) -> void:
	if hit_audio_enabled: hit_audio.sync(previous,state,paused)

func update_floor_ambience() -> void:
	if not floor_audio_enabled: return
	var target := int(state.get("floor",0)) if state.get("mode") == "run" else 0
	if target != floor_ambience.floor_number:
		apply_ambient_pause()
		floor_ambience.sync(target)

# The Rust snapshot is authoritative; sound never drives damage or changes the tell.
func bell_phase(snapshot: Dictionary) -> String:
	for enemy in snapshot.enemies:
		var ring = enemy.get("ring")
		if ring != null:
			return "strike" if ring.active else "warning"
	return ""

func update_bell_audio(previous: Dictionary) -> void:
	if state.get("mode") != "run" or state.get("floor") != 2 or previous.get("mode") != "run" or previous.get("floor") != 2 or previous.get("room") != state.get("room"):
		bell_audio.stop()
		bell_audio.stream_paused = paused
		return
	var cue := bell_phase(state)
	var before := bell_phase(previous)
	if cue == before:
		return
	if cue.is_empty():
		if before == "warning": bell_audio.stop()
		return
	# One channel: the impact takes over the wind-up; never stack repeats.
	bell_audio.stream = bell_strike if cue == "strike" else bell_warning
	bell_audio.play()
	bell_cue.emit(cue)

func update_sluice_audio(previous: Dictionary) -> void:
	sluice_audio.sync(previous,state,paused)

func update_furnace_audio(previous: Dictionary) -> void:
	furnace_audio.sync(previous,state,paused)

func read_movement() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))

func toggle_pause() -> void:
	if state.get("mode")!="run": return
	paused=not paused
	map_code_copied=false
	hearth_press=false
	clear_keyboard_attack()
	pause_pressed=PAUSE_NO_BUTTON
	pause_selection=PauseAction.RESUME
	controls_open=false
	floor_chart_open=false
	bell_audio.stream_paused = paused
	sluice_audio.stream_paused = paused
	furnace_audio.stream_paused = paused
	ash_vent_audio.suspend(paused)
	ember_audio.stream_paused = paused
	hit_audio.suspend(paused)
	if paused: footsteps.reset()
	apply_ambient_pause()
	confirm_quit=false
	fire_pending=false
	suppress_fire=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	queue_redraw()

func select_pause_action(index: int) -> void:
	pause_selection = posmod(index,PAUSE_BUTTONS.size())
	if pause_selection!=PauseAction.QUIT: confirm_quit=false
	queue_redraw()

func activate_pause_action(index: int) -> void:
	select_pause_action(index)
	match pause_selection:
		PauseAction.RESUME: toggle_pause()
		PauseAction.MASTER: cycle_master_preference()
		PauseAction.AMBIENCE: toggle_ambient_preference()
		PauseAction.EFFECTS: cycle_effects_preference()
		PauseAction.CONTROLS: set_controls_open(true)
		PauseAction.QUIT:
			if confirm_quit: quit_after_audio()
			else:
				confirm_quit=true
				quit_armed_at=Time.get_ticks_msec()
		PauseAction.DISPLAY: toggle_display_choice()

func set_controls_open(value: bool) -> void:
	if state.get("mode")!="run" or state.get("book_open",false): return
	if value and not paused: toggle_pause()
	controls_open=value
	clear_keyboard_attack()
	pause_pressed=PAUSE_NO_BUTTON
	pause_selection=PauseAction.CONTROLS
	confirm_quit=false
	fire_pending=false
	suppress_fire=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	queue_redraw()

func open_floor_chart() -> void:
	if paused or state.get("mode")!="run" or state.get("book_open",false): return
	toggle_pause()
	floor_chart_open=true

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		title_settings_pressed=-1
		title_settings_entry_pressed=false
		result_pressed=""
		map_code_copied=false
		hearth_press=false
		pause_pressed=PAUSE_NO_BUTTON
		clear_keyboard_attack()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and floor_chart_open:
		floor_chart_open=false
		suppress_fire=true
		queue_redraw()
		return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state.get("mode")=="run" and not paused:
		if state.get("book_open"):
			core.command("close_book")
			refresh()
		paused=true
		pause_selection=PauseAction.RESUME
		bell_audio.stream_paused = true
		sluice_audio.stream_paused = true
		furnace_audio.stream_paused = true
		ash_vent_audio.suspend(true)
		ember_audio.stream_paused = true
		hit_audio.suspend(true)
		footsteps.reset()
		apply_ambient_pause()
		confirm_quit=false
		fire_pending=false
		suppress_fire=true
		queue_redraw()

func quit_after_audio() -> void:
	if quitting: return
	quitting = true
	set_physics_process(false)
	set_process_input(false)
	set_process_unhandled_key_input(false)
	floor_ambience.sync(0)
	bell_audio.stop()
	sluice_audio.stop()
	furnace_audio.stop()
	ash_vent_audio.stop_all()
	ember_audio.stop()
	hit_audio.reset()
	footsteps.reset()
	# Let the mixer release the last playback before the engine closes.
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

func map_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style

func map_button(caption: String, bounds: Rect2, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = bounds.position
	button.size = bounds.size
	button.add_theme_font_size_override("font_size",16)
	var idle := Color("#c99b5f") if primary else Color("#22343b")
	var hover := Color("#e1b577") if primary else Color("#344a50")
	var ink := Color("#25191b") if primary else PALE
	for color_name in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(color_name,ink)
	button.add_theme_stylebox_override("normal",map_style(idle,idle.lightened(0.18)))
	button.add_theme_stylebox_override("hover",map_style(hover,GOLD))
	button.add_theme_stylebox_override("pressed",map_style(hover.darkened(0.12),GOLD))
	button.add_theme_stylebox_override("focus",map_style(Color.TRANSPARENT,GOLD.lightened(0.28)))
	map_code_panel.add_child(button)
	return button

func build_map_code_form() -> void:
	map_code_panel = Control.new()
	map_code_panel.name = "MapCode"
	map_code_panel.hide()
	add_child(map_code_panel)
	map_code_field = LineEdit.new()
	map_code_field.name = "Code"
	map_code_field.position = Vector2(311,303)
	map_code_field.size = Vector2(338,42)
	map_code_field.placeholder_text = "Например, 1A"
	map_code_field.keep_editing_on_text_submit = true
	map_code_field.add_theme_font_size_override("font_size",18)
	map_code_field.add_theme_color_override("font_color",PALE)
	map_code_field.add_theme_color_override("font_placeholder_color",Color("#a8b5ae"))
	map_code_field.add_theme_stylebox_override("normal",map_style(Color("#0b171d"),Color("#576e72")))
	map_code_field.add_theme_stylebox_override("focus",map_style(Color("#0b171d"),GOLD))
	map_code_panel.add_child(map_code_field)
	map_code_error = Label.new()
	map_code_error.name = "Error"
	map_code_error.position = Vector2(311,352)
	map_code_error.text = "Нужны 1–16 знаков: цифры и A–F."
	map_code_error.add_theme_font_size_override("font_size",15)
	map_code_error.add_theme_color_override("font_color",Color("#f3a594"))
	map_code_error.hide()
	map_code_panel.add_child(map_code_error)
	map_code_field.text_changed.connect(func(_value: String): map_code_error.hide())
	map_code_field.text_submitted.connect(start_map_code)
	var start_button := map_button("Спуститься",Rect2(311,394,149,46),true)
	var back_button := map_button("Назад",Rect2(476,394,173,46),false)
	start_button.pressed.connect(func(): start_map_code(map_code_field.text))
	back_button.pressed.connect(close_map_code)
	map_code_field.focus_next = map_code_field.get_path_to(start_button)
	start_button.focus_next = start_button.get_path_to(back_button)
	back_button.focus_next = back_button.get_path_to(map_code_field)
	map_code_field.focus_previous = map_code_field.get_path_to(back_button)
	start_button.focus_previous = start_button.get_path_to(map_code_field)
	back_button.focus_previous = back_button.get_path_to(start_button)

func open_map_code() -> void:
	if state.get("mode") != "hub" or title_settings_open: return
	title_settings_entry_pressed=false
	map_code_error.hide()
	map_code_panel.show()
	map_code_field.grab_focus()
	map_code_field.select_all()
	queue_redraw()

func close_map_code() -> void:
	map_code_panel.hide()
	queue_redraw()

func start_map_code(value: String) -> void:
	if state.get("mode") != "hub" or not map_code_panel.visible: return
	var code := value.strip_edges()
	var valid := code.length() >= 1 and code.length() <= 16
	for i in range(code.length() if valid else 0):
		var cp := code.unicode_at(i)
		if not ((cp >= 48 and cp <= 57) or (cp >= 65 and cp <= 70) or (cp >= 97 and cp <= 102)):
			valid = false
			break
	if not valid:
		map_code_error.show()
		map_code_field.grab_focus()
		return
	close_map_code()
	fire_pending = false
	suppress_fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	core.command("start:" + code)
	refresh()

func book_action_at(point: Vector2) -> String:
	if BOOK_BURN.has_point(point): return "burn"
	if BOOK_RETURN.has_point(point): return "return"
	if BOOK_DEFER.has_point(point): return "close_book"
	return ""

func open_name_book(from_pointer: bool) -> void:
	hearth_press=false
	clear_keyboard_attack()
	fire_pending=false
	suppress_fire=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	book_click_rect=Rect2()
	book_opened_by_pointer=from_pointer
	core.command("book")
	refresh()

func apply_book_action(action: String) -> void:
	clear_keyboard_attack()
	core.command(action)
	book_press=""
	fire_pending=false
	suppress_fire=suppress_fire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	refresh()

func result_copy_rect() -> Rect2:
	match state.get("mode"):
		"dead": return DEFEAT_COPY
		"win": return EPILOGUE_COPY
		_: return Rect2()

func result_action_at(point: Vector2) -> String:
	if result_copy_rect().has_point(point): return "copy"
	if state.get("mode")=="win" and EPILOGUE_RETRY.has_point(point): return "retry"
	return ""

func copy_current_map_code() -> void:
	if not floor_chart_open and not state.get("mode") in ["dead","win"]: return
	var code := str(state.get("seed_text",""))
	if code.length()!=16 or not code.is_valid_hex_number(): return
	if DisplayServer.get_name()!="headless":
		if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD): return
		DisplayServer.clipboard_set(code)
	map_code_copied=true
	queue_redraw()

func draw_code_copy(rect: Rect2) -> void:
	draw_menu_button(rect,"Код скопирован" if map_code_copied else "Копировать код")

func pause_button_at(point: Vector2) -> int:
	if floor_chart_open:
		if FLOOR_CHART_COPY.has_point(point): return PAUSE_CHART_COPY
		return PAUSE_CHART_CLOSE if FLOOR_CHART_CLOSE.has_point(point) else PAUSE_NO_BUTTON
	if controls_open:
		return PAUSE_CONTROLS_BACK if CONTROLS_BACK.has_point(point) else PAUSE_NO_BUTTON
	for idx in PAUSE_BUTTONS.size():
		if PAUSE_BUTTONS[idx].has_point(point): return idx
	return PAUSE_NO_BUTTON

func pause_pointer(event: InputEventMouseButton, point: Vector2) -> void:
	var button := pause_button_at(point)
	fire_pending=false
	suppress_fire=event.pressed
	get_viewport().set_input_as_handled()
	if event.pressed:
		pause_pressed=button
		# Some desktops flag a double-click, others only send two presses.
		if button==PauseAction.QUIT and confirm_quit and (event.double_click or Time.get_ticks_msec()-quit_armed_at<QUIT_MOUSE_GAP_MS):
			pause_pressed=PAUSE_NO_BUTTON
		return
	var pressed := pause_pressed
	pause_pressed=PAUSE_NO_BUTTON
	if button!=pressed or button==PAUSE_NO_BUTTON: return
	match button:
		PAUSE_CHART_COPY: copy_current_map_code()
		PAUSE_CHART_CLOSE: toggle_pause()
		PAUSE_CONTROLS_BACK: set_controls_open(false)
		_: activate_pause_action(button)
	queue_redraw()

func open_title_settings() -> void:
	if state.get("mode")!="hub" or map_code_panel.visible: return
	title_settings_open=true
	title_settings_selection=0
	title_settings_pressed=-1
	title_settings_entry_pressed=false
	fire_pending=false
	queue_redraw()

func close_title_settings() -> void:
	title_settings_open=false
	title_settings_pressed=-1
	title_settings_entry_pressed=false
	queue_redraw()

func title_option_caption(index: int) -> String:
	match index:
		0: return "Общая громкость: %d%% · V" % master_level
		1: return "Звуки окружения: %s" % ("вкл." if ambient_enabled else "выкл.")
		2: return "Эффекты: %d%% · M" % effects_level
		3: return "В окно · F11" if is_fullscreen() else "Во весь экран · F11"
	return "Назад · Esc"

func activate_title_option(index: int) -> void:
	title_settings_selection=index
	match index:
		0: cycle_master_preference()
		1: toggle_ambient_preference()
		2: cycle_effects_preference()
		3: toggle_display_choice()
		4: close_title_settings()
	queue_redraw()

func title_settings_pointer(event: InputEventMouseButton, point: Vector2) -> void:
	var option := -1
	for i in TITLE_OPTIONS.size():
		if TITLE_OPTIONS[i].has_point(point): option=i
	if event.pressed:
		title_settings_pressed=option if not event.double_click else -1
	else:
		var pressed := title_settings_pressed
		title_settings_pressed=-1
		if option>=0 and option==pressed: activate_title_option(option)
	get_viewport().set_input_as_handled()

func clear_keyboard_attack() -> void:
	keyboard_attack_held=false
	keyboard_attack_pending=false

func _input(event: InputEvent) -> void:
	if core == null: return
	if event is InputEventKey and event.physical_keycode==KEY_F11:
		title_settings_pressed=-1
		title_settings_entry_pressed=false
		result_pressed=""
		hearth_press=false
		clear_keyboard_attack()
		pause_pressed=PAUSE_NO_BUTTON
		if event.pressed and not event.echo: toggle_display_choice()
		get_viewport().set_input_as_handled()
		return
	if map_code_panel.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			if not event.echo: close_map_code()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.physical_keycode==KEY_J:
		if not event.pressed:
			keyboard_attack_held=false
		elif not event.echo and not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed and state.get("mode")=="run" and not paused and not state.get("book_open",false):
			keyboard_attack_held=true
			keyboard_attack_pending=true
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	var mouse := get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
	if title_settings_open:
		title_settings_pointer(event,mouse)
		return
	if state.get("mode")=="hub":
		if event.pressed and HUB_SETTINGS.has_point(mouse):
			title_settings_entry_pressed=not event.double_click
			get_viewport().set_input_as_handled()
			return
		if not event.pressed and title_settings_entry_pressed:
			title_settings_entry_pressed=false
			if HUB_SETTINGS.has_point(mouse): open_title_settings()
			get_viewport().set_input_as_handled()
			return
	if position.x>0.5 and (mouse.x<0.0 or mouse.x>=WideWorld.W):
		fire_pending=false
		suppress_fire=event.pressed
		hearth_press=false
		pause_pressed=PAUSE_NO_BUTTON
		book_press=""
		result_pressed=""
		get_viewport().set_input_as_handled()
		return
	if state.get("book_open"):
		suppress_fire=event.pressed
		var action := book_action_at(mouse)
		if event.pressed and event.double_click and book_opened_by_pointer and HEARTH_LABEL.has_point(mouse):
			# The world label overlaps the popup's postpone button.
			book_press=""
		elif event.pressed:
			book_press=action
		elif not action.is_empty() and action==book_press:
			match action:
				"burn": book_click_rect=BOOK_BURN
				"return": book_click_rect=BOOK_RETURN
				"close_book": book_click_rect=BOOK_DEFER
			apply_book_action(action)
		else: book_press=""
		get_viewport().set_input_as_handled()
		return
	if paused:
		pause_pointer(event,mouse)
		return
	if not event.pressed:
		suppress_fire=false
		if not result_pressed.is_empty():
			var action := result_pressed
			result_pressed=""
			if result_action_at(mouse)==action:
				if action=="copy": copy_current_map_code()
				elif action=="retry":
					var old_button := get_global_transform_with_canvas()*EPILOGUE_RETRY
					core.command("retry")
					refresh()
					# The arena has a different canvas offset. Keep a trailing
					# double-click on the old button from chopping in the new run.
					book_click_rect=get_global_transform_with_canvas().affine_inverse()*old_button
			get_viewport().set_input_as_handled()
			return
		var clicked_hearth := hearth_press and HEARTH_LABEL.has_point(mouse) and hearth_action_available()
		hearth_press=false
		if clicked_hearth:
			open_name_book(true)
			get_viewport().set_input_as_handled()
		return
	var trailing_click: bool = event.double_click and book_click_rect.has_point(mouse)
	book_click_rect=Rect2()
	if trailing_click:
		suppress_fire=true
		get_viewport().set_input_as_handled()
		return
	if state.get("mode")!="run":
		var result_action := result_action_at(mouse)
		if not result_action.is_empty():
			result_pressed=result_action
		elif state.get("mode") == "hub" and HUB_MAP_CODE.has_point(mouse):
			open_map_code()
		elif state.get("mode") == "dead" and DEFEAT_RETRY.has_point(mouse):
			core.command("retry")
			refresh()
		elif menu_action_rect().has_point(mouse):
			core.command("start" if state.get("mode")=="hub" else "hub")
			refresh()
		suppress_fire=true
		get_viewport().set_input_as_handled()
	elif hearth_action_available() and HEARTH_LABEL.has_point(mouse):
		hearth_press=true
		fire_pending=false
		suppress_fire=true
		get_viewport().set_input_as_handled()
	elif MINIMAP_PANEL.has_point(mouse):
		open_floor_chart()
		suppress_fire=true
		get_viewport().set_input_as_handled()
	else:
		fire_pending=true

func _physics_process(delta: float) -> void:
	if core == null or paused or state.get("book_open"):
		return
	clock += delta
	effects = effects.filter(func(item): return clock-float(item.started)<float(item.duration))
	corpses = corpses.filter(func(item): return clock-float(item.started)<float(item.duration))
	damage_numbers = damage_numbers.filter(func(item): return clock-float(item.started)<0.72)
	hit_sparks = hit_sparks.filter(func(item): return clock-float(item.started)<0.22)
	if smoke_ticks >= 0:
		core.step(delta,Vector2.RIGHT,Vector2(700,300),true)
		refresh()
		smoke_ticks += 1
		if smoke_ticks >= 12:
			var ok: bool = state.mode == "run" and state.floor == 1 and state.room == 0 and state.enemies.size() > 0 and state.player.x > 480.0
			if ok: print("PODPECHYE_SMOKE_OK v1 ticks=12 floor=1 room=0")
			else: push_error("Smoke test did not advance in the first combat room")
			get_tree().quit(0 if ok else 1)
		return
	var motion := read_movement()
	var mouse := not suppress_fire and (fire_pending or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var keyboard := keyboard_attack_held or keyboard_attack_pending
	var aim := get_local_mouse_position()
	if keyboard and not mouse:
		var facing := motion.normalized() if motion.length_squared()>0.01 else v(state.get("move_aim",{"x":1.0,"y":0.0}))
		aim=v(state.player)+facing*2000.0
	fire_pending=false
	keyboard_attack_pending=false
	core.step(delta,motion,aim,mouse or keyboard)
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if core == null or map_code_panel.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if title_settings_open:
		title_settings_pressed=-1
		match event.physical_keycode:
			KEY_ESCAPE, KEY_F10: close_title_settings()
			KEY_UP: title_settings_selection=posmod(title_settings_selection-1,TITLE_OPTIONS.size())
			KEY_DOWN: title_settings_selection=posmod(title_settings_selection+1,TITLE_OPTIONS.size())
			KEY_TAB: title_settings_selection=posmod(title_settings_selection+(-1 if event.shift_pressed else 1),TITLE_OPTIONS.size())
			KEY_ENTER, KEY_KP_ENTER: activate_title_option(title_settings_selection)
			KEY_V: activate_title_option(0)
			KEY_M: activate_title_option(2)
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if state.get("mode")=="hub" and event.physical_keycode==KEY_F10 and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:
		open_title_settings()
		get_viewport().set_input_as_handled()
		return
	if paused: pause_pressed=PAUSE_NO_BUTTON
	if state.get("book_open"):
		match event.physical_keycode:
			KEY_ESCAPE: apply_book_action("close_book")
			KEY_1: apply_book_action("burn")
			KEY_2: apply_book_action("return")
		get_viewport().set_input_as_handled()
		return
	if not paused and event.physical_keycode==KEY_B and state.get("near_name"):
		open_name_book(false)
		return
	if event.physical_keycode==KEY_C and (event.ctrl_pressed or event.meta_pressed) and (floor_chart_open or state.get("mode") in ["dead","win"]):
		copy_current_map_code()
		get_viewport().set_input_as_handled()
		return
	if floor_chart_open:
		if event.physical_keycode in [KEY_TAB,KEY_ESCAPE]: toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if not paused and state.get("mode")=="run" and event.physical_keycode==KEY_TAB:
		open_floor_chart()
		get_viewport().set_input_as_handled()
		return
	if state.get("mode")=="run" and event.physical_keycode==KEY_F1:
		set_controls_open(not controls_open)
		return
	if event.physical_keycode==KEY_ESCAPE and state.get("mode")=="run":
		if controls_open: set_controls_open(false)
		else: toggle_pause()
		return
	if paused:
		if controls_open:
			if event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]: set_controls_open(false)
		else:
			match event.physical_keycode:
				KEY_UP: select_pause_action(pause_selection-1)
				KEY_DOWN: select_pause_action(pause_selection+1)
				KEY_TAB: select_pause_action(pause_selection+(-1 if event.shift_pressed else 1))
				KEY_ENTER, KEY_KP_ENTER: activate_pause_action(pause_selection)
				KEY_M: activate_pause_action(PauseAction.EFFECTS)
				KEY_V: activate_pause_action(PauseAction.MASTER)
		get_viewport().set_input_as_handled()
		return
	var action := ""
	match event.physical_keycode:
		KEY_ENTER: action = "start" if state.get("mode") == "hub" else "hub"
		KEY_T:
			if state.get("mode") == "hub": open_map_code()
			elif state.get("mode") in ["dead","win"]: action = "retry"
		KEY_R: action = "reload"
		KEY_SPACE:
			var direction := read_movement()
			action = "dash:%f:%f" % [direction.x,direction.y]
		KEY_Q: action = "active"
		KEY_E: action = "interact"
		KEY_G: action = "tune"
		KEY_F:
			if kiln_ledger_near():
				kiln_ledger_open=not kiln_ledger_open
				get_viewport().set_input_as_handled()
				queue_redraw()
			else: action = "talk_forge"
		KEY_F2: debug_hitboxes = not debug_hitboxes
		KEY_ESCAPE: get_tree().quit()
	if action != "":
		forge_reply_speaker=""
		forge_reply_message=""
		core.command(action)
		refresh()
		if action == "talk_forge":
			var speaker = state.get("forge_speaker")
			var reply := str(state.get("message",""))
			if (speaker == "darya" and reply.begins_with("Дарья: ")) or (speaker == "smith" and reply.begins_with("Кузнец: ")):
				forge_reply_speaker=speaker
				forge_reply_message=reply

func v(obj: Dictionary) -> Vector2:
	return Vector2(float(obj.x),float(obj.y))

func txt(value: String, p: Vector2, size: int = 18, color: Color = PALE) -> void:
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func bar(p: Vector2, w: float, ratio: float, color: Color, h: float = 8.0) -> void:
	draw_rect(Rect2(p-Vector2(2,2),Vector2(w+4,h+4)),Color("#110e18"))
	draw_rect(Rect2(p,Vector2(w,h)),Color("#342a2b"))
	draw_rect(Rect2(p,Vector2(w*clampf(ratio,0,1),h)),color)

func enemy_sheet(e: Dictionary, floor_number: int) -> String:
	match int(e.kind):
		0: return ["wicker","salt_breaker","kiln_hound"][clampi(floor_number-1,0,2)]
		1: return ["salt_widow","salt_weigher","ash_mourner"][clampi(floor_number-1,0,2)]
		2: return "gatekeeper" if floor_number==1 else "chained_bell"
		_: return "furnace"

func enemy_size(sheet: String) -> Vector2:
	match sheet:
		"lieutenant": return Vector2(142,105)
		"gatekeeper","chained_bell": return Vector2(144,144)
		"furnace": return Vector2(174,174)
		"wolf": return Vector2(90,71)
		"wicker","salt_breaker": return Vector2(88,88)
		"salt_widow","salt_weigher": return Vector2(80,80)
		"kiln_hound": return Vector2(102,102)
		"ash_mourner": return Vector2(84,84)
		_: return Vector2(82,65)

func add_fx(clip: String, p: Vector2, size: Vector2, duration: float, angle: float = 0.0) -> void:
	effects.append({"clip":clip,"p":p,"size":size,"duration":duration,"started":clock,"angle":angle})

func start_hero(clip: String, duration: float) -> void:
	hero_action = clip
	hero_started = clock
	hero_duration = duration

func update_visuals(previous: Dictionary) -> void:
	if previous.is_empty() or previous.get("mode") != state.get("mode"):
		mode_started = clock
		hero_action = ""
		hero_moving = false
		enemy_actions.clear()
		corpses.clear()
		effects.clear()
		broken.clear()
		damage_numbers.clear()
		hit_sparks.clear()
		cover_hint_until = -1.0
		first_combat_tip = ""
		first_combat_seen.clear()
		furnace_cooling_started = -1.0
		return
	if state.mode != "run":
		return
	if previous.floor != state.floor or previous.room != state.room:
		hero_action = ""
		hero_moving = false
		enemy_actions.clear()
		corpses.clear()
		effects.clear()
		broken.clear()
		damage_numbers.clear()
		hit_sparks.clear()
		cover_hint_until = -1.0
		first_combat_tip = ""
		furnace_cooling_started = -1.0
		return
	if in_furnace_hall() and bool(room_data().cleared) and furnace_cooling_started<0.0:
		var old_rooms: Array = previous.get("map",[])
		if int(state.room)<old_rooms.size() and not bool(old_rooms[int(state.room)].cleared):
			furnace_cooling_started=clock
	var p := v(state.player)
	if state.time>previous.time:
		hero_moving = p.distance_to(v(previous.player)) > 0.2
	if int(state.release_id)!=int(previous.release_id) and int(state.weapon.kind)==1:
		add_fx("rune",v(state.strike_origin)+Vector2(0,10),Vector2(90,52),0.30)
	if float(state.dash)>float(previous.dash)+0.02:
		first_combat_tip = ""
		dash_from = v(previous.player)
		dash_to = p
		start_hero("dash",0.20)
		var dash_direction := dash_to-dash_from
		if dash_direction.length_squared()<0.01: dash_direction=v(state.move_aim)
		add_fx("dash",dash_from,Vector2(115,66),0.35,dash_direction.angle())
	if float(state.hp)<float(previous.hp)-0.01:
		start_hero("hurt",0.27)
		add_fx("impact",p,Vector2(68,39),0.22)
	if int(state.active)<int(previous.active):
		add_fx("heal",p,Vector2(112,64),0.65)
	if int(state.passive)>int(previous.passive) or state.weapon != previous.weapon:
		add_fx("pickup",p,Vector2(100,57),0.55)

	if float(state.time)>float(previous.time):
		for contact in state.get("cover_hits",[]):
			add_fx("impact",v(contact),Vector2(63,37),0.26)
			if is_watchhouse(): cover_hint_until=clock+2.2
		for hit in state.hits:
			var hp := v(hit.p)
			var cracked := bool(hit.get("shatter",false))
			var through := bool(hit.get("through",false))
			var counter := bool(hit.get("counter",false))
			damage_numbers.append({"p":hp,"damage":float(hit.damage),"started":clock,"killed":bool(hit.killed),"shatter":cracked,"through":through,"counter":counter})
			hit_sparks.append({"p":hp,"started":clock,"shatter":cracked,"through":through,"counter":counter})
	if float(state.time)>float(previous.time): update_first_combat_tip()
	var old_enemies: Dictionary = {}
	for e in previous.enemies:
		old_enemies[int(e.id)] = e
	var live: Dictionary = {}
	for e in state.enemies:
		var id: int = int(e.id)
		live[id] = true
		var ep := v(e.p)
		var sheet := enemy_sheet(e,int(state.floor))
		var old: Dictionary = old_enemies.get(id,{})
		if not old.is_empty():
			if old.get("melee")!=null and e.get("melee")==null and float(e.hp)>=float(old.hp)-0.01:
				enemy_actions[id] = {"clip":"attack","started":clock-0.15,"duration":0.28}
			elif sheet in ["salt_weigher","ash_mourner"] and old.get("windup")!=null and e.get("windup")==null and float(e.hp)>=float(old.hp)-0.01:
				enemy_actions[id] = {"clip":"attack","started":clock,"duration":0.19}
			elif e.get("melee")==null and old.get("melee")==null and float(e.cd)>float(old.cd)+0.01:
				var clip: String = "cast" if sheet == "furnace" else "attack"
				enemy_actions[id] = {"clip":clip,"started":clock,"duration":0.48}
			if float(e.hp)<float(old.hp)-0.01:
				enemy_actions[id] = {"clip":"hurt","started":clock,"duration":0.22}
				add_fx("impact",ep,Vector2(80,46),0.24)
			if not enemy_actions.has(id):
				enemy_actions[id] = {"clip":"","started":clock,"duration":0.0}
			var current: Dictionary = enemy_actions[id]
			current["moving"] = ep.distance_to(v(old.p))>0.15
			enemy_actions[id] = current
	for id in old_enemies:
		if not live.has(id):
			var e: Dictionary = old_enemies[id]
			var sheet := enemy_sheet(e,int(state.floor))
			var ep := v(e.p)
			corpses.append({"sheet":sheet,"p":ep,"started":clock,"duration":1.1 if int(e.kind)>=2 else 0.72,"flip":ep.x>p.x})
			enemy_actions.erase(id)
			add_fx("impact",ep,Vector2(75,43),0.25)
	var live_crates: Dictionary = {}
	for c in state.crates:
		live_crates[v(c.p)] = true
	for c in previous.crates:
		var cp := v(c.p)
		if not live_crates.has(cp):
			broken.append(cp)
			add_fx("explosion",cp,Vector2(78,45),0.45)

func prop(name: String, p: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	Art.still(self,"environment",name,p,size,tint)

func icon(name: String, p: Vector2, size: float = 34.0, tint: Color = Color.WHITE) -> void:
	Art.still(self,"ui",name,p,Vector2(size,size),tint)

func flooded_forge_anchor() -> Variant:
	if state.get("mode") == "run" and int(state.get("floor",0)) == 1 and int(room_data().get("kind",0)) == 2:
		return Vector2(291,226)
	return null

func draw_floor() -> void:
	var floor_number: int = clampi(int(state.get("floor",1)),1,3)
	var forge: Variant = flooded_forge_anchor()
	var deck_role := upper_deck_role()
	draw_rect(Rect2(38,108,884,450),Color("#25232c"))
	if uses_flooded_art():
		var tone := Color("#d0d5d4")
		if is_watchhouse(): tone = Color.WHITE
		elif deck_role=="forge": tone=Color("#f1e6d1")
		elif deck_role=="store": tone=Color("#cfd9d6")
		var vista := detour_vista()
		var sluice := not sluice_vista().is_empty()
		if deck_role=="canopy": tone=Color("#9aa7b0")
		elif deck_role=="yard": tone=Color("#b6c0bf")
		FloodedStreet.deck(self,tone,forge == null and vista.is_empty() and not sluice,deck_role)
		if sluice: FloodedStreet.sluice_spill(self)
		if not vista.is_empty(): FloodedStreet.detour_spill(self,int(vista.cell))
	else:
		LowerFloors.floor_surface(self,floor_number)

	# Flat floor detail is always under actors.
	draw_rect(Rect2(38,108,884,450),Color(0.07,0.05,0.11,0.10))
	var hearth_light := watchhouse_light()
	if not hearth_light.is_empty(): FloodedStreet.draw_watchhouse_light(self,hearth_light)
	if forge != null:
		FloodedStreet.forge_reflection(self,forge,float(state.get("time",0.0)))
	elif floor_number==1 and detour_deck_role().is_empty() and deck_role!="store":
		prop("skull",Vector2(870,497),Vector2(36,36))
		prop("foliage",Vector2(99,179),Vector2(36,36))
	elif floor_number==3:
		prop("mushrooms",Vector2(99,179),Vector2(31,31),Color("#aba394"))

	# The threshold is part of the floor, including under the hero at an open door.
	var room := room_data()
	if not room.is_empty():
		for d in [1,2,3]:
			if int(room.doors[d])<0: continue
			var center := Vector2(480,557) if d==2 else Vector2(38 if d==3 else 922,333)
			var sill := Vector2(96,27) if d==2 else Vector2(27,96)
			if floor_number == 1: prop("floor0",center,sill,wall_tint().darkened(0.18))
			else: LowerFloors.threshold(self,floor_number,center,sill)

		for d in 4:
			var label := route_label(d)
			if label != "Соляной обход": continue
			draw_salt_threshold(d)

func route_label(direction: int) -> String:
	var room := room_data()
	if room.is_empty() or int(state.floor) != 1: return ""
	var id := int(state.room)
	if (id == 0 and direction == 0) or (id == 1 and direction == 2):
		return "Соляной обход"
	if (id == 0 and direction == 1) or (id == 3 and direction == 3):
		return "Короткий настил" if int(room.doors[direction]) >= 0 else "Настил поднят"
	return ""

func draw_salt_threshold(direction: int) -> void:
	var gate: Vector2 = [Vector2(480,124),Vector2(906,333),Vector2(480,546),Vector2(54,333)][direction]
	var along: Vector2 = [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT][direction]
	var across := Vector2(-along.y,along.x)
	var base := Color("#4d615d")
	var edge := Color("#8aa4a0")
	for i in range(4):
		var center := gate+along*(6.0+i*9.0)
		draw_line(center-across*39,center+across*39,base.darkened(i*0.06),7.0)
		draw_line(center-across*39-along*3,center+across*39-along*3,edge,1.0,true)

func floor_visual_id() -> String:
	if state.get("mode") != "run":
		return ""
	match int(state.get("floor",0)):
		1: return "pier"
		2: return "salt"
		3: return "underfloor"
	return ""

func uses_flooded_art() -> bool:
	var mode: String = state.get("mode","")
	return mode == "hub" or (mode == "run" and int(state.get("floor",0)) == 1)

func is_watchhouse() -> bool:
	return state.get("mode") == "run" and int(state.get("floor",0)) == 1 and int(state.get("room",-1)) == 0

func room_data() -> Dictionary:
	return state.map[int(state.room)] if state.get("mode")=="run" and not state.map.is_empty() else {}

func wall_tint() -> Color:
	return [Color("#bbb4a7"),Color("#c2a8ab"),Color("#a99ab9")][clampi(int(state.get("floor",1))-1,0,2)]

# Direction order mirrors Rust's door check: north, east, south, west.
const GATE_LIPS := [Vector2(480,124),Vector2(906,333),Vector2(480,546),Vector2(54,333)]
const GATE_OUT := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]

func gate_status(source: Dictionary, target: Dictionary, keys: int) -> String:
	if not bool(source.get("cleared",false)): return "combat"
	if bool(target.get("locked",false)): return "key_ready" if keys>0 else "locked"
	return "open"

func room_gate(direction: int) -> Dictionary:
	var source := room_data()
	if source.is_empty() or direction<0 or direction>=4: return {}
	var dest := int(source.doors[direction])
	if dest<0 or dest>=state.map.size(): return {}
	return {"destination":dest,"status":gate_status(source,state.map[dest],int(state.keys))}

func deck_gate_view(direction: int) -> Dictionary:
	if not uses_flooded_art() or state.get("mode")!="run": return {}
	var gate := room_gate(direction)
	if gate.is_empty() or int(pier_bridge_view().get("direction",-1))==direction: return {}
	return gate_surface(direction,gate)

func lower_gate_view(direction: int) -> Dictionary:
	if state.get("mode")!="run" or int(state.get("floor",0)) not in [2,3]: return {}
	var gate := room_gate(direction)
	if gate.is_empty(): return {}
	var result := gate_surface(direction,gate)
	result["material"]="salt_stone" if int(state.floor)==2 else "charred_frame"
	return result

func gate_surface(direction: int, gate: Dictionary) -> Dictionary:
	var status := str(gate.status)
	return {"lip":GATE_LIPS[direction],"outward":GATE_OUT[direction],
		"span":100.0 if direction%2==0 else 96.0,
		"barred":status!="open","has_lock":status in ["locked","key_ready"],
		"key_ready":status=="key_ready"}

func door_hint() -> String:
	if state.get("mode")!="run" or paused or state.get("book_open"): return ""
	var player := v(state.player)
	for d in 4:
		if player.distance_squared_to(GATE_LIPS[d])>85.0*85.0: continue
		match room_gate(d).get("status",""):
			"locked": return "Нужен ключ, чтобы открыть кладовую."
			"key_ready": return "Ключ есть. Войди в проём, замок откроется сам."
	return ""

func draw_passage_marks() -> void:
	for d in 4:
		if room_gate(d).get("status","")!="open": continue
		var outward: Vector2 = GATE_OUT[d]
		var side := outward.orthogonal()
		var center: Vector2 = GATE_LIPS[d]-outward*16.0
		var shape := PackedVector2Array([center-outward*6.0-side*12.0,
			center+outward*3.0,center-outward*6.0+side*12.0])
		draw_polyline(shape,Color("#243030"),5.0,true)
		draw_polyline(shape,Color("#b2c8b7"),2.0,true)

func draw_wall(direction: int) -> void:
	var gate := room_gate(direction)
	var exists := not gate.is_empty()
	var physical_door := exists or route_label(direction) == "Настил поднят"
	var status := str(gate.get("status",""))
	var deck_gate := deck_gate_view(direction)
	var deep_gate := lower_gate_view(direction)
	var column := Art.wall_column(status=="open",status in ["locked","key_ready"],physical_door)
	var depth := clampi(int(state.get("floor",1)),1,3)
	var tint := Color("#a8b5b2") if depth == 1 else LowerFloors.tint(depth)
	if direction==0:
		if depth == 1:
			FloodedStreet.rear(self,not detour_vista().is_empty() or not sluice_vista().is_empty())
		else:
			LowerFloors.rear(self,depth,in_furnace_hall())
		if not deck_gate.is_empty():
			FloodedStreet.draw_deck_gate(self,deck_gate)
		elif not deep_gate.is_empty():
			LowerFloors.draw_gate(self,deep_gate)
		elif exists:
			Art.north_wall(self,column,Vector2(480,94),Vector2(105,66),tint)
		return

	var south := direction==2
	var axis := Vector2.RIGHT if south else Vector2.DOWN
	var center := Vector2(480,557) if south else Vector2(38 if direction==3 else 922,333)
	var half_span := 456.0 if south else 214.0
	var gate_span := 200.0 if physical_door else 0.0
	if not deck_gate.is_empty(): gate_span=float(deck_gate.span)+24.0
	if not deep_gate.is_empty(): gate_span=float(deep_gate.span)+26.0
	var segment := (half_span-gate_span*0.5)/(4.0 if south else 2.0)
	var angle := 0.0 if south else PI*0.5
	var thickness := 27.0
	for side in [-1,1]:
		for i in (4 if south else 2):
			var offset: float = side*(gate_span*0.5+(i+0.5)*segment)
			if uses_flooded_art():
				FloodedStreet.rail(self,center+axis*offset,segment+1,thickness,angle)
			else:
				LowerFloors.rail(self,depth,center+axis*offset,segment+1,thickness,angle)
	if physical_door:
		var bridge := pier_bridge_view()
		if int(bridge.get("direction",-1)) == direction:
			FloodedStreet.draw_pier_hinge(self,bridge)
		elif not deck_gate.is_empty():
			FloodedStreet.draw_deck_gate(self,deck_gate)
		elif not deep_gate.is_empty():
			LowerFloors.draw_gate(self,deep_gate)
		else:
			Art.wall_cap(self,column,center,gate_span,thickness,angle,tint)

func cover_material_view(feet: Vector2, floor_number: int) -> Dictionary:
	return CoverWear.view(feet,floor_number)

func cover_visual_state(hp: float) -> int:
	return CoverWear.stage(hp)

func prop_at_feet(name: String, feet: Vector2, limit: Vector2, tint: Color = Color.WHITE) -> void:
	var size: Vector2 = Art.prop_size(name,limit)
	prop(name,feet+Vector2(0,-size.y*0.5),size,tint)

func deep_room_dressing() -> Array:
	var room := room_data()
	if room.is_empty():
		return []
	return DeepDressing.pieces(int(state.floor),int(state.room),int(room.kind))

func world_props() -> Array:
	var forge: Variant = flooded_forge_anchor()
	var result: Array = [] if forge != null or int(state.get("floor",1)) != 1 or not detour_deck_role().is_empty() else [
		{"y":210.0,"type":"prop","name":"pot","p":Vector2(112,210),"size":Vector2(47,55)},
		{"y":502.0,"type":"prop","name":"candles","p":Vector2(115,502),"size":Vector2(49,58)}
	]
	var room := room_data()
	if room.is_empty(): return result
	match int(room.kind):
		1:
			var offer = state.get("ember_trial_offer")
			if int(state.floor)==1:
				result.clear()
				result.append({"y":PierSupplies.SHELF_FEET.y,"type":"flooded_supply_shelf","p":PierSupplies.SHELF_FEET})
			elif offer == null:
				result.append({"y":224.0,"type":"prop","name":"chest","p":Vector2(480,224),"size":Vector2(95,94)})
			else:
				result.append({"y":224.0,"type":"ash_coffer","p":Vector2(480,224)})
				var feet := v(offer.p)
				result.append({"y":feet.y,"type":"ember_brazier","p":feet,"status":offer.status})
		2:
			if forge != null:
				result.append({"y":forge.y,"type":"forge_bench","p":forge})
			else:
				var style := "salt_workshop" if int(state.floor) == 2 else "ash_workshop"
				result.append({"y":252.0,"type":style,"p":Vector2(347,252)})
			if state.get("smith_position") != null:
				var feet := v(state.smith_position)
				result.append({"y":feet.y,"type":"smith","p":feet})
	return result

func draw_exits() -> void:
	var room := room_data()
	if room.is_empty(): return
	var centers := [Vector2(480,177),Vector2(854,333),Vector2(480,504),Vector2(106,333)]
	for d in range(4):
		var next: int = int(room.doors[d])
		var label := route_label(d)
		if not label.is_empty():
			var tag_center: Vector2 = [Vector2(480,72),Vector2(831,264),Vector2(480,497),Vector2(130,264)][d]
			var text_width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
			var tone := Color("#d6e9e6") if d % 2 == 0 else (Color("#b9aaa0") if next < 0 else GOLD)
			draw_rect(Rect2(tag_center-Vector2(text_width*0.5+7,11),Vector2(text_width+14,22)),Color("#181f24"))
			txt(label,tag_center+Vector2(-text_width*0.5,5),14,tone)
		if next < 0: continue
		var target: Dictionary = state.map[next]
		var p: Vector2 = centers[d]
		var status := str(room_gate(d).get("status",""))
		if status=="locked": icon("key",p,25,Color("#96948a"))
		elif status=="key_ready": icon("key",p,25,Color("#f1cb8b"))
		elif int(target.kind)==3: icon("boss",p,26)
		elif int(target.kind)==2: icon("merchant",p,26)
		elif int(target.kind)==1: icon("chest",p,26)
	if int(room.kind)==2:
		if state.get("smith_offer") == null and not (darya_is_present() and darya_prompt_visible(v(state.darya_position))):
			if state.get("smith_position") != null:
				var sign := "Подойди к кузнецу"
				var widths := font.get_string_size(sign,HORIZONTAL_ALIGNMENT_LEFT,-1,16)
				txt(sign,v(state.smith_position)+Vector2(-widths.x*0.5,31),16,PALE)

func forge_offer_lines(offer: Dictionary) -> Array[String]:
	match offer.status:
		"done": return ["На этом этаже оружие уже улучшено."]
		"max": return ["Это оружие уже высшего тира."]
	var first := "Сила: урон %.1f → %.1f" % [float(offer.before),float(offer.after)]
	var second := "Темп: интервал %.2f → %.2f с" % [float(offer.interval),float(offer.interval_tuned)]
	var price := "Один выбор · %d оск." % int(offer.cost)
	if offer.status == "ready":
		first="E · "+first
		second="G · "+second
		var heal := float(offer.heal)
		if heal>=0.1: price += "   ·   лечит до %d HP" % ceili(heal)
	else:
		price += "   ·   не хватает %d" % int(offer.missing)
	return [first,second,price]

func draw_forge_offer() -> void:
	var offer = state.get("smith_offer")
	if offer == null or paused or state.get("book_open"): return
	var lines := forge_offer_lines(offer)
	var panel := Rect2(65,443,384,89 if lines.size() > 1 else 42)
	draw_rect(panel,Color("#181f25"))
	draw_rect(panel,Color("#8d7651"),false,1.5)
	for index in lines.size():
		var color := PALE
		if offer.status=="ready" and index<2: color=GOLD if index==0 else Color("#b1d4c9")
		txt(lines[index],panel.position+Vector2(13,25+index*24),16,color)

func cache_reward_caption(choice: String) -> String:
	if choice == "brew":
		return "Фляга полна" if int(state.active) >= 255 else "До 20 здоровья и +20% урона на 4 с · Q"
	if int(state.passive) >= 12:
		return "Оберегов уже 12 · вместо него 1 осколок"
	return "+4,5% к базовому урону до конца забега"

func upper_cache_trays() -> Array:
	var slots = state.get("cache_slots")
	if state.get("mode")!="run" or int(state.get("floor",0))!=1 or slots==null:
		return []
	var trays: Array = []
	var used := bool(room_data().get("cache_used",true))
	for i in slots.size():
		var choice := "charm" if i==0 else "brew"
		trays.append({"p":v(slots[i]),"choice":choice,"available":not used,
			"selected":not used and state.get("cache_target")==choice})
	return trays

func draw_cache_cloth(feet: Vector2, taken: bool) -> void:
	var cloth := PackedVector2Array([
		feet+Vector2(-39,-17),feet+Vector2(37,-17),
		feet+Vector2(46,12),feet+Vector2(-45,12),
	])
	draw_ellipse_shadow(feet+Vector2(0,6),42.0)
	draw_colored_polygon(cloth,Color("#543a36") if not taken else Color("#39373a"))
	cloth.append(cloth[0])
	draw_polyline(cloth,Color("#937757") if not taken else Color("#665b54"),1.5)
	for x in [-30.0,-21.0,21.0,30.0]:
		var center := feet+Vector2(x,-2)
		draw_colored_polygon(PackedVector2Array([
			center+Vector2(-3,0),center+Vector2(0,-6),
			center+Vector2(3,0),center+Vector2(0,6),
		]),Color("#bc9669") if not taken else Color("#5d5148"))
	for x in range(-39,40,6):
		draw_line(feet+Vector2(x,12),feet+Vector2(x,15),Color("#806b50"),1)

func draw_cache_slot(feet: Vector2, choice: String) -> void:
	var selected: bool = state.get("cache_target") == choice
	var remedy := choice == "brew"
	var tint := Color("#9cbdac") if remedy else GOLD
	for i in range(4):
		draw_circle(feet-Vector2(0,12),40.0-float(i)*9.0,Color(tint.r,tint.g,tint.b,0.025))
	icon("brew" if remedy else "amulet",feet-Vector2(0,19),34)
	var tag := ("Отвар" if remedy else "Оберег") + (" · F" if selected else "")
	var tag_width := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var rect := Rect2(feet+Vector2(-52,18),Vector2(104,26))
	draw_rect(rect,Color("#172326"))
	draw_rect(rect,tint if selected else Color("#586963"),false,1)
	txt(tag,feet+Vector2(-tag_width*0.5,36),15,tint if selected else PALE)

func draw_pickup(item: Dictionary) -> void:
	var p := v(item.p)
	var kind: int = int(item.kind)
	var names := ["shard","axe","amulet","brew","key"]
	var bob: float = sin(clock*4.0+p.x*0.02)*3.0
	if kind==1:
		var colors := [PALE,GREEN,Color("#c787ff")]
		var tint: Color = colors[clampi(int(item.weapon.tier)-1,0,2)]
		draw_circle(p+Vector2(0,5),18.0,Color(tint.r,tint.g,tint.b,0.13))
		Art.weapon_sprite(self,int(item.weapon.kind),p+Vector2(0,-11+bob),49.0)
	else:
		icon(names[kind],p+Vector2(0,-7+bob),28)

func pickup_combat_footer() -> Dictionary:
	# The trial is a live fight in a normally cleared cache; the weapon can
	# still be swapped, but its full comparison must not replace the warning.
	var trial = state.get("ember_trial_offer")
	var index = state.get("pickup_target")
	if trial==null or trial.status!="fighting" or index==null: return {}
	var w: Dictionary=state.pickups[int(index)].weapon
	var quoted = state.get("pickup_damage")
	return {"note":EmberBrazier.caption(trial),
		"weapon":"E · %s · T%d" % [w.name,int(w.tier)],
		"comparison":("Урон сейчас %.1f → %.1f" % [float(state.current_damage),float(quoted)] if quoted!=null
			else "Интервал %.2f с" % float(w.cooldown))}

func draw_weapon_card(item: Dictionary) -> void:
	var w: Dictionary = item.weapon
	var old: Dictionary = state.weapon
	txt("E · %s · T%d" % [w.name,int(w.tier)],Vector2(40,606),18,GOLD)
	txt("Заменит: "+str(old.name),Vector2(40,637),15,PALE)
	var quoted = state.get("pickup_damage")
	var comparison := "Интервал %.2f → %.2f с" % [old.cooldown,w.cooldown]
	if quoted != null:
		comparison = "Урон сейчас %.1f → %.1f    " % [float(state.current_damage),float(quoted)] + comparison
	txt(comparison,Vector2(389,606),15,PALE)
	txt(weapon_detail(item),Vector2(389,637),15,GREEN)

func weapon_detail(item: Dictionary) -> String:
	var w: Dictionary = item.weapon
	var detail := "Дальность %d" % int(w.range)
	if int(w.magazine)>0:
		detail += "   Болты %d/%d" % [int(item.ammo),int(w.magazine)]
		if int(w.kind)==2 and int(w.variant)==1:
			detail += "   Сквозь обычного врага: 55% второй цели"
	elif int(w.kind)==1 and int(w.variant)==1:
		detail += "   Иней: повторный выстрел +25% по обычным врагам"
	elif int(w.kind)==1 and int(w.variant)==0:
		detail += "   Замедляет врага"
	return detail

func draw_item_hint() -> void:
	var nearest: Dictionary = {}
	var distance := 94.0
	for item in state.pickups:
		if int(item.kind) not in [2,3]: continue
		var d := v(item.p).distance_to(v(state.player))
		if d<distance:
			nearest=item
			distance=d
	if nearest.is_empty(): return
	var tip := "Отвар · Q: +20 HP, +20% урона на 4 с"
	if int(nearest.kind)==2:
		tip = "Оберег · +4,5% урона" if int(state.passive)<12 else "Лишний оберег · +1 осколок"
	var p := v(nearest.p)
	var at := Vector2(clampf(p.x-128,30,657),clampf(p.y-57,73,493))
	draw_rect(Rect2(at,Vector2(273,24)),INK)
	txt(tip,at+Vector2(7,17),13,GREEN)

func ferryman_pose() -> Dictionary:
	var sheet := "ferryman"
	var clip := "walk" if hero_moving else "idle"
	var frame := Art.loop_frame(sheet,clip,clock,10.0 if hero_moving else 5.0)
	var direction: Vector2 = v(state.attack_aim) if state.attacking else v(state.aim)
	var elapsed := clock-hero_started
	var is_dashing := hero_action=="dash" and elapsed<hero_duration
	if is_dashing:
		direction=(dash_to-dash_from).normalized() if dash_to.distance_squared_to(dash_from)>0.01 else v(state.move_aim)
	var flip := direction.x<0.0
	var side := -1.0 if flip else 1.0
	var rotation := 0.0
	var travel := Vector2.ZERO
	if hero_action=="hurt" and elapsed<hero_duration:
		clip="hurt"
		frame=0
		rotation=-side*0.12*(1.0-elapsed/hero_duration)
	elif is_dashing:
		clip="walk"
		frame=Art.progress_frame(sheet,clip,elapsed/hero_duration)
		rotation=side*0.22*(1.0-elapsed/hero_duration)
	elif state.attacking:
		clip="strike"
		var phase := float(state.attack_phase)
		var release := float(state.weapon.release_phase)
		if phase<release*0.35: frame=0
		elif phase<release: frame=1
		elif phase<release+(1.0-release)*0.46: frame=2
		else: frame=3
		travel=direction*(3.0 if frame==2 else 0.0)
	return {"clip":clip,"frame":frame,"direction":direction,"flip":flip,"side":side,"rotation":rotation,"travel":travel}

func draw_hero(p: Vector2) -> void:
	var pose := ferryman_pose()
	var direction: Vector2 = pose.direction
	var side: float = pose.side
	var hand: Vector2 = FERRYMAN_GRIPS[pose.clip][pose.frame]
	var center: Vector2 = p+Vector2(0,10)+Vector2(0,-36).rotated(pose.rotation)+pose.travel
	var grip := center+Vector2(hand.x*side,hand.y).rotated(pose.rotation)
	var tint := watchhouse_hero_tint(p)
	if float(state.invuln)>0.0 and int(clock*24.0)%2==0:
		tint = Color(1.0,0.75,0.76,0.82)
	var angle := direction.angle()
	var size := 46.0
	if state.attacking and int(state.weapon.kind)==0:
		var phase := float(state.attack_phase)
		var release := float(state.weapon.release_phase)
		var sweep := lerpf(-1.0,0.0,smoothstep(0.0,release,phase)) if phase<release else smoothstep(release,1.0,phase)
		angle+=float(state.weapon.arc_half)*sweep*side
		size=float(state.weapon.range)*0.78
	elif state.attacking:
		size=50.0
	var behind := sin(angle)<-0.25
	if behind: draw_held_weapon(grip,angle,size,tint)
	Art.anim(self,"ferryman",pose.clip,pose.frame,center,FERRYMAN_CELL_SIZE,pose.flip,tint,pose.rotation)
	if not behind: draw_held_weapon(grip,angle,size,tint)

func draw_held_weapon(grip: Vector2, angle: float, size: float, tint: Color) -> void:
	var kind := int(state.weapon.kind)
	var rotation: float = angle-WEAPON_AXES[kind]
	var offset: Vector2 = (WEAPON_GRIPS[kind]/256.0-Vector2(0.5,0.5))*size
	Art.weapon_sprite(self,kind,grip-offset.rotated(rotation),size,rotation,tint)

func draw_melee_sector() -> void:
	if int(state.weapon.kind)!=0 or float(state.swing)<=0.0: return
	var origin := v(state.strike_origin)
	var angle: float = v(state.strike_aim).angle()
	var radius: float = float(state.weapon.range)
	var half: float = float(state.weapon.arc_half)
	var fade: float = clampf(float(state.swing)/0.13,0.0,1.0)
	var polygon := PackedVector2Array([origin])
	for i in range(41):
		polygon.append(origin+Vector2.from_angle(angle-half+2.0*half*float(i)/40.0)*radius)
	# Same center, reach and half-angle as Rust's in_attack_sector().
	draw_colored_polygon(polygon,Color(1.0,0.56,0.19,0.12*fade))
	for i in range(4):
		draw_arc(origin,radius-float(i)*2.1,angle-half,angle+half,40,Color(1.0,0.72+float(i)*0.05,0.35,fade*(1.0-float(i)*0.19)),2.0+float(i)*0.4,true)
	if debug_hitboxes:
		draw_line(origin,origin+Vector2.from_angle(angle-half)*radius,Color(0.3,1,0.5),1.5,true)
		draw_line(origin,origin+Vector2.from_angle(angle+half)*radius,Color(0.3,1,0.5),1.5,true)

func draw_ellipse_shadow(p: Vector2, radius: float) -> void:
	draw_set_transform(p+Vector2(0,10),0.0,Vector2(1.0,0.40))
	draw_circle(Vector2.ZERO,radius,Color(0.02,0.01,0.04,0.40))
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

# The core has already locked the vector. Only clip it to the visible floor.
func ranged_marks(enemy: Dictionary) -> Array:
	var windup = enemy.get("windup")
	if windup == null: return []
	var at := v(enemy.p)
	var result := []
	for raw in windup.directions:
		var direction := v(raw)
		var tx := INF if absf(direction.x)<0.001 else ((921.0 if direction.x>0 else 39.0)-at.x)/direction.x
		var ty := INF if absf(direction.y)<0.001 else ((557.0 if direction.y>0 else 109.0)-at.y)/direction.y
		var length := minf(minf(tx,ty),float(windup.reach))
		if length>8.0 and is_finite(length):
			result.append([at,at+direction*length])
	return result

func draw_ranged_tell(enemy: Dictionary) -> void:
	var windup = enemy.get("windup")
	if windup == null: return
	var at := v(enemy.p)
	var charge := clampf(1.0-float(windup.remaining)/float(windup.duration),0.0,1.0)
	var ink := Color(0.16,0.07,0.06,0.66)
	var warning := Color(1.0,0.48+0.18*charge,0.34,0.67+0.33*charge)
	for mark in ranged_marks(enemy):
		var origin: Vector2 = mark[0]
		var limit: Vector2 = mark[1]
		draw_dashed_line(origin,limit,ink,5.0,10.0,true)
		draw_dashed_line(origin,limit,warning,2.0,10.0,true)
	var radius := 18.0 if int(enemy.kind)==1 else 31.0
	draw_arc(at,radius,-PI*0.5,-PI*0.5+TAU*maxf(0.05,charge),32,warning,2.8,true)

func melee_polygon(mark: Dictionary) -> PackedVector2Array:
	var origin := v(mark.origin)
	var axis: float = v(mark.aim).angle()
	var half := float(mark.half)
	var radius := float(mark.radius)
	var sector := PackedVector2Array([origin])
	for i in range(25):
		sector.append(origin+Vector2.from_angle(axis-half+2.0*half*float(i)/24.0)*radius)
	return sector

func draw_foe_melee(enemy: Dictionary) -> void:
	var mark = enemy.get("melee")
	if mark==null: return
	var charge := clampf(1.0-float(mark.remaining)/float(mark.duration),0.0,1.0)
	var edge := Color(1.0,0.48+0.15*charge,0.33,0.78+0.22*charge)
	var floor_clip := PackedVector2Array([Vector2(39,109),Vector2(921,109),Vector2(921,557),Vector2(39,557)])
	for sector in Geometry2D.intersect_polygons(melee_polygon(mark),floor_clip):
		draw_colored_polygon(sector,Color(0.84,0.21,0.12,0.24+0.19*charge))
		var loop: PackedVector2Array = sector.duplicate()
		loop.append(sector[0])
		draw_polyline(loop,Color(0.13,0.04,0.02,0.86),5.0,true)
		draw_polyline(loop,edge,2.4,true)

func enemy_center(sheet: String, feet: Vector2, size: Vector2) -> Vector2:
	if sheet in ["furnace","wicker","salt_widow","gatekeeper","chained_bell"] or sheet in DEEP_FOES:
		return feet+Vector2(0,8.0-size.y*(239.0/256.0-0.5))
	return feet+Vector2(0,-size.y*0.16)

func furnace_pose(e: Dictionary, entry: Dictionary, rupture) -> Dictionary:
	if rupture!=null:
		var life := clampf(float(rupture.remaining)/float(rupture.duration),0.0,1.0)
		var phase := lerpf(0.54,1.0,1.0-life) if rupture.active else lerpf(0.0,0.49,1.0-life)
		return {"clip":"slam","frame":Art.progress_frame("furnace","slam",phase)}
	var windup = e.get("windup")
	if windup!=null:
		var phase := 1.0-clampf(float(windup.remaining)/float(windup.duration),0.0,1.0)
		return {"clip":"cast","frame":1 if phase<0.40 else 0}
	if float(e.hit)>0.0:
		return {"clip":"hurt","frame":0}
	var clip := "walk" if bool(entry.get("moving",false)) else "idle"
	return {"clip":clip,"frame":Art.loop_frame("furnace",clip,clock,7.0 if clip=="walk" else 3.0)}

func drowned_pose(sheet: String, e: Dictionary, entry: Dictionary) -> Dictionary:
	var mark = e.get("melee") if int(e.kind)==0 else e.get("windup")
	if mark != null:
		var charge := clampf(1.0-float(mark.remaining)/float(mark.duration),0.0,1.0)
		return {"clip":"attack","frame":Art.progress_frame(sheet,"attack",charge)}
	if float(e.hit)>0.0:
		return {"clip":"hurt","frame":0}
	if entry.get("clip","")=="attack" and clock-float(entry.started)<float(entry.duration):
		return {"clip":"attack","frame":1}
	var clip := "walk" if bool(entry.get("moving",false)) else "idle"
	return {"clip":clip,"frame":Art.loop_frame(sheet,clip,clock+float(e.id)*0.13,9.0)}

func grounded_foe_pose(sheet: String, e: Dictionary, entry: Dictionary) -> Dictionary:
	var mark = e.get("melee") if int(e.kind) == 0 else e.get("windup")
	if mark != null:
		return {"clip":"attack","frame":0}
	if float(e.hit) > 0.0:
		return {"clip":"hurt","frame":0}
	if entry.get("clip","") == "attack" and clock-float(entry.started) < float(entry.duration):
		return {"clip":"attack","frame":1}
	var clip := "walk" if bool(entry.get("moving",false)) else "idle"
	return {"clip":clip,"frame":Art.loop_frame(sheet,clip,clock,7.0)}

func guard_pose(sheet: String, e: Dictionary, entry: Dictionary) -> Dictionary:
	var sluice = e.get("charge")
	if sluice != null:
		match sluice.phase:
			"rush": return {"clip":"attack","frame":2}
			"recovery": return {"clip":"hurt","frame":0}
			_: return {"clip":"attack","frame":0 if float(sluice.remaining)>float(sluice.duration)*0.5 else 1}
	var ring = e.get("ring")
	if ring != null:
		var charged := float(ring.remaining)/float(ring.duration) < 0.50
		return {"clip":"attack","frame":2 if ring.active else (1 if charged else 0)}
	var mark = e.get("melee")
	if mark != null:
		var charge := 1.0-float(mark.remaining)/float(mark.duration)
		return {"clip":"attack","frame":0 if charge<0.50 else 1}
	if float(e.hit)>0.0:
		return {"clip":"hurt","frame":0}
	if entry.get("clip","")=="attack" and clock-float(entry.started)<float(entry.duration):
		return {"clip":"attack","frame":2}
	var clip := "walk" if bool(entry.get("moving",false)) else "idle"
	return {"clip":clip,"frame":Art.loop_frame(sheet,clip,clock,5.0)}

func boss_name(enemy: Dictionary, floor_number: int) -> String:
	match int(enemy.kind):
		2: return "Сторож шлюза" if floor_number==1 else "Колокол на цепях"
		3: return "Печь на ногах"
		_: return ""

func draw_furnace_ember(shot: Dictionary) -> void:
	var at := v(shot.p)
	var along := v(shot.v).normalized()
	var across := Vector2(-along.y,along.x)
	draw_line(at-along*20.0,at,Color(0.55,0.15,0.07,0.64),7.0,true)
	draw_circle(at,9.0,Color(0.86,0.27,0.10,0.43))
	var stone := PackedVector2Array([at-along*5,at+across*5,at+along*5,at-across*5])
	draw_colored_polygon(stone,Color("#ffd4a1"))

func draw_enemy(e: Dictionary) -> void:
	var p := v(e.p)
	var frost := clampf(float(e.get("frost_mark",0.0)),0.0,1.0)
	if frost > 0.0:
		var tint := Color(0.62,0.87,0.95,0.60+0.25*frost)
		for i in [0,1,2]:
			var angle := float(i)*TAU/3.0-0.42
			var anchor := p+Vector2.from_angle(angle)*19.0
			draw_line(anchor,anchor+Vector2.from_angle(angle+0.95)*7.0,tint,2.0,true)
			draw_circle(anchor,1.6,Color(0.79,0.96,1.0,0.78))

	var sheet := enemy_sheet(e,int(state.floor))
	var size := enemy_size(sheet)
	var entry: Dictionary = enemy_actions.get(int(e.id),{})
	var clip: String = "walk" if bool(entry.get("moving",false)) else "idle"
	var frame: int = Art.loop_frame(sheet,clip,clock+float(e.id)*0.13,11.0 if clip=="walk" else 7.0)
	if not entry.is_empty() and str(entry.get("clip",""))!="" and clock-float(entry.started)<float(entry.duration):
		clip = str(entry.clip)
		frame = Art.progress_frame(sheet,clip,(clock-float(entry.started))/maxf(float(entry.duration),0.01))
	if sheet=="furnace":
		var pose := furnace_pose(e,entry,state.get("arena_strike"))
		clip=pose.clip
		frame=pose.frame
	var windup = e.get("windup")
	var flip: bool = p.x>float(state.player.x) if windup==null else float(windup.directions[int(windup.directions.size()/2.0)].x)<0.0
	var mark = e.get("melee")
	if mark!=null:
		var charge := clampf(1.0-float(mark.remaining)/float(mark.duration),0.0,1.0)
		clip="attack"
		frame=Art.progress_frame(sheet,clip,0.46*charge)
		flip=float(mark.aim.x)<0.0
	if sheet in DEEP_FOES:
		var pose := grounded_foe_pose(sheet,e,entry)
		clip=pose.clip
		frame=pose.frame
	elif sheet in ["wicker","salt_widow"]:
		var pose := drowned_pose(sheet,e,entry)
		clip=pose.clip
		frame=pose.frame
	elif sheet in ["gatekeeper","chained_bell"]:
		var pose := guard_pose(sheet,e,entry)
		clip=pose.clip
		frame=pose.frame
		var ring = e.get("ring")
		if ring != null: flip=float(ring.aim.x)<0.0
		var sluice = e.get("charge")
		if sluice != null: flip=float(sluice.aim.x)<0.0
	var tint: Color = Color(0.6,0.85,1.0,1.0) if float(e.slow)>0.0 else Color.WHITE
	if float(e.hit)>0.0:
		tint = Color(1.0,0.35,0.32,1.0) if float(e.hit)>0.07 else Color(1.0,0.80,0.74,1.0)
	Art.anim(self,sheet,clip,frame,enemy_center(sheet,p,size),size,flip,tint)
	if debug_hitboxes:
		draw_circle(p,32.0 if int(e.kind)>=2 else 18.0,Color(0.3,1,0.5,0.75),false,1.0)

func draw_enemy_label(e: Dictionary) -> void:
	var p := v(e.p)
	var sheet := enemy_sheet(e,int(state.floor))
	var size := enemy_size(sheet)
	if int(e.kind)>=2: return
	var ratio := float(e.hp)/float(e.max)
	var grounded: bool = sheet in ["wicker","salt_widow"] or sheet in DEEP_FOES
	if grounded and ratio>=1.0: return
	var radius := 17.0
	var height := -size.y*0.81-3.0 if grounded and sheet!="kiln_hound" else -size.y*0.53
	bar(p+Vector2(-radius,height),radius*2.0,ratio,RED,5)

func darya_is_present() -> bool:
	return state.get("mode") == "run" and state.get("darya_position") != null

func darya_sprite_rect(feet: Vector2) -> Rect2:
	var width := DARYA_HEIGHT*DARYA_SPRITE.get_width()/DARYA_SPRITE.get_height()
	return Rect2(feet+Vector2(-width*0.5,2.0-DARYA_HEIGHT),Vector2(width,DARYA_HEIGHT))

func darya_prompt_visible(feet: Vector2) -> bool:
	return state.get("forge_speaker") == "darya" and feet.distance_to(v(state.player)) <= 65.0

func draw_darya(feet: Vector2) -> void:
	var rect := darya_sprite_rect(feet)
	draw_ellipse_shadow(feet,14)
	draw_texture_rect(DARYA_SPRITE,rect,false)
	var text_width := font.get_string_size("Дарья",HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	txt("Дарья",feet+Vector2(-text_width*0.5,-DARYA_HEIGHT-9),16,GOLD)
	if darya_prompt_visible(feet):
		txt("F · поговорить" if state.darya_gave_brew else "F · взять отвар",feet+Vector2(rect.size.x*0.5+7,-25),15,PALE)

func smith_sprite_rect(feet: Vector2) -> Rect2:
	var width := SMITH_HEIGHT*SMITH_SPRITE.get_width()/SMITH_SPRITE.get_height()
	return Rect2(feet+Vector2(-width*0.5,2.0-SMITH_HEIGHT),Vector2(width,SMITH_HEIGHT))

func draw_deep_workshop(kind: String, anchor: Vector2) -> void:
	var texture := SALT_WORKSHOP if kind == "salt_workshop" else ASH_WORKSHOP
	var width := 178.0 if kind == "salt_workshop" else 186.0
	var height := width * texture.get_height() / texture.get_width()
	draw_texture_rect(texture,Rect2(anchor+Vector2(-width*0.5,-height),Vector2(width,height)),false)

func draw_smith(feet: Vector2) -> void:
	var rect := smith_sprite_rect(feet)
	draw_ellipse_shadow(feet,17)
	draw_texture_rect(SMITH_SPRITE,rect,false)
	var caption := "F · Кузнец" if state.get("forge_speaker") == "smith" else "Кузнец"
	var text_width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	txt(caption,feet+Vector2(-text_width*0.5,-SMITH_HEIGHT-9),16,GOLD)

func pier_backdrop_for_room() -> Texture2D:
	if is_watchhouse():
		return FloodedStreet.WATCHTOWER
	if state.get("mode") == "run" and int(state.get("floor",0)) == 1 and int(state.get("room",-1)) == 3:
		return FloodedStreet.JUNCTION
	return FloodedStreet.WATER

func detour_deck_role() -> String:
	if state.get("mode") != "run" or int(state.get("floor",0)) != 1:
		return ""
	var role := str(state.get("detour_room",""))
	return role if role in ["canopy","yard"] else ""

func upper_deck_role() -> String:
	if state.get("mode")!="run" or int(state.get("floor",0))!=1: return ""
	var detour := detour_deck_role()
	if not detour.is_empty(): return detour
	match int(room_data().get("kind",0)):
		1: return "store"
		2: return "forge"
	return ""

func detour_floor_dressing() -> Array:
	match detour_deck_role():
		"canopy": return [{"motif":"sacks","bounds":Rect2(732,440,148,81)}]
		"yard": return [{"motif":"brine","bounds":Rect2(68,457,137,62)}]
	return []

func detour_vista() -> Dictionary:
	if not uses_flooded_art() or state.get("mode") != "run": return {}
	return FloodedStreet.detour_vista(detour_deck_role())

func is_sluice_room(snapshot: Dictionary) -> bool:
	if snapshot.get("mode")!="run" or int(snapshot.get("floor",0))!=1: return false
	var rooms: Array = snapshot.get("map",[])
	var room := int(snapshot.get("room",-1))
	return room>=0 and room<rooms.size() and int(rooms[room].get("kind",0))==3

func sluice_is_open(snapshot: Dictionary) -> bool:
	if not is_sluice_room(snapshot): return false
	var stairs = snapshot.get("floor_exit")
	return bool(snapshot.map[snapshot.room].get("cleared",false)) and stairs!=null and stairs.get("destination")=="salt_cellars"

func update_sluice_lift(previous: Dictionary) -> void:
	if not sluice_is_open(state) or not is_sluice_room(previous) or previous.room!=state.room:
		sluice_lift_started=-1.0
	elif not sluice_is_open(previous):
		sluice_lift_started=clock

func sluice_vista() -> Dictionary:
	if not is_sluice_room(state): return {}
	var lift := 0.0
	if sluice_is_open(state):
		lift=1.0 if sluice_lift_started<0.0 else smoothstep(0.0,0.52,clock-sluice_lift_started)
	return {"bounds":FloodedStreet.SLUICE_BOUNDS,"texture":FloodedStreet.SLUICE,"lift":lift}

func detour_clue() -> Dictionary:
	return DetourStory.clue(state)

func detour_clue_note() -> String:
	return DetourStory.note(state)

func furnace_trace_anchor() -> Variant:
	return FurnaceStory.anchor(state)

func furnace_trace_note() -> String:
	return FurnaceStory.note(state)

func kiln_ledger_near() -> bool:
	return KilnLedger.near(state)

func kiln_ledger_visible() -> bool:
	return kiln_ledger_open and not paused and kiln_ledger_near()

func draw_kiln_ledger_panel() -> void:
	if not kiln_ledger_visible(): return
	var bounds := Rect2(42,418,611,129)
	draw_rect(bounds,Color(0.064,0.085,0.091,0.96))
	draw_rect(bounds,Color("#8c795f"),false,1.0)
	txt("СЧЁТНАЯ ДОСКА",Vector2(61,444),15,GOLD)
	var index := 0
	for line in KilnLedger.lines(state):
		txt(line,Vector2(61,473+index*25),18,GOLD if index==2 else PALE)
		index+=1

func bell_vista() -> Dictionary:
	if state.get("mode")!="run" or int(state.get("floor",0))!=2 or int(room_data().get("kind",-1))!=3:
		return {}
	var impact := 0.0
	if not bool(room_data().get("cleared",true)):
		for enemy in state.enemies:
			if int(enemy.kind)!=2: continue
			var ring = enemy.get("ring")
			if ring!=null and bool(ring.get("active",false)):
				impact = clampf(float(ring.remaining)/maxf(float(ring.duration),0.001),0.0,1.0)
				break
	return {"texture":LowerFloors.BELL_BELFRY,"bounds":LowerFloors.BELL_BOUNDS,"impact":impact}

func undercroft_entry_vista() -> Dictionary:
	if state.get("mode")!="run" or int(state.get("floor",0))!=3 or int(state.get("room",-1))!=0:
		return {}
	if int(room_data().get("kind",-1))!=0:
		return {}
	return {"texture":LowerFloors.FOUNDATION,"bounds":LowerFloors.FOUNDATION_BOUNDS}

func in_furnace_hall() -> bool:
	return state.get("mode")=="run" and int(state.get("floor",0))==3 and int(room_data().get("kind",0))==3

func furnace_hall_heat() -> float:
	if not in_furnace_hall(): return -1.0
	if not bool(room_data().cleared): return 1.0
	if furnace_cooling_started<0.0: return 0.0
	return clampf(1.0-(clock-furnace_cooling_started)/FurnaceHall.COOLING_SECONDS,0.0,1.0)

func mooring_for_room() -> Dictionary:
	return FloodedStreet.mooring() if is_watchhouse() else {}

func pier_shortcut_linked(snapshot: Dictionary) -> bool:
	var rooms: Array = snapshot.get("map",[])
	return rooms.size()>3 and int(rooms[0].doors[1])==3 and int(rooms[3].doors[3])==0

func update_pier_fold(previous: Dictionary) -> void:
	if not is_watchhouse() or previous.get("mode")!="run" or int(previous.get("floor",0))!=1 or int(previous.get("room",-1))!=0:
		pier_fold_started=-1.0
		return
	if state.get("name_fate")=="return" and previous.get("name_fate")=="found" and not pier_shortcut_linked(previous) and pier_shortcut_linked(state):
		pier_fold_started=clock

func pier_bridge_view() -> Dictionary:
	if not uses_flooded_art() or state.get("mode") != "run": return {}
	var id := int(state.room)
	if id != 0 and id != 3: return {}
	var direction := 1 if id == 0 else 3
	var other := 3 if id == 0 else 0
	var linked := pier_shortcut_linked(state)
	var fold := 1.0 if linked else 0.0
	if linked and id==0 and pier_fold_started>=0.0:
		fold=smoothstep(0.0,1.0,clampf((clock-pier_fold_started)/PIER_FOLD_SECONDS,0.0,1.0))
	return {"direction":direction,"lowered":linked,"fold":fold,
		"passable":linked and bool(state.map[id].cleared) and not bool(state.map[other].locked)}

func furnace_escape_target() -> Variant:
	if paused or state.get("mode")!="run" or int(state.get("floor",0))!=3: return null
	var strike = state.get("arena_strike")
	return null if strike==null else FinalArena.escape_target(strike,v(state.player))

func draw_run() -> void:
	if uses_flooded_art():
		FloodedStreet.behind_deck(self,clock,pier_backdrop_for_room())
		FloodedStreet.draw_mooring(self,mooring_for_room(),clock)
		FloodedStreet.draw_detour_vista(self,detour_vista(),clock)
		var sluice := sluice_vista()
		if not sluice.is_empty(): FloodedStreet.draw_sluice_vista(self,clock,float(sluice.lift))
	else:
		var belfry := bell_vista()
		LowerFloors.outside(self,int(state.get("floor",2)),float(state.get("time",0.0)),furnace_hall_heat(),undercroft_entry_vista() if belfry.is_empty() else belfry)
	# 0 floor, 1 background walls/doors, 2 flat ground objects,
	# 3 all world sprites sorted by their contact point, 4 foreground walls,
	# 5 combat effects and labels, 6 HUD.
	draw_floor()
	FloodedStreet.draw_pier_bridge(self,pier_bridge_view())
	draw_passage_marks()
	var floor_exit = state.get("floor_exit")
	if floor_exit != null: FloorExit.draw_floor(self,v(floor_exit.p),float(floor_exit.radius),str(floor_exit.destination))
	for dressing in deep_room_dressing()+detour_floor_dressing():
		DeepDressing.draw_piece(self,dressing)
	var relic := detour_clue()
	if not relic.is_empty():
		DetourStory.draw_relic(self,relic,not detour_clue_note().is_empty())
	var trace = furnace_trace_anchor()
	if trace != null:
		FurnaceStory.draw_trace(self,int(state.floor),trace,not furnace_trace_note().is_empty())
	var ledger = KilnLedger.anchor(state)
	if ledger!=null: KilnLedger.draw_world(self,ledger,kiln_ledger_near())
	var rupture = state.get("arena_strike")
	FinalArena.draw_lanes(self,state.get("arena_lanes",[]),rupture)
	if rupture != null: FinalArena.draw_strike(self,rupture)
	for e in state.enemies:
		var ring = e.get("ring")
		if ring != null: BellRing.draw(self,v(ring.center),ring)
	for direction in [0,1,3]:
		draw_wall(direction)
	if is_watchhouse():
		draw_opening_hearth()
	var trap_signal = state.get("floor_trap")
	if trap_signal != null:
		var vents = state.get("ash_vents")
		for i in state.traps.size():
			var at := v(state.traps[i])
			if vents != null: FloorTrap.draw_ash_vent(self,at,vents[i])
			else: FloorTrap.draw(self,at,int(state.floor),trap_signal)
	for cp in broken:
		CoverWear.draw_broken(self,cp+Vector2(0,10),int(state.floor))
	var actors: Array = world_props()
	var upper := upper_cache_trays()
	for tray in upper:
		var feet: Vector2 = tray.p
		actors.append({"type":"flooded_supply_tray","y":feet.y+16.0,"tray":tray})
	var slots = state.get("cache_slots")
	if slots != null and upper.is_empty():
		var taken: bool = bool(state.map[int(state.room)].cache_used)
		for i in slots.size():
			var feet := v(slots[i])
			draw_cache_cloth(feet,taken)
			if not taken:
				actors.append({"type":"cache_slot","y":feet.y+12.0,"p":feet,"choice":"charm" if i == 0 else "brew"})
	if darya_is_present():
		var darya := v(state.darya_position)
		actors.append({"type":"darya", "y":darya.y, "p":darya})
	for c in state.crates:
		actors.append({"y":float(c.p.y)+10.0,"type":"crate","data":c})
	for e in state.enemies:
		actors.append({"y":float(e.p.y)+10.0,"type":"enemy","data":e})
	for item in state.pickups:
		actors.append({"y":float(item.p.y)+10.0,"type":"pickup","data":item})
	for c in corpses:
		actors.append({"y":float(c.p.y)+10.0,"type":"corpse","data":c})
	actors.append({"y":float(state.player.y)+10.0,"type":"hero","data":state.player})
	# Cast shadows and floor-level effects belong beneath every standing sprite.
	draw_ellipse_shadow(v(state.player),20.0)
	for e in state.enemies: draw_ellipse_shadow(v(e.p),31.0 if int(e.kind)>=2 else 18.0)
	for item in state.pickups: draw_ellipse_shadow(v(item.p),12.0)
	for e in state.enemies:
		draw_ranged_tell(e)
		draw_foe_melee(e)
		var sluice = e.get("charge")
		if sluice != null:
			SluiceCharge.draw(self,sluice)
			if SluiceCharge.recovery_open(sluice): SluiceCharge.draw_recovery(self,v(e.p),sluice)
	if float(state.boost)>0.0:
		draw_circle(v(state.player)+Vector2(0,9),23,Color(0.2,0.9,0.65,0.16))
	if hero_action=="dash" and clock-hero_started<hero_duration:
		var fade := 1.0-(clock-hero_started)/hero_duration
		for fraction in [0.2,0.55]:
			var trail := dash_from.lerp(dash_to,fraction)+Vector2(0,-26)
			Art.anim(self,"ferryman","walk",2,trail,Vector2(82,82),dash_to.x<dash_from.x,Color(0.52,0.80,0.83,0.34*fade))
	draw_melee_sector()
	for fx in effects:
		if fx.clip in ["dash","rune","heal"]: draw_effect(fx)
	for i in actors.size(): actors[i].order=i
	actors.sort_custom(func(a,b): return a.order<b.order if a.y==b.y else a.y<b.y)
	for actor in actors:
		match str(actor.type):
			"hero": draw_hero(v(actor.data))
			"crate":
				CoverWear.draw(self,v(actor.data.p)+Vector2(0,10),float(actor.data.hp),int(state.floor))
			"enemy": draw_enemy(actor.data)
			"pickup": draw_pickup(actor.data)
			"prop": prop_at_feet(str(actor.name),actor.p,actor.size)
			"cache_slot": draw_cache_slot(actor.p,actor.choice)
			"flooded_supply_shelf": PierSupplies.draw_shelf(self,actor.p)
			"flooded_supply_tray": PierSupplies.draw_tray(self,font,actor.tray)
			"ash_coffer": EmberBrazier.draw_coffer(self,actor.p)
			"ember_brazier":
				EmberBrazier.draw_bowl(self,actor.p,str(actor.status),clock)
				if actor.status == "waiting":
					var tag := EmberBrazier.label(state.ember_trial_offer)
					var tw := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
					var pos: Vector2 = actor.p+Vector2(-tw*0.5,23)
					draw_rect(Rect2(pos+Vector2(-7,-17),Vector2(tw+14,23)),Color("#192225"))
					txt(tag,pos,15,GOLD if bool(state.ember_trial_offer.near) else PALE)
			"darya":
				draw_darya(actor.p)
			"forge_bench": FloodedStreet.forge_bench(self,actor.p,clock)
			"salt_workshop", "ash_workshop": draw_deep_workshop(str(actor.type),actor.p)
			"smith": draw_smith(actor.p)
			"corpse":
				var c: Dictionary = actor.data
				var size := enemy_size(str(c.sheet))
				var frame: int = Art.progress_frame(str(c.sheet),"death",(clock-float(c.started))/float(c.duration))
				Art.anim(self,str(c.sheet),"death",frame,enemy_center(str(c.sheet),c.p,size),size,bool(c.flip))
	for s in state.shots:
		var clip: String = s.clip
		if clip=="enemy_fire" and not state.get("arena_lanes",[]).is_empty():
			draw_furnace_ember(s)
			continue
		var angle: float = v(s.v).angle()+(PI if clip in ["enemy_fire","wisp"] else 0.0)
		var tint: Color = Color(1.0,0.6,0.65,1.0) if bool(s.hostile) else Color.WHITE
		var frame: int = 1+posmod(int(clock*18.0),4)
		Art.anim(self,"effects",clip,frame,v(s.p),Vector2(51,29),false,tint,angle)
	for fx in effects:
		if fx.clip not in ["dash","rune","heal"]: draw_effect(fx)
	draw_wall(2)
	draw_hostile_markers()
	# A ground-positioned UI mark still has to read when the Furnace stands over it.
	var safe_exit = furnace_escape_target()
	if safe_exit!=null: FinalArena.draw_escape_cue(self,v(state.player),safe_exit)
	for spark in hit_sparks:
		var t: float = clampf((clock-float(spark.started))/0.22,0.0,1.0)
		var center: Vector2 = spark.p + Vector2(0,-14)
		var color := Color(1.0,0.66,0.38,1.0-t) if spark.get("through",false) else Color(1.0,0.80,0.35,1.0-t)
		if spark.get("counter",false): color = Color(0.64,0.95,0.82,1.0-t)
		for k in range(7):
			var dir := Vector2.from_angle(float(k)*TAU/7.0)
			draw_line(center+dir*(5.0+12.0*t),center+dir*(18.0+22.0*t),color,2.5,true)
		draw_circle(center,7.0*(1.0-t),Color(1.0,0.92,0.67,1.0-t))
	for number in damage_numbers:
		var t: float = clampf((clock-float(number.started))/0.72,0.0,1.0)
		var p: Vector2 = number.p+Vector2(-12,-38-36*t)
		var shattered := bool(number.get("shatter",false))
		var color := Color(0.62,0.91,1.0,1.0-t) if shattered else (Color(1.0,0.66,0.28,1.0-t) if number.killed else Color(1.0,0.94,0.78,1.0-t))
		var through := bool(number.get("through",false))
		if through: color = Color(1.0,0.72,0.47,1.0-t)
		var label: String = ("Раскол %.1f" if shattered else ("Навылет %.1f" if through else "%.1f")) % float(number.damage)
		if number.get("counter",false):
			color=Color(0.72,0.97,0.85,1.0-t)
			label="Контрудар %.1f" % float(number.damage)
			var label_width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
			p.x=clampf(p.x-label_width*0.38,28.0,932.0-label_width)
		draw_string_outline(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,20,5,Color(0.05,0.02,0.04,1.0-t))
		txt(label,p,20,color)

	for e in state.enemies:
		draw_enemy_label(e)
	draw_exits()
	if floor_exit != null: FloorExit.draw_sign(self,font,v(floor_exit.p),float(floor_exit.radius),floor_exit)
	for item in state.pickups:
		if int(item.kind)==0 and int(item.amount)>1:
			txt(str(int(item.amount)),v(item.p)+Vector2(8,12),12,GOLD)
	if state.pickup_target!=null:
		var tag := v(state.pickups[int(state.pickup_target)].p)+Vector2(0,-37)
		draw_rect(Rect2(tag-Vector2(10,11),Vector2(20,22)),INK)
		draw_rect(Rect2(tag-Vector2(10,11),Vector2(20,22)),GOLD,false,1)
		txt("E",tag+Vector2(-5,6),15,GOLD)
	else:
		draw_item_hint()

func draw_effect(fx: Dictionary) -> void:
	var frame := Art.progress_frame("effects",fx.clip,(clock-float(fx.started))/float(fx.duration))
	Art.anim(self,"effects",fx.clip,frame,fx.p,fx.size,false,Color.WHITE,float(fx.angle))

# Fit the discovered shape without anchoring it on the current room.
func minimap_centers(map: Array, current_index: int) -> Dictionary:
	var centers := map_centers(map,current_index,Rect2(MINIMAP_PANEL.position+Vector2(0,20),MINIMAP_PANEL.size-Vector2(0,26)),22.0)
	if centers.size()==1: centers[current_index]=MINIMAP_PANEL.get_center()
	return centers

func map_centers(map: Array, current_index: int, bounds: Rect2, max_cell: float) -> Dictionary:
	var neighbours := PackedInt32Array(map[current_index].doors)
	var coords := {}
	var low := Vector2.INF
	var high := -Vector2.INF
	for i in map.size():
		var room: Dictionary = map[i]
		if i != current_index and not room.visited and not neighbours.has(i):
			continue
		var point := Vector2(float(room.x),float(room.y))
		coords[i] = point
		low = low.min(point)
		high = high.max(point)
	var span := high-low
	var usable := bounds.size-Vector2(24,15)
	var cell := minf(max_cell,minf(usable.x/maxf(span.x,1.0),usable.y/maxf(span.y,1.0)))
	var center := (high+low)*0.5
	for i in coords:
		coords[i] = bounds.get_center()+(coords[i]-center)*cell
	return coords

func minimap_edges(map: Array, centers: Dictionary, current: int, keys: int) -> Array:
	var edges: Array = []
	for i in centers:
		for n in map[i].doors:
			var j := int(n)
			if j <= i or not centers.has(j): continue
			var status := "known"
			if i == current or j == current:
				var gate: Dictionary = map[j if i == current else i]
				status=gate_status(map[current],gate,keys)
			edges.append({"a":i,"b":j,"status":status})
	return edges

func draw_map_link(a: Vector2, b: Vector2, status: String, radius: float) -> void:
	var center := (a+b)*0.5
	var across := a.direction_to(b).orthogonal()
	var dim := Color("#697171")
	match status:
		"open":
			draw_line(a,b,Color("#a1c3a9"),2.0,true)
		"locked", "key_ready":
			draw_line(a,b,Color("#bc9261") if status=="key_ready" else dim,1.6,true)
			var bolt := Rect2(center-Vector2(2.5,2.5),Vector2(5,5))
			draw_rect(bolt,Color("#161d20"))
			draw_rect(bolt,Color("#e2b073") if status=="key_ready" else Color("#a09b8c"),false,1.15)
		"combat":
			draw_line(a,b,dim,1.3,true)
			draw_line(center-across*minf(radius,3.4),center+across*minf(radius,3.4),Color("#b68168"),1.8,true)
		_:
			draw_line(a,b,dim,1.1,true)

func draw_map_room(room: Dictionary, point: Vector2, radius: float, active: bool) -> void:
	var outline := Color("#a2aca8") if room.visited else Color("#757b79")
	var fill := Color("#4e7564") if room.cleared else Color("#303b3e")
	if active and not room.cleared: fill = Color("#8d5e4e")
	var inset := radius-1.0
	var rect := Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2.0)
	draw_rect(rect,fill)
	draw_rect(rect,outline,false,1.0)
	var symbol := Color("#e9d5aa") if room.visited else Color("#b0ab97")
	var scale := clampf(inset/4.0,0.55,2.05)
	match int(room.kind):
		1:
			draw_colored_polygon(PackedVector2Array([point+Vector2.UP*3.2*scale,point+Vector2.RIGHT*3.0*scale,point+Vector2.DOWN*3.2*scale,point+Vector2.LEFT*3.0*scale]),symbol)
		2:
			draw_line(point+Vector2(-3,-1)*scale,point+Vector2(3,-1)*scale,symbol,1.7,true)
			draw_line(point,point+Vector2(0,3)*scale,symbol,1.6,true)
		3:
			draw_polyline(PackedVector2Array([point+Vector2(-3,2)*scale,point+Vector2(0,-2)*scale,point+Vector2(3,2)*scale]),symbol,1.5,true)
	if active:
		draw_rect(rect.grow(1.35),Color("#fff1c9"),false,1.25)
		if int(room.kind)==0: draw_circle(point,1.25,Color("#fff1c9"),true,-1.0,true)

func draw_minimap() -> void:
	var current := int(state.room)
	var centers := minimap_centers(state.map,current)
	var layer := Color("#172126")
	draw_rect(MINIMAP_PANEL,Color(layer,0.94))
	draw_rect(MINIMAP_PANEL,Color("#676052"),false)
	var label := "Этаж %d · %s" % [int(state.floor),"После боя" if state.map[current].cleared else "В бою"]
	if state.get("hearth_shelter") != null: label = "Этаж %d · У очага" % int(state.floor)
	var title_pos := MINIMAP_PANEL.position+Vector2(10,15)
	txt(label,title_pos,12,Color("#e1cba5"))
	txt("Tab",MINIMAP_PANEL.position+Vector2(134,15),12,PALE)
	draw_line(MINIMAP_PANEL.position+Vector2(8,21),MINIMAP_PANEL.position+Vector2(MINIMAP_PANEL.size.x-8,21),Color("#474b46"),1)
	var edges := minimap_edges(state.map,centers,current,int(state.keys))
	var cell := 22.0
	for edge in edges: cell = minf(cell,centers[edge.a].distance_to(centers[edge.b]))
	var radius := clampf(cell*0.36,2.5,5.0)
	for edge in edges: draw_map_link(centers[edge.a],centers[edge.b],edge.status,radius)
	for i in centers: draw_map_room(state.map[i],centers[i],radius,i==current)

func floor_chart_title(floor_index: int) -> String:
	var zone := ["Настилы","Соляные кладовые","Подклеть"][clampi(floor_index-1,0,2)] as String
	return "Карта · %s" % zone

func draw_floor_chart() -> void:
	draw_rect(FLOOR_CHART_PANEL,Color("#152126"))
	draw_rect(FLOOR_CHART_PANEL,Color("#796d54"),false,1.5)
	txt(floor_chart_title(int(state.floor)),Vector2(164,119),28,PALE)
	txt("Этаж %d · Забег на паузе" % int(state.floor),Vector2(164,143),14,Color("#a4b5ad"))
	draw_rect(FLOOR_CHART_GRID,Color("#111a1d"))
	draw_rect(FLOOR_CHART_GRID,Color("#43534e"),false)
	var current := int(state.room)
	var centers := map_centers(state.map,current,FLOOR_CHART_GRID.grow(-14),55.0)
	var edges := minimap_edges(state.map,centers,current,int(state.keys))
	var cell := 55.0
	for edge in edges: cell = minf(cell,centers[edge.a].distance_to(centers[edge.b]))
	var radius := clampf(cell*0.29,6.0,12.0)
	for edge in edges: draw_map_link(centers[edge.a],centers[edge.b],edge.status,radius)
	for i in centers: draw_map_room(state.map[i],centers[i],radius,i==current)

	txt("Обозначения",Vector2(650,181),17,GOLD)
	var rooms := ["Вы здесь","Кладовая","Кузница","Босс"]
	for i in rooms.size():
		var y := 208.0+float(i)*28.0
		draw_map_room({"visited":true,"cleared":false,"kind":i},Vector2(658,y),8.0,i==0)
		txt(rooms[i],Vector2(680,y+5),15)
	draw_line(Vector2(647,322),Vector2(791,322),Color("#43534e"))
	var doors := ["Открыто","Идёт бой","Нужен ключ","Ключ есть"]
	var statuses := ["open","combat","locked","key_ready"]
	for i in doors.size():
		var y := 350.0+float(i)*31.0
		draw_map_link(Vector2(646,y),Vector2(669,y),statuses[i],7.0)
		txt(doors[i],Vector2(680,y+5),15)
	txt(str(state.get("seed_text","")),Vector2(648,477),14,Color("#b8c5bd"))
	draw_code_copy(FLOOR_CHART_COPY)
	draw_menu_button(FLOOR_CHART_CLOSE,"Вернуться в игру · Tab / Esc")

func draw_final_boss_hud() -> void:
	for enemy in state.enemies:
		var name_in_hud := boss_name(enemy,int(state.floor))
		if name_in_hud.is_empty(): continue
		var p := FINAL_BOSS_PANEL.position
		draw_rect(FINAL_BOSS_PANEL,Color(0.12,0.09,0.09,0.94))
		draw_rect(FINAL_BOSS_PANEL,Color("#66534a"),false)
		txt(name_in_hud,p+Vector2(14,20),16,GOLD)
		if int(enemy.kind) == 3 and float(enemy.hp) <= float(enemy.max)*0.45:
			txt("Двойные трещины",p+Vector2(157,19),13,Color("#e7a079"))
		elif SluiceCharge.recovery_open(enemy.get("charge")):
			txt("Контрудар +25%",p+Vector2(157,19),14,Color("#a0ddc2"))
		var ring = enemy.get("ring")
		if ring != null and (ring.get("echo",false) or ring.get("echo_armed",false)):
			txt("Звон 2/2" if ring.echo else "Звон 1/2",p+Vector2(225,19),14,GOLD)
		bar(p+Vector2(14,31),FINAL_BOSS_PANEL.size.x-28,float(enemy.hp)/float(enemy.max),RED,6)
		return

func hearth_shelter_note() -> String:
	if not is_watchhouse() or state.get("hearth_shelter") == null or state.get("book_open",false) or paused:
		return ""
	match str(state.get("name_fate","found")):
		"burn": return "Имя сожжено: +20% урона. После боя — соляной обход сверху."
		"return": return "Имя возвращено. После боя — короткий настил справа."
	return "У очага безопасно. B · лист. WASD · выйти из света. ЛКМ / J · удар."

func update_first_combat_tip() -> void:
	if not is_watchhouse() or paused or state.get("book_open",false) or state.get("hearth_shelter")!=null or bool(room_data().get("cleared",true)) or clock<cover_hint_until:
		return
	var active := first_combat_tip if clock<first_combat_tip_until else ""
	if active=="melee": return
	var player := v(state.player)
	# Read the existing visible danger areas, without inventing a second hitbox.
	if not first_combat_seen.has("melee"):
		for enemy in state.enemies:
			var mark = enemy.get("melee")
			if int(enemy.kind)==0 and mark!=null and Geometry2D.is_point_in_polygon(player,melee_polygon(mark)):
				remember_first_combat_tip("melee")
				return
	if active!="" or first_combat_seen.has("ranged"): return
	for enemy in state.enemies:
		if int(enemy.kind)!=1: continue
		for ray in ranged_marks(enemy):
			if Geometry2D.get_closest_point_to_segment(player,ray[0],ray[1]).distance_to(player)<=17.0:
				remember_first_combat_tip("ranged")
				return

func remember_first_combat_tip(kind: String) -> void:
	first_combat_tip = kind
	first_combat_tip_until = clock+1.65
	first_combat_seen[kind]=true

func first_combat_note() -> String:
	if not is_watchhouse() or paused or state.get("book_open",false) or clock>=first_combat_tip_until or bool(room_data().get("cleared",true)):
		return ""
	match first_combat_tip:
		"melee": return "Против крюка Плетённика: выйди за дугу удара."
		"ranged": return "От выстрела Соляницы: Space, рывок поперёк линии."
	return ""

func watchhouse_note() -> String:
	if not is_watchhouse() or state.get("book_open",false):
		return ""
	var room := room_data()
	if room.is_empty(): return ""
	if bool(room.cleared):
		var right := int(room.doors[1])
		if state.name_fate=="return" and right>=0 and not bool(state.map[right].locked):
			return "Справа открылся короткий настил."
		var north := int(room.doors[0])
		if north>=0 and not bool(state.map[north].locked):
			return "Сверху открыт соляной обход."
		return ""
	var shelter := hearth_shelter_note()
	if not shelter.is_empty(): return shelter
	if clock<cover_hint_until: return "Ящик принял выстрел. Под огнём доски ломаются."
	var combat := first_combat_note()
	if not combat.is_empty(): return combat
	if int(state.get("release_id",0))==0 and not opening_prompt().is_empty():
		return "У очага лежит лист. Прочитай его или отбейся."
	return "ЛКМ · удар по курсору. J · удар по ходу. Space · рывок."

func ember_receipt_active() -> bool:
	return clock<ember_receipt_until and not ember_receipt.is_empty()

func forge_dialogue_card() -> Dictionary:
	if forge_reply_message.is_empty() or paused or state.get("book_open"):
		return {}
	var name_text := "Дарья" if forge_reply_speaker == "darya" else "Кузнец"
	return {"name":name_text,"line":forge_reply_message.trim_prefix(name_text+": ")}

func draw_forge_dialogue(card: Dictionary) -> void:
	var speaker_width := font.get_string_size(card.name,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var line_width := font.get_string_size(card.line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var bounds := Rect2(26,578,clampf(line_width+speaker_width+58.0,294.0,908.0),41)
	draw_rect(bounds,Color("#151e23"))
	draw_line(bounds.position,bounds.position+Vector2(0,bounds.size.y),Color("#bf935c"),2.0)
	txt(card.name,bounds.position+Vector2(12,26),16,GOLD)
	draw_line(bounds.position+Vector2(speaker_width+22,9),bounds.position+Vector2(speaker_width+22,31),Color("#656659"),1)
	txt(card.line,bounds.position+Vector2(speaker_width+34,26),17,PALE)

func hud_note() -> String:
	if ember_receipt_active():
		return ember_receipt
	var opening := watchhouse_note()
	if not opening.is_empty(): return opening
	if kiln_ledger_near():
		return "F · Закрыть запись" if kiln_ledger_visible() else "F · Прочитать счётную доску"
	var trial = state.get("ember_trial_offer")
	if trial != null and (trial.status == "fighting" or (trial.status == "waiting" and trial.near)):
		return EmberBrazier.caption(trial)
	var cache = state.get("cache_target")
	if cache != null:
		if cache == "brew" and int(state.active) >= 255:
			return "Фляга полна. Можно взять оберег."
		return "F · %s: %s. Взять можно одно." % ["Отвар" if cache == "brew" else "Оберег",cache_reward_caption(str(cache))]
	var rupture = state.get("arena_strike")
	if rupture != null:
		var forked: bool = bool(rupture.get("forked",false))
		if rupture.active: return "Обе полосы треснули. Соль цела." if forked else "Печь расколола пол. Готовься к следующему удару."
		var player := v(state.player)
		if FinalArena.salt_underfoot(state.get("arena_lanes",[]),player):
			return "Соль держит. Трещина сюда не дойдёт."
		if rupture.segments.any(func(span): return FinalArena.world_rect(span).has_point(player)):
			return "Две трещины. Уйди из полос на светлую соль." if forked else "Пол трещит. Выйди из полосы или встань на светлую соль."
		return "Здесь трещины не достанут." if forked else "За полосой трещина не достанет."
	for enemy in state.enemies:
		var sluice = enemy.get("charge")
		if sluice != null:
			match sluice.phase:
				"warning": return "Сторож поднимает затвор. Шагни поперёк полосы."
				"recovery": return "Сторож застрял. Бей, пока не поднялся."
				_: return "Вода прорвалась. Держись в стороне."
		var ring = enemy.get("ring")
		if ring != null:
			return BellRing.caption(ring,v(state.player))
	var relic := detour_clue_note()
	if not relic.is_empty(): return relic
	var trace := furnace_trace_note()
	if not trace.is_empty(): return trace
	var lock_note := door_hint()
	if not lock_note.is_empty(): return lock_note
	var note := str(state.get("message",""))
	if note == "Страж этажа.":
		return "Следи за замахом. Шагни из отмеченного сектора."
	return note

func combat_hud_items(snapshot: Dictionary) -> Dictionary:
	var charges := int(snapshot.get("active",0))
	var boost := float(snapshot.get("boost",0.0))
	var dash := float(snapshot.get("dash",0.0))
	var magazine := int(snapshot.get("weapon",{}).get("magazine",0))
	var reload := float(snapshot.get("reload",0.0))
	var bolts := ""
	if magazine>0:
		bolts = "Зарядка · %.1f с" % (ceilf(reload*10.0)*0.1) if reload>0.0 else "R · %d/%d болтов" % [int(snapshot.get("ammo",0)),magazine]
	return {
		"brew":"Q · Отвар ×%d" % charges if charges>0 else "",
		"boost":"+Урон · %.1f с" % (ceilf(boost*10.0)*0.1) if boost>0.0 else "",
		"dash":"Space · рывок" if dash<=0.0 else "Рывок · %.1f с" % (ceilf(dash*10.0)*0.1),
		"dash_fill":clampf(1.0-dash/1.5,0.0,1.0),
		"bolts":bolts,
	}

func health_text(snapshot: Dictionary) -> String:
	return "%d / %d" % [int(snapshot.hp),int(snapshot.max_hp)]

func combat_hud_plates(snapshot: Dictionary, items: Dictionary, debug: bool = false) -> Dictionary:
	# Window-space bounds; draw_hud offsets all plates together with existing labels.
	var weapon: Dictionary = snapshot.weapon
	var tall := debug or (int(weapon.get("kind",0))==2 and int(weapon.get("variant",0))==1)
	var frost := int(weapon.get("kind",0))==1 and int(weapon.get("variant",0))==1
	var context: bool = not items.bolts.is_empty() or frost
	var brew_lines := int(not items.brew.is_empty()) + int(not items.boost.is_empty())
	return {
		"health":Rect2(24,11,239,50),
		"weapon":Rect2(278,11,264,89 if tall else (72 if context else 50)),
		"resources":Rect2(550,11,160 if int(snapshot.get("keys",0))>0 else 88,33),
		"brew":Rect2(547,48,115,29 if brew_lines==1 else 48) if brew_lines>0 else Rect2(),
		"dash":Rect2(669,48,96,41),
	}

func draw_hud_plate(layout: Rect2, top: Vector2, tone := Color("#151c22")) -> void:
	if not layout.has_area(): return
	var bounds := Rect2(layout.position+top,layout.size)
	draw_rect(bounds,tone)
	draw_line(Vector2(bounds.position.x,bounds.end.y),bounds.end,Color("#504941"),1)

func draw_hud() -> void:
	var top := Vector2(0,-ROOM_OFFSET_Y)
	var items := combat_hud_items(state)
	var plates := combat_hud_plates(state,items,debug_hitboxes)
	draw_hud_plate(plates.health,top)
	draw_hud_plate(plates.weapon,top)
	draw_hud_plate(plates.resources,top)
	draw_hud_plate(plates.brew,top,Color("#172322"))
	draw_hud_plate(plates.dash,top,Color("#182126"))
	txt("Здоровье",top+Vector2(40,34),16,PALE)
	var display := health_text(state)
	var health_width := font.get_string_size(display,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	txt(display,top+Vector2(240-health_width,34),15,PALE)
	var health := clampf(float(state.hp)/maxf(1.0,float(state.max_hp)),0.0,1.0)
	draw_rect(Rect2(top+Vector2(40,44),Vector2(200,8)),Color("#342a29"))
	draw_rect(Rect2(top+Vector2(40,44),Vector2(200.0*health,8)),Color("#d07960"))
	var weapon: Dictionary = state.weapon
	Art.weapon_sprite(self,int(weapon.kind),top+Vector2(307,36),38.0)
	txt(str(weapon.name),top+Vector2(334,32),17,PALE)
	txt("Урон  %s" % str(snappedf(float(state.current_damage),0.1)),top+Vector2(334,53),15,Color("#c5ae91"))
	if not items.bolts.is_empty():
		txt(items.bolts,top+Vector2(334,73),14,Color("#f3ce8d") if float(state.reload)>0.0 else PALE)
	if debug_hitboxes:
		txt("SID %s  ·  T%d  ·  %.2f с  ·  %d дальн." % [str(state.seed_text),int(weapon.tier),float(weapon.cooldown),int(weapon.range)],top+Vector2(287,92),12,PALE)
	elif int(weapon.kind) == 1 and int(weapon.variant) == 1:
		txt("Иней → раскол +25%",top+Vector2(334,73),13,Color("#9ed8e7"))
	elif int(weapon.kind) == 2 and int(weapon.variant) == 1:
		txt("Навылет · 55% второй цели",top+Vector2(334,92),13,Color("#efb581"))
	icon("shard",top+Vector2(569,28),24)
	txt(str(int(state.loot)),top+Vector2(585,34),16,GOLD)
	if int(state.keys)>0:
		icon("key",top+Vector2(651,28),22)
		txt(str(int(state.keys)),top+Vector2(667,34),16,GOLD)
	if not items.brew.is_empty(): txt(items.brew,top+Vector2(553,68),14,PALE)
	if not items.boost.is_empty():
		txt(items.boost,top+Vector2(553,88 if not items.brew.is_empty() else 68),13,GREEN)
	var dash_ready: bool = items.dash_fill>=1.0
	txt(items.dash,top+Vector2(674,68),13,PALE if dash_ready else Color("#c0cbd0"))
	draw_rect(Rect2(top+Vector2(675,78),Vector2(83,4)),Color("#4c4138"))
	if items.dash_fill>0.0:
		draw_rect(Rect2(top+Vector2(675,78),Vector2(83.0*float(items.dash_fill),4)),Color("#d6b375") if dash_ready else Color("#90a4aa"))
	draw_minimap()
	draw_final_boss_hud()
	if state.pickup_target!=null and not ember_receipt_active():
		var mix := pickup_combat_footer()
		if mix.is_empty():
			draw_weapon_card(state.pickups[int(state.pickup_target)])
		else:
			txt(mix.note,Vector2(32,606),18,PALE)
			txt(mix.weapon,Vector2(40,637),16,GOLD)
			txt(mix.comparison,Vector2(389,637),15,PALE)
		return
	var talk := forge_dialogue_card()
	if not talk.is_empty():
		draw_forge_dialogue(talk)
	else:
		var note := hud_note()
		if note.begins_with("Дарья:") or note.begins_with("Кузнец:"):
			note=""
		if not note.is_empty():
			txt(note,Vector2(32,606),18,PALE)
	if is_watchhouse():
		var controls := "WASD · идти      ЛКМ / J · удар      Space · рывок      Esc · пауза"
		if state.get("hearth_shelter")!=null and state.get("name_fate")=="found":
			controls = "Space · рывок      Tab · карта      Esc · пауза"
		txt(controls,Vector2(32,635),14,Color("#b2a292"))

func menu_action_rect() -> Rect2:
	match state.get("mode"):
		"hub": return HUB_ACTION
		"dead": return DEFEAT_RETURN
		_: return MENU_ACTION

func draw_hub() -> void:
	FloodedStreet.title_backdrop(self,position.x)
	draw_line(Vector2(67,154),Vector2(142,154),GOLD,2)
	txt("ПОДПЕЧЬЕ",Vector2(62,228),70,PALE)
	txt("Под деревней горит окно.",Vector2(67,311),24,PALE)
	txt("Никто не помнит, чья это изба.",Vector2(67,351),18,Color("#d2bca1"))
	var hover := HUB_ACTION.has_point(get_local_mouse_position())
	draw_rect(HUB_ACTION,Color("#edc384") if hover else Color("#d4a366"))
	draw_rect(HUB_ACTION.grow(4),Color("#c9995d"),false,1)
	txt("Спуститься",Vector2(88,470),23,Color("#25191b"))
	txt("Enter",Vector2(314,469),16,Color("#3e2723"))
	var map_hover := HUB_MAP_CODE.has_point(get_local_mouse_position())
	draw_rect(HUB_MAP_CODE,Color("#344a50") if map_hover else Color("#203138"))
	draw_rect(HUB_MAP_CODE,Color("#6c817d"),false,1)
	txt("Код карты",Vector2(86,524),17,PALE)
	txt("T",Vector2(266,524),15,Color("#b5c2b9"))
	draw_rect(HUB_SETTINGS,Color("#344a50") if HUB_SETTINGS.has_point(get_local_mouse_position()) else Color("#203138"))
	draw_rect(HUB_SETTINGS,Color("#6c817d"),false,1)
	txt("Настройки",Vector2(317,524),17,PALE)
	txt("F10",Vector2(433,524),15,Color("#b5c2b9"))
	txt("Осколки  %d     Ранг  %d" % [int(state.bank),int(state.rank)],Vector2(67,572),17,Color("#c5ae91"))
	draw_line(Vector2(67,592),Vector2(394,592),Color("#75583e"),1)
	txt("WASD · идти      ЛКМ / J · удар      Space · рывок",Vector2(67,627),16,PALE)
	txt("F11 · В окно" if is_fullscreen() else "F11 · Во весь экран",Vector2(67,653),14,PALE)
	if map_code_panel.visible:
		draw_rect(Rect2(-position.x,-32,960.0+2.0*position.x,704),Color(0.023,0.045,0.058,0.69))
		draw_rect(MAP_PANEL,Color("#14252c"))
		draw_rect(MAP_PANEL,Color("#7a8880"),false,1)
		draw_line(Vector2(311,208),Vector2(375,208),GOLD,2)
		txt("Код карты",Vector2(311,248),29,PALE)
		txt("Та же карта, новая попытка.",Vector2(311,280),17,Color("#b5c2b9"))

func hearth_action_available() -> bool:
	return is_watchhouse() and not paused and not state.get("book_open",false) and state.get("near_name",false) and (state.get("hearth_shelter")!=null or bool(room_data().get("cleared",false)))

func opening_prompt() -> String:
	if not is_watchhouse():
		return ""
	if state.get("name_fate") != "found" or state.get("book_open",false) or paused:
		return ""
	if hearth_action_available(): return "B / ЛКМ  ·  Прочитать лист"
	if state.get("near_name",false): return "B  ·  Прочитать лист"
	if state.get("hearth_shelter") != null or bool(room_data().get("cleared",false)):
		return "Лист у очага"
	return ""

func watchhouse_light() -> Dictionary:
	if not is_watchhouse(): return {}
	var wick := HEARTH_CANDLES+Vector2(0,-12)
	var size := Vector2(390,156)
	var flicker := 0.99+sin(clock*7.3)*0.024+sin(clock*12.7+0.2)*0.016
	return {"wick":wick,"pool":Rect2(wick-size*0.5,size),"pulse":flicker}

func watchhouse_hero_tint(feet: Vector2) -> Color:
	var light := watchhouse_light()
	if light.is_empty(): return Color.WHITE
	var pool: Rect2 = light.pool
	var radius := (feet-pool.get_center())/(pool.size*0.5)
	var exposure := (1.0-smoothstep(0.05,1.0,radius.length()))*float(light.pulse)
	return Color.WHITE.lerp(Color(1.0,0.89,0.75),clampf(exposure,0.0,1.0))

func draw_opening_hearth() -> void:
	var hold = state.get("hearth_shelter")
	if hold != null:
		var at := v(hold.center)
		var radius := float(hold.radius)
		for i in range(10):
			var start := TAU*float(i)/10.0
			draw_arc(at,radius,start,start+TAU*0.073,13,Color(0.92,0.69,0.37,0.49),1.45,true)
	var p := HEARTH_CANDLES
	prop("candles",watchhouse_light().wick,Vector2(61,61))
	if state.get("name_fate") == "found":
		var paper := p+Vector2(24,7)
		draw_rect(Rect2(paper-Vector2(12,9),Vector2(26,18)),Color("#34221e"))
		draw_colored_polygon(PackedVector2Array([paper+Vector2(-11,-9),paper+Vector2(10,-6),paper+Vector2(8,7),paper+Vector2(-13,5)]),Color("#efd6a8"))
		draw_line(paper+Vector2(-6,-3),paper+Vector2(5,-1),Color("#86594a"),2)
		draw_line(paper+Vector2(-7,1),paper+Vector2(2,3),Color("#86594a"),1.5)

func draw_opening_marker() -> void:
	var caption := opening_prompt()
	if caption.is_empty():
		return
	var anchor := NAME_HEARTH+Vector2(0,48)
	draw_arc(NAME_HEARTH+Vector2(0,7),32,0,TAU,32,Color(0.87,0.60,0.29,0.53),2.0,true)
	draw_colored_polygon(PackedVector2Array([anchor+Vector2(0,-29),anchor+Vector2(7,-21),anchor+Vector2(0,-13),anchor+Vector2(-7,-21)]),GOLD)
	var clickable := hearth_action_available()
	var hovered := clickable and HEARTH_LABEL.has_point(get_local_mouse_position())
	var fill := Color("#291f19") if hearth_press and hovered else (Color("#493623") if hovered else Color("#171214"))
	draw_rect(HEARTH_LABEL,fill)
	draw_rect(HEARTH_LABEL,GOLD if clickable else Color("#8e7764"),false,1)
	var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	txt(caption,anchor+Vector2(-width*0.5,15),17,GOLD if hovered else PALE)

func draw_hostile_markers() -> void:
	for shot in state.shots:
		if not bool(shot.hostile):
			continue
		var p := v(shot.p)
		var direction := v(shot.v).normalized()
		draw_line(p-direction*15.0,p+direction*3.0,Color("#231518"),6.0,true)
		draw_line(p-direction*15.0,p+direction*3.0,Color("#ffe0b4"),2.0,true)
		draw_circle(p,6.0,Color("#261920"))
		draw_arc(p,5.0,0,TAU,12,Color("#ffe0b4"),2.0,true)

func ending_for(snapshot: Dictionary) -> Dictionary:
	return NameEpilogues.for_result(snapshot)

func run_result_lines(result: Dictionary) -> Array[String]:
	var seconds := maxi(0,floori(float(result.get("time",0.0))))
	var hours := floori(seconds/3600.0)
	var span := "%02d:%02d" % [floori(seconds/60.0)%60,seconds%60]
	if hours>0: span="%02d:" % hours+span
	return [
		"Осколки: отложено +%d   ·   в запасе: %d" % [int(result.get("result_award",0)),int(result.get("bank",0))],
		"Этаж %d   ·   Время %s   ·   Ранг %d" % [int(result.get("floor",1)),span,int(result.get("rank",0))]
	]

func surface_vignette(fate: String) -> String:
	match fate:
		"return": return "darya"
		"found": return "ferryman"
	return ""

func draw_surface(ending: Dictionary) -> void:
	var size := SURFACE_ART.get_size()
	var scale_to_cover := maxf(960.0/size.x,704.0/size.y)
	var scaled := size*scale_to_cover
	draw_texture_rect(SURFACE_ART,Rect2(Vector2((960.0-scaled.x)*0.5,-32.0+(704.0-scaled.y)*0.5),scaled),false)
	match surface_vignette(str(ending.id)):
		"darya":
			# Her feet and the shadow rest on the lit doorstep, not on the water.
			var feet := Vector2(752,390)
			draw_set_transform(feet,0.0,Vector2(1.0,0.31))
			draw_circle(Vector2.ZERO,19.0,Color(0.035,0.051,0.056,0.70),true,-1.0,true)
			draw_set_transform(Vector2.ZERO)
			var height := 53.0
			var width := height*DARYA_SPRITE.get_width()/DARYA_SPRITE.get_height()
			draw_texture_rect(DARYA_SPRITE,Rect2(feet-Vector2(width*0.5,height),Vector2(width,height)),false,Color(0.87,0.77,0.64))
		"ferryman":
			var at := Vector2(807,519)
			draw_set_transform(at+Vector2(0,25),0.0,Vector2(1.0,0.31))
			draw_circle(Vector2.ZERO,17.0,Color(0.035,0.051,0.056,0.68),true,-1.0,true)
			draw_set_transform(Vector2.ZERO)
			Art.anim(self,"ferryman","idle",0,at,Vector2(64,64),false,Color(0.69,0.78,0.81))
			var paper := at+Vector2(14,1)
			draw_colored_polygon(PackedVector2Array([paper,paper+Vector2(8,-1),paper+Vector2(10,8),paper+Vector2(2,10)]),Color("#d7c299"))

func draw_epilogue(ending: Dictionary) -> void:
	draw_surface(ending)
	var accent: Color = ending.accent
	draw_rect(EPILOGUE_PANEL,Color(0.043,0.074,0.085,0.94))
	draw_rect(EPILOGUE_PANEL,Color(0.38,0.47,0.46,0.80),false,1.0)
	draw_line(Vector2(80,147),Vector2(129,147),accent,2.0)
	txt("ЭПИЛОГ · "+str(ending.decision),Vector2(145,153),15,accent)
	var code := str(state.get("seed_text",""))
	var code_width := font.get_string_size(code,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	txt(code,Vector2(537-code_width,153),13,Color("#b8c5bd"))
	txt(str(ending.title),Vector2(80,213),42,PALE)
	for i in ending.lines.size():
		txt(str(ending.lines[i]),Vector2(82,263+i*31),19,PALE)
	draw_line(Vector2(82,356),Vector2(537,356),Color("#52605b"),1.0)
	var report := run_result_lines(state)
	txt(report[0],Vector2(82,386),18,accent)
	txt(report[1],Vector2(82,411),18,PALE)
	draw_menu_button(EPILOGUE_RETRY,"Повторить карту · T")
	draw_code_copy(EPILOGUE_COPY)
	draw_menu_button(menu_action_rect(),"В главное меню · Enter")

func defeat_seed_line() -> String:
	return "Код карты   %s" % str(state.get("seed_text",""))

func defeat_feedback(result: Dictionary) -> Array[String]:
	if result.get("mode")!="dead": return []
	match result.get("defeat_cause"):
		"melee": return ["Ближний удар", "В следующий раз выйди за край отмеченной дуги."]
		"projectile": return ["Вражеский снаряд", "Уходи поперёк линии выстрела, а не вдоль неё."]
		"sluice_rush": return ["Рывок Сторожа", "Шагни за край полосы и бей, пока Сторож замер."]
		"bell_ring": return ["Первый звон Колокола", "Войди в центр кольца или уйди за внешний край."]
		"bell_echo": return ["Второй звон Колокола", "На втором звоне центр опасен. Выйди из круга."]
		"furnace_fissure": return ["Разлом Печи", "Пережди удар на светлой соляной полосе."]
		"floor_trap": return ["Напольная ловушка", "Уйди за край круга, пока он только загорается."]
		"mixed": return ["Несколько попаданий разом", "Рывком выйди из отмеченных зон до удара."]
	return []

func draw_defeat() -> void:
	FloodedStreet.title_backdrop(self)
	draw_rect(Rect2(0,-32,960,704),Color(0.06,0.09,0.11,0.24))
	var panel := Rect2(58,111,604,375)
	draw_rect(panel,Color(0.043,0.074,0.085,0.96))
	draw_rect(panel,Color("#667574"),false,1.0)
	draw_line(Vector2(82,155),Vector2(133,155),Color("#c67f69"),2)
	txt("ЗАБЕГ ОКОНЧЕН",Vector2(147,160),15,Color("#d19a88"))
	txt("Ты пал",Vector2(82,224),47,PALE)
	var report := run_result_lines(state)
	var feedback := defeat_feedback(state)
	if not feedback.is_empty():
		txt(feedback[0],Vector2(82,250),18,Color("#f1ac90"))
	txt(report[0],Vector2(82,274),18,GOLD)
	txt(report[1],Vector2(82,298),18,PALE)
	draw_line(Vector2(82,308),Vector2(636,308),Color("#4c6060"),1)
	txt(defeat_seed_line(),Vector2(82,330),18,PALE)
	draw_code_copy(DEFEAT_COPY)
	draw_menu_button(DEFEAT_RETRY,"Повторить карту · T")
	draw_menu_button(menu_action_rect(),"Вернуться · Enter")
	if not feedback.is_empty():
		txt(feedback[1],Vector2(82,434),17,PALE)
	txt("Повтор начнётся у очага. Собранные осколки останутся.",Vector2(82,460),17,Color("#b6c0b8"))
	var frame: int = Art.progress_frame("ferryman","death",(clock-mode_started)/1.1)
	Art.anim(self,"ferryman","death",frame,Vector2(775,389),Vector2(200,200))

func draw_menu() -> void:
	match state.mode:
		"hub": draw_hub()
		"dead": draw_defeat()
		"win":
			var ending := ending_for(state)
			if not ending.is_empty(): draw_epilogue(ending)

func draw_title_settings() -> void:
	draw_rect(Rect2(-position.x,-32,960.0+2.0*position.x,704),Color(0.022,0.048,0.055,0.83))
	draw_rect(TITLE_SETTINGS_PANEL,Color("#18272d"))
	draw_rect(TITLE_SETTINGS_PANEL,Color("#998263"),false,1.5)
	draw_line(Vector2(340,143),Vector2(391,143),GOLD,2)
	txt("Настройки",Vector2(340,182),29,PALE)
	for i in TITLE_OPTIONS.size():
		draw_menu_button(TITLE_OPTIONS[i],title_option_caption(i))
	var focus: Rect2=TITLE_OPTIONS[title_settings_selection]
	draw_rect(focus.grow(3),PAUSE_FOCUS_COLOR,false,1.5,true)
	if audio_preference_error or display_preference_error:
		txt("Часть настроек действует до выхода.",Vector2(340,461),14,PALE)
	else:
		txt("Настройки сохранятся после выхода.",Vector2(340,454),14,Color("#afbab3"))
	txt("↑ ↓ / Tab · выбрать     Enter · применить",Vector2(340,561),14,PALE)

func draw_menu_button(rect: Rect2, caption: String) -> void:
	var hover := rect.has_point(get_local_mouse_position())
	draw_rect(rect,Color("#40313a") if hover else Color("#2d2530"))
	draw_rect(rect,GOLD,false,1.5)
	var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	txt(caption,rect.get_center()+Vector2(-width*0.5,6),18,GOLD)

func draw_book_option(panel: Rect2, key: String, label: String, lines: Array[String], accent: Color, action: String) -> void:
	var hover := panel.has_point(get_local_mouse_position())
	var down := hover and book_press==action
	draw_rect(panel,Color("#384047") if down else (Color("#2b373c") if hover else Color("#1c292d")))
	draw_rect(panel,accent if hover else Color("#596160"),false,1.0)
	var badge := Rect2(panel.position+Vector2(13,12),Vector2(28,28))
	draw_rect(badge,Color("#152024"))
	draw_rect(badge,accent,false,1.0)
	txt(key,badge.position+Vector2(10,20),16,accent)
	var p := panel.position+Vector2(54,24)
	txt(label,p,19,accent)
	for i in lines.size():
		txt(lines[i],p+Vector2(0,24+i*21),16,PALE)

func book_route_card(action: String) -> Dictionary:
	if action == "burn":
		return {"direction":Vector2.UP,"route":"Соляной обход","when":"После боя",
			"lines":["+20% урона до конца забега."]}
	if action == "return":
		return {"direction":Vector2.RIGHT,"route":"Короткий настил","when":"После боя",
			"lines":["У кузнеца: отвар от Дарьи.","Улучшение на 4 осколка дешевле."]}
	return {}

func draw_book_route(panel: Rect2, card: Dictionary, accent: Color) -> void:
	var chip := Rect2(panel.position+Vector2(450,8),Vector2(195,panel.size.y-16))
	draw_rect(chip,Color("#172327"))
	draw_line(Vector2(chip.position.x,chip.position.y),Vector2(chip.position.x,chip.end.y),Color("#526366"),1.0)
	var o := chip.position+Vector2(20,23)
	var direction: Vector2 = card.direction
	var point := o+direction*8.0
	var base := point-direction*6.0
	var side := direction.orthogonal()*4.0
	draw_line(o-direction*6.0,point,accent,2.0,true)
	draw_polyline(PackedVector2Array([base+side,point,base-side]),accent,2.0,true)
	txt(card.when,chip.position+Vector2(38,16),12,Color("#afbbb2"))
	txt(card.route,chip.position+Vector2(38,34),15,PALE)

func draw_name_book() -> void:
	draw_rect(Rect2(0,-ROOM_OFFSET_Y,960,704),Color(0.025,0.042,0.048,0.87))
	draw_rect(BOOK_PANEL,Color("#152126"))
	draw_rect(BOOK_PANEL,Color("#85755b"),false,1.5)
	txt("Книга имён",Vector2(150,158),32,PALE)
	txt("На листе имя Дарьи, а ниже её рукой:",Vector2(150,193),17,Color("#b3c2b6"))
	txt("«Постучи дважды. Я услышу».",Vector2(150,220),20,GOLD)
	var burn := book_route_card("burn")
	var restore := book_route_card("return")
	draw_book_option(BOOK_BURN,"1","Сжечь имя",Array(burn.lines,TYPE_STRING,"",null),Color("#efb585"),"burn")
	draw_book_option(BOOK_RETURN,"2","Вернуть имя",Array(restore.lines,TYPE_STRING,"",null),Color("#b0d1bf"),"return")
	draw_book_route(BOOK_BURN,burn,Color("#efb585"))
	draw_book_route(BOOK_RETURN,restore,Color("#b0d1bf"))
	var defer_note := "Если отложить лист, выбор останется."
	var note_w := font.get_string_size(defer_note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	txt(defer_note,Vector2(480-note_w*0.5,418),14,Color("#b3c2b6"))
	draw_menu_button(BOOK_DEFER,"Отложить лист · Esc")

func draw_pause() -> void:
	draw_rect(Rect2(0,-ROOM_OFFSET_Y,960,704),Color(0.03,0.02,0.04,0.78))
	if floor_chart_open:
		draw_floor_chart()
		return
	if controls_open:
		draw_controls_card()
		return
	draw_rect(PAUSE_PANEL,Color("#211b2a"))
	draw_rect(PAUSE_PANEL,GOLD,false,2)
	txt("ПАУЗА",Vector2(425,175),27,GOLD)
	draw_menu_button(PAUSE_RESUME,"Продолжить · Esc")
	draw_menu_button(PAUSE_MASTER,title_option_caption(0))
	draw_menu_button(PAUSE_AMBIENCE,title_option_caption(1))
	draw_menu_button(PAUSE_EFFECTS,title_option_caption(2))
	draw_menu_button(PAUSE_CONTROLS,"Управление · F1")
	draw_menu_button(PAUSE_QUIT,"Подтвердить выход" if confirm_quit else "Выйти из игры")
	if confirm_quit: txt("Незавершённый забег будет потерян.",Vector2(320,520),14,PALE)
	elif audio_preference_error: txt("Настройка действует до выхода.",Vector2(320,520),14,PALE)
	draw_menu_button(PAUSE_DISPLAY,title_option_caption(3))
	if display_preference_error: txt("Режим действует до выхода.",Vector2(320,597),13,PALE)
	var focused: Rect2 = PAUSE_BUTTONS[pause_selection]
	var left := focused.position.x
	var mid := focused.get_center().y
	draw_rect(focused.grow(3),PAUSE_FOCUS_COLOR,false,1.5,true)
	draw_colored_polygon(PackedVector2Array([Vector2(left-13,mid-5),Vector2(left-5,mid),Vector2(left-13,mid+5)]),PAUSE_FOCUS_COLOR)
	txt("↑ ↓ / Tab · выбрать     Enter · применить",Vector2(332,624),14,PALE)

func draw_controls_card() -> void:
	draw_rect(CONTROLS_PANEL,Color("#211b2a"))
	draw_rect(CONTROLS_PANEL,GOLD,false,2)
	txt("Управление",Vector2(CONTROLS_KEY_X,169),29,GOLD)
	txt("Забег на паузе",Vector2(CONTROLS_KEY_X,196),16,Color("#b5a89c"))
	draw_line(Vector2(CONTROLS_KEY_X,213),Vector2(704,213),Color("#66514a"),1)
	for i in CONTROLS_ROWS.size():
		var y := 241.0+float(i)*26.0
		txt(CONTROLS_ROWS[i][0],Vector2(CONTROLS_KEY_X,y),16,GOLD)
		txt(CONTROLS_ROWS[i][1],Vector2(CONTROLS_DESC_X,y),16,PALE)
	draw_line(Vector2(CONTROLS_KEY_X,467),Vector2(704,467),Color("#66514a"),1)
	draw_menu_button(CONTROLS_BACK,"В меню паузы · Enter / Esc")

func _process(_delta: float) -> void:
	if paused or state.get("book_open") or state.get("mode")!="run": queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,-ROOM_OFFSET_Y,960,724),INK)
	if state.is_empty():
		txt("Загрузка…",Vector2(350,320),22)
		return
	if state.mode == "run":
		draw_run()
		draw_hud()
		draw_forge_offer()
		draw_kiln_ledger_panel()
		draw_opening_marker()
		if state.get("book_open"): draw_name_book()
		if paused: draw_pause()
	else:
		draw_menu()
		if title_settings_open: draw_title_settings()
	if state.mode!="hub":
		WideWorld.draw(self,position.x,-position.y,int(state.get("floor",1)),
			paused or state.get("book_open",false) or map_code_panel.visible)
