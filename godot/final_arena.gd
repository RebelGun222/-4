extends RefCounted

const SALT := preload("res://assets/salt_hall.webp")
const FLOOR := Rect2(38,108,884,450)

static func world_rect(span: Dictionary) -> Rect2:
	return Rect2(float(span.x),float(span.y),float(span.w),float(span.h))

static func salt_underfoot(lanes: Array, player: Vector2) -> bool:
	return lanes.any(func(lane): return world_rect(lane).has_point(player))

# Rust V::bound defines the playable edge, smaller than the painted floor.
const WALK_MIN := Vector2(54.0,124.0)
const WALK_MAX := Vector2(906.0,546.0)
const EXIT_INSET := 9.0

static func escape_target(strike: Variant, player: Vector2) -> Variant:
	if strike == null or bool(strike.active): return null
	var zones: Array[Rect2] = []
	var threatened := false
	for span in strike.segments:
		var zone := world_rect(span)
		zones.append(zone)
		threatened = zone.has_point(player) or threatened
	if not threatened: return null
	# All active bands are axis-aligned, disjoint, and carved by the salt lanes.
	# Project to each near edge, allowing a margin and testing the entire union.
	var closest: Variant = null
	var distance := INF
	for zone in zones:
		var box := zone.grow(EXIT_INSET)
		var edges := [Vector2(player.x,box.position.y),Vector2(box.position.x,player.y),
			Vector2(box.end.x,player.y),Vector2(player.x,box.end.y)]
		for point: Vector2 in edges:
			var gap := player.distance_squared_to(point)
			if gap>=distance or point!=point.clamp(WALK_MIN,WALK_MAX): continue
			if zones.any(func(rect): return rect.grow(EXIT_INSET-1.0).has_point(point)): continue
			distance=gap
			closest=point
	return closest

static func draw_escape_cue(canvas: CanvasItem, player: Vector2, target: Vector2) -> void:
	var direction := player.direction_to(target)
	var across := direction.orthogonal()
	var center := player+direction*clampf(player.distance_to(target)+10.0,42.0,58.0)
	center=center.clamp(FLOOR.position+Vector2(12,12),FLOOR.end-Vector2(12,12))
	for stride: float in [-8.0,4.0]:
		var tip := center+direction*stride
		var tail := tip-direction*8.0
		var chevron := PackedVector2Array([tail+across*7.0,tip,tail-across*7.0])
		canvas.draw_polyline(chevron,Color("#172426"),6.0,true)
		canvas.draw_polyline(chevron,Color("#e1e8cd"),2.8,true)

static func shelter_strength(strike: Variant) -> float:
	if strike == null: return 0.0
	var life := clampf(float(strike.remaining)/maxf(float(strike.duration),0.001),0.0,1.0)
	var base := 0.58*life if strike.active else lerpf(0.37,0.77,1.0-life)
	return minf(1.0,base+0.15) if strike.get("forked",false) else base

static func draw_lanes(canvas: CanvasItem, lanes: Array, strike: Variant = null) -> void:
	if lanes.is_empty(): return
	canvas.draw_rect(Rect2(19,38,922,549),Color(0.06,0.10,0.11,0.13))
	var shelter := shelter_strength(strike)
	for span in lanes:
		var r := world_rect(span)
		var vertical := r.size.y>r.size.x
		var cross := Vector2.RIGHT if vertical else Vector2.DOWN
		var forward := Vector2.DOWN if vertical else Vector2.RIGHT
		canvas.draw_rect(r.grow(2.0).intersection(FLOOR),Color("#202228"))
		canvas.draw_texture_rect_region(SALT,r,Rect2(r.position*1.72,r.size*1.72),Color("#d3f5ff"))
		if shelter > 0.0:
			canvas.draw_rect(r,Color(0.36,0.91,0.83,shelter*0.23))
			canvas.draw_rect(r.grow(-1.0),Color(0.81,0.91,0.84,shelter*0.60),false,2.0)
		canvas.draw_rect(r,Color(0.58,0.91,0.87,0.62),false,1.0)
		var length := r.size.y if vertical else r.size.x
		var width := r.size.x if vertical else r.size.y
		var along := r.get_center()-forward*length*0.5
		for j in range(1,int(length/11.0)):
			var offset := (float((j*37)%73)/73.0-0.5)*width*0.77
			var at := along+forward*(float(j)*11.0+float((j*19)%7))+cross*offset
			var brightness := 0.17+float((j*31)%17)/95.0+shelter*0.22
			canvas.draw_line(at,at+forward*float(2+(j*13)%6)+cross*1.5,Color(0.80,0.91,0.85,brightness),1.15,true)
			if j%3==0:
				canvas.draw_circle(at+cross*3.6,1.2,Color(0.89,0.97,0.89,brightness))

static func draw_strike(canvas: CanvasItem, strike: Dictionary) -> void:
	var active := bool(strike.active)
	var life := clampf(float(strike.remaining)/float(strike.duration),0.0,1.0)
	var vertical := bool(strike.vertical)
	var forked := bool(strike.get("forked",false))
	for span in strike.segments:
		var r := world_rect(span)
		var band := Rect2(r.position,r.size)
		canvas.draw_rect(band,Color(0.54,0.16,0.10,0.10+0.33*life) if active else Color(0.49,0.12,0.09,0.34-0.17*life))
		canvas.draw_rect(band,Color(0.86,0.37,0.22,0.44+0.44*life) if active else Color(0.92,0.37,0.21,0.91-0.34*life),false,2.0)
		var depth := r.size.y if vertical else r.size.x
		var axis := Vector2.DOWN if vertical else Vector2.RIGHT
		var cross := Vector2.RIGHT if vertical else Vector2.DOWN
		var origin := r.get_center()-axis*(depth*0.5-2.0)
		if forked and not active:
			for k in range(1,int(depth/30.0)):
				var detail := origin+axis*(float(k)*30.0)
				canvas.draw_line(detail+cross*13.0,detail+axis*6.0+cross*8.0,Color(0.98,0.57,0.31,0.42),1.5,true)
				canvas.draw_line(detail-cross*13.0,detail+axis*6.0-cross*8.0,Color(0.98,0.57,0.31,0.42),1.5,true)
		var points := PackedVector2Array([origin])
		for i in range(1,12):
			var p := origin+axis*((depth-4.0)*float(i)/12.0)
			p+=cross*(sin(float(i)*6.1+band.position.x)*11.0)
			points.append(p)
			if active and i%3==1:
				canvas.draw_line(p,p+axis*7.0+cross*(20.0 if i%2==0 else -20.0),Color(1,0.48,0.21,life*0.77),2.0,true)
		points.append(origin+axis*(depth-4.0))
		canvas.draw_polyline(points,Color(0.12,0.025,0.027,0.90),9.0 if active else 5.0,true)
		canvas.draw_polyline(points,Color(1,0.58,0.29,0.6+0.4*life) if active else Color(0.90,0.28,0.16,0.60),3.0 if active else 1.4,true)
