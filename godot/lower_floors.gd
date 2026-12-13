extends RefCounted

const FloodedArt = preload("res://flooded_street.gd")
const FurnaceHall = preload("res://furnace_hall.gd")
const SALT: Texture2D = preload("res://assets/salt_floor.webp")
const UNDER: Texture2D = preload("res://assets/underfloor.webp")
const FOUNDATION: Texture2D = preload("res://assets/undercroft_foundation.webp")
const FOUNDATION_BOUNDS := Rect2(0,-52,960,160)
const BELL_BELFRY: Texture2D = preload("res://assets/salt_belfry.webp")
const BELL_BOUNDS := Rect2(0,-52,960,160)
const SALT_LEDGE := [Vector2(147,1),Vector2(351,18),Vector2(681,15),Vector2(808,0)]

const WALKABLE := Rect2(38,108,884,450)
const TAILRACES: Array[Rect2] = [Rect2(288,25,124,52),Rect2(606,23,164,54)]

static func tint(depth: int) -> Color:
	return Color("#afc3c0") if depth == 2 else Color("#c2a395")

static func sluice_bounds(depth: int) -> Array[Rect2]:
	if depth == 2: return TAILRACES
	return []

static func sluice_glints(time: float) -> Array[Vector4]:
	var result: Array[Vector4] = []
	for i in TAILRACES.size():
		var race := TAILRACES[i]
		for j in 9:
			var lane := float((j*5+3)%11)/11.0
			var phase := fposmod(time*(0.46+0.023*j)+float(j)*0.17+float(i)*0.38,1.0)
			var y := race.position.y+race.size.y*(0.37+phase*0.60)
			var x := race.position.x+race.size.x*(0.27+lane*0.39+0.022*sin(phase*TAU+j))
			var length := 4.0+float(j%4)*3.0+phase*5.0
			result.append(Vector4(x,y,x+length,y+1.0))
	return result

static func draw_sluices(canvas: CanvasItem, time: float) -> void:
	for race in TAILRACES:
		var x := race.position.x
		var y := race.position.y
		var w := race.size.x
		var bottom := race.end.y
		var arch := PackedVector2Array([
			Vector2(x,bottom),Vector2(x+2,y+26),Vector2(x+w*0.24,y+11),
			Vector2(x+w*0.45,y),Vector2(x+w*0.64,y+2),Vector2(x+w*0.85,y+13),
			Vector2(x+w-3,y+24),Vector2(x+w,bottom)
		])
		var uvs := PackedVector2Array()
		for pt in arch: uvs.append(Vector2((pt.x-x)/w,(pt.y-y)/race.size.y))
		canvas.draw_polygon(arch,PackedColorArray([Color("#5f7b7b")]),uvs,SALT)
		canvas.draw_colored_polygon(arch,Color(0.035,0.065,0.074,0.34))
		var inner := arch.duplicate()
		for i in inner.size():
			var pt := inner[i]
			pt.x = lerpf(pt.x,x+w*0.5,0.21)
			if i > 0 and i < inner.size()-1: pt.y += 8.0
			inner[i] = pt
		canvas.draw_colored_polygon(inner,Color("#091316"))
		for i in range(arch.size()-1):
			canvas.draw_line(arch[i],arch[i+1],Color(0.46,0.58,0.62,0.19),2.0,true)
		# Short mineral streaks cling to the stone rather than outlining a door.
		for j in 9:
			var left := j < 5
			var xx := x+(float(j%5)*4.0+6.0 if left else w-float(j%5)*5.0-8.0)
			var yy := bottom-1.0
			canvas.draw_line(Vector2(xx,yy),Vector2(xx+2,yy-8.0-float(j*11%19)),Color(0.60,0.70,0.68,0.14),1.0,true)
		var surface := PackedVector2Array([
			Vector2(x+w*0.26,y+25),Vector2(x+w*0.64,y+28),
			Vector2(x+w*0.81,bottom),Vector2(x+w*0.12,bottom)
		])
		canvas.draw_colored_polygon(surface,Color("#182e34"))
		canvas.draw_line(Vector2(x+w*0.25,y+29),Vector2(x+w*0.12,bottom-1.0),Color(0.32,0.54,0.55,0.26),2.0,true)
		for j in range(4):
			var px := x+w*(0.28+float(j)*0.15)
			canvas.draw_line(Vector2(px,y+20),Vector2(px+1.0,y+32.0),Color("#0d1719"),3.0,true)
		canvas.draw_line(Vector2(x+w*0.22,y+24),Vector2(x+w*0.78,y+25),Color("#334346"),2.0,true)
	var glints := sluice_glints(time)
	for i in glints.size():
		var line := glints[i]
		var phase := fposmod(time*(0.46+0.023*(i%9))+float(i%9)*0.17+floorf(float(i)/9.0)*0.38,1.0)
		var alpha := 0.12+0.28*sin(phase*PI)
		canvas.draw_line(Vector2(line.x,line.y),Vector2(line.z,line.w),Color(0.48,0.70,0.67,alpha),1.0,true)

