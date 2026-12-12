extends "res://tests/full_run_test.gd"
# Drive the actual game to the first cache; no injected position or resources.

func reach_cache(option: String, path: String) -> bool:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://cache-test-%d-%s.cfg" % [OS.get_process_id(),option]
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.floor_audio_enabled = false
	scene.core.command("start:1A")
	scene.refresh()
	key(scene,KEY_B)
	key(scene,KEY_2)
	var cache := room_of(scene.state.map,1)
	for tick in 9600:
		var s: Dictionary = scene.state
		var p: Vector2 = scene.v(s.player)
		if s.mode != "run": break
		var move := Vector2.ZERO
		var aim := Vector2.ZERO
		var fire := false
		if not s.enemies.is_empty():
			var input := fight(scene,s,p,tick)
			move = input[0]
			aim = input[1]
			fire = input[2]
		elif s.room != cache:
			var next := direction(s.map,int(s.room),cache)
			if next < 0: break
			move = p.direction_to(EDGE[next])
		else:
			if not scene.has_method("cache_reward_caption") or s.get("cache_slots",[]).size() != 2:
				push_error("A reachable cache needs two visible choices")
				return false
			var goal := Vector2(410,350) if option == "charm" else Vector2(550,350)
			move = p.direction_to(goal)
			if s.get("cache_target") == option:
				if not "F" in scene.hud_note() or not scene.cache_reward_caption(option).contains("4,5%" if option == "charm" else "20"):
					push_error("A choice must advertise its effect and key before taking it")
					return false
				key(scene,KEY_ESCAPE)
				key(scene,KEY_F)
				if scene.state.map[cache].cache_used:
					push_error("Pause must block cache interaction")
					return false
				key(scene,KEY_ESCAPE)
				if path != "" and not await capture(path.path_join("cache-" + option + ".png")): return false
				var stat := "passive" if option == "charm" else "active"
				var other := "active" if option == "charm" else "passive"
				key(scene,KEY_F)
				key(scene,KEY_F)
				if int(scene.state[stat]) != int(s[stat])+1 or scene.state[other] != s[other] or not scene.state.map[cache].cache_used or scene.state.cache_target != null:
					push_error("F should grant one choice exactly once")
					return false
				if not scene.state.pickups.any(func(item): return int(item.kind) == 1):
					push_error("Claiming a reward must not consume the separate weapon")
					return false
				if path != "" and option == "brew" and not await capture(path.path_join("cache-empty.png")): return false
				DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
				root.remove_child(scene)
				scene.queue_free()
				return true
		scene.clock += DT
		scene.core.step(DT,move,aim,fire)
		scene.refresh()
	push_error("Failed to walk to the cache pickup on seed 1A")
	return false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else ""
	var ok := await reach_cache("charm",out)
	if ok: ok = await reach_cache("brew",out)
	if ok: print("Cache: ordinary movement, both rewards, pause, one claim and separate weapon")
	quit(0 if ok else 1)
