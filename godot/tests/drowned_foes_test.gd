extends SceneTree
const Art = preload("res://art.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	if not scene.has_method("drowned_pose"):
		return fail("Missing first-floor enemy poses")
	var e := {"kind":0,"id":0,"hit":0.0,"melee":null,"windup":null}
	var handles := ["wicker","salt_widow"]
	for kind in 2:
		e.kind = kind
		var sheet: String = scene.enemy_sheet(e,1)
		if sheet != handles[kind] or scene.enemy_sheet(e,2) == sheet or scene.enemy_sheet(e,3) == sheet:
			return fail("New art should apply only on first floor")
		if scene.drowned_pose(sheet,e,{}).clip != "idle" or scene.drowned_pose(sheet,e,{"moving":true}).clip != "walk":
			return fail("Missing idle and moving states")
		var key := "melee" if kind==0 else "windup"
		e[key] = {"duration":0.4,"remaining":0.38}
		var start: Dictionary = scene.drowned_pose(sheet,e,{})
		e[key].remaining = 0.08
		var charged: Dictionary = scene.drowned_pose(sheet,e,{})
		if start.clip != "attack" or start.frame != 0 or charged.clip != "attack" or charged.frame != 1:
			return fail("Attack pose must follow the authoritative state")
		e[key] = null
		e.hit = 0.1
		if scene.drowned_pose(sheet,e,{}).clip != "hurt": return fail("Missing hurt state")
		e.hit = 0.0
	var atlas: Image = Art.SHEETS.wicker.get_image()
	if atlas.get_size() != Vector2i(1024,1024): return fail("Unexpected atlas dimensions")
	for i in 16:
		var tile := atlas.get_region(Rect2i((i%4)*256,(i >> 2)*256,256,256))
		var bounds := tile.get_used_rect()
		if bounds.end.y != 239 or bounds.size.x < 55 or bounds.size.y < 60 or not Rect2i(4,4,248,248).encloses(bounds):
			return fail("Missing, cropped or off-anchor cell %d" % i)
	scene.core.command("start:1A")
	scene.refresh()
	var poses := {}
	var args := OS.get_cmdline_user_args()
	for tick in 420:
		if scene.state.mode != "run": break
		var p: Vector2 = scene.v(scene.state.player)
		var motion := Vector2.ZERO
		for enemy in scene.state.enemies:
			var kind := int(enemy.kind)
			var pos: Vector2 = scene.v(enemy.p)
			if kind==0 and pos.distance_to(p)>40.0: motion=p.direction_to(pos)
			var mark = enemy.get("melee") if kind==0 else enemy.get("windup")
			if mark==null or poses.has(kind): continue
			var pose: Dictionary = scene.drowned_pose(handles[kind],enemy,{})
			if pose.clip != "attack": return fail("Live Rust windup did not change enemy pose")
			if pose.frame != 1: continue
			poses[kind] = true
			if not args.is_empty():
				await process_frame
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(args[0].path_join(handles[kind]+".png"))!=OK:
					return fail("Unable to save first-floor capture")
		if poses.size()==2: break
		scene.clock += 1.0/60.0
		scene.core.step(1.0/60.0,motion,p,false)
		scene.refresh()
	if poses.size()!=2: return fail("Did not reach both real windups")
	print("16 grounded frames, both live first-floor windups; later floor roles unchanged.")
	quit(0)
