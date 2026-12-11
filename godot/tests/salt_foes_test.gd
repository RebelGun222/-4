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
	if not scene.has_method("grounded_foe_pose"):
		return fail("Missing salt-floor poses")
	var e := {"kind":0,"id":0,"hit":0.0,"melee":null,"windup":null}
	var handles := ["salt_breaker","salt_weigher"]
	for kind in 2:
		e.kind = kind
		var sheet: String = scene.enemy_sheet(e,2)
		if sheet != handles[kind] or scene.enemy_sheet(e,1) == sheet or scene.enemy_sheet(e,3) == sheet:
			return fail("New art should apply only on second floor")
		if scene.grounded_foe_pose(sheet,e,{}).clip != "idle" or scene.grounded_foe_pose(sheet,e,{"moving":true}).clip != "walk":
			return fail("Missing idle and moving states")
		var key := "melee" if kind==0 else "windup"
		e[key] = {"duration":0.4,"remaining":0.38}
		var start: Dictionary = scene.grounded_foe_pose(sheet,e,{})
		e[key].remaining = 0.08
		var charged: Dictionary = scene.grounded_foe_pose(sheet,e,{})
		if start.clip != "attack" or start.frame != 0 or charged.clip != "attack" or charged.frame != 0:
			return fail("Attack pose must follow the authoritative state")
		e[key] = null
		if scene.grounded_foe_pose(sheet,e,{"clip":"attack","started":0.0,"duration":0.2}).frame != 1:
			return fail("Release art must follow the warning, never precede it")
		e.hit = 0.1
		if scene.grounded_foe_pose(sheet,e,{}).clip != "hurt": return fail("Missing hurt state")
		e.hit = 0.0
	var atlas: Image = Art.SHEETS.salt_breaker.get_image()
	if atlas.get_size() != Vector2i(1024,1024): return fail("Unexpected atlas dimensions")
	for i in 16:
		var tile := atlas.get_region(Rect2i((i%4)*256,(i >> 2)*256,256,256))
		var bounds := tile.get_used_rect()
		if bounds.end.y != 239 or bounds.size.x < 55 or bounds.size.y < 60 or not Rect2i(4,4,248,248).encloses(bounds):
			return fail("Missing, cropped or off-anchor cell %d" % i)
	scene.queue_free()
	print("Second-floor roles, grounded cells and distinct wind-up/release verified.")
	quit(0)
