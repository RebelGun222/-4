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
	var different := {}
	for fate in cases:
		var result: Dictionary = scene.ending_for({"mode":"win","name_fate":fate})
		if result.get("id") != cases[fate][0] or result.get("title") != cases[fate][1]:
			return fail(scene,"Ending is not keyed by the actual choice")
		if scene.font.get_string_size(result.title,HORIZONTAL_ALIGNMENT_LEFT,-1,42).x > 540:
			return fail(scene,"Title would overflow the epilogue")
		for line in result.lines:
			if scene.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x > 540:
				return fail(scene,"Story line would overflow the epilogue")
		different[result.lines[0]] = true
	if different.size() != 3 or scene.ending_for({"mode":"win"}).get("id") != "found":
		return fail(scene,"Missing distinct neutral fallback")
	for mode in ["dead","run","hub"]:
		if not scene.ending_for({"mode":mode,"name_fate":"return"}).is_empty():
			return fail(scene,"Epilogue appeared before victory")
	scene.queue_free()
	print("Three distinct name epilogues, exact fallback and Russian text widths verified")
	quit(0)
