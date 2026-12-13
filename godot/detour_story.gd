extends RefCounted
# Environmental remnants, not pickups or obstacles.
const SITES := {"canopy": Vector2(228,187), "yard": Vector2(745,165)}
const REACH := 76.0

static func clue(snapshot: Dictionary) -> Dictionary:
	if snapshot.get("mode") != "run" or int(snapshot.get("floor",0)) != 1:
		return {}
	var role := str(snapshot.get("detour_room",""))
	if not SITES.has(role): return {}
	return {"role":role,"point":SITES[role]}

static func note(snapshot: Dictionary) -> String:
	var site := clue(snapshot)
	if site.is_empty(): return ""
	var room: Dictionary = snapshot.map[int(snapshot.room)]
	if not bool(room.cleared) or not snapshot.enemies.is_empty(): return ""
	var player := Vector2(float(snapshot.player.x),float(snapshot.player.y))
	if player.distance_to(site.point) > REACH: return ""
	if site.role == "canopy": return "На мельничной дощечке: «Пока в доме горит фонарь, долю муки оставлять»."
	if snapshot.get("name_fate") == "burn": return "На косяке две зарубки. Там, где было имя, осталась копоть."
	return "На косяке вырезано: «Стучи дважды. Я и под водой услышу»."

static func draw_relic(canvas: CanvasItem, site: Dictionary, can_read: bool) -> void:
	var mill: bool = site.role == "canopy"
	var center: Vector2 = site.point
	canvas.draw_rect(Rect2(center-Vector2(24,4),Vector2(48,18)),Color(0.04,0.05,0.05,0.58))
	preload("res://room_view.gd").pose(canvas,center,0.18 if mill else -0.34)
	var wood := Color("#9c7950") if mill else Color("#6c6458")
	var rim := Color("#d0ac7e") if mill else Color("#938775")
	var board := PackedVector2Array([Vector2(-21,-8),Vector2(19,-8),Vector2(22,5),Vector2(16,10),Vector2(-19,8)])
	canvas.draw_colored_polygon(board,wood)
	canvas.draw_polyline(PackedVector2Array([board[0],board[1],board[2]]),rim,1.25,true)
	canvas.draw_line(Vector2(-18,6),Vector2(16,8),Color("#514435"),1.5,true)
	if mill:
		for x in [-13,-8,-3,5,10,15]:
			canvas.draw_line(Vector2(x,-3),Vector2(x,4),Color("#42372b"),1.35,true)
		canvas.draw_line(Vector2(-15,2),Vector2(0,0),rim,1.0,true)
	else:
		for x in [-12,-5]:
			canvas.draw_line(Vector2(x,-4),Vector2(x+2,3),Color("#352e28"),2.0,true)
		canvas.draw_line(Vector2(5,-3),Vector2(17,4),rim,1.0,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
	if can_read:
		var eyelet := center+Vector2(0,-25)
		canvas.draw_circle(eyelet,7.0,Color("#24272a"))
		canvas.draw_arc(eyelet,6.0,0.0,TAU,18,Color("#d4bc85"),1.2,true)
		canvas.draw_circle(eyelet,2.0,Color("#dfc895"))
