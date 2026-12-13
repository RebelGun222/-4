extends SceneTree
# This driver only reads snapshots. It plays at a fixed 60Hz using the same
# WatchCore inputs as main.gd, without injecting health, loot or room state.
const EDGE := [Vector2(480,108),Vector2(930,333),Vector2(480,565),Vector2(28,333)]
const DT := 1.0/60.0
const TICK_LIMIT := 36000
var target_kind := -1
var check_frost := false
var check_heavy := false
var check_traps := false
var check_story := false
var check_ledger := false
var check_trial := false
var check_trial_brew := false
var check_trial_pickup := false
var check_fork := false
var check_counter := false
var check_bell_echo := false
var check_tempo := false
const STORY_ANCHORS := {2:Vector2(619,393),3:Vector2(574,400)}
const STORY_NEAR := {2:"железных лап",3:"соль"}


func _initialize() -> void:
	call_deferred("run")

func key(scene, code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func pointer(scene, local: Vector2, pressed: bool, double_click := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = scene.get_global_transform_with_canvas()*local
	event.pressed = pressed
	event.double_click = double_click
	scene._input(event)

func click(scene, local: Vector2) -> void:
	pointer(scene,local,true)
	pointer(scene,local,false)

func direction(map: Array, here: int, target: int, allow_locked: bool = false) -> int:
	var queue: Array[Vector2i] = [Vector2i(here,-1)]
	var seen := {here: true}
	while not queue.is_empty():
		var node: Vector2i = queue.pop_front()
		if node.x == target: return node.y
		for i in 4:
			var dest := int(map[node.x].doors[i])
			if dest < 0 or seen.has(dest) or (map[dest].locked and not allow_locked): continue
			seen[dest] = true
			queue.append(Vector2i(dest,i if node.y < 0 else node.y))
	return -1

func room_of(map: Array, kind: int) -> int:
	for i in map.size():
		if map[i].kind == kind: return i
	return -1

func rect(raw: Dictionary) -> Rect2:
	return Rect2(float(raw.x),float(raw.y),float(raw.w),float(raw.h))

func wants_weapon(weapon: Dictionary) -> bool:
	return int(weapon.kind) == target_kind and (not (check_frost or check_heavy) or int(weapon.variant) == 1)

func fight(scene, s: Dictionary, p: Vector2, tick: int) -> Array:
	var target: Dictionary = s.enemies[0]
	for enemy in s.enemies:
		if p.distance_squared_to(scene.v(enemy.p)) < p.distance_squared_to(scene.v(target.p)):
			target = enemy
	var aim: Vector2 = scene.v(target.p)
	var distance := p.distance_to(aim)
	var forward := p.direction_to(aim)
	var preferred := float(s.weapon.range)*0.61 if s.weapon.kind == 0 else (225.0 if target_kind >= 0 else 175.0)
	var desired := forward if distance > preferred+8 else (-forward if distance < preferred-8 else Vector2.ZERO)
	var mark = s.arena_strike
	var best := desired
	var score := -INF
	var threats: Array = []
	var bell = null
	var sluice = null
	for enemy in s.enemies:
		threats.append_array(scene.ranged_marks(enemy))
		var ring = enemy.get("ring")
		if ring != null and not ring.active: bell = ring
		var charge = enemy.get("charge")
		if charge != null and charge.phase != "recovery": sluice = charge
	for shot in s.shots:
		if shot.hostile:
			var start: Vector2 = scene.v(shot.p)
			var velocity: Vector2 = scene.v(shot.v)
			threats.append([start,start+velocity*minf(float(shot.life),0.48)])
	for i in 17:
		var motion := desired if i == 0 else Vector2.from_angle((i-1)*TAU/16.0)
		var projected := p+motion*45.0
		var q := projected.clamp(Vector2(40,108),Vector2(920,558))
		var points := desired.dot(motion)*12.0 - (projected-q).length()*0.9
		for ray in threats:
			var nearest := Geometry2D.get_closest_point_to_segment(q,ray[0],ray[1])
			points -= maxf(0.0,28.0-q.distance_to(nearest))*1.6
		for enemy in s.enemies:
			var melee = enemy.melee
			if melee == null: continue
			var offset: Vector2 = q-scene.v(melee.origin)
			if offset.length() < float(melee.radius)+8.0 and absf(offset.angle_to(scene.v(melee.aim))) < float(melee.half)+0.1:
				points -= 90.0
		for trap in s.traps:
			points -= maxf(0.0,34.0-q.distance_to(scene.v(trap)))*3.0
		if bell != null:
			var center: Vector2 = scene.v(bell.center)
			var r := q.distance_to(center)
			if r > float(bell.inner)-7.0 and r < float(bell.outer)+7.0:
				var gap := minf(r-float(bell.inner)+7.0,float(bell.outer)+7.0-r)
				points -= 75.0+gap*3.0
		if sluice != null:
			var along: Vector2 = scene.v(sluice.aim)
			var distance_along: float = (q-scene.v(sluice.origin)).dot(along)
			var length: float = scene.v(sluice.origin).distance_to(scene.v(sluice.end))
			if distance_along > -8.0 and distance_along < length+8.0:
				var sideways: float = absf((q-scene.v(sluice.origin)).dot(along.orthogonal()))
				points -= maxf(0.0,float(sluice.half_width)+8.0-sideways)*3.0
		if mark != null and not mark.active:
			for segment in mark.segments:
				if rect(segment).grow(4).has_point(q):
					points -= 150.0
					break
		if points > score:
			score = points
			best = motion
	if desired == Vector2.ZERO and threats.is_empty() and mark == null and sluice == null and tick % 7 == 0:
		best = Vector2.ZERO
	return [best,aim,distance < float(s.weapon.range)-6.0]

func capture(path: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(path) == OK

func test_run(seed: String, route: int, capture_dir: String) -> bool:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://test-full-run-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.core.command("start:"+seed)
	scene.refresh()
	var initial_map: Array = scene.state.map.duplicate(true)
	var initial_hp := float(scene.state.hp)
	if route != 0:
		key(scene,KEY_B)
		key(scene,KEY_1 if route == 1 else KEY_2)
	var label := "found" if route == 0 else ("burn" if route == 1 else "return")
	if scene.state.name_fate != label or scene.state.bank != 0 or scene.state.rank != 0:
		push_error("Fresh run/book state invalid")
		return false
	key(scene,KEY_ESCAPE)
	var frozen: float = scene.state.time
	var frozen_floors := str(scene.state.get("floor_stats"))
	scene._physics_process(DT)
	if not scene.paused or scene.state.time != frozen or str(scene.state.get("floor_stats")) != frozen_floors:
		push_error("Pause failed to freeze the run")
		return false
	click(scene,scene.PAUSE_RESUME.get_center())
	if scene.paused or scene.fire_pending:
		push_error("Resume click failed or fired the weapon")
		return false
	var closed_gate: Dictionary = scene.deck_gate_view(0)
	if closed_gate.is_empty() or not closed_gate.barred or closed_gate.has_lock:
		push_error("First room must visibly bar the northern bypass during the fight")
		return false
	if capture_dir!="" and not await capture(capture_dir.path_join("deck-gate-barred.png")): return false
	var saw_open_deck := false
	var cover_floors := {}
	var lower_doors := {}
	var crossed_lower := {}
	var boss_kills := {}
	var guard_windups := {}
	var cleared_rooms := {}
	var revisits := 0
	var brews_used := 0
	var shop_visits := {}
	var steps := {}
	var exits := {}
	var took_brew := false
	var saw_fracture := false
	var saw_escape_cue := false
	var saw_impact := false
	var heard_ember: Array[String] = []
	if check_trial and scene.get("ember_audio")==null:
		push_error("Live brazier has no iron and ember feedback")
		return false
	if check_trial:
		scene.ember_audio.cued.connect(func(cue: String): heard_ember.append(cue))
	var heard_bell: Array[String] = []
	scene.bell_cue.connect(func(cue: String): heard_bell.append(cue))
	var step_types := {}
	scene.footsteps.cued.connect(func(kind: String): step_types[kind]=int(step_types.get(kind,0))+1)
	var ash_first_frame := false
	var ash_tells := {}
	var salt_tells := {}
	var sluice_phases := {}
	var sluice_stairs: Dictionary = {}
	var sluice_room_seen := false
	var sluice_settled := false
	var heard_sluice: Array[String] = []
	var heard_furnace: Array[String] = []
	scene.furnace_audio.cued.connect(func(cue: String): heard_furnace.append(cue))
	scene.sluice_audio.cued.connect(func(cue: String): heard_sluice.append(cue))
	var counters := 0
	var saw_bell_warning := false
	var saw_bell_impact := false
	var saw_bell_armed := false
	var saw_echo_warning := false
	var saw_echo_impact := false
	var visited_room := -1
	var visited_floor := -1
	var expected_exit := -1
	var upgrading := {}
	var tempo_bought := false
	var got_weapon := false
	var reloads := 0
	var empty_reloads := 0
	var manual_reload := false
	var empty := false
	var weapons := {}
	var was_reloading := false
	var ranged_bosses := {}
	var switched_back := false
	var through_seen := false
	var trap_phases := {}
	var frost_seen := false
	var shatter_seen := false
	var traces_read := {}
	var traces_left := {}
	var ledger_read := false
	var ledger_left := false
	var trial_started := false
	var trial_won := false
	var trial_pickup_checked := false
	var trial_prev_active := 0
	var fork_warning := false
	var fork_impact := false
	var workroom_visits := {}
	var salt_entry_hp := -1.0
	var salt_entry_time := 0.0
	var salt_entry_cleared := false
	var salt_rooms := {}
	var ash_entry_hp := -1.0
	var ash_entry_time := 0.0
	var ash_entry_cleared := false
	var vent_phases := [{},{}]
	var vent_sound: Array[String] = []
	scene.ash_vent_audio.cued.connect(func(side: int, phase: String): vent_sound.append("%d:%s" % [side,phase]))

	for tick in TICK_LIMIT:
		var s: Dictionary = scene.state
		if s.mode != "run": break
		var floor_number := int(s.floor)
		var current := int(s.room)
		var room: Dictionary = s.map[current]
		if floor_number>=2 and current==0 and not lower_doors.has(floor_number):
			for d in 4:
				var frame: Dictionary=scene.lower_gate_view(d)
				if frame.is_empty(): continue
				var material := "salt_stone" if floor_number==2 else "charred_frame"
				if frame.material!=material or frame.barred==bool(room.cleared):
					push_error("Deeper threshold does not reflect the real entry room combat state")
					return false
				lower_doors[floor_number]=material
				if capture_dir!="" and not await capture(capture_dir.path_join("deep-gate-"+material+".png")): return false
				break
		if not cover_floors.has(floor_number) and not s.crates.is_empty():
			var point: Vector2 = scene.v(s.crates[0].p)+Vector2(0,10)
			var model: Dictionary = scene.cover_material_view(point,floor_number)
			var texture: Texture2D = model.texture
			var name := ["oak","salt","ash"][floor_number-1] as String
			if not texture.resource_path.ends_with("cover_"+name+".webp"):
				push_error("Live cover has the wrong material for floor %d" % floor_number)
				return false
			cover_floors[floor_number]=true
			print("COVER_MATERIAL_OK: ",label," ",name," in floor ",floor_number)
			if capture_dir!="" and not await capture(capture_dir.path_join("cover-"+name+".png")): return false
		if floor_number==1 and current==0 and room.cleared and not saw_open_deck:
			var open_gate: Dictionary = scene.deck_gate_view(0)
			if open_gate.is_empty() or open_gate.barred or open_gate.lip!=closed_gate.lip:
				push_error("Clearing the first room must expose the same threshold without its grille")
				return false
			saw_open_deck=true
			print("DECK_GATE_LIVE_OK: ",label," removed the grille after combat")
			if capture_dir!="" and not await capture(capture_dir.path_join("deck-gate-open.png")): return false
		if (s.get("floor_exit") != null) != (room.kind == 3 and room.cleared):
			push_error("An exit must never appear while its boss is alive or in another room")
			return false
		if floor_number==1 and int(room.kind)==3:
			var lift: float = scene.sluice_vista().get("lift",-1.0)
			if not room.cleared:
				if lift!=0.0:
					push_error("A live boss no longer guards a shut sluice")
					return false
				if not sluice_room_seen:
					sluice_room_seen=true
					if capture_dir!="" and not await capture(capture_dir.path_join("sluice-panel-shut.png")): return false
			elif sluice_stairs.is_empty():
				if not sluice_room_seen or lift<0.0 or lift>=0.15 or s.floor_exit.destination!="salt_cellars":
					push_error("Victory must release both the gate and the original descent that frame")
					return false
				sluice_stairs=s.floor_exit.duplicate(true)
				print("SLUICE_DESCENT_OK: ",label," descent available on the winning frame")
			elif s.floor_exit!=sluice_stairs:
				push_error("Scenery motion must not move or defer the stairs")
				return false
			elif lift==1.0 and not sluice_settled:
				sluice_settled=true
				if capture_dir!="" and not await capture(capture_dir.path_join("sluice-panel-open.png")): return false
		elif not scene.sluice_vista().is_empty():
			push_error("First-floor sluice leaked into a neighbouring room")
			return false
		for hit in s.hits:
			if not hit.get("counter",false): continue
			if floor_number!=1 or int(room.kind)!=3 or not scene.damage_numbers.any(func(number): return number.get("counter",false)):
				push_error("Sluice counter-hit leaked to the wrong room or lost feedback")
				return false
			counters += 1
			if counters==1 and capture_dir!="" and not await capture(capture_dir.path_join("sluice-counter-hit.png")): return false
		var vents = s.get("ash_vents")
		var is_vent_room := floor_number==3 and current>0 and current%3==2 and int(room.kind)==0
		if (vents!=null)!=is_vent_room:
			push_error("Ash vents must only replace traps in ordinary Underfloor rooms")
			return false
		if is_vent_room:
			if vents.size()!=2 or s.traps.size()!=2 or s.floor_trap!=vents[0] or (vents[0].phase=="active" and vents[1].phase=="active"):
				push_error("Ash vent signs disagree with authoritative phase or overlap")
				return false
			if (current!=visited_room or floor_number!=visited_floor) and (vents[0].phase!="idle" or vents[1].phase!="idle"):
				push_error("Ash vent room did not give a quiet arrival")
				return false
			for i in 2:
				var phase := str(vents[i].phase)
				if phase in ["warning","active"] and not vent_phases[i].has(phase):
					vent_phases[i][phase]=true
					print("ASH_VENT_LIVE: %s side=%d phase=%s" % [label,i+1,phase])
					if capture_dir!="" and phase=="active" and not await capture(capture_dir.path_join("ash-vent-%d.png" % (i+1))): return false
		if check_traps:
			var trap = s.get("floor_trap")
			if (trap == null) != s.traps.is_empty():
				push_error("The floor-trap cue must exist exactly in rooms with traps")
				return false
			if trap != null:
				var phase: String = trap.phase
				if phase not in ["idle","warning","active"] or float(trap.radius) != 30.0 or not (float(trap.progress) >= 0.0 and float(trap.progress) <= 1.0):
					push_error("The authoritative trap cue is malformed")
					return false
				if not trap_phases.has(floor_number): trap_phases[floor_number] = {}
				if not trap_phases[floor_number].has(phase) and (phase != "warning" or float(trap.progress) >= 0.4):
					trap_phases[floor_number][phase] = true
					if capture_dir != "" and not await capture(capture_dir.path_join("trap-%d-%s.png" % [floor_number,phase])): return false
		if check_heavy and got_weapon and not through_seen and s.hits.any(func(hit): return bool(hit.get("through",false))):
			through_seen = true
			if not scene.damage_numbers.any(func(number): return number.get("through",false)):
				push_error("Pass-through damage must have distinct visual feedback")
				return false
			if capture_dir != "" and not await capture(capture_dir.path_join("crossbow-through.png")): return false
		if check_frost and got_weapon:
			if not frost_seen and s.enemies.any(func(e): return float(e.get("frost_mark",0.0)) > 0.0):
				frost_seen = true
				if capture_dir != "" and not await capture(capture_dir.path_join("frost-mark.png")): return false
			if not shatter_seen and s.hits.any(func(hit): return bool(hit.get("shatter",false))):
				shatter_seen = true
				if not frost_seen or not scene.damage_numbers.any(func(number): return number.get("shatter",false)):
					push_error("Rust shatter must produce a visible special hit")
					return false
				if capture_dir != "" and not await capture(capture_dir.path_join("frost-shatter.png")): return false
		var p: Vector2 = scene.v(s.player)
		if check_story:
			if (floor_number == 1 or current != 0) and scene.has_method("furnace_trace_anchor") and scene.furnace_trace_anchor() != null:
				push_error("Furnace clues must stay in the two deep entry rooms")
				return false
			if current == 0 and floor_number >= 2 and not room.cleared and scene.has_method("furnace_trace_note") and not scene.furnace_trace_note().is_empty():
				push_error("Story clues must not override combat")
				return false
			if floor_number == 3 and room.kind == 3 and not room.cleared and s.arena_strike == null and not str(s.message).begins_with("Печь на ногах."):
				push_error("The Rust arena introduction must name the actual Furnace")
				return false
		if int(s.weapon.kind) == 2:
			var now: bool = s.reload > 0
			if now and s.ammo == 0: empty = true
			if was_reloading and not now and s.ammo == s.weapon.magazine:
				reloads += 1
				if empty: empty_reloads += 1
				empty = false
			if not manual_reload and floor_number>=2 and room.cleared and not now and int(s.ammo)>0 and s.ammo < s.weapon.magazine:
				key(scene,KEY_R)
				if scene.state.reload <= 0 or scene.state.ammo != s.ammo:
					push_error("R must start a reload without instantly filling the magazine")
					return false
				manual_reload = true
				var rebuild: Dictionary = scene.combat_hud_items(scene.state)
				if not rebuild.bolts.begins_with("Зарядка"): return false
				if capture_dir != "" and not await capture(capture_dir.path_join("hud-reload.png")): return false
				print("COMBAT_HUD_OK: R starts the visible reload countdown")
			was_reloading = now
		if current != visited_room or floor_number != visited_floor:
			if floor_number == visited_floor and expected_exit >= 0:
				exits[expected_exit] = true
				if floor_number == 1 and visited_room == 0 and not steps.has(floor_number):
					if target_kind < 0 and current != (3 if route == 2 else 1):
						push_error("Wrong first door for "+label)
						return false
					steps[floor_number] = true
			var room_id := Vector2i(floor_number,current)
			if cleared_rooms.has(room_id):
				if not room.cleared or not s.enemies.is_empty():
					push_error("Cleared room respawned enemies")
					return false
				revisits += 1
			visited_room = current
			visited_floor = floor_number
			print("%s %s F%d R%d kind=%d HP=%d loot=%d T%d" % [seed,label,floor_number,current,room.kind,s.hp,s.loot,s.weapon.tier])
		if floor_number==2 and current>0 and int(room.kind)==0:
			if not salt_rooms.has(current) and not room.cleared:
				var assay := posmod(int(room.x)+int(room.y),2)==0
				var profile := "assay" if assay else "drying"
				var note := "Мерная." if assay else "Сушильня."
				var shooters: Array = s.enemies.filter(func(e): return int(e.kind)==1)
				if shooters.size()!=2 or (float(shooters[0].p.x)<480.0)!=assay or float(shooters[1].p.x)<690.0 or not scene.hud_note().begins_with(note):
					push_error("Missing salt formation or its opening cue "+profile)
					return false
				salt_rooms[current] = {"profile":profile,"hp":float(s.hp),"time":float(s.time),"cleared":false}
				print("SALT_FORMATION_OK: %s room=%d fate=%s" % [profile,current,label])
				if capture_dir!="" and not await capture(capture_dir.path_join("salt-formation-%s.png" % profile)): return false
			elif salt_rooms.has(current) and room.cleared and not salt_rooms[current].cleared:
				var entry: Dictionary = salt_rooms[current]
				salt_rooms[current].cleared=true
				print("SALT_FORMATION_RESULT %s %s %s room=%d entry=%.1f leave=%.1f seconds=%.2f" % [seed,label,entry.profile,current,entry.hp,float(s.hp),float(s.time)-float(entry.time)])
		if floor_number==2 and current==0:
			if salt_entry_hp<0.0 and not room.cleared:
				var shooters: Array = s.enemies.filter(func(e): return int(e.kind)==1)
				if shooters.size()!=2 or float(shooters[0].p.x)>=280 or float(shooters[1].p.x)<=680 or s.crates.size()!=2 or float(s.crates[0].p.x)<280 or float(s.crates[1].p.x)>680:
					push_error("First salt fight must have two firing wings and two inward cover positions")
					return false
				if not str(s.message).begins_with("Развеска."):
					push_error("Missing opening cue for salt crossfire")
					return false
				print("SALT_ENTRY_OK: two shooting wings, two crates, clear center")
				salt_entry_hp=float(s.hp)
				salt_entry_time=float(s.time)
				if capture_dir!="" and not await capture(capture_dir.path_join("salt-entry.png")): return false
			elif salt_entry_hp>=0.0 and room.cleared and not salt_entry_cleared:
				salt_entry_cleared=true
				print("SALT_ENTRY_RESULT %s %s entry=%.1f leave=%.1f seconds=%.2f" % [seed,label,salt_entry_hp,float(s.hp),float(s.time)-salt_entry_time])
		var foundation: Dictionary = scene.undercroft_entry_vista()
		if foundation.is_empty() == (floor_number==3 and current==0 and int(room.kind)==0):
			push_error("The Underfloor foundation must stay at its real room including cleared re-entries")
			return false
		if floor_number==3 and current==0:
			if ash_entry_hp<0.0 and not room.cleared:
				var shooters: Array = s.enemies.filter(func(e): return int(e.kind)==1)
				var melee: Array = s.enemies.filter(func(e): return int(e.kind)==0)
				if shooters.size()!=2 or not shooters.all(func(e): return float(e.p.x)<375) or melee.size()!=3 or not melee.all(func(e): return float(e.p.x)>520) or s.crates.size()!=2:
					push_error("Underfloor entry must separate left shooters and right melee")
					return false
				var cover: Vector2 = scene.v(s.crates[0].p)
				for shooter in shooters:
					if Geometry2D.get_closest_point_to_segment(cover,scene.v(shooter.p),p).distance_to(cover)>=20.0:
						push_error("Shared entry cover is not in the firing line")
						return false
				if not scene.hud_note().begins_with("Печной лаз."):
					push_error("Missing Underfloor entry cue")
					return false
				print("ASH_ENTRY_OK: left shooters share cover, melee press the right")
				print("ASH_VISTA_LIVE_OK: panorama selected on arrival")
				ash_entry_hp=float(s.hp)
				ash_entry_time=float(s.time)
				if capture_dir!="" and not await capture(capture_dir.path_join("ash-entry.png")): return false
			elif ash_entry_hp>=0.0 and room.cleared and not ash_entry_cleared:
				ash_entry_cleared=true
				if capture_dir!="" and not await capture(capture_dir.path_join("ash-entry-cleared.png")): return false
				print("ASH_ENTRY_RESULT %s %s entry=%.1f leave=%.1f seconds=%.2f" % [seed,label,ash_entry_hp,float(s.hp),float(s.time)-ash_entry_time])
		if floor_number==1 and int(room.kind) in [1,2] and not workroom_visits.has(room.kind):
			var want: String = "store" if room.kind==1 else "forge"
			if scene.upper_deck_role()!=want:
				push_error("Entering a first-floor workroom selected the wrong deck")
				return false
			workroom_visits[room.kind]=true
			if capture_dir!="" and not await capture(capture_dir.path_join("workroom-"+want+".png")): return false
			print("WORKROOM_OK: ",want," floor material on the ordinary route")
		if scene.darya_is_present() != (floor_number == 1 and int(room.kind) == 2 and route == 2):
			push_error("Darya appeared outside the returned-name forge")
			return false
		var motion := Vector2.ZERO
		var aim := p+Vector2.RIGHT
		var fire := false
		expected_exit = -1
		if room.cleared:
			cleared_rooms[Vector2i(floor_number,current)] = true
		if not s.enemies.is_empty():
			if check_ledger and floor_number==2 and int(room.kind)==3 and scene.has_method("kiln_ledger_near") and scene.KilnLedger.anchor(s)!=null:
				push_error("The board must not be readable in combat")
				return false

			# If the route reaches the last boss healthy, use Darya's brew for
			# its damage buff instead of waiting for 20 avoidable damage.
			var use_brew_for_boss: bool = route == 2 and took_brew and brews_used == 0 and floor_number == 3 and room.kind == 3
			if s.active > 0 and (s.hp <= s.max_hp-20.0 or use_brew_for_boss):
				key(scene,KEY_Q)
				if scene.state.active != s.active-1 or not is_equal_approx(scene.state.hp,minf(s.hp+20.0,s.max_hp)) or scene.state.boost <= 0:
					push_error("Brew consumption/recovery mismatch")
					return false
				var drink_hud: Dictionary = scene.combat_hud_items(scene.state)
				if drink_hud.boost.is_empty() or drink_hud.brew.is_empty() != (scene.state.active == 0):
					push_error("Q must show the boost and remove only the emptied slot")
					return false
				if brews_used == 0 and capture_dir != "" and not await capture(capture_dir.path_join("hud-boost.png")): return false
				if brews_used == 0: print("COMBAT_HUD_OK: Q keeps its boost timer after consumption")
				brews_used += 1
			if floor_number == 3 and room.kind == 0 and not ash_first_frame and s.enemies.size() > 2:
				ash_first_frame = true
				if capture_dir != "" and not await capture(capture_dir.path_join("%s-%s-ash-first.png" % [seed,label])):
					return false
			var cmd := fight(scene,s,p,tick)
			motion = cmd[0]
			aim = cmd[1]
			fire = cmd[2]
			# Read the new attack before committing to the usual close-range strategy.
			if not got_weapon and floor_number == 1 and room.kind == 3 and sluice_phases.is_empty() and s.enemies[0].get("charge") == null:
				var boss_point: Vector2 = scene.v(s.enemies[0].p)
				var distance := p.distance_to(boss_point)
				var away := boss_point.direction_to(p)
				var free := Rect2(61,131,838,408)
				if not free.has_point(p+away*56.0) and distance<156.0:
					var side := away.orthogonal()
					var center := free.get_center()
					motion = side if (p+side*80.0).distance_squared_to(center)<(p-side*80.0).distance_squared_to(center) else -side
				else:
					motion = -away if distance>126.0 else (away if distance<88.0 else Vector2.ZERO)
				fire = false
			var lower_tells := salt_tells if floor_number == 2 else ash_tells
			if not got_weapon and floor_number >= 2 and not lower_tells.has(0):
				for enemy in s.enemies:
					if int(enemy.kind) == 0 and enemy.melee == null:
						var opponent: Vector2 = scene.v(enemy.p)
						motion = p.direction_to(opponent) if p.distance_to(opponent)>32.0 else Vector2.ZERO
						fire = false
						break
			for enemy in s.enemies:
				var kind := int(enemy.kind)
				var tell = enemy.melee if kind == 0 else enemy.windup
				if floor_number >= 2 and kind < 2 and tell != null and not lower_tells.has(kind):
					var foe_sheet: String = scene.enemy_sheet(enemy,floor_number)
					var pose: Dictionary = scene.grounded_foe_pose(foe_sheet,enemy,{})
					if pose.clip != "attack" or pose.frame != 0:
						push_error("Deep-floor enemy failed to signal its live attack")
						return false
					lower_tells[kind] = true
					if capture_dir != "" and not await capture(capture_dir.path_join("%s-%s-deep-%d-tell-%d.png" % [seed,label,floor_number,kind])):
						return false
				var charge = enemy.get("charge")
				if charge != null and not sluice_phases.has(charge.phase):
					sluice_phases[charge.phase] = true
					if capture_dir != "" and not await capture(capture_dir.path_join(seed+"-"+label+"-sluice-"+charge.phase+".png")):
						return false
				var ring = enemy.get("ring")
				if ring != null:
					var belfry: Dictionary = scene.bell_vista()
					if belfry.is_empty() or (float(belfry.impact)>0.0)!=bool(ring.active):
						push_error("Salt belfry must react on impact only, including the echo")
						return false
				if ring != null and ring.get("echo_armed",false): saw_bell_armed=true
				if ring != null and ring.get("echo",false):
					if not saw_bell_armed or ring.inner!=0.0 or ring.outer!=86.0:
						push_error("Live Bell echo had no first warning or wrong shape")
						return false
					if not ring.active and not saw_echo_warning:
						saw_echo_warning=true
						var center: Vector2 = scene.v(ring.center)
						if not "Второй звон" in scene.hud_note() or not "Выйди" in scene.BellRing.caption(ring,center) or "Выйди" in scene.BellRing.caption(ring,center+Vector2.RIGHT*100):
							push_error("Second Bell warning must distinguish danger and safety")
							return false
						if capture_dir!="" and not await capture(capture_dir.path_join("bell-echo-warning.png")): return false
					if ring.active and not saw_echo_impact:
						saw_echo_impact=true
						if not saw_echo_warning or heard_bell.slice(-4)!=["warning","strike","warning","strike"]:
							push_error("The two Bell strikes need two distinct cues")
							return false
						if capture_dir!="" and not await capture(capture_dir.path_join("bell-echo-impact.png")): return false
				if ring != null and not ring.active and not saw_bell_warning:
					saw_bell_warning = true
					if capture_dir != "" and not await capture(capture_dir.path_join(seed+"-"+label+"-bell-warning.png")):
						return false
				if ring != null and ring.active and not saw_bell_impact:
					saw_bell_impact = true
					print("BELL_BELFRY_OK: live strike shook salt behind the rail")
					if capture_dir != "" and not await capture(capture_dir.path_join(seed+"-"+label+"-bell-impact.png")):
						return false
				if enemy.kind != 2 or enemy.melee == null or guard_windups.has(floor_number):
					continue
				var sheet: String = scene.enemy_sheet(enemy,floor_number)
				var pose: Dictionary = scene.guard_pose(sheet,enemy,{})
				if pose.clip != "attack":
					push_error("Live floor guard windup did not use attack pose")
					return false
				if pose.frame != 1: continue
				guard_windups[floor_number] = true
				if capture_dir != "" and not await capture(capture_dir.path_join("%s-%s-guard-%d.png" % [seed,label,floor_number])):
					return false
			if check_bell_echo and floor_number==2 and int(room.kind)==3 and float(s.enemies[0].hp)<=float(s.enemies[0].max)*0.45 and not saw_echo_impact:
				fire=false
			if check_fork and floor_number == 3 and room.kind == 3:
				if float(s.enemies[0].hp) <= float(s.enemies[0].max)*0.45 and not fork_impact:
					fire = false # Preserve the live late-phase boss long enough to test the new attack.
				var fork = s.arena_strike
				if fork != null and fork.get("forked",false):
					if not fork.active and not fork_warning:
						fork_warning = true
						if capture_dir != "" and not await capture(capture_dir.path_join("fork-live-warning.png")): return false
					if fork.active and not fork_impact:
						fork_impact = true
						if capture_dir != "" and not await capture(capture_dir.path_join("fork-live-impact.png")): return false
			if floor_number==3 and s.arena_strike!=null:
				var warned: bool = not s.arena_strike.active and s.arena_strike.segments.any(func(span): return scene.FinalArena.world_rect(span).has_point(p))
				var safe_exit: Variant = scene.furnace_escape_target()
				if warned!=(safe_exit!=null):
					push_error("Live escape cue disagrees with the Furnace warning")
					return false
				if warned and not saw_escape_cue:
					if s.arena_strike.segments.any(func(span): return scene.FinalArena.world_rect(span).has_point(safe_exit)):
						push_error("Live escape cue ends in a hot band")
						return false
					saw_escape_cue=true
					if capture_dir!="" and not await capture(capture_dir.path_join("furnace-escape-cue.png")): return false
			if floor_number == 3 and s.arena_strike != null and s.arena_strike.active: saw_impact = true
			if floor_number == 3 and s.arena_strike != null and not s.arena_strike.active and not saw_fracture:
				saw_fracture = true
				if capture_dir != "" and not await capture(capture_dir.path_join(seed+"-"+label+"-fracture.png")):
					return false
		else:
			var goal := Vector2.INF
			if check_ledger and floor_number==2 and int(room.kind)==3 and not ledger_left:
				if not scene.has_method("kiln_ledger_near"):
					push_error("Cleared Bell arena must offer an optional ledger")
					return false
				if not ledger_read:
					goal=scene.KilnLedger.POINT
					if scene.kiln_ledger_near():
						if not "Прочитать" in scene.hud_note():
							push_error("Near the board, F must be explained")
							return false
						key(scene,KEY_ESCAPE)
						key(scene,KEY_F)
						if scene.kiln_ledger_open:
							push_error("F must not read through pause")
							return false
						key(scene,KEY_ESCAPE)
						if capture_dir!="" and not await capture(capture_dir.path_join("ledger-closed-"+label+".png")): return false
						var same := str(scene.core.snapshot())
						key(scene,KEY_F)
						if not scene.kiln_ledger_visible() or scene.paused or str(scene.core.snapshot())!=same:
							push_error("Read must be optional and never edit core state")
							return false
						var lines: Array = scene.KilnLedger.lines(s)
						var decisive: String = {"burn":"копотью","return":"закрыт","found":"не погашен"}[label]
						if lines.size()!=3 or not decisive in lines[2]:
							push_error("The ledger has to reflect the chosen fate")
							return false
						for line in lines:
							if scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x > 568.0:
								push_error("The ledger text must fit one line at the tight play size")
								return false
						if capture_dir!="" and not await capture(capture_dir.path_join("ledger-"+label+".png")): return false
						key(scene,KEY_F)
						if scene.kiln_ledger_visible(): return false
						key(scene,KEY_F)
						ledger_read=true
				else:
					goal=scene.v(s.floor_exit.p)
					if not scene.kiln_ledger_near():
						if scene.kiln_ledger_open: return false
						ledger_left=true
			if check_trial and floor_number == 3 and room.kind == 1:
				var trial = s.get("ember_trial_offer")
				if trial == null:
					push_error("Undercroft cache lacks the optional brazier")
					return false
				if not trial_started and trial.near:
					var props: Array = scene.world_props()
					var bins := props.filter(func(p): return p.type=="ash_coffer" and p.p==Vector2(480,224))
					var fires := props.filter(func(p): return p.type=="ember_brazier" and p.p==scene.v(trial.p))
					if bins.size()!=1 or fires.size()!=1:
						push_error("Live Underfloor cache needs its own grounded coffer and heat-staged brazier")
						return false
					var level: Array = [scene.EmberBrazier.heat("done"),scene.EmberBrazier.heat("waiting"),scene.EmberBrazier.heat("fighting")]
					if level[0]!=0.0 or level[1]<=0.0 or level[2]<=level[1]:
						push_error("Brazier must be unlit after payout and brightest while fighting")
						return false
					print("ASH_CACHE_ART_OK: both props at the existing anchors; three readable heat states")
				if not trial_started:
					goal = scene.v(trial.p)
					if trial.near:
						var caption: String = scene.hud_note()
						if scene.EmberBrazier.label(trial)!="F / G · Жаровня" or trial.reward != 8 or trial.brew_shards != 4 or not trial.brew_available or not "8 осколков" in caption or not "4 осколка и отвар" in caption or not "Двери" in caption or not room.cleared or scene.font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x > 886.0:
							push_error("Brazier must advertise risk and reward before activation")
							return false
						key(scene,KEY_ESCAPE)
						key(scene,KEY_F)
						key(scene,KEY_G)
						if not scene.state.enemies.is_empty() or not heard_ember.is_empty():
							push_error("Pause must block both brazier options and their cues")
							return false
						key(scene,KEY_ESCAPE)
						if capture_dir != "" and not await capture(capture_dir.path_join("ember-trial-offer.png")): return false
						key(scene,KEY_G if check_trial_brew else KEY_F)
						key(scene,KEY_F if check_trial_brew else KEY_G)
						var picked: Dictionary = scene.state.get("ember_trial_offer",{})
						if scene.state.enemies.size() != 2 or scene.state.map[current].cleared or picked.status != "fighting" or picked.brew_prize != check_trial_brew or picked.reward != (4 if check_trial_brew else 8) or scene.state.active != s.active or scene.state.loot != s.loot:
							push_error("Brazier locks one prize with no payment in advance, starts two enemies and blocks exits")
							return false
						if heard_ember != ["ignite"] or scene.ember_audio.stream != scene.ember_audio.ignition or not scene.ember_audio.playing:
							push_error("Locking calls exactly one live ignition cue")
							return false
						key(scene,KEY_ESCAPE)
						if not scene.ember_audio.stream_paused: return false
						key(scene,KEY_ESCAPE)
						if scene.ember_audio.stream_paused or heard_ember != ["ignite"]: return false
						trial_started = true
						trial_prev_active = int(scene.state.active)
						if capture_dir != "" and not await capture(capture_dir.path_join("ember-trial-fight.png")): return false
						continue
				elif trial.status == "done" and not trial_won:
					var expected_prize := "+4 осколка и отвар" if check_trial_brew else "+8 осколков"
					if not room.cleared or not expected_prize in str(s.message) or s.active != trial_prev_active+(1 if check_trial_brew else 0):
						push_error("Trial must pay the selected prize once, only on the final blow")
						return false
					if not expected_prize in scene.hud_note():
						push_error("The prize receipt must be visible even while the hero is near the cache")
						return false
					var shown_at: float = scene.clock
					scene.clock=shown_at+2.3
					var expired: bool = not scene.ember_receipt_active()
					scene.clock=shown_at
					if not expired: return false
					var old_active := int(s.active)
					var old_loot := int(s.loot)
					key(scene,KEY_G)
					if scene.state.active!=old_active or scene.state.loot!=old_loot or not scene.state.enemies.is_empty(): return false
					if heard_ember != ["ignite","paid"] or scene.ember_audio.stream != scene.ember_audio.payment or not scene.ember_audio.playing:
						push_error("The selected prize produces exactly one distinct live payout cue")
						return false
					print("EMBER_FOLEY_OK: ignite + paid, no replay")
					print("EMBER_PRIZE_OK: ", "brew and four shards" if check_trial_brew else "eight shards")
					trial_won = true
					if capture_dir != "" and not await capture(capture_dir.path_join("ember-trial-done.png")): return false
			if room.kind == 3 and room.cleared and not boss_kills.has(floor_number):
				var exit_mark = s.get("floor_exit")
				var target: String = ["salt_cellars","undercroft","surface"][floor_number-1]
				if exit_mark == null or str(exit_mark.destination)!=target or float(exit_mark.radius)!=35.0 or scene.v(exit_mark.p)!=Vector2(480,215):
					push_error("Real defeated boss lacks its exit geometry to "+target)
					return false
				if scene.FloorExit.caption(exit_mark).is_empty():
					push_error("Exit sign has no destination")
					return false
				boss_kills[floor_number] = true
				if capture_dir != "" and not await capture(capture_dir.path_join("exit-"+target+".png")): return false
				if floor_number==3:
					if not is_equal_approx(scene.furnace_hall_heat(),1.0) or scene.furnace_cooling_started<0.0:
						push_error("Winning the live Furnace fight must start its cooling")
						return false
					if check_fork: print("Live Furnace hall: glow starts fading at defeat")

				if int(s.weapon.kind)==target_kind: ranged_bosses[floor_number]=true
				weapons[floor_number]=s.weapon.name
				print("%s %s defeated boss F%d: HP=%d" % [seed,label,floor_number,s.hp])
			for pickup in s.pickups:
				if pickup.kind == 1 and (not wants_weapon(pickup.weapon) or got_weapon): continue
				var item: Vector2 = scene.v(pickup.p)
				if check_trial and floor_number == 3 and room.kind == 1 and not trial_started: continue
				if p.distance_squared_to(item) < p.distance_squared_to(goal): goal = item
			if target_kind >= 0 and not got_weapon and s.pickup_target != null:
				var selected: Dictionary = s.pickups[int(s.pickup_target)]
				if wants_weapon(selected.weapon):
					if check_frost and (not scene.has_method("weapon_detail") or not "+25%" in scene.weapon_detail(selected)):
						push_error("The naturally found frost wand needs a readable +25% follow-up explanation")
						return false
					if check_heavy and (not scene.has_method("weapon_detail") or not "55%" in scene.weapon_detail(selected)):
						push_error("Heavy Crossbow pickup must describe 55% secondary damage")
						return false
					var quoted = s.get("pickup_damage")
					if quoted == null or float(quoted) <= float(selected.weapon.damage):
						push_error("Pickup card must quote effective damage with the active name bonus")
						return false
					if capture_dir != "" and not await capture(capture_dir.path_join("weapon-card.png")):
						return false
					key(scene,KEY_E)
					if not is_equal_approx(float(scene.state.current_damage),float(quoted)):
						push_error("Pickup damage quote does not match the actual weapon after E")
						return false
					got_weapon = wants_weapon(scene.state.weapon)
					key(scene,KEY_E)
					if int(scene.state.weapon.kind) != 0: return false
					key(scene,KEY_E)
					switched_back = wants_weapon(scene.state.weapon)
					print("PICKUP kind=%d F%d R%d swap=%s name=%s" % [target_kind,floor_number,current,switched_back,scene.state.weapon.name])
			if check_story and current == 0 and floor_number >= 2 and not traces_left.has(floor_number):
				var trace: Vector2 = STORY_ANCHORS[floor_number]
				if not scene.has_method("furnace_trace_anchor") or scene.furnace_trace_anchor() != trace:
					push_error("A cleared deep entry needs its story trace")
					return false
				if not traces_read.has(floor_number):
					goal = trace
					if p.distance_to(trace) < 56.0:
						var line: String = scene.furnace_trace_note()
						if not STORY_NEAR[floor_number] in line or line != scene.hud_note() or scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x > 886.0:
							push_error("Trace note missing, overridden or too wide")
							return false
						traces_read[floor_number] = true
						if capture_dir != "" and not await capture(capture_dir.path_join("furnace-trace-%d.png" % floor_number)):
							return false
				else:
					goal = trace+Vector2(0,122)
					if p.distance_to(trace) > 111.0:
						if not scene.furnace_trace_note().is_empty():
							push_error("Trace note must clear when leaving it")
							return false
						traces_left[floor_number] = true
			if not goal.is_finite():
				if room.kind == 3:
					goal = scene.v(s.floor_exit.p)
				elif room.kind == 2 and not shop_visits.has(floor_number):
					var smith := Vector2(480,260)
					var darya := Vector2(575,260)
					if floor_number == 1 and route == 2 and not took_brew:
						goal = darya
						if p.distance_to(darya) < 36:
							key(scene,KEY_F)
							key(scene,KEY_F)
							took_brew = scene.state.darya_gave_brew and scene.state.active == s.active+1
							if not took_brew or not scene.combat_hud_items(scene.state).brew.begins_with("Q · Отвар"): return false
							var reply: Dictionary = scene.forge_dialogue_card()
							if reply.get("name") != "Дарья" or not "стучала дважды" in str(reply.get("line","")):
								push_error("The exported run should hear the optional Darya story on the second F")
								return false
							print("DARYA_REPLY_OK: the second F shows her memory without a second reward")
							if capture_dir != "" and not await capture(capture_dir.path_join("hud-brew.png")): return false
							print("COMBAT_HUD_OK: Darya's reward revealed the Q brew slot")
					else:
						goal = smith
						if p.distance_to(smith) < 42:
							shop_visits[floor_number] = true
							var workshop: String = ["forge_bench","salt_workshop","ash_workshop"][floor_number-1]
							var props: Array = scene.world_props()
							if props.filter(func(prop): return prop.type == workshop).size() != 1 or props.any(func(prop): return prop.get("name") == "rune_totem"):
								push_error("Each floor needs its own readable workshop instead of the rune totem")
								return false
							if floor_number > 1:
								var texture: Texture2D = scene.SALT_WORKSHOP if floor_number == 2 else scene.ASH_WORKSHOP
								if texture == null or texture.get_width() < 250 or texture.get_width() < texture.get_height()*1.5:
									push_error("Deep workshop texture has the wrong shape")
									return false
							var anchors: Array = scene.world_props().filter(func(prop): return prop.type=="smith")
							if anchors.size() != 1 or s.get("smith_position") == null or anchors[0].p != scene.v(s.smith_position):
								push_error("Visible smith is not at the live purchase target")
								return false
							if capture_dir != "" and floor_number > 1 and not await capture(capture_dir.path_join("%s-%s-forge-%d.png" % [seed,label,floor_number])):
								return false
							var quote = s.get("smith_offer")
							if quote == null or quote.cost != s.merchant_cost:
								push_error("Missing live smith quote at the bench")
								return false
							var captions: Array[String] = scene.forge_offer_lines(quote)
							if (quote.status=="ready") != captions[0].begins_with("E"):
								push_error("Smith offer should mention E only when purchase is possible")
								return false
							if floor_number == 1:
								if s.get("forge_speaker") != "smith":
									push_error("The live prompt must select the nearby smith")
									return false
								var words: String = {"burn":"одну кружку","return":"позвала меня по имени","found":"не решай сгоряча"}[label]
								key(scene,KEY_F)
								var reply: Dictionary = scene.forge_dialogue_card()
								var line := str(reply.get("line",""))
								if reply.get("name") != "Кузнец" or not words in line or scene.state.loot!=s.loot or scene.state.active!=s.active:
									push_error("Smith's dialogue must reflect the name without buying or giving items")
									return false
								if 58.0+scene.font.get_string_size("Кузнец",HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>908.0:
									push_error("Smith's line exceeds the game footer")
									return false
								print("SMITH_REPLY_OK: ",label)
							if capture_dir != "" and floor_number == 1 and not await capture(capture_dir.path_join(seed+"-"+label+"-forge-offer.png")):
								return false
							var tempo_choice := check_tempo and floor_number==1
							if tempo_choice and (captions.size()!=3 or not captions[1].begins_with("G") or float(quote.interval_tuned)>=float(quote.interval)):
								push_error("Forge must offer the exact faster interval")
								return false
							key(scene,KEY_G if tempo_choice else KEY_E)
							if s.weapon.tier < 3 and s.loot+s.bank >= s.merchant_cost:
								var remaining: float = scene.state.loot+scene.state.bank
								var agrees: bool = is_equal_approx(float(scene.state.weapon.cooldown),float(quote.interval_tuned)) and scene.state.weapon.damage==s.weapon.damage if tempo_choice else is_equal_approx(float(scene.state.current_damage),float(quote.after))
								if not agrees or scene.state.smith_offer.status!="done":
									push_error("Live purchase does not match the forge preview")
									return false
								key(scene,KEY_E)
								if scene.state.weapon.tier != s.weapon.tier+1 or remaining != s.loot+s.bank-s.merchant_cost or remaining != scene.state.loot+scene.state.bank:
									push_error("Smith price/tier/deduplication mismatch")
									return false
								upgrading[floor_number] = true
								if tempo_choice:
									tempo_bought=true
									print("FORGE_TEMPO %.2f -> %.2f sec, paid %d" % [s.weapon.cooldown,scene.state.weapon.cooldown,int(quote.cost)])
								elif tempo_bought and (not is_equal_approx(float(scene.state.weapon.cooldown),float(s.weapon.cooldown)) or int(scene.state.weapon.tempo)!=1):
									push_error("A later damage upgrade erased existing tempo")
									return false
				else:
					var target := room_of(s.map,3 if shop_visits.has(floor_number) else 2)
					var treasure := room_of(s.map,1)
					if target_kind >= 0 and not got_weapon and treasure>=0 and not s.map[treasure].visited and direction(s.map,current,treasure)>=0:
						target = treasure
					var can_unlock := false
					if check_trial and floor_number == 3 and not trial_started and shop_visits.has(floor_number):
						can_unlock = int(s.keys)>0
						if treasure >= 0 and direction(s.map,current,treasure,can_unlock)>=0:
							target = treasure
					expected_exit = direction(s.map,current,target,can_unlock)
					if expected_exit < 0:
						push_error("No unlocked path to %d from %d" % [target,current])
						return false
					goal = EDGE[expected_exit]
			motion = p.direction_to(goal)
		if check_trial_pickup and trial_started and not trial_won and int(room.kind)==1 and floor_number==3 and not room.cleared and not trial_pickup_checked:
			var weapons_here: Array = s.pickups.filter(func(item): return item.kind==1)
			if weapons_here.is_empty():
				push_error("A real trial must leave its original cache weapon available")
				return false
			var weapon_at: Vector2 = scene.v(weapons_here[0].p)
			var windup: bool = s.enemies.any(func(enemy): return enemy.get("windup")!=null or enemy.get("melee")!=null)
			if s.pickup_target==null or not windup:
				motion=p.direction_to(weapon_at) if p.distance_to(weapon_at)>40.0 else Vector2.ZERO
				fire=false
			else:
				if capture_dir!="" and not await capture(capture_dir.path_join("trial-pickup-warning.png")): return false
				if not scene.has_method("pickup_combat_footer") or scene.pickup_combat_footer().get("note")!=scene.hud_note():
					push_error("The live brazier warning loses its doors and reward text when the cache weapon is within E range")
					return false
				var mixed: Dictionary = scene.pickup_combat_footer()
				if not "Жаровня горит" in mixed.note or not "двери" in mixed.note.to_lower() or not mixed.weapon.begins_with("E ·") or mixed.comparison.is_empty():
					push_error("Mixed combat footer needs the original warning and the weapon action")
					return false
				if scene.font.get_string_size(mixed.note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>886.0 or scene.font.get_string_size(mixed.weapon,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>340.0:
					push_error("Concurrent rows must fit the logical footer")
					return false
				if capture_dir!="":
					var target = scene.state.pickup_target
					scene.state.pickup_target=null
					scene.queue_redraw()
					var reference: bool=await capture(capture_dir.path_join("trial-pickup-control.png"))
					scene.state.pickup_target=target
					scene.queue_redraw()
					if not reference: return false
				var old: Dictionary=s.weapon
				var incoming: Dictionary=s.pickups[int(s.pickup_target)].weapon
				key(scene,KEY_E)
				if scene.state.weapon!=incoming or scene.state.enemies.size()!=s.enemies.size():
					push_error("The condensed card must still allow the actual E swap in combat")
					return false
				key(scene,KEY_E)
				if scene.state.weapon!=old:
					push_error("The confirmed swap should be reversible without resetting the threat")
					return false
				trial_pickup_checked=true
				print("TRIAL_PICKUP_HUD_OK: coexisted with live warning, reversible E, unchanged enemies")
		scene.clock += DT
		if trial_started and not trial_won and floor_number==3 and int(room.kind)==1:
			trial_prev_active=int(scene.state.active)
		var gate_before: Dictionary = scene.room_gate(expected_exit) if expected_exit>=0 else {}
		var lower_before: Dictionary=scene.lower_gate_view(expected_exit) if floor_number>=2 else {}
		if gate_before.get("status")=="key_ready" and floor_number>=2 and (
			lower_before.is_empty() or not lower_before.barred or not lower_before.has_lock or not lower_before.key_ready):
			push_error("An available key must be visible while the slot is still physically closed")
			return false
		if (capture_dir != "" and gate_before.get("status")=="key_ready" and
			not scene.has_meta("key_door_frame") and "Ключ есть" in scene.door_hint()):
			scene.set_meta("key_door_frame",true)
			if not await capture(capture_dir.path_join("key-door-ready.png")): return false
		scene.core.step(DT,motion,aim,fire)
		scene.refresh()
		if (not gate_before.is_empty() and scene.state.mode=="run" and
			int(scene.state.floor)==floor_number and int(scene.state.room)==gate_before.destination):
			var keyed: bool = gate_before.status=="key_ready"
			if gate_before.status not in ["open","key_ready"] or int(scene.state.keys)!=int(s.keys)-(1 if keyed else 0):
				push_error("A live transition must match the floor marker and consume at most the indicated key")
				return false
			if floor_number>=2:
				if lower_before.is_empty() or lower_before.barred!=keyed:
					push_error("Lower passage looked barred while open, or disappeared before key use")
					return false
				if not crossed_lower.has(floor_number):
					crossed_lower[floor_number]=true
					print("DEEP_GATE_LIVE_OK: ",label," crossed ",lower_before.material," in floor ",floor_number)
			if keyed:
				if bool(scene.state.map[int(scene.state.room)].locked):
					push_error("Key was spent but the cache remained locked")
					return false
				print("GATE_KEY_OK: entered the marked cache and spent exactly one key")
			if not scene.has_meta("gate_transition_sample"):
				scene.set_meta("gate_transition_sample",true)
				print("GATE_PASSAGE_OK: ordinary move crossed a signposted open threshold")
	var s: Dictionary = scene.state
	print("%s %s: mode=%s floor=%d room=%d HP=%d T%d bank=%d t=%.1f bosses=%s shops=%s upgrades=%s doors=%s fracture=%s" % [seed,label,s.mode,s.floor,s.room,s.hp,s.weapon.tier,s.bank,s.time,boss_kills.keys(),shop_visits.keys(),upgrading.keys(),exits.keys(),saw_fracture])
	if lower_doors.size()!=2 or crossed_lower.size()!=2:
		push_error("Run skipped a deeper threshold check")
		return false
	if cover_floors.size()!=3:
		push_error("Run missed a cover material")
		return false
	if not saw_open_deck:
		push_error("Run skipped the visible opening of the bypass")
		return false
	var floors: Array = s.get("floor_stats",[])
	if floors.size()!=3:
		push_error("Missing three floor measurements")
		return false
	var total_time := 0.0
	var measured_hp := initial_hp
	for i in floors.size():
		var row: Dictionary = floors[i]
		var seconds := float(row.get("seconds",-1))
		var lost := float(row.get("lost_hp",-1))
		var healed := float(row.get("healed_hp",-1))
		if seconds<0.0 or lost<0.0 or healed<0.0 or (i<int(s.floor) and seconds<=0.0):
			push_error("Invalid floor measurements")
			return false
		if i>=int(s.floor) and (seconds!=0.0 or lost!=0.0 or healed!=0.0):
			push_error("Unvisited floor recorded activity")
			return false
		total_time+=seconds
		measured_hp+=healed-lost
	# The original game clock is f32; allow normal accumulated clock rounding.
	if absf(total_time-float(s.time))>maxf(0.08,total_time*0.0007) or absf(measured_hp-float(s.hp))>0.01:
		push_error("Floor time/health does not reconcile with the attempt")
		return false
	print("FLOOR_BALANCE "+JSON.stringify({"seed":seed,"fate":label,"mode":s.mode,"floors":floors}))
	print("  cleared-room revisits=%d brews used=%d guard windups=%s bell=%s/%s" % [revisits,brews_used,guard_windups.keys(),saw_bell_warning,saw_bell_impact])
	if saw_escape_cue: print("FURNACE_ESCAPE_LIVE_OK: %s had a nearby dry exit while threatened" % label)
	if check_trial and (heard_ember != ["ignite","paid"] or scene.ember_audio.playing):
		push_error("Brazier cues repeated or leaked outside the trial room")
		return false

	var ok: bool = revisits > 0 and s.mode == "win" and boss_kills.size() == 3 and guard_windups.size() == 2 and sluice_phases.size() == 3 and salt_tells.size() == 2 and ash_tells.size() == 2 and saw_bell_warning and saw_bell_impact and heard_bell.size() >= 2 and heard_bell.slice(0,2) == ["warning","strike"] and shop_visits.size() == 3 and upgrading.size() == 2 and exits.size() == 4 and saw_fracture and saw_impact and (route != 2 or (took_brew and brews_used > 0))
	if target_kind >= 0:
		print("RANGED_RESULT seed=%s kind=%d pickup=%s switched=%s bosses=%s reloads=%d mode=%s hp=%.1f" % [seed,target_kind,got_weapon,switched_back,ranged_bosses.keys(),reloads,s.mode,s.hp])
		print("  weapons=%s manual_R=%s auto_empty=%d" % [weapons,manual_reload,empty_reloads])
		ok = s.mode=="win" and ranged_bosses.has(2) and ranged_bosses.has(3) and got_weapon and switched_back and (target_kind!=2 or (empty_reloads>0 and manual_reload))
	print("  Sluice counters: %d" % counters)
	if check_tempo:
		ok=ok and tempo_bought and int(s.weapon.tempo)==1
		if ok: print("Live forge tempo: paid once, stayed on weapon, mixed with power and won")
	if check_bell_echo:
		ok=ok and saw_bell_armed and saw_echo_warning and saw_echo_impact
		if saw_echo_impact: print("Live Bell echo: two warnings, two strikes, and victory")
	if check_counter:
		ok = ok and counters > 0 and heard_sluice.slice(0,2)==["warning","rush"]
		if ok: print("Live Sluice audio: wooden warning and water release in step with the charge")
		if counters > 0: print("Live Sluice counter: ordinary attacks landed in recovery, run completed")
	if vent_phases.all(func(phases): return phases.has("active") and phases.has("warning")):
		print("ASH_VENT_BOTH_OK: %s saw each warning and each alternating release" % label)
		if not ["0:warning","0:active","1:warning","1:active"].all(func(cue): return vent_sound.has(cue)):
			push_error("Both vents must have their own live audio cue: %s" % [vent_sound])
			return false
		print("ASH_VENT_VOICE_OK: %s heard distinct warning and release events on both sides" % label)
	if check_traps:
		var saw_all := trap_phases.size() == 3 and trap_phases.values().all(func(phases): return phases.size() == 3)
		ok = ok and saw_all
		if saw_all: print("Floor traps: all three states on three floors, victory")
	if check_heavy:
		ok = ok and through_seen
		if through_seen: print("Heavy Crossbow: picked up, swapped, pierced and won")
	if check_frost:
		ok = ok and frost_seen and shatter_seen
		if frost_seen and shatter_seen:
			print("Frost wand: found, equipped, marked, shattered and won")
	if check_fork:
		var fork_cue := heard_furnace.find("warning_fork")
		var sounds_right := fork_cue>=0 and fork_cue+1<heard_furnace.size() and heard_furnace[fork_cue+1]=="impact"
		ok = ok and fork_warning and fork_impact and sounds_right
		if sounds_right: print("Live Furnace audio: double warning and one active impact")
		if fork_warning and fork_impact:
			print("Live Furnace: transitioned, warned both bands, resolved impact and won")
	if check_trial:
		ok = ok and trial_started and trial_won and (not check_trial_pickup or trial_pickup_checked)
		if trial_won:
			print("Optional brazier: warned, fought two enemies, paid the selected prize and continued to victory")
	ok=ok and sluice_room_seen and not sluice_stairs.is_empty()
	if capture_dir!="" and (check_trial or check_ledger) and not sluice_settled:
		push_error("The windowed route crossed before capturing the open sluice")
		return false
	if check_ledger:
		ok=ok and ledger_read and ledger_left
		if ledger_left: print("Live ledger: ",label,", read only after Bell, pause and repeat checked, left to finale")
	if check_story:
		ok = ok and traces_left.size() == 2
		if traces_left.size() == 2:
			print("Furnace traces read and left on both floors in an ordinary full run")
	print("  bell audio cues=%s; sluice phases=%s; salt enemy tells=%s; undercroft enemy tells=%s" % [heard_bell,sluice_phases.keys(),salt_tells.keys(),ash_tells.keys()])
	for material in ["timber","salt","ash"]:
		if int(step_types.get(material,0))<3:
			push_error("Not enough real footfalls on "+material)
			return false
	print("LIVE_FOOTSTEPS_OK: ordinary movement crossed the three floor materials")
	var ending: Dictionary = scene.ending_for(s)
	print("  epilogue=%s expected=%s" % [ending.get("id",""),label])
	if ending.get("id") != label:
		push_error("Actual victory must preserve the selected name fate")
		ok = false
	if s.mode=="win":
		if not scene.has_method("run_result_lines"):
			push_error("Victory lacks a distinct result report")
			return false
		var results: Array = scene.run_result_lines(s)
		if int(s.get("result_award",0))<=0 or int(s.result_award)>int(s.bank) or not "+%d" % int(s.result_award) in results[0] or not "Этаж 3" in results[1]:
			push_error("Real victory must show credited shards, reserve and reached floor")
			return false
	if s.mode=="win":
		click(scene,scene.EPILOGUE_COPY.get_center())
		if not scene.map_code_copied or scene.state.mode!="win" or scene.state.seed_text!=s.seed_text or scene.state.bank!=s.bank:
			push_error("Copying the epilogue map must not leave the epilogue or change the result")
			return false
		if DisplayServer.get_name()!="headless" and DisplayServer.clipboard_get()!=s.seed_text:
			push_error("Epilogue did not copy the exact map code into the real clipboard")
			return false
		print("EPILOGUE_COPY_OK: %s kept the final result and offered exact code %s" % [label,s.seed_text])
	if capture_dir != "" and s.mode == "win":
		ok = await capture(capture_dir.path_join(seed+"-"+label+"-victory.png")) and ok
	if ok and check_ledger and route in [1,2]:
		var via := "mouse" if route==2 else "keyboard"
		if route==2:
			var button: Vector2 = scene.EPILOGUE_RETRY.get_center()
			pointer(scene,button,true)
			if scene.state.mode!="win":
				push_error("Replay must wait for pointer release")
				return false
			pointer(scene,button+Vector2(0,113),false)
			if scene.state.mode!="win":
				push_error("Dragging off Replay must cancel")
				return false
			var screen_point: Vector2 = scene.get_global_transform_with_canvas()*button
			click(scene,button)
			var trailing_point: Vector2 = scene.get_global_transform_with_canvas().affine_inverse()*screen_point
			pointer(scene,trailing_point,true,true)
			pointer(scene,trailing_point,false)
		else:
			key(scene,KEY_T)
		var next: Dictionary = scene.state
		if next.mode!="run" or next.seed_text!=s.seed_text or next.map!=initial_map or next.bank!=s.bank or next.rank!=s.rank:
			push_error("Replay changed the map seed or carried progress incorrectly")
			return false
		if next.floor!=1 or next.room!=0 or next.name_fate!="found" or next.result_award!=0 or next.loot!=0 or next.active!=0 or next.hearth_shelter==null or scene.fire_pending or next.attacking:
			push_error("Replay did not reset the attempt without a phantom attack")
			return false
		var reset: Array = next.get("floor_stats",[])
		if reset.size()!=3 or reset.any(func(row): return row.seconds!=0.0 or row.lost_hp!=0.0 or row.healed_hp!=0.0):
			push_error("Same-map replay carried floor measurements")
			return false
		key(scene,KEY_B)
		key(scene,KEY_1 if route==2 else KEY_2)
		if scene.state.name_fate!=("burn" if route==2 else "return") or scene.state.book_open:
			push_error("New run could not offer the opposite story choice")
			return false
		print("VICTORY_REPLAY_OK: %s via %s kept exact map and allowed the opposite choice" % [label,via])
	elif ok:
		if route == 2: key(scene,KEY_ENTER)
		else: click(scene,scene.menu_action_rect().get_center())
		ok = scene.state.mode == "hub" and scene.state.bank == s.bank and not scene.fire_pending
	scene.sluice_audio.stop()
	scene.furnace_audio.stop()
	scene.ash_vent_audio.stop_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	root.remove_child(scene)
	scene.queue_free()
	return ok

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := [args[0]] if args.size() >= 1 else ["1A","AB"]
	var capture_dir := args[1] if args.size() >= 2 and args[1] != "-" else ""
	if args.size()>=3 and args[2]=="ledger":
		check_ledger=true
		var routes := [0,1,2] if args.size()<4 else [int(args[3])]
		for route in routes:
			if not await test_run(seeds[0],route,capture_dir):
				quit(1)
				return
		quit(0)
		return
	if args.size() >= 3 and args[2] == "tempo":
		check_tempo=true
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3 and args[2] == "bell":
		check_bell_echo=true
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3 and args[2] == "counter":
		check_counter = true
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3 and args[2] == "traps":
		check_traps = true
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3 and args[2] == "fork":
		check_fork = true
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3 and args[2] in ["trial","trial_brew","trial_pickup","trial_pickup_shards"]:
		check_trial = true
		check_trial_brew = args[2] in ["trial_brew","trial_pickup"]
		check_trial_pickup = args[2] in ["trial_pickup","trial_pickup_shards"]
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3 and args[2] == "story":
		check_story = true
		quit(0 if await test_run(seeds[0],2,capture_dir) else 1)
		return
	if args.size() >= 3:
		check_frost = args[2] == "frost"
		check_heavy = args[2] == "crossbow"
		target_kind = {"staff":1,"crossbow":2,"frost":1}.get(args[2],-1)
		if target_kind < 0:
			push_error("Unknown weapon variant")
			quit(1)
			return
		var ranged_ok := await test_run(seeds[0],1,capture_dir)
		quit(0 if ranged_ok else 1)
		return
	var ok := true
	for seed in seeds:
		for route in [1,2,0]:
			var result := await test_run(seed,route,capture_dir)
			ok = result and ok
	quit(0 if ok else 1)
