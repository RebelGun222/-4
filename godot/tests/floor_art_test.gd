extends SceneTree

const Lower = preload("res://lower_floors.gd")
const Deep = preload("res://deep_dressing.gd")

func _initialize() -> void:
	call_deferred("run")
	create_timer(12.0).timeout.connect(func(): quit(1))

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok

func sample(depth: int, postfix: String = "") -> bool:
	var args := OS.get_cmdline_user_args()
	var flag := args.find("--capture-floors")
	if flag < 0: return true
	if flag + 1 >= args.size(): return false
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(args[flag+1].path_join("floor-%d%s.png" % [depth,postfix])) == OK

func verify_deep_dressing(scene, initial: Dictionary) -> bool:
	if not check(scene.has_method("deep_room_dressing"), "Lower floors need room-specific dressing"):
		return false
	var atlas: Image = Deep.PROPS.get_image()
	if not check(atlas.get_size() == Vector2i(512,320) and atlas.detect_alpha() != Image.ALPHA_NONE, "Deep atlas must stay compact with transparency"): return false
	for corner in [Vector2i(0,0),Vector2i(256,0),Vector2i(0,160),Vector2i(256,160)]:
		var cell: Image = atlas.get_region(Rect2i(corner,Vector2i(256,160)))
		var alpha_area := cell.get_used_rect()
		if not check(alpha_area.size.x > 80 and alpha_area.size.y > 60 and alpha_area.position.x > 3 and alpha_area.position.y > 3 and alpha_area.end.x < 253 and alpha_area.end.y < 157, "All four props need an isolated padded alpha cutout"): return false
	var seen := {}
	for depth in [1,2,3]:
		for kind in [0,1,2,3]:
			scene.state = initial.duplicate(true)
			scene.state.floor = depth
			scene.state.map[0].kind = kind
			var layout: Array = scene.deep_room_dressing()
			if depth == 1 or kind == 3:
				if not check(layout.is_empty(), "Dressing must not alter the pier or a boss arena"): return false
			else:
				if not check(layout.size() == 2 and layout == scene.deep_room_dressing(), "Stable, compact dressing by room role required"): return false
				var role := layout.map(func(piece): return piece.motif)
				if not check(not seen.has(role), "Deep roles must not recycle the same pair"): return false
				seen[role] = true
				for piece in layout:
					if not check(piece.bounds.position.x >= 42.0 and piece.bounds.end.x <= 918.0 and piece.bounds.position.y > 135.0 and piece.bounds.end.y < 529.0 and not piece.bounds.intersects(Rect2(335,140,290,390)), "Dressing must stay off the central fight and doors"): return false
			if depth >= 2:
				if not check(not scene.world_props().any(func(prop): return prop.get("name","") in ["pot","candles"]), "Do not clone the pier props underground"): return false
				scene.queue_redraw()
				if not check(await sample(depth,"-role-%d" % kind), "Failed to capture deep room role"): return false
	for depth in [2,3]:
		scene.state = initial.duplicate(true)
		scene.state.floor = depth
		var entry: Array = scene.deep_room_dressing()
		scene.state.room = 1
		scene.state.map[1].kind = 0
		var odd: Array = scene.deep_room_dressing()
		scene.state.room = 2
		scene.state.map[2].kind = 0
		var even: Array = scene.deep_room_dressing()
		if not check(odd.size() == 2 and even.size() == 2 and odd[0].motif == even[0].motif and even[0].motif != entry[0].motif and is_equal_approx(odd[0].bounds.end.x + even[0].bounds.position.x,960.0), "Combat rooms vary placement without cloning the entrance"): return false
		scene.queue_redraw()
		if not check(await sample(depth,"-role-combat"), "Failed to capture combat dressing"): return false
	scene.state = initial.duplicate(true)
	print("Each deep role has distinct perimeter dressing; combat alternates sides")
	return true

func verify_workroom_materials(scene) -> bool:
	if not check(scene.has_method("upper_deck_role"),"Living workrooms need their own deck materials"): return false
	var claims := {"forge":"forge_oak_deck.webp","store":"salt_store_deck.webp"}
	for seed in ["1A","AB","131","DEAD"]:
		scene.core.command("start:"+seed)
		scene.refresh()
		var baseline: Dictionary = scene.state.duplicate(true)
		var snapshot: String = scene.core.snapshot()
		var seen := {}
		for idx in baseline.map.size():
			scene.state = baseline.duplicate(true)
			scene.state.room = idx
			var kind := int(baseline.map[idx].kind)
			var role: String = scene.upper_deck_role()
			if kind==1 or kind==2:
				var expected := "store" if kind==1 else "forge"
				var art: Texture2D = scene.FloodedStreet.deck_texture(role)
				if not check(role==expected and art.resource_path.ends_with(claims[expected]) and art.get_width()>=1024 and art.get_height()>=512,"Forge/store role or material is wrong"): return false
				seen[role]=true
			else:
				if not check(role not in claims,"Workroom art must not appear on ordinary decks or the boss"): return false
			scene.state.floor=2
			if not check(scene.upper_deck_role().is_empty(),"Workroom art must not leak past floor one"): return false
		if not check(seen.size()==2 and scene.core.snapshot()==snapshot,"Both workrooms must be reachable on the same unmodified map"): return false
		for role in ["canopy","yard"]:
			scene.state=baseline.duplicate(true)
			scene.state.detour_room=role
			if not check(scene.upper_deck_role()==role,"A real detour keeps its existing deck identity"): return false
		scene.core.command("hub")
		scene.refresh()
	scene.core.command("start:1A")
	scene.refresh()
	print("Workroom materials: forge and salt store distinct on four seeds; detours and lower floors unaffected.")
	return true

