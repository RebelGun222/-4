extends RefCounted
# The playable floor and damage circle use the same coordinates. Draw
# the mechanical cap smaller than the circle so its edge stays visible.
const SIDES := [Vector2(-18,-10),Vector2(-10,-17),Vector2(11,-17),Vector2(19,-10),Vector2(19,10),Vector2(10,17),Vector2(-11,17),Vector2(-18,10)]
const MATERIAL := [Color("#5f5142"),Color("#777c77"),Color("#564945")]
const EDGE := [Color("#958070"),Color("#a5a096"),Color("#8b6b60")]
const BOLTS := [Vector2(-13,-9),Vector2(14,-9),Vector2(-13,9),Vector2(14,9)]
const TEETH := [Vector2(-8,-3),Vector2(8,-3),Vector2(-8,8),Vector2(8,8)]

static func draw(canvas: CanvasItem, center: Vector2, floor: int, signal_state: Dictionary, is_vent := false) -> void:
	var phase: String = signal_state.phase
	var radius := float(signal_state.radius)
	var progress := clampf(float(signal_state.progress),0.0,1.0)
	var warning := phase == "warning"
	var active := phase == "active"
	var mat_index := clampi(floor-1,0,2)
	var dark := Color("#182021")
	var edge: Color = EDGE[mat_index]
	var amber := Color("#edb86d")
	var hot := Color("#ed8055")
	if warning or active:
		canvas.draw_circle(center,radius,Color(0.79,0.32,0.17,0.14) if active else Color(0.98,0.66,0.28,0.075),true,-1.0,true)
		canvas.draw_arc(center,radius,0.0,TAU,48,hot if active else Color(amber,0.55),1.75,true)
		if warning:
			canvas.draw_arc(center,radius,-PI/2.0,-PI/2.0+maxf(progress,0.015)*TAU,42,amber,2.5,true)
		var tick_color := hot if active else amber
		for direction in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
			canvas.draw_line(center+direction*(radius-4.0),center+direction*radius,tick_color,2.0,true)
	var cap := PackedVector2Array()
	var line := PackedVector2Array()
	for offset in SIDES:
		cap.append(center+offset)
		line.append(center+offset)
	line.append(cap[0])
	canvas.draw_circle(center+Vector2(0,2),22.0,Color(0.05,0.07,0.08,0.57),true,-1.0,true)
	canvas.draw_colored_polygon(cap,MATERIAL[mat_index])
	canvas.draw_polyline(line,edge,1.2,true)
	for bolt in BOLTS:
		canvas.draw_circle(center+bolt,2.4,dark,true,-1.0,true)
		canvas.draw_circle(center+bolt-Vector2(0.4,0.4),0.85,edge,true,-1.0,true)
	if is_vent: return
	for tooth in TEETH:
		var root: Vector2 = center+tooth
		canvas.draw_line(root-Vector2(3,0),root+Vector2(3,0),dark,2.3,true)
		if active:
			var tip := root+Vector2(1,-13.0)
			canvas.draw_colored_polygon(PackedVector2Array([root+Vector2(-4,1),tip,root+Vector2(4,1)]),Color("#bb977e"))
			canvas.draw_line(root+Vector2(-4,1),tip,Color("#edd3ac"),1.1,true)
		elif warning:
			canvas.draw_line(root-Vector2(2,0),root+Vector2(2,0),Color(amber,0.4+progress*0.52),1.4,true)


static func draw_ash_vent(canvas: CanvasItem, center: Vector2, signal_state: Dictionary) -> void:
	draw(canvas,center,3,signal_state,true)
	var phase := str(signal_state.phase)
	# The hot disc above is authoritative; the grille and steam stay within it.
	var p := clampf(float(signal_state.progress),0.0,1.0)
	var accent := Color("#817471")
	if phase=="warning": accent=Color("#dfad7e")
	if phase=="active": accent=Color("#efb381")
	for x in [-8.0,0.0,8.0]:
		canvas.draw_line(center+Vector2(x,-8),center+Vector2(x+2,8),Color("#211817"),3.8,true)
		canvas.draw_line(center+Vector2(x-1,-7),center+Vector2(x+1,7),accent,1.05,true)
	if phase=="active":
		for i in 5:
			var rise := fposmod(p*1.4+float(i)*0.21,1.0)
			var at := center+Vector2(float(i-2)*4.0+(rise-0.5)*7.0,-4.0-rise*23.0)
			canvas.draw_circle(at,3.6+rise*1.9,Color(0.84,0.67,0.54,0.58*(1.0-rise)),true,-1.0,true)
