extends RefCounted

const FLOOR := [Vector2(38,108),Vector2(922,108),Vector2(922,558),Vector2(38,558)]

static func vec(raw: Dictionary) -> Vector2:
	return Vector2(float(raw.x),float(raw.y))

static func polygon(start: Vector2, finish: Vector2, half_width: float) -> PackedVector2Array:
	var across := start.direction_to(finish).orthogonal()*half_width
	return PackedVector2Array([start+across,finish+across,finish-across,start-across])

static func strip(canvas: CanvasItem, start: Vector2, finish: Vector2, width: float, color: Color, edge: Color = Color.TRANSPARENT) -> void:
	if start.distance_squared_to(finish) < 1.0: return
	for piece in Geometry2D.intersect_polygons(polygon(start,finish,width),FLOOR):
		if piece.size() < 3: continue
		canvas.draw_colored_polygon(piece,color)
		if edge.a > 0.0:
			piece.append(piece[0])
			canvas.draw_polyline(piece,edge,2.0,true)

static func draw(canvas: CanvasItem, mark: Dictionary) -> void:
	var start := vec(mark.origin)
	var finish := vec(mark.end)
	var width := float(mark.half_width)
	var progress := 1.0-clampf(float(mark.remaining)/float(mark.duration),0.0,1.0)
	if mark.phase == "warning":
		strip(canvas,start,finish,width,Color(0.13,0.56,0.61,0.21+0.19*progress),Color(0.92,0.70,0.40,0.78+0.22*progress))
		var aim := start.direction_to(finish)
		var across := aim.orthogonal()
		for offset in [0.35,0.60,0.85]:
			var p := start.lerp(finish,offset)
			var arrow := PackedVector2Array([p-aim*7+across*8,p+aim*5,p-aim*7-across*8])
			for piece in Geometry2D.intersect_polygons(arrow,FLOOR):
				if piece.size() >= 3: canvas.draw_colored_polygon(piece,Color(0.97,0.84,0.63,0.8))
	elif mark.phase == "rush":
		strip(canvas,start,finish,width,Color(0.18,0.61,0.65,0.17))
		var front := start.lerp(finish,progress)
		strip(canvas,start.lerp(finish,maxf(progress-0.24,0.0)),front,width,Color(0.49,0.84,0.86,0.47))
		strip(canvas,start.lerp(finish,maxf(progress-0.035,0.0)),front,width,Color(0.80,0.99,1.0,0.79))
	else:
		strip(canvas,start,finish,width,Color(0.32,0.73,0.75,0.17*(1.0-progress)))