func verify_foundation_panorama(scene, initial: Dictionary) -> bool:
	if not check(scene.has_method("undercroft_entry_vista"),"First Underfloor fight needs its own exterior panorama"): return false
	var authoritative: String = scene.core.snapshot()
	for depth in [1,2,3]:
		for role in [0,1,2,3]:
			for room in [0,1]:
				for cleared in [false,true]:
					scene.state=initial.duplicate(true)
					scene.state.floor=depth
					scene.state.room=room
					scene.state.map[room].kind=role
					scene.state.map[room].cleared=cleared
					var vista: Dictionary = scene.undercroft_entry_vista()
					if not check((not vista.is_empty())==(depth==3 and room==0 and role==0),"Foundation must stay at Underfloor entry before and after battle"): return false
					if vista.is_empty(): continue
					var box: Rect2 = vista.bounds
					var paint: Texture2D = vista.texture
					if not check(box.position==Vector2(0,-52) and box.size==Vector2(960,160) and not Lower.WALKABLE.intersects(box),"Foundation may not touch the playable floor"): return false
					if not check(paint.resource_path.ends_with("undercroft_foundation.webp") and paint.get_size()==Vector2(960,160),"Foundation requires its own compact painting"): return false
	scene.state=initial.duplicate(true)
	if not check(scene.core.snapshot()==authoritative,"The foundation artwork changed game state"): return false
	print("ASH_VISTA_OK: only the Underfloor entrance uses a texture kept outside the arena")
	return true

