extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, reason: String) -> void:
	scene.queue_free()
	push_error(reason)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path = "user://test-name-epilogue-%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	scene.set_physics_process(false)
	if not scene.has_method("ending_for"):
		return fail(scene,"The final panel does not distinguish the name choice")
	var cases := {
		"burn":["burn","Тёплый пустой дом"],
		"return":["return","Имя на косяке"],
		"found":["found","Лист в кармане"],
		"unknown":["found","Лист в кармане"],
		"":["found","Лист в кармане"],
	}
	if not "Печь" in scene.ending_for({"mode":"win","name_fate":"burn"}).lines[0]:
		return fail(scene,"The burned-name ending must acknowledge the fallen Furnace")
	if not "EPILOGUE_PANEL" in scene or not "SURFACE_ART" in scene:
		return fail(scene,"Victory needs its own surface art and text column")
	if not scene.SURFACE_ART.resource_path.ends_with("surface_epilogue.webp"):
		return fail(scene,"Victory must not reuse the title backdrop")
	if scene.EPILOGUE_PANEL.end.x > 573.0 or not scene.EPILOGUE_PANEL.encloses(scene.MENU_ACTION):
		return fail(scene,"The house must remain visible and the return button must stay inside the column")
	var different := {}
	var usable: float = scene.EPILOGUE_PANEL.end.x-106.0
	for fate in cases:
		var result: Dictionary = scene.ending_for({"mode":"win","name_fate":fate})
		if result.get("id") != cases[fate][0] or result.get("title") != cases[fate][1]:
			return fail(scene,"Ending is not keyed by the actual choice")
		if scene.font.get_string_size(result.title,HORIZONTAL_ALIGNMENT_LEFT,-1,42).x > usable:
			return fail(scene,"Title would overflow the epilogue")
		for line in result.lines:
			if scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x > usable:
				return fail(scene,"Story line would overflow the epilogue")
		different[result.lines[0]] = true
	if not scene.has_method("surface_vignette") or scene.surface_vignette("return")!="darya" or scene.surface_vignette("found")!="ferryman" or scene.surface_vignette("burn")!="":
		return fail(scene,"The two characters must not appear on the wrong outcome")
	if different.size() != 3 or scene.ending_for({"mode":"win"}).get("id") != "found":
		return fail(scene,"Missing distinct neutral fallback")
	for mode in ["dead","run","hub"]:
		if not scene.ending_for({"mode":mode,"name_fate":"return"}).is_empty():
			return fail(scene,"Epilogue appeared before victory")
	scene.queue_free()
	print("Three distinct name epilogues, exact fallback and Russian text widths verified")
	quit(0)
