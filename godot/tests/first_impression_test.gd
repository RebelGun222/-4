extends SceneTree

func _initialize() -> void:
	if ProjectSettings.get_setting("application/boot_splash/show_image",true):
		push_error("The playtest must open on its own identity, not the default engine logo")
		quit(1)
		return
	call_deferred("run")
	create_timer(8.0).timeout.connect(func(): quit(1))

func key(scene, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func pointer(scene, local: Vector2, pressed: bool, double_click := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = scene.get_global_transform_with_canvas() * local
	event.pressed = pressed
	event.double_click = double_click
	scene._input(event)

func click(scene, local: Vector2) -> void:
	pointer(scene,local,true)
	pointer(scene,local,false)

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok

func sample(path: String) -> bool:
	if "--capture-opening" not in OS.get_cmdline_user_args():
		return true
	await RenderingServer.frame_post_draw
	var args := OS.get_cmdline_user_args()
	var flag := args.find("--capture-opening")
	if flag + 1 >= args.size(): return false
	var target := args[flag+1]
	return root.get_texture().get_image().save_png(target.path_join(path)) == OK

const WATCH_PATH := "res://assets/drowned_watchtower.webp"
const WATER_PATH := "res://assets/flooded_water.webp"
const JUNCTION_PATH := "res://assets/flooded_junction.webp"

func backdrop(scene) -> String:
	return scene.pier_backdrop_for_room().resource_path

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("read_display_choice") or not scene.has_method("save_display_choice"):
		scene.free()
		check(false,"Missing isolated display preference")
		return
	scene.display_preferences_path="user://test-display-choice-%d.cfg"%OS.get_process_id()
	if not check(not scene.read_display_choice(),"Missing display file must mean windowed"): return
	if not check(scene.save_display_choice(true) and scene.read_display_choice(),"Fullscreen choice must persist"): return
	var invalid := ConfigFile.new()
	invalid.set_value("video","fullscreen","true")
	invalid.save(scene.display_preferences_path)
	if not check(not scene.read_display_choice(),"Invalid display choice must fail safe"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.display_preferences_path))
	root.add_child(scene)
	if not check(scene.state.mode == "hub" and scene.has_method("opening_prompt"), "Opening must expose a state-based prompt"):
		return
	if not check(scene.opening_prompt() == "" and not scene.is_watchhouse() and scene.has_method("uses_flooded_art") and scene.uses_flooded_art(), "Hub must use flooded art without an interact marker"):
		return
	if not check(scene.has_method("mooring_for_room"), "The ferryman's mooring layer is missing"): return
	if not check(scene.mooring_for_room().is_empty(), "The front mooring belongs to the run, not the title"): return
	if not check(backdrop(scene) == WATER_PATH, "Unchanged title backdrop selection"): return
	if not check(scene.has_method("watchhouse_light"),"Missing a persistent, room-bound light pool"): return
	if not check(scene.watchhouse_light().is_empty(),"No game-world light on the title"): return
	if not check(await sample("new-hub.png"), "Failed to capture hub"):
		return
	key(scene, KEY_ENTER)
	if not check(scene.state.mode == "run" and scene.is_watchhouse() and scene.uses_flooded_art() and scene.opening_prompt().begins_with("B") and "У очага" in scene.hud_note(), "The first room shows the watchhouse and B before combat"):
		return
	if not check(backdrop(scene) == WATCH_PATH, "First hearth must have a distinct watchtower silhouette"): return
	var torch: Dictionary = scene.watchhouse_light()
	var pool: Rect2 = torch.pool
	if not check(scene.FloodedStreet.DECK_RECT.encloses(pool) and pool.get_center()==torch.wick and pool.size.x>=240.0 and pool.size.y<=160.0,
			"Soft light must be centered at the wick, foreshortened and bounded by the deck"): return
	if not check(scene.watchhouse_hero_tint(torch.wick).b<0.8 and scene.watchhouse_hero_tint(Vector2(100,250))==Color.WHITE,
			"Warm bounce should affect the hero only within the pool"): return
	var image: Image = scene.FloodedStreet.watchhouse_light_profile().get_image()
	if not check(image.get_pixel(64,64).a>0.42 and image.get_pixel(88,64).a<0.29 and image.get_pixel(0,64).a<0.01,
			"Light needs a strong center with a soft falloff, not a solid decal"): return
	var age: float = scene.clock
	scene.clock=age+0.19
	var pulse: float = scene.watchhouse_light().pulse
	if not check(pulse>=0.90 and pulse<=1.08 and pulse!=float(torch.pulse),"Light motion must be a subtle flicker"): return
	scene.clock=age
	var plate: Texture2D = scene.pier_backdrop_for_room()
	if not check(plate.get_size() == Vector2(960,160), "Watchtower must be a ready-to-render panorama, not full-screen art"): return
	var boat: Dictionary = scene.mooring_for_room()
	var hull: Rect2 = boat.get("hull",Rect2())
	var tie: Vector2 = boat.get("tie",Vector2.ZERO)
	if not check(Rect2(685,571,261,83).encloses(hull) and hull.size.x>=190.0 and hull.size.y>=40.0
			and tie.x>=685.0 and tie.x<=935.0 and tie.y>=554.0 and tie.y<=570.0, "Boat and tether must stay outside the arena and the left HUD"): return
	var art: Texture2D = boat.get("art")
	if not check(art!=null and art.get_width()>=2*hull.size.x and art.get_image().detect_alpha()!=Image.ALPHA_NONE,
			"Boat must have a fine transparent sprite, not a new floor"): return
	scene.state.room=1
	if not check(scene.mooring_for_room().is_empty(), "Boat leaked from hearth to salt detour"): return
	if not check(scene.watchhouse_light().is_empty(),"Opening light leaked into a different room"): return
	if not check(backdrop(scene) == WATER_PATH, "Must not replace the detour vista"): return
	scene.state.room=3
	if not check(backdrop(scene) == JUNCTION_PATH, "Must not replace the junction vista"): return
	scene.state.room=0
	scene.state.floor=2
	if not check(backdrop(scene) == WATER_PATH, "Must not select tower art underground"): return
	if not check(scene.mooring_for_room().is_empty(), "Boat leaked to salt cellars"): return
	scene.state.floor=1
	if not check(scene.has_method("hearth_shelter_note") and "свет" in scene.hearth_shelter_note(), "The player needs a visible first-hearth grace hint"): return
	scene.set_physics_process(false)
	var enemy: Vector2 = scene.v(scene.state.enemies[0].p)
	for tick in 120:
		scene.core.step(1.0/60.0,Vector2.ZERO,Vector2.ZERO,false)
	scene.refresh()
	if not check(scene.v(scene.state.enemies[0].p) == enemy and int(scene.state.hp) == 100 and scene.state.shots.is_empty(), "Waiting in light cannot take damage or move the enemies"): return
	var original_floor: int = scene.state.floor
	scene.state.floor = 2
	if not check(not scene.uses_flooded_art(), "Do not style floor two as flooded street"):
		return
	scene.state.floor = original_floor
	if not check(await sample("new-room.png"), "Failed to capture room"):
		return
	key(scene, KEY_F2)
	if not check(scene.debug_hitboxes, "F2 restores debug information"):
		return
	key(scene, KEY_F2)
	var tag:Vector2 = scene.world_camera()*scene.HEARTH_LABEL.get_center()
	pointer(scene,tag,true)
	scene._physics_process(1.0/60.0)
	if not check(not scene.state.book_open and not scene.state.attacking and scene.state.hearth_shelter!=null, "Pressing the hearth label must not start combat or open before release"): return
	pointer(scene,tag,false)
	if not check(scene.state.book_open and scene.state.hearth_shelter!=null, "Releasing at the hearth label must open the Book"): return
	pointer(scene,tag,true,true)
	pointer(scene,tag,false)
	if not check(scene.state.book_open and scene.state.name_fate=="found", "A double click must not press the popup's defer button"): return
	key(scene,KEY_ESCAPE)
	pointer(scene,tag,true)
	pointer(scene,scene.world_camera()*(scene.HEARTH_LABEL.get_center()+Vector2(149,0)),false)
	scene._physics_process(1.0/60.0)
	if not check(not scene.state.book_open and not scene.state.attacking and scene.state.hearth_shelter!=null, "Dragging off the label cancels without an attack"): return
	pointer(scene,tag,true)
	key(scene,KEY_ESCAPE)
	pointer(scene,tag,false)
	key(scene,KEY_ESCAPE)
	if not check(not scene.paused and not scene.state.book_open and scene.state.hearth_shelter!=null, "Pause cancels pending world action"): return
	key(scene, KEY_ESCAPE)
	var still: Dictionary=scene.watchhouse_light()
	scene._physics_process(0.05)
	if not check(scene.paused and scene.watchhouse_light()==still,"Pause must freeze the pool without extinguishing it"): return
	key(scene, KEY_ESCAPE)
	if not check("WASD" in scene.hearth_shelter_note() and "J" in scene.hearth_shelter_note(), "New players need to see movement and the keyboard attack before combat"): return

	key(scene, KEY_B)
	if not check(scene.state.book_open and scene.opening_prompt() == "", "Book opens and hides world prompt"):
		return
	key(scene, KEY_ESCAPE)
	if not check(scene.opening_prompt().begins_with("B"), "Deferring restores prompt"):
		return
	key(scene, KEY_B)
	key(scene, KEY_1)
	if not check(scene.state.name_fate == "burn" and scene.opening_prompt() == "", "Resolved name removes prompt"):
		return
	click(scene,Vector2(480,225))
	scene._physics_process(1.0/60.0)
	if not check(scene.hearth_shelter_note().is_empty() and scene.state.attacking, "Ordinary mouse attack leaves the standoff and attacks"): return
	if not check(backdrop(scene) == WATCH_PATH, "Must retain landmark after the fight starts"): return
	if not check(scene.state.hearth_shelter==null and scene.watchhouse_light().wick==torch.wick,
			"Starting the fight ends protection, not the visual light"): return
	print("HEARTH_LIGHT_OK: wick, falloff, room, pause and no safety after the fight starts")
	if not check(await sample("new-combat.png"), "Failed to capture active first battle"): return
	scene.queue_free()
	await process_frame
	var mouse_scene = load("res://main.tscn").instantiate()
	root.add_child(mouse_scene)
	var button: Rect2 = mouse_scene.menu_action_rect()
	click(mouse_scene,button.position-Vector2(12,12))
	if not check(mouse_scene.state.mode == "hub", "Click outside start button must not start"):
		return
	click(mouse_scene,button.get_center())
	if not check(mouse_scene.state.mode == "run" and not mouse_scene.fire_pending, "Start button must start without attacking"):
		return
	mouse_scene.set_physics_process(false)
	click(mouse_scene,Vector2(480,225))
	mouse_scene._physics_process(1.0/60.0)
	if not check(mouse_scene.state.hearth_shelter==null and mouse_scene.state.near_name and mouse_scene.state.attacking, "Attack outside the label must end the shelter"): return
	click(mouse_scene,tag)
	if not check(not mouse_scene.state.book_open and mouse_scene.fire_pending, "During combat every click in the arena must stay an attack"): return
	key(mouse_scene,KEY_B)
	if not check(mouse_scene.state.book_open and not mouse_scene.fire_pending, "B is still available in combat beside the sheet"): return

	mouse_scene.queue_free()
	await process_frame
	await create_timer(0.12).timeout
	print("Opening: safe wait, clickable name book, cancelled gestures, visible light, real attack and both start controls passed")
	quit(0)
