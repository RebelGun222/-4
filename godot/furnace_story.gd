extends RefCounted
# An environmental clue on the floor, not a hitbox and not another interaction.
const TRACES := {
	2:Vector2(619,393),
	3:Vector2(574,400),
}
const NOTES := {
	2:"Вмятины от железных лап. От камня всё ещё тянет жаром.",
	3:"Белая соль остановила трещину. Жар дальше не прошёл.",
}
const REACH := 98.0

static func anchor(snapshot: Dictionary) -> Variant:
	if snapshot.get("mode") != "run" or int(snapshot.get("room",-1)) != 0:
		return null
	return TRACES.get(int(snapshot.get("floor",0)))

static func note(snapshot: Dictionary) -> String:
	var at = anchor(snapshot)
	if at == null or not snapshot.map[0].cleared or not snapshot.enemies.is_empty():
		return ""
	var p := Vector2(float(snapshot.player.x),float(snapshot.player.y))
	return NOTES[int(snapshot.floor)] if p.distance_to(at) <= REACH else ""

static func draw_trace(canvas: CanvasItem, floor: int, at: Vector2, readable: bool) -> void:
	if floor == 2:
		_draw_print(canvas,at+Vector2(-19,10),-0.23)
		_draw_print(canvas,at+Vector2(18,-14),0.25)
		for chip in [Vector2(-39,13),Vector2(-4,28),Vector2(13,-36),Vector2(33,5),Vector2(47,-11)]:
			var p: Vector2 = at+chip
			canvas.draw_line(p,p+Vector2(5,-2),Color("#a08c71"),1.5,true)
	else:
		var veins := PackedVector2Array([Vector2(-68,35),Vector2(-47,16),Vector2(-28,15),Vector2(-20,1),Vector2(-7,-4),Vector2(-1,-19)])
		for i in veins.size(): veins[i] += at
		canvas.draw_polyline(veins,Color("#100f13"),5.0,true)
		canvas.draw_polyline(veins,Color("#776455"),1.0,true)
		canvas.draw_line(at+Vector2(-20,1),at+Vector2(-37,-11),Color("#211d22"),3.0,true)
		canvas.draw_line(at+Vector2(-29,15),at+Vector2(-14,28),Color("#211d22"),2.0,true)
		var salt := PackedVector2Array([at+Vector2(-7,-51),at+Vector2(15,-41),at+Vector2(7,-6),at+Vector2(27,15),at+Vector2(14,52),at+Vector2(3,46),at+Vector2(10,18),at+Vector2(-7,1),at+Vector2(-3,-28)])
		canvas.draw_colored_polygon(salt,Color(0.58,0.54,0.48,0.73))
		var spine := PackedVector2Array([Vector2(4,-47),Vector2(4,-27),Vector2(1,-8),Vector2(15,15),Vector2(10,45)])
		for i in range(102):
			var segment := i%4
			var along := float((i*23)%107)/106.0
			var seam := spine[segment].lerp(spine[segment+1],along)
			var grain := Vector2(float((i*19)%31-15),float((i*7)%9-4))
			var tint := Color("#dacba5") if i%5==0 else (Color("#bab399") if i%3==0 else Color("#928671"))
			canvas.draw_circle(at+seam+grain,0.55+0.30*float(i%4),tint)
	if readable:
		# Small brass eyelet; unlike attack marks it never pulses or uses red.
		var p := at+Vector2(0,-57)
		canvas.draw_circle(p,8.0,Color("#24272a"))
		canvas.draw_arc(p,7.0,0.0,TAU,16,Color("#d4bc85"),1.25,true)
		canvas.draw_circle(p,2.0,Color("#e8cf98"))

static func _draw_print(canvas: CanvasItem, center: Vector2, tilt: float) -> void:
	var edge := PackedVector2Array([
		Vector2(-15,-11),Vector2(-10,-16),Vector2(10,-16),Vector2(16,-10),
		Vector2(13,10),Vector2(7,14),Vector2(-9,13),Vector2(-15,7),
	])
	for i in edge.size(): edge[i] = center+edge[i].rotated(tilt)
	canvas.draw_colored_polygon(edge,Color("#29262a"))
	canvas.draw_polyline(PackedVector2Array([edge[5],edge[6],edge[7],edge[0]]),Color("#9f8b71"),1.6,true)
	canvas.draw_polyline(PackedVector2Array([edge[1],edge[2],edge[3],edge[4]]),Color("#5d4e42"),2.0,true)
	for i in range(3):
		var tooth := Vector2(-8.0+8.0*float(i),-5.0)
		canvas.draw_line(center+tooth.rotated(tilt),center+(tooth+Vector2(1,12)).rotated(tilt),Color("#726351"),1.6,true)
