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

func gates_match_live_room(scene) -> bool:
	if not scene.has_method("room_gate"): return false
	var s: Dictionary = scene.state
	var room: Dictionary = s.map[int(s.room)]
	for d in 4:
		var gate: Dictionary = scene.room_gate(d)
		var dest := int(room.doors[d])
		if dest < 0:
			if not gate.is_empty(): return false
		elif gate.get("status") != ("open" if room.cleared else "combat"):
			# Optional key doors are covered by the dedicated floor chart case.
			if not (room.cleared and bool(s.map[dest].locked) and gate.get("status") in ["locked","key_ready"]): return false
	return true

func bridge_matches(scene) -> bool:
	if not gates_match_live_room(scene):
		push_error("Live world door signs must agree with the route and combat state")
		return false
	if not scene.has_method("pier_bridge_view"):
		push_error("Show the physical raised or lowered gangway at each bank")
		return false
	var s: Dictionary = scene.state
	var view: Dictionary = scene.pier_bridge_view()
	var id := int(s.room)
	if id not in [0,3]:
		return view.is_empty()
	var direction := 1 if id == 0 else 3
	var linked := int(s.map[id].doors[direction]) >= 0
	return (int(view.get("direction",-1)) == direction
		and bool(view.get("lowered",not linked)) == linked
		and bool(view.get("passable",not (linked and s.map[id].cleared))) == (linked and s.map[id].cleared))

func walk(scene, directions: Array, expected: Array) -> bool:
	if not scene.has_method("detour_clue"):
		push_error("The detour needs an optional environmental clue")
		return false
	var tested_held_attack := false
	for i in directions.size():
		var reached := false
		for tick in 5400:
			var s: Dictionary = scene.state
			if s.mode != "run": break
			if int(s.room) == expected[i]:
				if not bridge_matches(scene): return false
				if i==0 and (not tested_held_attack or scene.keyboard_attack_pending or scene.keyboard_attack_held):
					push_error("A new room must clear keyboard input held at the preceding door")
					return false
				var id := int(s.room)
				if not scene.has_method("pier_backdrop_for_room"):
					push_error("The junction needs a unique backdrop reached from both routes")
					return false
				var view: Texture2D = scene.pier_backdrop_for_room()
				if (id == 3) != (view == scene.FloodedStreet.JUNCTION) or (id == 3 and view.get_width() < 960):
					push_error("The junction backdrop must be scoped to the real room and contain fine detail")
					return false
				if not scene.has_method("detour_deck_role") or not scene.has_method("detour_floor_dressing"):
					push_error("Route needs its own readable deck material and perimeter dressing")
					return false
				var deck_role: String = scene.detour_deck_role()
				var expected_deck := "canopy" if id==1 else ("yard" if id==2 else "")
				if deck_role!=expected_deck:
					push_error("Only real detour rooms may use the new floors, even when revisited")
					return false
				var tex: Texture2D = scene.FloodedStreet.deck_texture(deck_role)
				var props: Array = scene.detour_floor_dressing()
				if (tex==scene.FloodedStreet.DECK)!=(expected_deck=="") or props.size()!=(0 if expected_deck=="" else 1):
					push_error("Wrong deck texture or missing landmark dressing")
					return false
				if not expected_deck.is_empty():
					var wanted := "detour_salt_deck.webp" if id==1 else "detour_wet_deck.webp"
					if tex.resource_path.get_file()!=wanted or tex.get_width()<960:
						push_error("Each route needs an independent fine-grained authored texture")
						return false
					if scene.world_props().any(func(item): return item.get("name","") in ["pot","candles"]):
						push_error("The detour should not repeat the identical pot and candle")
						return false
					var bounds: Rect2 = props[0].bounds
					if not Rect2(56,137,847,399).encloses(bounds) or bounds.intersects(Rect2(380,180,200,377)) or bounds.intersects(Rect2(38,293,884,83)):
						push_error("Perimeter dressing must stay away from lane and door markings")
						return false
				if id not in [1,2] and scene.has_method("detour_vista") and not scene.detour_vista().is_empty():
					push_error("Detour vista leaked outside its rooms")
					return false
				if id == 3 and not bool(s.map[id].cleared):
					var arrival: Vector2 = scene.v(s.player)
					if s.enemies.any(func(enemy): return arrival.distance_to(scene.v(enemy.p)) < 105.0):
						push_error("A fresh junction entrance must not place a foe within 105 world units")
						return false
				var junction_flag := OS.get_cmdline_user_args().find("--capture-junction")
				if id == 3 and junction_flag >= 0 and not scene.has_meta("junction"):
					scene.set_meta("junction",true)
					scene.queue_redraw()
					await process_frame
					await RenderingServer.frame_post_draw
					var path := OS.get_cmdline_user_args()[junction_flag+1].path_join(str(s.name_fate)+"-junction.png")
					if root.get_texture().get_image().save_png(path) != OK: return false
				if id not in [1,2] and scene.has_method("detour_clue") and not scene.detour_clue().is_empty():
					push_error("Detour clues must not leak onto the short route or junction")
					return false
				if id in [1,2] and not bool(s.map[id].cleared):
					var role := "canopy" if id == 1 else "yard"
					var title := "Соляной навес" if id == 1 else "Размытый двор"
					if s.get("detour_room") != role or not scene.hud_note().begins_with(title):
						push_error("Detour entries need a distinct, current room name and role")
						return false
					if not scene.has_method("detour_vista"):
						push_error("Detour rooms need distinct painted landmarks outside combat")
						return false
					var expected_cell := 0 if id == 1 else 1
					var vista: Dictionary = scene.detour_vista()
					var bounds: Rect2 = vista.get("bounds",Rect2())
					if int(vista.get("cell",-1)) != expected_cell or bounds.size.x < 800.0 or bounds.end.y > 108.0 or bounds.intersects(Rect2(38,108,884,450)):
						push_error("Landmark cell/placement must match live room and end above the rail")
						return false
					if not scene.has_method("detour_clue") or scene.detour_clue().is_empty() or not scene.detour_clue_note().is_empty():
						push_error("Every detour room needs a physical clue that stays quiet in battle")
						return false
					var flag := OS.get_cmdline_user_args().find("--capture-detour")
					if flag >= 0 and not scene.has_meta(role):
						scene.set_meta(role,true)
						scene.queue_redraw()
						await process_frame
						await RenderingServer.frame_post_draw
						var path := OS.get_cmdline_user_args()[flag+1].path_join(str(s.name_fate)+"-"+role+".png")
						if root.get_texture().get_image().save_png(path) != OK: return false
				reached = true
				break
			var p: Vector2 = scene.v(s.player)
			if i==0 and int(s.room)==0 and bool(s.map[0].cleared):
				if not tested_held_attack:
					var attack_key := InputEventKey.new()
					attack_key.physical_keycode=KEY_J
					attack_key.pressed=true
					scene._input(attack_key)
					tested_held_attack=scene.keyboard_attack_held and scene.keyboard_attack_pending
				if not bridge_matches(scene): return false
				var expected_hint := "Справа открылся короткий настил." if s.name_fate=="return" else "Сверху открыт соляной обход."
				if not scene.hud_note().begins_with(expected_hint):
					push_error("Clearing the watchhouse must name the open route for each name fate")
					return false
				var capture := OS.get_cmdline_user_args().find("--capture-routes")
				if capture >=0 and not scene.has_meta("route_hint_sampled"):
					scene.set_meta("route_hint_sampled",true)
					scene.queue_redraw()
					await process_frame
					await RenderingServer.frame_post_draw
					var path := OS.get_cmdline_user_args()[capture+1].path_join(str(s.name_fate)+"-exit.png")
					if root.get_texture().get_image().save_png(path) != OK: return false
			var target: Vector2 = EDGE[directions[i]]
			if OS.get_cmdline_user_args().has("--visit-marks") and bool(s.map[int(s.room)].cleared):
				var clue: Dictionary = scene.detour_clue()
				if not clue.is_empty():
					var role: String = clue.role
					var note: String = scene.detour_clue_note()
					var point: Vector2 = clue.point
					var distance := p.distance_to(point)
					if distance > 100.0 and not note.is_empty():
						push_error("Clue text leaked out of reading range")
						return false
					if not scene.has_meta("read_"+role):
						if distance > 46.0:
							target = point
						else:
							var expected_note := "фонарь" if role == "canopy" else ("копоть" if s.name_fate=="burn" else "Стучи дважды")
							if not expected_note in note or scene.hud_note() != note or scene.font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x > 870.0:
								push_error("Historical clue missing, mismatched or clipped: "+note)
								return false
							scene.set_meta("read_"+role,true)
							var flag := OS.get_cmdline_user_args().find("--capture-detour")
							if flag >= 0:
								scene.queue_redraw()
								await process_frame
								await RenderingServer.frame_post_draw
								var path := OS.get_cmdline_user_args()[flag+1].path_join(str(s.name_fate)+"-clue-"+role+".png")
								if root.get_texture().get_image().save_png(path) != OK: return false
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
			scene.clock += 1.0/60.0
			scene.core.step(1.0/60.0,motion,target,attack)
			scene.refresh()
		if not reached: return false
	return true

