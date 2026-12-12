extends SceneTree
# Fixed-seed integration walk. Only normal core movement, attacks and scene key input.
func _initialize() -> void:
	call_deferred("run")

func key(scene, code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func forge_direction(state: Dictionary) -> int:
	var queue := [[int(state.room), -1]]
	var seen := {}
	while not queue.is_empty():
		var item: Array = queue.pop_front()
		var id: int = item[0]
		if seen.has(id): continue
		seen[id] = true
		if int(state.map[id].kind) == 2: return item[1]
		for direction in 4:
			var neighbor := int(state.map[id].doors[direction])
			if neighbor >= 0 and not state.map[neighbor].locked:
				queue.append([neighbor, direction if item[1] == -1 else item[1]])
	return -1

func verify_forge_material(scene) -> bool:
	if not scene.has_method("flooded_forge_anchor"):
		push_error("First forge needs a coal-anchored warm deck profile")
		return false
	var bench_props: Array = scene.world_props().filter(func(prop): return prop.type == "forge_bench")
	if bench_props.size() != 1 or scene.flooded_forge_anchor() != bench_props[0].p:
		push_error("Deck light must follow the one real bench")
		return false
	if scene.world_props().any(func(prop): return prop.get("name","") in ["pot","candles"]):
		push_error("Generic scenery interrupts the work area")
		return false
	var old_floor: int = scene.state.floor
	scene.state.floor = 2
	var deep_is_dark: bool = scene.flooded_forge_anchor() == null
	scene.state.floor = old_floor
	return deep_is_dark

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	# Visual fixture only; the full-run window and mixer tests exercise ambience.
	scene.floor_audio_enabled=false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	key(scene, KEY_B)
	key(scene, KEY_2)
	if scene.has_method("flooded_forge_anchor") and scene.flooded_forge_anchor() != null:
		push_error("Opening room must not use the forge lighting profile")
		quit(1)
		return
	var previous_room := -1
	var direction := -1
	for tick in 18000:
		var s: Dictionary = scene.state
		if s.mode != "run": break
		var p: Vector2 = scene.v(s.player)
		var target := p
		var firing := false
		var movement := Vector2.ZERO
		if not s.enemies.is_empty():
			target = scene.v(s.enemies[0].p)
			for enemy in s.enemies:
				var candidate: Vector2 = scene.v(enemy.p)
				if p.distance_squared_to(candidate) < p.distance_squared_to(target): target = candidate
			var distance := p.distance_to(target)
			if distance > 64: movement = p.direction_to(target)
			elif distance < 46: movement = target.direction_to(p)
			firing = distance < 92
		elif s.darya_position != null:
			target = scene.v(s.darya_position)
			if p.distance_to(target) < 41:
				var before := int(s.active)
				key(scene, KEY_F)
				key(scene, KEY_F)
				if not scene.state.darya_gave_brew or int(scene.state.active) != before+1: break
				if not scene.has_method("darya_sprite_rect") or not scene.has_method("darya_is_present"):
					push_error("Darya needs an authored, grounded NPC sprite")
					quit(1)
					return
				if not scene.has_method("smith_sprite_rect"):
					push_error("The world forge needs a grounded smith instead of the map token")
					quit(1)
					return
				var smith_feet: Vector2 = scene.v(scene.state.smith_position)
				var smith_shape: Rect2 = scene.smith_sprite_rect(smith_feet)
				var smith_image: Image = scene.SMITH_SPRITE.get_image()
				if scene.world_props().filter(func(prop): return prop.type == "smith" and prop.p == smith_feet).size() != 1 or smith_shape.size.y < 65.0 or not is_equal_approx(smith_shape.end.y,smith_feet.y+2.0) or smith_image.get_pixel(0,0).a > 0.01:
					push_error("Smith actor is missing, off anchor, or not a cutout")
					quit(1)
					return
				var feet: Vector2 = scene.v(scene.state.darya_position)
				var sprite: Rect2 = scene.darya_sprite_rect(feet)
				if not scene.darya_is_present() or not scene.darya_prompt_visible(feet) or sprite.size.y < 60.0 or not is_equal_approx(sprite.end.y,feet.y+2.0) or not is_equal_approx(sprite.get_center().x,feet.x):
					push_error("Darya's sprite must be centered and grounded at the Rust position")
					quit(1)
					return
				var actor_image: Image = scene.DARYA_SPRITE.get_image()
				if actor_image == null or actor_image.get_height() != 240 or actor_image.get_pixel(0,0).a > 0.01 or actor_image.get_pixel(actor_image.get_width() >> 1,actor_image.get_height() >> 1).a < 0.8:
					push_error("Expected a transparent actor cutout with an opaque torso")
					quit(1)
					return
				await process_frame
				await process_frame
				key(scene, KEY_Q)
				if scene.state.boost <= 0: break
				if not scene.uses_flooded_art() or not scene.world_props().any(func(prop): return prop.type == "forge_bench"):
					push_error("First-floor forge must retain the flooded street art and show an actual bench")
					quit(1)
					return
				if not verify_forge_material(scene):
					quit(1)
					return
				var args := OS.get_cmdline_user_args()
				var flag := args.find("--capture-forge")
				if flag >= 0:
					await RenderingServer.frame_post_draw
					if flag + 1 >= args.size() or root.get_texture().get_image().save_png(args[flag+1].path_join("new-forge.png")) != OK:
						push_error("Forge window capture failed")
						quit(1)
						return
				print("Forgekeeper and Darya: grounded alpha actors, real forge walk, F twice gave one brew and Q activated it. Room ",s.room)
				scene.floor_ambience.sync(0)
				scene.queue_free()
				await create_timer(0.18).timeout
				quit(0)
				return
			movement = p.direction_to(target)
		else:
			if previous_room != int(s.room):
				previous_room = int(s.room)
				direction = forge_direction(s)
			if direction < 0: break
			target = [Vector2(480,108),Vector2(930,333),Vector2(480,565),Vector2(28,333)][direction]
			movement = p.direction_to(target)
		scene.core.step(1.0/60.0,movement,target,firing)
		scene.refresh()
	push_error("Forge walk failed: %s floor %s room %s" % [scene.state.mode,scene.state.floor,scene.state.room])
	quit(1)
