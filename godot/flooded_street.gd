extends RefCounted

const WATER: Texture2D = preload("res://assets/flooded_water.webp")
const DECK: Texture2D = preload("res://assets/flooded_deck.webp")
const FORGE: Texture2D = preload("res://assets/flooded_forge.webp")
const TITLE: Texture2D = preload("res://assets/flooded_title.webp")
const DECK_RECT := Rect2(38,108,884,450)

static func behind_deck(canvas: CanvasItem, clock: float) -> void:
	# Shoreline and village are beyond the collision borders. No FX inside danger lanes.
	canvas.draw_texture_rect(WATER,Rect2(0,-52,960,704),false)
	for j in range(12):
		var x := 59.0+float((j*193)%820)
		var y := 591.0+float((j*31)%60)
		var flow := sin(clock*1.1+float(j)*2.1)
		var width := float(11+((j*7)%27))
		var ink := Color(0.39,0.68,0.69,0.11+0.07*flow)
		if x > 620.0 and x < 770.0:
			ink = Color(0.91,0.50,0.20,0.14+0.08*flow)
		canvas.draw_line(Vector2(x+flow*7.0,y),Vector2(x+width+flow*7.0,y),ink,1.0,true)
	for j in range(8):
		var alpha := 0.045+float(j)*0.019
		canvas.draw_rect(Rect2(0,572+j*10,960,10),Color(0.026,0.073,0.092,alpha))

static func deck(canvas: CanvasItem, finish: Color) -> void:
	canvas.draw_rect(Rect2(30,111,900,453),Color("#101c21"))
	canvas.draw_texture_rect(DECK,DECK_RECT,false,finish)
	for j in range(5):
		var inset := float(j)*4.0
		var edge := DECK_RECT.grow(-inset)
		canvas.draw_rect(edge,Color(0.025,0.07,0.084,0.19-float(j)*0.027),false,4)
	# Cool windowlight and a restrained off-centre reflection, all below actors.
	var lamp := Vector2(684,174)
	for j in range(7):
		canvas.draw_circle(lamp,106.0-float(j)*12.0,Color(0.87,0.48,0.21,0.018+float(j)*0.003))

static func rail(canvas: CanvasItem, center: Vector2, width: float, thickness: float, angle: float) -> void:
	canvas.draw_set_transform(center,angle)
	var bed := Rect2(-width*0.5,-thickness*0.5,width,thickness)
	canvas.draw_rect(bed,Color("#26383c"))
	canvas.draw_line(bed.position,bed.position+Vector2(width,0),Color("#566869"),2)
	canvas.draw_line(bed.end-Vector2(width,0),bed.end,Color("#111d21"),5)
	canvas.draw_rect(Rect2(-4,bed.position.y+2,8,thickness-6),Color("#1a292c"))
	canvas.draw_circle(Vector2(0,bed.position.y+6),1.5,Color("#85908a"))
	canvas.draw_set_transform(Vector2.ZERO)

static func rear(canvas: CanvasItem) -> void:
	canvas.draw_texture_rect(DECK,Rect2(24,79,912,48),false,Color("#839ca1"))
	canvas.draw_line(Vector2(24,80),Vector2(936,80),Color("#657f80"),3)
	canvas.draw_line(Vector2(24,125),Vector2(936,125),Color("#17282e"),4)
	for x in [45,221,411,549,739,915]:
		canvas.draw_rect(Rect2(x-8,76,16,53),Color("#223237"))
		canvas.draw_line(Vector2(x-5,79),Vector2(x-5,125),Color("#526267"),2)
		canvas.draw_circle(Vector2(x+2,86),2,Color("#9da296"))

static func forge_bench(canvas: CanvasItem, feet: Vector2, clock: float) -> void:
	var size := Vector2(280,93)
	var corner := feet-Vector2(size.x*0.5,size.y)
	var coals := corner+Vector2(83,46)
	for j in range(7):
		canvas.draw_circle(coals+Vector2(0,39),86.0-float(j)*10.0,Color(0.91,0.42,0.13,0.023+float(j)*0.004))
	canvas.draw_texture_rect(FORGE,Rect2(corner,size),false)
	for j in range(5):
		var life := fposmod(clock*0.62+float(j)*0.21,1.0)
		var drift := Vector2(sin(life*7.0+float(j))*8.0,-life*25.0)
		canvas.draw_circle(coals+drift,1.25,Color(1.0,0.60,0.24,sin(life*PI)*0.63))

static func title_backdrop(canvas: CanvasItem) -> void:
	# Cover without distorting the source or painting UI into the image.
	var size := TITLE.get_size()
	var factor := maxf(960.0/size.x,704.0/size.y)
	var scaled := size*factor
	canvas.draw_texture_rect(TITLE,Rect2(Vector2(960.0-scaled.x,-8.0),scaled),false)
	for j in range(24):
		var alpha := 0.93*pow(1.0-float(j)/24.0,1.22)
		canvas.draw_rect(Rect2(float(j)*23.0,0,23,704),Color(0.022,0.058,0.073,alpha))
	canvas.draw_rect(Rect2(0,560,960,144),Color(0.015,0.047,0.06,0.61))