func run() -> void:
	for route in [KEY_1,KEY_2,KEY_NONE]:
		var scene = load("res://main.tscn").instantiate()
		root.add_child(scene)
		# This route fixture tests play and drawing; the separate ambience test checks the mixer.
		scene.floor_audio_enabled = false
		scene.set_physics_process(false)
		scene.core.command("start:1A")
		scene.refresh()
		if route!=KEY_NONE:
			key(scene,KEY_B)
			key(scene,route)
		if not bridge_matches(scene):
			quit(1)
			return
		if "открылся" in scene.hud_note() or "открыт" in scene.hud_note():
			push_error("Do not claim a door is open while enemies remain")
			quit(1)
			return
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
			var path := args[capture+1].path_join(str(scene.state.name_fate)+".png")
			if root.get_texture().get_image().save_png(path) != OK:
				push_error("Could not save route window")
				quit(1)
				return
		var steps: Array = [1,3] if shortcut else [0,1,2,0,3,2]
		var rooms: Array = [3,0] if shortcut else [1,2,3,2,1,0]
		if not await walk(scene,steps,rooms):
			push_error("Route %s failed: %s room %s HP %s" % [route,scene.state.mode,scene.state.room,scene.state.hp])
			quit(1)
			return
		if route==KEY_NONE and scene.state.name_fate!="found":
			push_error("The watchhouse must remain playable without choosing a name fate")
			quit(1)
			return
		if OS.get_cmdline_user_args().has("--visit-marks"):
			if scene.has_meta("read_canopy") != (not shortcut) or scene.has_meta("read_yard") != (not shortcut):
				push_error("Both clues must be reachable on the detour and absent on the shortcut")
				quit(1)
				return
		print("Seed 1A, ",scene.state.name_fate,": fought, walked rooms ",rooms," with ordinary movement; HP ",scene.state.hp)
		scene.floor_ambience.sync(0)
		scene.queue_free()
		await process_frame
	await create_timer(0.18).timeout
	if OS.get_cmdline_user_args().has("--visit-marks"):
		print("Detour clues: read both after combat, changed with name, absent on shortcut")
	print("Detour vistas: two landmarks, three routes, normal combat and movement")
	quit(0)