static func bell_silt(strength: float) -> Array:
	var result: Array = []
	var power := clampf(strength,0.0,1.0)
	if power<=0.0: return result
	var fall := 1.0-power
	for i in SALT_LEDGE.size():
		for j in 6:
			var at: Vector2 = SALT_LEDGE[i]+Vector2((float(j*9)-22.0)*(0.65+0.5*fall),
				7.0+float((j*11)%15)+fall*(18.0+float((j*3)%12)))
			result.append({"p":at,"size":0.8+float(j%3)*0.43,"alpha":power*(0.21+float(j%4)*0.082)})
	return result

static func outside(canvas: CanvasItem, depth: int, time: float = 0.0, kiln_heat: float = -1.0, vista: Dictionary = {}) -> void:
	var salt := depth == 2
	var dark := Color("#0d191e") if salt else Color("#1b1719")
	var far := Color("#263638") if salt else Color("#362b2d")
	canvas.draw_rect(Rect2(0,-52,960,704),dark)
	var belfry := salt and not vista.is_empty()
	if belfry:
		canvas.draw_texture_rect(vista.texture,vista.bounds,false)
	elif salt:
		canvas.draw_texture_rect(SALT,Rect2(0,-73,960,181),false,Color("#4e6a71"))
		for j in range(7):
			var x := float(j*163-49)
			var span := 98.0+float((j*23)%74)
			var tip := 35.0+float((j*17)%47)
			var body := PackedVector2Array([Vector2(x,-52),Vector2(x+span,-52),Vector2(x+span-11,tip-16),Vector2(x+0.57*span,tip),Vector2(x+19,tip-17)])
			canvas.draw_colored_polygon(body,Color(0.10,0.18,0.20,0.51+float((j*5)%4)*0.07))
			canvas.draw_line(body[2],body[3],Color(0.48,0.63,0.66,0.18),2,true)
	elif depth==3 and kiln_heat>=0.0:
		FurnaceHall.draw(canvas,time,kiln_heat)
	elif depth==3 and not vista.is_empty():
		canvas.draw_texture_rect(vista.texture,vista.bounds,false)
	else:
		# Use the illustrated upside-down village, cropped at the high bank.
		# Do not show first-floor water: the undercroft ends at the lower wall.
		var size := FloodedArt.WATER.get_size()
		canvas.draw_texture_rect_region(FloodedArt.WATER,Rect2(0,-52,960,158),Rect2(0,0,size.x,size.y*0.25),Color("#cdb4a1"))
		canvas.draw_rect(Rect2(0,-52,960,158),Color(0.19,0.105,0.10,0.22))
	if kiln_heat<0.0:
		for j in range(6):
			canvas.draw_rect(Rect2(0,46+float(j)*8.0,960,8),Color(dark.r,dark.g,dark.b,float(j)*0.098))
	if belfry:
		for flake in bell_silt(float(vista.impact)):
			canvas.draw_circle(flake.p,float(flake.size),Color(0.76,0.80,0.73,float(flake.alpha)),true,-1.0,true)
	elif salt:
		draw_sluices(canvas,time)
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

static func rear(canvas: CanvasItem, depth: int, chamber: bool = false) -> void:
	var salt := depth==2
	var face := Rect2(24,101,912,25) if chamber else Rect2(24,78,912,48)
	canvas.draw_texture_rect(SALT if salt else UNDER,face,false,tint(depth))
	canvas.draw_line(face.position,face.position+Vector2(face.size.x,0),tint(depth).darkened(0.20),3)
	canvas.draw_line(face.end-Vector2(face.size.x,0),face.end,Color("#202e31") if salt else Color("#261d20"),5)
	for x in [65,216,374,588,748,899]:
		canvas.draw_rect(Rect2(x-8,face.position.y-1,16,face.size.y+2),Color("#677c7b") if salt else Color("#423334"))
		canvas.draw_line(Vector2(x-6,face.position.y+2),Vector2(x-6,125),tint(depth).darkened(0.12),2)
		if not salt:
			canvas.draw_circle(Vector2(x+3,face.position.y+6),1.75,Color("#a38a77"))

static func rail(canvas: CanvasItem, depth: int, center: Vector2, width: float, thickness: float, angle: float) -> void:
	var salt := depth==2
	preload("res://room_view.gd").pose(canvas,center,angle)
	var bed := Rect2(-width*0.5,-thickness*0.5,width,thickness)
	canvas.draw_texture_rect(SALT if salt else UNDER,bed,false,Color("#b2c2bd") if salt else Color("#d0a898"))
	canvas.draw_line(bed.position,bed.position+Vector2(width,0),tint(depth).darkened(0.34),2)
	canvas.draw_line(bed.end-Vector2(width,0),bed.end,Color("#27373a") if salt else Color("#261c1d"),5)
	canvas.draw_line(Vector2(0,bed.position.y+2),Vector2(0,bed.end.y-5),tint(depth).darkened(0.39),2)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)

static func threshold(canvas: CanvasItem, depth: int, center: Vector2, size: Vector2) -> void:
	canvas.draw_texture_rect(SALT if depth == 2 else UNDER,Rect2(center-size*0.5,size),false,tint(depth))

