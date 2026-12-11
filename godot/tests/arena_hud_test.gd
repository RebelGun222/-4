extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func test_layout(scene, axis: Vector2i) -> bool:
	var map := []
	for i in 10:
		var p := axis*(i-4)
		var doors := [-1,-1,-1,-1]
		var d := 2 if axis.y == 1 else 1
		if i < 9: doors[d] = i+1
		if i > 0: doors[(d+2)%4] = i-1
		map.append({"x":p.x,"y":p.y,"doors":doors,"visited":i<8})
	var panel: Rect2 = scene.MINIMAP_PANEL
	var layout: Dictionary = scene.minimap_centers(map,8)
	if layout.size() != 10: return false
	for p in layout.values():
		if not panel.encloses(Rect2(p-Vector2(6,6),Vector2(12,12))): return false
	var other: Dictionary = scene.minimap_centers(map,0)
	if other.size() != 8 or other.has(8) or other.has(9): return false
	map[8].visited = true
	if scene.minimap_centers(map,0) != scene.minimap_centers(map,3): return false
	var single: Dictionary = scene.minimap_centers([map[0]],0)
	return single.size() == 1 and single[0].is_equal_approx(panel.get_center())

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("minimap_centers") or not scene.has_method("draw_final_boss_hud"):
		scene.free()
		push_error("No bounded minimap or dedicated final boss HUD")
		quit(1)
		return
	var footer: Rect2 = scene.FINAL_BOSS_PANEL
	var ok := test_layout(scene,Vector2i(0,1)) and test_layout(scene,Vector2i(1,0))
	ok = ok and Rect2(620,570,340,70).encloses(footer)
	var warning := "Пол трещит. Выйди из полосы или встань на светлую соль."
	ok = ok and 32+scene.font.get_string_size(warning,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x < footer.position.x
	scene.free()
	if not ok: push_error("Minimap clipping/discovery or arena footer overlap")
	else: print("Map fits tall/wide layouts and hides undiscovered rooms; boss panel is out of arena and warning.")
	quit(0 if ok else 1)
