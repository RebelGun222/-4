extends RefCounted

const Art = preload("res://art.gd")
const LIMIT := Vector2(62,62)
const PALETTE := [Color.WHITE,Color("#c8d5d1"),Color("#b6a198")]
const CHIP := [Color("#d6a171"),Color("#c5b9a4"),Color("#c2a186")]
# Each coordinate is normalized to the tight atlas rectangle of the crate.
const TOP := [Vector2(0.30,0.205),Vector2(0.39,0.235),Vector2(0.47,0.227),Vector2(0.51,0.292),Vector2(0.65,0.318)]
const LEFT := [Vector2(0.16,0.42),Vector2(0.26,0.55),Vector2(0.24,0.60),Vector2(0.38,0.685),Vector2(0.43,0.79)]
const RIGHT := [Vector2(0.82,0.415),Vector2(0.72,0.49),Vector2(0.75,0.536),Vector2(0.61,0.643),Vector2(0.57,0.74)]

static func stage(hp: float) -> int:
	if hp >= 18.0: return 0
	return 1 if hp > 6.0 else 2

static func stroke(canvas: CanvasItem, points: Array, at: Vector2, size: Vector2, edge: Color, width: float) -> void:
	var line := PackedVector2Array()
	var glint := PackedVector2Array()
	for point in points:
		var p: Vector2 = at + point * size
		line.append(p)
		glint.append(p+Vector2(1.2,0.7))
	canvas.draw_polyline(glint,edge,1.45,true)
	canvas.draw_polyline(line,Color("#201918"),width,true)

static func draw(canvas: CanvasItem, feet: Vector2, hp: float, floor_number: int) -> void:
	var material := clampi(floor_number-1,0,2)
	var wear := stage(hp)
	var size := Art.prop_size("crate",LIMIT)
	var at := feet-Vector2(size.x*0.5,size.y)
	var timber: Color = PALETTE[material]
	if wear>0: timber=timber.darkened(0.11 if wear==1 else 0.22)
	Art.still(canvas,"environment","crate",at+size*0.5,size,timber)
	if wear==0: return
	var edge: Color = CHIP[material]
	stroke(canvas,TOP,at,size,edge,2.7)
	stroke(canvas,LEFT,at,size,edge.darkened(0.12),2.2)
	if wear==2:
		stroke(canvas,RIGHT,at,size,edge.darkened(0.08),2.4)
		var gap := PackedVector2Array()
		for p in [Vector2(0.40,0.235),Vector2(0.51,0.207),Vector2(0.52,0.245),Vector2(0.62,0.265),Vector2(0.54,0.30),Vector2(0.47,0.276)]:
			gap.append(at+p*size)
		canvas.draw_colored_polygon(gap,Color("#201918"))
