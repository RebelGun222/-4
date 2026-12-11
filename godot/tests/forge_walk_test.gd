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

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	key(scene, KEY_B)
	key(scene, KEY_2)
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
			if p.distance_to(target) < 60:
				var before := int(s.active)
				key(scene, KEY_F)
				key(scene, KEY_F)
				if not scene.state.darya_gave_brew or int(scene.state.active) != before+1: break
				await process_frame
				await process_frame
				key(scene, KEY_Q)
				if scene.state.boost <= 0: break
				if not scene.uses_flooded_art() or not scene.world_props().any(func(prop): return prop.type == "forge_bench"):
					push_error("First-floor forge must retain the flooded street art and show an actual bench")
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
				print("Seed 1A: reached forge through combat; F twice gave one brew; Q activated it. Room ",s.room)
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
