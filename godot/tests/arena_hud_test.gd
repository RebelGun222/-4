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
	var panel: Rect2 = scene.minimap_panel()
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

func test_edges(scene) -> bool:
	var map := [
		{"x":0,"y":0,"doors":[-1,1,-1,2],"visited":true,"cleared":false,"locked":false},
		{"x":1,"y":0,"doors":[-1,3,-1,0],"visited":false,"cleared":false,"locked":true},
		{"x":-1,"y":0,"doors":[-1,0,-1,-1],"visited":true,"cleared":true,"locked":false},
		{"x":2,"y":0,"doors":[-1,-1,-1,1],"visited":false,"cleared":false,"locked":false},
	]
	var points: Dictionary = scene.minimap_centers(map,0)
	if points.size() != 3 or points.has(3): return false
	var edges: Array = scene.minimap_edges(map,points,0,1)
	if edges.size()!=2 or edges.any(func(edge): return edge.status!="combat"): return false
	map[0].cleared = true
	edges = scene.minimap_edges(map,points,0,0)
	if edges.size()!=2 or edges[0].status!="locked" or edges[1].status!="open": return false
	edges = scene.minimap_edges(map,points,0,1)
	if edges.size()!=2 or edges[0].status!="key_ready" or edges[1].status!="open": return false
	map[1].locked = false
	edges = scene.minimap_edges(map,points,0,0)
	return edges.size()==2 and edges.all(func(edge): return edge.status=="open")

func test_items(scene) -> bool:
	if not scene.has_method("combat_hud_items"):
		push_error("Missing context-aware brew, dash and bolt display")
		return false
	var snapshot := {"active":0,"boost":0.0,"dash":0.0,"weapon":{"magazine":0},"ammo":0,"reload":0.0}
	var info: Dictionary = scene.combat_hud_items(snapshot)
	if not info.brew.is_empty() or not info.boost.is_empty() or not info.bolts.is_empty() or info.dash != "Space · рывок" or info.dash_fill != 1.0:
		return false
	snapshot.active=3
	snapshot.dash=0.75
	info=scene.combat_hud_items(snapshot)
	if info.brew!="Q · Отвар ×3" or not is_equal_approx(info.dash_fill,0.5) or info.dash.is_empty():
		return false
	snapshot.active=0
	snapshot.boost=2.5
	snapshot.weapon.magazine=8
	snapshot.ammo=5
	info=scene.combat_hud_items(snapshot)
	if not info.brew.is_empty() or info.boost!="+Урон · 2.5 с" or info.bolts!="R · 5/8 болтов":
		return false
	snapshot.reload=0.65
	if not scene.combat_hud_items(snapshot).bolts.begins_with("Зарядка"):
		return false
	snapshot.active=255
	snapshot.dash=1.5
	info=scene.combat_hud_items(snapshot)
	if info.dash_fill!=0.0:
		return false
	for sample in [[info.brew,14,108],[info.boost,13,108],[info.dash,13,87],[info.bolts,14,211]]:
		if not text_fits(scene,str(sample[0]),int(sample[1]),float(sample[2])): return false
	return true

func text_fits(scene, line: String, size: int, width: float) -> bool:
	return scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width

func test_plates(scene) -> bool:
	var sample := {"hp":91,"max_hp":115,"floor":1,"loot":123,"keys":0,"weapon":{"name":"Походный топор","kind":0,"variant":0,"magazine":0}}
	if scene.health_text(sample)!="91 / 115": return false
	for floor in [1,2,3]:
		sample.floor=floor
		if not String(scene.floor_chart_title(floor)).ends_with(["Настилы","Соляные кладовые","Подклеть"][floor-1]): return false
		if not text_fits(scene,scene.floor_chart_title(floor),28,618.0): return false
	for name in ["Походный топор","Секира дозора","Лесной топор","Ивовый посох","Морозный жезл","Посох углей","Самострел","Тяжёлый арбалет","Скорострел"]:
		if not text_fits(scene,name,17,195.0): return false
	if not text_fits(scene,"Навылет · 55% второй цели",13,195.0): return false
	sample.loot=65535
	sample.keys=255
	if not text_fits(scene,str(sample.loot),16,51.0) or not text_fits(scene,str(sample.keys),16,34.0): return false
	for aspect in [1.33,1.6,16.0/9,21.0/9,32./9.]:
		var screen:=Rect2(Vector2.ZERO,Vector2(aspect*704,704))
		for feet in [Vector2(54,124),Vector2(906,546),Vector2(480,400),Vector2(125,332)]:
			var cam:Transform2D=scene.RoomView.camera(screen,feet)
			var bounds:Rect2=cam.affine_inverse()*screen
			if not scene.RoomView.BOUNDS.grow(0.02).encloses(bounds): return false
			if not screen.has_point(cam*feet) or not screen.has_point(cam*(feet-Vector2(0,60))): return false
			if not (cam.affine_inverse()*(cam*feet)).is_equal_approx(feet): return false
	return true

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not scene.has_method("minimap_centers") or not scene.has_method("minimap_edges"):
		scene.free()
		push_error("The minimap must expose bounded layout and distinct passage states")
		quit(1)
		return
	root.add_child(scene)
	var footer:Rect2=scene.overlay.boss_panel(scene.screen_rect())
	var ok := test_plates(scene) and test_items(scene) and test_layout(scene,Vector2i(0,1)) and test_layout(scene,Vector2i(1,0)) and test_edges(scene)
	ok = ok and scene.screen_rect().encloses(footer) and not footer.intersects(scene.minimap_panel())
	ok = ok and is_equal_approx(footer.get_center().x,scene.screen_rect().get_center().x)
	scene.free()
	if not ok: push_error("HUD context, minimap clipping/discovery or arena footer overlap")
	else: print("Minimap: bounded, fog intact, combat/open/key states distinct; boss panel clear. Contextual HUD verified.")
	quit(0 if ok else 1)
