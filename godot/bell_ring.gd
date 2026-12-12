extends RefCounted
## Convert the authoritative Rust radii into a clipped translucent annulus.
const FLOOR := Rect2(38,108,884,450)
const STEPS := 64

static func band(canvas: CanvasItem, center: Vector2, inner: float, outer: float, color: Color) -> void:
	var clip := PackedVector2Array([FLOOR.position,Vector2(FLOOR.end.x,FLOOR.position.y),FLOOR.end,Vector2(FLOOR.position.x,FLOOR.end.y)])
	for i in STEPS:
		var a := Vector2.from_angle(i*TAU/STEPS)
		var b := Vector2.from_angle((i+1)*TAU/STEPS)
		var wedge := PackedVector2Array([center+a*inner,center+a*outer,center+b*outer])
		if inner > 0.0: wedge.append(center+b*inner)
		if FLOOR.has_point(wedge[0]) and FLOOR.has_point(wedge[1]) and FLOOR.has_point(wedge[2]) and (inner <= 0.0 or FLOOR.has_point(wedge[3])):
			canvas.draw_colored_polygon(wedge,color)
		else:
			for piece in Geometry2D.intersect_polygons(wedge,clip):
				if piece.size()>=3:
					canvas.draw_colored_polygon(piece,color)

static func draw(canvas: CanvasItem, center: Vector2, state: Dictionary) -> void:
	var inner := float(state.inner)
	var outer := float(state.outer)
	var remaining := clampf(float(state.remaining)/float(state.duration),0.0,1.0)
	if bool(state.get("echo",false)):
		var impact := bool(state.active)
		band(canvas,center,0.0,outer,Color(0.87,0.53,0.28,(remaining*0.38) if impact else (0.19+0.13*(1.0-remaining))))
		band(canvas,center,outer-3.0,outer,Color("#ffe0a8") if not impact else Color(1.0,0.87,0.61,remaining))
		if not impact:
			# This moving inner line counts down; the outer rim is the actual boundary.
			var countdown := maxf(5.0,outer*remaining)
			band(canvas,center,countdown-2.0,countdown,Color(1.0,0.78,0.48,0.62))
		return
	if bool(state.active):
		band(canvas,center,inner,outer,Color(1.0,0.59,0.22,remaining*0.30))
		var wave := lerpf(inner,outer,1.0-remaining)
		band(canvas,center,maxf(inner,wave-3.0),minf(outer,wave+3.0),Color(1.0,0.87,0.54,remaining))
	else:
		band(canvas,center,inner,outer,Color(0.88,0.42,0.13,0.21+0.10*(1.0-remaining)))
		band(canvas,center,inner,inner+2.5,Color("#e5b775"))
		band(canvas,center,outer-2.5,outer,Color("#e5b775"))

static func caption(ring: Dictionary, player: Vector2) -> String:
	if ring.get("echo",false):
		if ring.active: return "Второй звон ударил по центру."
		var threatened := player.distance_to(Vector2(float(ring.center.x),float(ring.center.y)))<=float(ring.outer)
		return "Второй звон. Выйди из круга." if threatened else "Второй звон бьёт только внутри круга."
	if ring.get("echo_armed",false):
		return "Второй звон готовится. Не задерживайся в центре." if ring.active else "Двойной звон. Центр безопасен только до второго удара."
	return "Звон стихает. Колокол на миг замер." if ring.active else "Колокол звенит. В центр или за внешнюю черту."
