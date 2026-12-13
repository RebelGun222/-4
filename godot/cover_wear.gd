extends RefCounted

const TEXTURES := [preload("res://assets/cover_oak.webp"),
	preload("res://assets/cover_salt.webp"),preload("res://assets/cover_ash.webp")]
const LIMIT := Vector2(56,62)
const CHIP := [Color("#c5ae81"),Color("#e0d4b7"),Color("#cfad8b")]
const WOOD := [Color("#51574e"),Color("#87867a"),Color("#62554a")]
const FRAGMENTS := [
	[Vector2(-30,6),Vector2(7,-8),Vector2(5,-4),Vector2(15,-3),Vector2(-23,12)],
	[Vector2(-13,-9),Vector2(26,2),Vector2(31,11),Vector2(20,10),Vector2(14,6),Vector2(-19,-4)],
	[Vector2(-5,10),Vector2(17,3),Vector2(15,10),Vector2(6,16),Vector2(2,13),Vector2(-8,16)],
]

# Each coordinate is normalized to the tight atlas rectangle of the crate.
const TOP := [Vector2(0.27,0.23),Vector2(0.36,0.28),Vector2(0.45,0.25),Vector2(0.54,0.31),Vector2(0.68,0.35)]
const LEFT := [Vector2(0.16,0.42),Vector2(0.26,0.55),Vector2(0.24,0.60),Vector2(0.38,0.685),Vector2(0.43,0.79)]
const RIGHT := [Vector2(0.82,0.415),Vector2(0.72,0.49),Vector2(0.75,0.536),Vector2(0.61,0.643),Vector2(0.57,0.74)]

static func stage(hp: float) -> int:
	if hp >= 18.0: return 0
	return 1 if hp > 6.0 else 2

static func view(feet: Vector2, floor_number: int) -> Dictionary:
	var material := clampi(floor_number-1,0,2)
	return {"texture":TEXTURES[material],
		"whole":Rect2(feet-Vector2(LIMIT.x*0.5,LIMIT.y),LIMIT),
		"debris":Rect2(feet-Vector2(33,19),Vector2(66,30))}

static func stroke(canvas: CanvasItem, points: Array, at: Vector2, size: Vector2, edge: Color, width: float) -> void:
	var line := PackedVector2Array()
	var glint := PackedVector2Array()
	for point in points:
		var p: Vector2 = at + point * size
		line.append(p)
		glint.append(p+Vector2(1.5,1.0))
	canvas.draw_polyline(glint,edge,1.75,true)
	canvas.draw_polyline(line,Color("#201918"),width,true)

static func draw(canvas: CanvasItem, feet: Vector2, hp: float, floor_number: int) -> void:
	var material := clampi(floor_number-1,0,2)
	var wear := stage(hp)
	var model := view(feet,floor_number)
	var box: Rect2 = model.whole
	var size := box.size
	var at := box.position
	var tone := Color.WHITE if wear==0 else Color.WHITE.darkened(0.10 if wear==1 else 0.23)
	preload("res://room_view.gd").pose(canvas,feet+Vector2(0,-6),0.0,Vector2(1,0.37))
	canvas.draw_circle(Vector2.ZERO,27.0,Color(0.025,0.046,0.05,0.59),true,-1,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
	canvas.draw_texture_rect(model.texture,box,false,tone)
	if wear==0: return
	var edge: Color = CHIP[material]
	# Fresh wood exposed where one board splintered, below the lock bar.
	var chip := PackedVector2Array()
	for point in [Vector2(0.30,0.29),Vector2(0.43,0.28),Vector2(0.52,0.32),
			Vector2(0.44,0.35),Vector2(0.37,0.32)]:
		chip.append(at+point*size)
	canvas.draw_colored_polygon(chip,edge.darkened(0.24))
	stroke(canvas,TOP,at,size,edge,2.7)
	stroke(canvas,LEFT,at,size,edge.darkened(0.12),2.2)
	if wear==2:
		stroke(canvas,RIGHT,at,size,edge.darkened(0.08),2.4)
		var gap := PackedVector2Array()
		for p in [Vector2(0.40,0.235),Vector2(0.51,0.207),Vector2(0.52,0.245),Vector2(0.62,0.265),Vector2(0.54,0.30),Vector2(0.47,0.276)]:
			gap.append(at+p*size)
		canvas.draw_colored_polygon(gap,Color("#201918"))


static func draw_broken(canvas: CanvasItem, feet: Vector2, floor_number: int) -> void:
	var material := clampi(floor_number-1,0,2)
	var center := feet-Vector2(0,9)
	var wood: Color = WOOD[material]
	var chip: Color = CHIP[material]
	preload("res://room_view.gd").pose(canvas,center,0.0,Vector2(1.0,0.40))
	canvas.draw_circle(Vector2.ZERO,32.0,Color(0.03,0.045,0.048,0.46),true,-1,true)
	preload("res://room_view.gd").pose(canvas,center)
	for i in FRAGMENTS.size():
		var piece := PackedVector2Array(FRAGMENTS[i])
		var shadow := piece.duplicate()
		for j in shadow.size(): shadow[j]+=Vector2(0,3)
		canvas.draw_colored_polygon(shadow,wood.darkened(0.46))
		canvas.draw_colored_polygon(piece,wood.lightened(float(i)*0.075))
		canvas.draw_line(piece[0],piece[1],wood.lightened(0.27),1.0,true)
		canvas.draw_line(piece[2],piece[3],chip.darkened(0.21),1.5,true)
	for sliver in [Vector2(-28,-4),Vector2(28,-9),Vector2(-21,10)]:
		var origin: Vector2 = sliver
		canvas.draw_line(origin,origin+Vector2(4,2),chip.darkened(0.28),1.0,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
