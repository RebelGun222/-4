extends SceneTree
const Art = preload("res://art.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("guard_pose") or not scene.has_method("boss_name"):
		scene.free()
		return fail("No floor guard-specific visuals yet")
	for floor_number in [1,2]:
		var e := {"id":12,"kind":2,"hit":0.0,"melee":null}
		var sheet: String = scene.enemy_sheet(e,floor_number)
		if sheet != ["gatekeeper","chained_bell"][floor_number-1] or scene.boss_name(e,floor_number).is_empty():
			return fail("Boss identity doesn't match the floor")
		if scene.guard_pose(sheet,e,{}).clip != "idle" or scene.guard_pose(sheet,e,{"moving":true}).clip != "walk":
			return fail("Missing guard idle or movement")
		e.melee = {"remaining":0.5,"duration":0.54}
		if scene.guard_pose(sheet,e,{}).frame != 0: return fail("Missing draw-back pose")
		e.melee.remaining = 0.08
		if scene.guard_pose(sheet,e,{}).frame != 1: return fail("Missing charged pose")
		e.melee = null
		var recovery: Dictionary = scene.guard_pose(sheet,e,{"clip":"attack","started":0.0,"duration":0.28})
		if recovery.clip != "attack" or recovery.frame != 2: return fail("Missing follow-through")
		e.hit = 0.11
		if scene.guard_pose(sheet,e,{}).clip != "hurt": return fail("Missing stagger")
	var atlas: Image = Art.SHEETS.gatekeeper.get_image()
	if atlas.get_size() != Vector2i(1024,1024): return fail("Unexpected atlas dimensions")
	for i in 16:
		var tile := atlas.get_region(Rect2i((i%4)*256,(i >> 2)*256,256,256))
		var bounds := tile.get_used_rect()
		if bounds.end.y != 239 or bounds.size.x < 55 or bounds.size.y < (45 if i%8==7 else 110) or not Rect2i(4,4,248,248).encloses(bounds):
			return fail("Missing, cropped or off-anchor cell %d" % i)
	scene.free()
	print("Both floor guards: atlas, idle, walk, charge, release and stagger match.")
	quit(0)
