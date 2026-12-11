extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(scene: Node, reason: String) -> void:
	scene.free()
	push_error(reason)
	quit(1)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	if not ResourceLoader.exists("res://sluice_charge.gd"):
		return fail(scene,"No visual warning for the Sluice Guard")
	var fx = load("res://sluice_charge.gd")
	var mark := {"origin":{"x":300.0,"y":250.0},"end":{"x":525.0,"y":250.0},"aim":{"x":1.0,"y":0.0},"half_width":27.0,"phase":"warning","duration":0.75,"remaining":0.73}
	var area: PackedVector2Array = fx.polygon(Vector2(300,250),Vector2(525,250),27.0)
	if area.size() != 4 or not Geometry2D.is_point_in_polygon(Vector2(412,276),area) or Geometry2D.is_point_in_polygon(Vector2(412,278),area):
		return fail(scene,"Warning boundaries disagree with the 27 px corridor")
	var guard := {"id":10,"kind":2,"hit":0.0,"charge":mark,"ring":null,"melee":null}
	if scene.guard_pose("gatekeeper",guard,{}).frame != 0:
		return fail(scene,"Missing windup pose")
	mark.remaining = 0.1
	if scene.guard_pose("gatekeeper",guard,{}).frame != 1:
		return fail(scene,"Missing braced charge pose")
	mark.phase = "rush"
	if scene.guard_pose("gatekeeper",guard,{}).frame != 2:
		return fail(scene,"Missing rush pose")
	mark.phase = "recovery"
	if scene.guard_pose("gatekeeper",guard,{}).clip != "hurt":
		return fail(scene,"Missing exposed recovery pose")
	scene.free()
	print("Sluice Guard: corridor matches the hit area; warning, rush and recovery poses verified")
	quit(0)
