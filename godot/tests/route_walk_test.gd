extends SceneTree
# No injected HP, teleports, unlocked doors or cleared rooms.
const EDGE := [Vector2(480,108),Vector2(930,333),Vector2(480,565),Vector2(28,333)]

func _initialize() -> void:
	call_deferred("run")

func key(scene, code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func walk(scene, directions: Array, expected: Array) -> bool:
	for i in directions.size():
		var reached := false
		for tick in 5400:
			var s: Dictionary = scene.state
			if s.mode != "run": break
			if int(s.room) == expected[i]:
				reached = true
				break
			var p: Vector2 = scene.v(s.player)
			var target: Vector2 = EDGE[directions[i]]
			var motion := p.direction_to(target)
			var attack := false
			if not s.enemies.is_empty():
				target = scene.v(s.enemies[0].p)
				for enemy in s.enemies:
					var candidate: Vector2 = scene.v(enemy.p)
					if p.distance_squared_to(candidate) < p.distance_squared_to(target): target = candidate
				var distance := p.distance_to(target)
				motion = p.direction_to(target) if distance > 64 else (target.direction_to(p) if distance < 46 else Vector2.ZERO)
				attack = distance < 92
			scene.core.step(1.0/60.0,motion,target,attack)
			scene.refresh()
		if not reached: return false
	return true

func run() -> void:
	for route in [KEY_1,KEY_2]:
		var scene = load("res://main.tscn").instantiate()
		root.add_child(scene)
		scene.set_physics_process(false)
		scene.core.command("start:1A")
		scene.refresh()
		key(scene,KEY_B)
		key(scene,route)
		var shortcut: bool = route == KEY_2
		if scene.route_label(0) != "Соляной обход" or scene.route_label(1) != ("Короткий настил" if shortcut else "Настил поднят"):
			push_error("Route marker does not match passage state")
			quit(1)
			return
		var args := OS.get_cmdline_user_args()
		var capture := args.find("--capture-routes")
		if capture >= 0:
			await process_frame
			await RenderingServer.frame_post_draw
			var path := args[capture+1].path_join("return.png" if shortcut else "burn.png")
			if root.get_texture().get_image().save_png(path) != OK:
				push_error("Could not save route window")
				quit(1)
				return
		var steps: Array = [1,3] if shortcut else [0,1,2,0,3,2]
		var rooms: Array = [3,0] if shortcut else [1,2,3,2,1,0]
		if not walk(scene,steps,rooms):
			push_error("Route %s failed: %s room %s HP %s" % [route,scene.state.mode,scene.state.room,scene.state.hp])
			quit(1)
			return
		print("Seed 1A, ",scene.state.name_fate,": fought, walked rooms ",rooms," with ordinary movement; HP ",scene.state.hp)
		root.remove_child(scene)
		scene.queue_free()
	quit(0)
