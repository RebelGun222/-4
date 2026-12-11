extends RefCounted

const FloodedArt = preload("res://flooded_street.gd")
const SALT: Texture2D = preload("res://assets/salt_floor.webp")
const UNDER: Texture2D = preload("res://assets/underfloor.webp")
const WALKABLE := Rect2(38,108,884,450)

static func tint(depth: int) -> Color:
	return Color("#afc3c0") if depth == 2 else Color("#c2a395")

static func outside(canvas: CanvasItem, depth: int) -> void:
	var salt := depth == 2
	var dark := Color("#0d191e") if salt else Color("#1b1719")
	var far := Color("#263638") if salt else Color("#362b2d")
	canvas.draw_rect(Rect2(0,-52,960,704),dark)
	if salt:
		canvas.draw_texture_rect(SALT,Rect2(0,-73,960,181),false,Color("#4e6a71"))
		for j in range(7):
			var x := float(j*163-49)
			var span := 98.0+float((j*23)%74)
			var tip := 35.0+float((j*17)%47)
			var body := PackedVector2Array([Vector2(x,-52),Vector2(x+span,-52),Vector2(x+span-11,tip-16),Vector2(x+0.57*span,tip),Vector2(x+19,tip-17)])
			canvas.draw_colored_polygon(body,Color(0.10,0.18,0.20,0.51+float((j*5)%4)*0.07))
			canvas.draw_line(body[2],body[3],Color(0.48,0.63,0.66,0.18),2,true)
	else:
		# Use the illustrated upside-down village, cropped at the high bank.
		# Do not show first-floor water: the undercroft ends at the lower wall.
		var size := FloodedArt.WATER.get_size()
		canvas.draw_texture_rect_region(FloodedArt.WATER,Rect2(0,-52,960,158),Rect2(0,0,size.x,size.y*0.25),Color("#cdb4a1"))
		canvas.draw_rect(Rect2(0,-52,960,158),Color(0.19,0.105,0.10,0.22))
	for j in range(6):
		canvas.draw_rect(Rect2(0,46+float(j)*8.0,960,8),Color(dark.r,dark.g,dark.b,float(j)*0.098))
	for j in range(7):
		var y := 569.0+float(j)*12.0
		canvas.draw_rect(Rect2(0,y,960,12),dark.lerp(far,0.27-float(j)*0.035))

static func floor_surface(canvas: CanvasItem, depth: int) -> void:
	var salt := depth == 2
	canvas.draw_rect(WALKABLE.grow(6.0),Color("#121d20") if salt else Color("#191417"))
	var surface := SALT if salt else UNDER
	canvas.draw_texture_rect(surface,WALKABLE,false,Color("#d4dedb") if salt else Color("#e0cacc"))
	for j in range(6):
		var inset := float(j)*4.0
		canvas.draw_rect(WALKABLE.grow(-inset),Color(0.05,0.06,0.071,0.20-float(j)*0.02),false,4)
	var lamp := Vector2(684,167)
	for j in range(8):
		var glow := Color(0.66,0.84,0.81,0.018) if salt else Color(0.93,0.49,0.25,0.021)
		canvas.draw_circle(lamp,112.0-float(j)*11.0,glow)

static func rear(canvas: CanvasItem, depth: int) -> void:
	var salt := depth==2
	var face := Rect2(24,78,912,48)
	canvas.draw_texture_rect(SALT if salt else UNDER,face,false,tint(depth))
	canvas.draw_line(face.position,face.position+Vector2(face.size.x,0),tint(depth).darkened(0.20),3)
	canvas.draw_line(face.end-Vector2(face.size.x,0),face.end,Color("#202e31") if salt else Color("#261d20"),5)
	for x in [65,216,374,588,748,899]:
		canvas.draw_rect(Rect2(x-8,77,16,50),Color("#677c7b") if salt else Color("#423334"))
		canvas.draw_line(Vector2(x-6,80),Vector2(x-6,125),tint(depth).darkened(0.12),2)
		if not salt:
			canvas.draw_circle(Vector2(x+3,84),1.75,Color("#a38a77"))

static func rail(canvas: CanvasItem, depth: int, center: Vector2, width: float, thickness: float, angle: float) -> void:
	var salt := depth==2
	canvas.draw_set_transform(center,angle)
	var bed := Rect2(-width*0.5,-thickness*0.5,width,thickness)
	canvas.draw_texture_rect(SALT if salt else UNDER,bed,false,Color("#b2c2bd") if salt else Color("#d0a898"))
	canvas.draw_line(bed.position,bed.position+Vector2(width,0),tint(depth).darkened(0.34),2)
	canvas.draw_line(bed.end-Vector2(width,0),bed.end,Color("#27373a") if salt else Color("#261c1d"),5)
	canvas.draw_line(Vector2(0,bed.position.y+2),Vector2(0,bed.end.y-5),tint(depth).darkened(0.39),2)
	canvas.draw_set_transform(Vector2.ZERO)

static func threshold(canvas: CanvasItem, depth: int, center: Vector2, size: Vector2) -> void:
	canvas.draw_texture_rect(SALT if depth == 2 else UNDER,Rect2(center-size*0.5,size),false,tint(depth))
