extends RefCounted
# A small iron bowl and a low glow, distinct from the red warnings in combat.

static func label(offer: Dictionary) -> String:
	if not offer.near: return "Жаровня"
	return "F / G · Жаровня" if offer.brew_available else "F · Жаровня"

static func caption(offer: Dictionary) -> String:
	match str(offer.status):
		"waiting":
			var prefix := "Двери закроются, выйдут двое. F · %d осколков" % int(offer.reward)
			return prefix+("   G · %d осколка и отвар" % int(offer.brew_shards) if offer.brew_available else "   Фляга полна")
		"fighting":
			var prize := "%d осколка и отвар" % int(offer.reward) if offer.brew_prize else "%d осколков" % int(offer.reward)
			return "Жаровня горит. Одолей обоих, чтобы открыть двери. Награда: "+prize+"."
		_: return "Жаровня погасла. Испытание завершено."

static func draw_bowl(canvas: CanvasItem, feet: Vector2, status: String, t: float) -> void:
	var hot := status == "fighting"
	var live := status != "done"
	var rim := feet-Vector2(0,30)
	var glow := Color(0.95,0.47,0.20,0.048 if hot else 0.013)
	if live:
		for i in range(6):
			canvas.draw_circle(rim,58.0-float(i)*8.0,glow)
	var shadow := PackedVector2Array()
	for i in range(20):
		var theta := TAU*i/20.0
		shadow.append(feet+Vector2(cos(theta)*36.0,sin(theta)*9.0))
	canvas.draw_colored_polygon(shadow,Color(0.025,0.023,0.032,0.65))
	var foot_tint := Color("#423f3e")
	for sign_value in [-1.0,1.0]:
		var side := float(sign_value)
		var base := feet+Vector2(side*23,0)
		canvas.draw_line(base,feet+Vector2(side*13,-21),Color("#171a1c"),6.5,true)
		canvas.draw_line(base-Vector2(side,1),feet+Vector2(side*13,-21),foot_tint,2.5,true)
		canvas.draw_line(base-Vector2(side*4,0),base+Vector2(side*6,0),Color("#65584c"),2.0,true)
	var bowl := PackedVector2Array([
		rim+Vector2(-29,0),rim+Vector2(29,0),rim+Vector2(21,14),
		rim+Vector2(10,19),rim+Vector2(-11,19),rim+Vector2(-22,13),
	])
	canvas.draw_colored_polygon(bowl,Color("#373639"))
	canvas.draw_polyline(PackedVector2Array([bowl[1],bowl[2],bowl[3],bowl[4],bowl[5]]),Color("#67584f"),2.0,true)
	var opening := PackedVector2Array()
	for i in range(24):
		var theta := TAU*i/24.0
		opening.append(rim+Vector2(cos(theta)*29.0,sin(theta)*8.0))
	canvas.draw_colored_polygon(opening,Color("#211e22"))
	opening.append(opening[0])
	canvas.draw_polyline(opening,Color("#827361") if live else Color("#5d5a55"),2.0,true)
	for i in range(12):
		var center := rim+Vector2(float(i*17%44-22),float(i*11%9-4))
		var color := Color("#dd7f43") if hot and i%3==0 else Color("#6e4b3d") if live else Color("#443e40")
		canvas.draw_circle(center,1.9+0.35*float(i%3),color)
	for i in range(8 if hot else 0):
		var phase := fposmod(t*(0.79+0.06*float(i))+0.14*float(i),1.0)
		var spark := rim+Vector2(float(i*17%33-16)+5.0*sin(phase*4.0+i),-phase*28.0)
		canvas.draw_circle(spark,1.2,Color(0.95,0.65,0.29,(1.0-phase)*0.75))
