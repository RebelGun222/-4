extends RefCounted
## The flues and light are beyond the northern wall, never hazards.
const PANORAMA: Texture2D = preload("res://assets/furnace_hall.webp")
const BOUNDS := Rect2(0,-52,960,160)
const COOLING_SECONDS := 0.85

static func draw(canvas: CanvasItem, time: float, heat: float) -> void:
	var tint := Color("#58696d").lerp(Color.WHITE,heat)
	canvas.draw_texture_rect(PANORAMA,BOUNDS,false,tint)
	# Keep the bright sparks low in the flue shaft and behind the rail.
	for i in 10:
		var age := fposmod(time*(0.31+0.05*float(i%4))+float(i)*0.19,1.0)
		var x := 483.0+float(i*41%137-67)+8.0*sin(age*TAU+i)
		var y := 101.0-age*41.0
		var alpha := 0.52*sin(age*PI)*heat
		canvas.draw_circle(Vector2(x,y),0.7+float(i%3)*0.28,Color(0.97,0.58,0.28,alpha))
