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

# Distinct from the attack strip; this never marks a damage area.
static func recovery_open(mark: Variant) -> bool:
	return mark is Dictionary and mark.get("phase")=="recovery" and float(mark.get("remaining",0.0))>0.0

static func draw_recovery(canvas: CanvasItem, feet: Vector2, mark: Dictionary) -> void:
	var fraction := clampf(float(mark.remaining)/float(mark.duration),0.0,1.0)
	# Offset toward the floor so the pale brackets remain clear of the weapon.
	for direction in [-1.0,1.0]:
		var points := PackedVector2Array([feet+Vector2(35.0*direction,4),feet+Vector2(42.0*direction,12),feet+Vector2(33.0*direction,20)])
		canvas.draw_polyline(points,Color("#203b3b"),5.0,true)
		canvas.draw_polyline(points,Color("#c5f1dc"),2.0,true)
		var y := feet.y+24
		canvas.draw_line(Vector2(feet.x+22.0*direction,y),Vector2(feet.x+(22.0+16.0*fraction)*direction,y),Color("#a0ddc2"),2.0,true)