func verify_salt_belfry(scene, initial: Dictionary) -> bool:
	if not check(scene.has_method("bell_vista") and Lower.new().has_method("bell_silt"),"The Salt Bell needs its own isolated arena and live strike response"):
		return false
	var original: String = scene.core.snapshot()
	for depth in [1,2,3]:
		for kind in [0,1,2,3]:
			scene.state=initial.duplicate(true)
			scene.state.floor=depth
			scene.state.map[0].kind=kind
			scene.state.map[0].cleared=true
			var view: Dictionary = scene.bell_vista()
			if not check((not view.is_empty())==(depth==2 and kind==3),"Belfry must be exclusive to the second-floor boss, even after victory"): return false
			if view.is_empty(): continue
			var bounds: Rect2 = view.bounds
			var art: Texture2D = view.texture
			if not check(bounds.size==Vector2(960,160) and not Lower.WALKABLE.intersects(bounds) and art.get_size()==Vector2(1152,192),"Belfry panorama must end at the rail"): return false
			if not check(is_equal_approx(float(view.impact),0.0),"Cleared room may not have a persistent hit effect"): return false
	var helper = Lower.new()
	var flakes: Array = helper.call("bell_silt",0.75)
	if not check(flakes.size()>=8 and flakes==helper.call("bell_silt",0.75) and flakes!=helper.call("bell_silt",0.25) and helper.call("bell_silt",0.0).is_empty(),"Salt responds deterministically to a real impact, not in idle"): return false
	for flake in flakes:
		var at: Vector2 = flake.p
		if not check(at.y<76.0 and (at.x<410.0 or at.x>550.0) and not Lower.WALKABLE.has_point(at),"The effect leaked into the arena or door"): return false
	scene.state=initial.duplicate(true)
	return check(scene.core.snapshot()==original,"Belfry art must be read-only")

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	# This frame fixture does not drift the floor mixer under synthetic room changes.
	scene.floor_audio_enabled = false
	scene.set_physics_process(false)
	scene.core.command("start:1A")
	scene.refresh()
	if not check(scene.has_method("floor_visual_id"), "Every run floor needs its own visual profile"):
		return
	if not verify_workroom_materials(scene): return
	var initial: Dictionary = scene.state.duplicate(true)
	if not verify_foundation_panorama(scene,initial): return
	if not verify_salt_belfry(scene,initial): return
	if not await verify_deep_dressing(scene,initial): return
	if not check(scene.has_method("sluice_vista"),"Sluice Guard needs a unique backdrop"): return
	var boss_at: int = initial.map.find_custom(func(item): return int(item.kind)==3)
	if not check(boss_at>=0,"Seed must contain a real floor boss"): return
	var state_before: String = scene.core.snapshot()
	for f in [1,2,3]:
		for r in initial.map.size():
			scene.state = initial.duplicate(true)
			scene.state.floor=f
			scene.state.room=r
			var vista: Dictionary = scene.sluice_vista()
			var active: bool = int(f)==1 and int(r)==boss_at
			if not check(not vista.is_empty()==active,"Sluice vista must only appear in the first-floor boss room"): return
			if not active: continue
			var bounds: Rect2 = vista.bounds
			var texture: Texture2D = vista.texture
			if not check(bounds.end.y<=108.0 and bounds.size.x>=920.0 and texture.get_size()==Vector2(1152,223),"Sluice art needs a compact wide layer behind the rail"): return
	scene.state=initial.duplicate(true)
	scene.state.room=boss_at
	scene.state.map[boss_at].cleared=false
	scene.state.floor_exit=null
	if not check(scene.has_method("update_sluice_lift"),"Missing lift driven by the first boss and real stairs"): return
	var closed: Dictionary = scene.state.duplicate(true)
	if not check(scene.sluice_vista().lift==0.0,"Living boss must guard the shut sluice"): return
	scene.state.map[boss_at].cleared=true
	if not check(scene.sluice_vista().lift==0.0,"Cleared without an authoritative exit must stay shut"): return
	scene.state.floor_exit={"destination":"salt_cellars","p":{"x":480,"y":310},"radius":34}
	var opened: Dictionary = scene.state.duplicate(true)
	scene.update_sluice_lift(closed)
	if not check(scene.sluice_vista().lift==0.0,"On the winning frame the panel begins from its resting point"): return
	scene.clock+=0.22
	var halfway: float = scene.sluice_vista().lift
	if not check(halfway>0.15 and halfway<0.8,"Lift must expose a steadily changing gap"): return
	scene.paused=true
	scene._physics_process(0.3)
	if not check(scene.sluice_vista().lift==halfway,"Lift must freeze on pause"): return
	scene.paused=false
	scene.clock+=0.9
	if not check(scene.sluice_vista().lift==1.0,"Gate must settle completely open"): return
	scene.state=initial.duplicate(true)
	scene.update_sluice_lift(opened)
	if not check(scene.sluice_vista().is_empty(),"Leaving must drop the room effect"): return
	scene.state=opened
	scene.update_sluice_lift(initial)
	if not check(scene.sluice_vista().lift==1.0,"Returning must not reopen the gate from zero"): return
	scene.state=closed
	scene.update_sluice_lift(initial)
	if not check(scene.sluice_vista().lift==0.0,"Next attempt resets the gate"): return
	if not check(state_before==scene.core.snapshot(),"Decorative layer must not touch authoritative room state"): return
	scene.state=initial.duplicate(true)
	print("Sluice vista: first-floor boss only, behind rail, core unchanged")
	var lower = Lower.new()
	if not check(lower.has_method("sluice_bounds") and lower.has_method("sluice_glints"), "Salt needs isolated animated water beyond the north wall"):
		return
	var channels: Array[Rect2] = lower.call("sluice_bounds",2)
	if not check(channels.size() == 2 and lower.call("sluice_bounds",1).is_empty() and lower.call("sluice_bounds",3).is_empty(), "Only Salt has the two sluices"):
		return
	var first: Array[Vector4] = lower.call("sluice_glints",0.0)
	var next: Array[Vector4] = lower.call("sluice_glints",0.35)
	if not check(first.size() >= 8 and first.size() == next.size() and first != next and first == lower.call("sluice_glints",0.0), "Run time must animate deterministic sluice ripples"):
		return
	for channel in channels:
		if not check(channel.end.y <= 77 and not channel.intersects(Rect2(421,0,118,110)) and not Lower.WALKABLE.intersects(channel), "Water must not overlap a door or the arena"):
			return
	for phase in [first,next]:
		for line in phase:
			var start := Vector2(line.x,line.y)
			var end := Vector2(line.z,line.w)
			if not check(channels.any(func(c): return c.has_point(start) and c.has_point(end)), "Every glint stays within its own channel"):
				return
	var initial_snapshot: String = str(scene.core.snapshot())
	var expected := ["pier","salt","underfloor"]
	for depth in [1,2,3]:
		# Render-only fixture. The engine is not advanced or unlocked artificially.
		scene.state = initial.duplicate(true)
		scene.state.floor = depth
		scene.queue_redraw()
		if not check(scene.floor_visual_id() == expected[depth-1], "Wrong material profile on floor %d" % depth):
			return
		if not check(scene.state.map == initial.map and str(scene.core.snapshot()) == initial_snapshot, "The look must not change core room state"):
			return
		if not check(await sample(depth), "Failed to render floor %d" % depth):
			return
		if depth == 2 and OS.get_cmdline_user_args().has("--capture-floors"):
			scene.state.time = 0.35
			scene.queue_redraw()
			if not check(await sample(depth,"-next"), "Failed to render next Salt phase"):
				return
	scene.refresh()
	if not check(scene.floor_visual_id() == "pier" and scene.is_watchhouse(), "Refresh restores the actual scene"):
		return
	print("Three floor visual profiles verified. Lower floors are render fixtures, not completed runs.")
	quit(0)