static func draw_gate(canvas: CanvasItem, gate: Dictionary) -> void:
	var salt: bool = gate.material=="salt_stone"
	var outward: Vector2 = gate.outward
	var north := outward == Vector2.UP
	var lip: Vector2 = gate.lip
	var breadth := float(gate.span)*0.5
	var depth := (50.0 if salt else 45.0) if north else 27.0
	var end_width := breadth+12.0
	var shadow := Color("#202d30") if salt else Color("#251b1a")
	var stone := Color("#8f9c93") if salt else Color("#85624d")
	var edge := Color("#bdc7ba") if salt else Color("#b79572")
	var old_iron := Color("#6d7774") if salt else Color("#848075")
	var seam := Color("#182429") if salt else Color("#1f1617")
	var material := SALT if salt else UNDER
	preload("res://room_view.gd").pose(canvas,lip,outward.angle()-PI*0.5)
	var frame := PackedVector2Array([
		Vector2(-end_width,-10),Vector2(end_width,-10),
		Vector2(end_width,depth*(0.62 if salt else 1.0)),
		Vector2(end_width*0.83,depth*0.88) if salt else Vector2(end_width*0.84,depth),
		Vector2(end_width*0.54,depth),Vector2(-end_width*0.54,depth),
		Vector2(-end_width*0.83,depth*0.88) if salt else Vector2(-end_width*0.84,depth),
		Vector2(-end_width,depth*(0.62 if salt else 1.0))])
	var uvs := PackedVector2Array()
	for pt in frame:
		uvs.append(Vector2((pt.x+end_width)/(end_width*2.0),(pt.y+10.0)/(depth+10.0)))
	canvas.draw_polygon(frame,PackedColorArray([stone.lightened(0.46)]),uvs,material)
	canvas.draw_colored_polygon(frame,Color(stone,0.46))
	var outline := frame.duplicate()
	outline.append(frame[0])
	canvas.draw_polyline(outline,shadow,2.2,true)
	var throat := PackedVector2Array([
		Vector2(-breadth,-9),Vector2(breadth,-9),Vector2(breadth,depth*0.52),
		Vector2(breadth*(0.76 if salt else 1.0),depth-8.0),
		Vector2(-breadth*(0.76 if salt else 1.0),depth-8.0),Vector2(-breadth,depth*0.52)])
	canvas.draw_colored_polygon(throat,seam)
	var paving := stone.darkened(0.35 if gate.barred else 0.12)
	var neck := breadth*(0.63 if salt else 0.82)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-breadth,-8),Vector2(breadth,-8),
		Vector2(neck,depth-9.0),Vector2(-neck,depth-9.0)]),paving)
	for i in 4:
		var y := -7.0+float(i)*(depth-4.0)/4.0
		var span := lerpf(breadth,neck,float(i)/4.0)
		canvas.draw_line(Vector2(-span+1,y),Vector2(span-1,y),seam,1.2,true)
		canvas.draw_line(Vector2(-span+2,y+1.2),Vector2(span-2,y+1.2),Color(edge,0.65),0.95,true)
		var x := (0.25 if i%2==0 else -0.24)*span
		canvas.draw_line(Vector2(x,y+2),Vector2(x-2,y+(depth-4.0)/4.0),Color(seam,0.65),0.9,true)
	for side in [-1.0,1.0]:
		var x := breadth*float(side)
		canvas.draw_line(Vector2(x,-9),Vector2(x,depth*0.56),edge,1.5,true)
		if salt:
			canvas.draw_line(Vector2(x,depth*0.38),Vector2(x+float(side)*10.0,depth*0.55),shadow,1.4,true)
			canvas.draw_line(Vector2(x*0.86,depth-6.0),Vector2(x*0.89,depth-1.0),shadow,1.5,true)
		else:
			var anchor := Vector2(x+float(side)*5.0,depth-9.0)
			canvas.draw_circle(anchor,3.2,shadow,true,-1,true)
			canvas.draw_circle(anchor+Vector2(-0.55,-0.55),1.3,edge,true,-1,true)
	if gate.barred:
		var cross := maxf(13.0,depth*0.52)
		canvas.draw_colored_polygon(throat,Color(seam,0.61))
		for i in 9:
			var x := lerpf(-breadth+7,breadth-7,float(i)/8.0)
			canvas.draw_line(Vector2(x,0),Vector2(x*0.88,depth-10.0),shadow,4.5,true)
			canvas.draw_line(Vector2(x-1,1),Vector2(x*0.88-1,depth-10.0),old_iron,1.05,true)
		canvas.draw_line(Vector2(-breadth,cross),Vector2(breadth,cross),shadow,8.0,true)
		canvas.draw_line(Vector2(-breadth,cross-2),Vector2(breadth,cross-2),old_iron,1.5,true)
		if gate.has_lock:
			var clasp := Color("#e5bc79") if gate.key_ready else Color("#a4a597")
			canvas.draw_arc(Vector2(0,cross-3),4.1,PI,TAU,13,clasp,1.7,true)
			canvas.draw_rect(Rect2(-6,cross-3,12,9),clasp)
			canvas.draw_circle(Vector2(0,cross+1),1.55,shadow,true,-1,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
