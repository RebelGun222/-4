extends "res://tests/full_run_test.gd"
# Drive the actual game to the first cache; no injected position or resources.

func reach_cache(option: String, path: String, seed: String, route: int) -> bool:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://cache-test-%d-%s.cfg" % [OS.get_process_id(),option]
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.floor_audio_enabled = false
	scene.core.command("start:"+seed)
	scene.refresh()
	key(scene,KEY_B)
	key(scene,KEY_2 if route==2 else KEY_1)
	var cache := room_of(scene.state.map,1)
	var claimed := false
	var switched := false
	var stepped_out := false
	var neighbor := -1
	var granted := 0
	var stat := "passive" if option == "charm" else "active"
	var other := "active" if option == "charm" else "passive"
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
		elif claimed:
			if s.room == cache and stepped_out:
				key(scene,KEY_F)
				key(scene,KEY_F)
				var trays_after: Array = scene.upper_cache_trays()
				if int(scene.state[stat]) != granted or not scene.state.map[cache].cache_used or trays_after.size()!=2 or not trays_after.all(func(tray):return not tray.available):
					push_error("Leaving and returning must not refill either tray")
					return false
				print("PIER_SUPPLY_OK: %s %s E swap and reentry kept trays empty" % [seed,option])
				DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
				root.remove_child(scene)
				scene.queue_free()
				return true
			if s.room != cache:
				stepped_out=true
				var back := direction(s.map,int(s.room),cache)
				if back<0: break
				move=p.direction_to(EDGE[back])
			elif not switched:
				var weapon := Vector2(480,270)
				move=p.direction_to(weapon)
				if s.pickup_target!=null:
					var target: Dictionary=s.pickups[int(s.pickup_target)]
					key(scene,KEY_E)
					if scene.state.weapon!=target.weapon or not scene.state.map[cache].cache_used:
						push_error("Separate E swap after F must equip the visible weapon and keep the empty trays")
						return false
					switched=true
			else:
				if neighbor<0:
					for d in 4:
						var dest := int(s.map[cache].doors[d])
						if dest>=0 and bool(s.map[dest].cleared) and not bool(s.map[dest].locked):
							neighbor=dest
							break
				var exit := direction(s.map,int(s.room),neighbor)
				if exit<0: break
				move=p.direction_to(EDGE[exit])
		elif s.room != cache:
			var next := direction(s.map,int(s.room),cache)
			if next < 0: break
			move = p.direction_to(EDGE[next])
		else:
			if not scene.has_method("cache_reward_caption") or s.get("cache_slots",[]).size() != 2:
				push_error("A reachable cache needs two visible choices")
				return false
			if not scene.has_method("upper_cache_trays"):
				push_error("Flooded cache needs physical trays at the two fixed reach circles")
				return false
			var trays: Array = scene.upper_cache_trays()
			var props: Array = scene.world_props()
			if trays.size()!=2 or trays[0].p!=Vector2(410,350) or trays[1].p!=Vector2(550,350) or trays[0].choice!="charm" or trays[1].choice!="brew":
				push_error("Tray composition does not match the two old F anchors")
				return false
			if not props.any(func(item):return item.type=="flooded_supply_shelf" and item.p.y<=124.0) or props.any(func(item):return item.get("name","")=="chest"):
				push_error("The first cache must be a wall shelf, not the old golden chest pedestal")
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
				key(scene,KEY_F)
				key(scene,KEY_F)
				if int(scene.state[stat]) != int(s[stat])+1 or scene.state[other] != s[other] or not scene.state.map[cache].cache_used or scene.state.cache_target != null:
					push_error("F should grant one choice exactly once")
					return false
				var empty: Array = scene.upper_cache_trays()
				if empty.size()!=2 or not empty.all(func(tray):return not tray.available and not tray.selected):
					push_error("Spent trays must stay in place with no rewards or prompt")
					return false
				if not scene.state.pickups.any(func(item): return int(item.kind) == 1):
					push_error("Claiming a reward must not consume the separate weapon")
					return false
				if path != "" and option == "brew" and not await capture(path.path_join("cache-empty.png")): return false
				claimed=true
				granted=int(scene.state[stat])
		scene.clock += DT
		scene.core.step(DT,move,aim,fire)
		scene.refresh()
	push_error("Failed to complete the cache and reentry on seed "+seed)
	return false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else ""
	var seed := args[1] if args.size()>1 else "1A"
	var route := int(args[2]) if args.size()>2 else 2
	var ok := await reach_cache("charm",out,seed,route)
	if ok: ok = await reach_cache("brew",out,seed,route)
	if ok: print("Cache: ordinary movement, both rewards, pause, one claim and separate weapon")
	quit(0 if ok else 1)
