extends RefCounted

const WATER: Texture2D = preload("res://assets/flooded_water.webp")
const DETOUR: Texture2D = preload("res://assets/detour_landmarks.webp")
const DETOUR_FRAME := Rect2(0,-52,960,160)
const DETOUR_CELL := Vector2(1152,192)
const WATCHTOWER: Texture2D = preload("res://assets/drowned_watchtower.webp")
const WATCHTOWER_FRAME := Rect2(0,-52,960,160)
const JUNCTION: Texture2D = preload("res://assets/flooded_junction.webp")
const SLUICE: Texture2D = preload("res://assets/sluice_gate.webp")
const SLUICE_BOUNDS := Rect2(0,-30,960,138)
const DECK: Texture2D = preload("res://assets/flooded_deck.webp")
const FORGE_OAK: Texture2D = preload("res://assets/forge_oak_deck.webp")
const SALT_STORE: Texture2D = preload("res://assets/salt_store_deck.webp")
const SALT_DECK: Texture2D = preload("res://assets/detour_salt_deck.webp")
const WET_DECK: Texture2D = preload("res://assets/detour_wet_deck.webp")
const FORGE: Texture2D = preload("res://assets/flooded_forge.webp")
const TITLE: Texture2D = preload("res://assets/flooded_title.webp")
const FERRY_PUNT: Texture2D = preload("res://assets/ferryman_punt.webp")
const PUNT_HULL := Rect2(700,581,228,56)
const PUNT_TIE := Vector2(764,559)
const DECK_RECT := Rect2(38,108,884,450)
const BENCH_SIZE := Vector2(280,93)
const COAL_OFFSET := Vector2(83,46)

static var watchhouse_glow: GradientTexture2D

static func watchhouse_light_profile() -> GradientTexture2D:
	if watchhouse_glow==null:
		var gradient := Gradient.new()
		gradient.offsets=PackedFloat32Array([0.0,0.24,0.51,0.76,1.0])
		gradient.colors=PackedColorArray([Color(1.0,0.68,0.33,0.66),Color(0.99,0.56,0.25,0.41),
			Color(0.91,0.43,0.16,0.18),Color(0.76,0.28,0.10,0.045),Color(0.65,0.25,0.09,0.0)])
		watchhouse_glow=GradientTexture2D.new()
		watchhouse_glow.width=128
		watchhouse_glow.height=128
		watchhouse_glow.fill=GradientTexture2D.FILL_RADIAL
		watchhouse_glow.fill_from=Vector2(0.5,0.5)
		watchhouse_glow.fill_to=Vector2(1.0,0.5)
		watchhouse_glow.gradient=gradient
	return watchhouse_glow

static func draw_watchhouse_light(canvas: CanvasItem, view: Dictionary) -> void:
	canvas.draw_rect(Rect2(24,38,912,550),Color(0.018,0.047,0.071,0.18))
	canvas.draw_texture_rect(watchhouse_light_profile(),view.pool,false,Color(1,1,1,float(view.pulse)))

static func behind_deck(canvas: CanvasItem, clock: float, vista: Texture2D = WATER) -> void:
	# Shoreline and village are beyond the collision borders. No FX inside danger lanes.
	canvas.draw_texture_rect(WATER,Rect2(0,-52,960,704),false)
	if vista == WATCHTOWER:
		# End at the north rail: building and water are never traversable.
		canvas.draw_texture_rect(vista,WATCHTOWER_FRAME,false)
	elif vista == JUNCTION:
		# The entire projection is above the solid north rail. Nothing moves on the deck.
		canvas.draw_texture_rect_region(vista,Rect2(0,-52,960,132),Rect2(0,390,1536,263))
		for j in range(9):
			var y := -10.0+float(j)*7.5
			var x := 573.0+sin(clock*1.2+float(j))*3.5+float((j*17)%32)
			var alpha := (0.40+0.36*sin(clock*2.2+float(j)))*0.26
			canvas.draw_line(Vector2(x,y),Vector2(x+3.0+float(j%4)*2.0,y+3.0),Color(0.47,0.74,0.79,alpha),1.0,true)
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

static func mooring() -> Dictionary:
	return {"hull": PUNT_HULL, "tie": PUNT_TIE, "art": FERRY_PUNT}

static func draw_mooring(canvas: CanvasItem, boat: Dictionary, clock: float) -> void:
	if boat.is_empty(): return
	var rock := Vector2(sin(clock*1.12)*1.6,sin(clock*1.46+0.4)*1.2)
	var hull: Rect2 = boat.hull
	hull.position += rock
	var end := hull.position+Vector2(43,9)
	var tie: Vector2 = boat.tie
	var slack := (tie+end)*0.5+Vector2(-3,4)
	var art: Texture2D = boat.art
	# A narrow mirrored silhouette and ripples stay below the walkable rail.
	canvas.draw_texture_rect(art,Rect2(hull.position+Vector2(2,46),Vector2(hull.size.x,-19)),
			false,Color(0.28,0.47,0.52,0.26))
	for i in 6:
		var x := hull.position.x+15.0+float(i)*31.0+sin(clock*1.7+i)*3.0
		var y := hull.end.y+float((i*5)%11)-3.0
		var alpha := 0.17+0.08*sin(clock*2.0+i)
		canvas.draw_line(Vector2(x,y),Vector2(x+17.0+float(i%3)*5.0,y),Color(0.46,0.70,0.71,alpha),1.0,true)
	canvas.draw_polyline(PackedVector2Array([tie,slack,end]),Color("#142128"),3.5,true)
	canvas.draw_polyline(PackedVector2Array([tie,slack,end]),Color("#777667"),1.2,true)
	canvas.draw_texture_rect(art,hull,false,Color(0.88,0.95,0.98,0.98))

static func sluice_region(canvas: CanvasItem, at: Rect2, source: Rect2, tint: Color = Color.WHITE) -> void:
	var ratio := SLUICE.get_size()/SLUICE_BOUNDS.size
	canvas.draw_texture_rect_region(SLUICE,at,Rect2((source.position-SLUICE_BOUNDS.position)*ratio,source.size*ratio),tint)

static func draw_sluice_vista(canvas: CanvasItem, clock: float, lift: float) -> void:
	canvas.draw_texture_rect(SLUICE,SLUICE_BOUNDS,false)
	if lift>0.0:
		# The fixed posts and lantern stay in place. The two leaves rise under the
		# top beam and water falls away below. Everything is behind the north rail.
		var rise := 25.0*lift
		var wet_fade := minf(lift*3.5,1.0)
		var panels: Array[Rect2] = [Rect2(399,43,76,49),Rect2(488,43,77,49)]
		for panel in panels:
			var last := panel.end.y
			var gap := Rect2(panel.position.x,last-rise,panel.size.x,108.0-last+rise)
			sluice_region(canvas,gap,Rect2(313,56,panel.size.x,43),Color(0.43,0.56,0.57,wet_fade))
			canvas.draw_rect(Rect2(gap.position,Vector2(gap.size.x,4.0)),Color("#142325",wet_fade))
			for i in 4:
				var y := gap.position.y+7.0+float(i)*8.0
				if y>=106.0: break
				var inset := float(5-i)
				canvas.draw_line(Vector2(gap.position.x+inset,y),Vector2(gap.end.x-inset,y),Color(Color("#526b68").darkened(float(i)*0.11),wet_fade),1.0,true)
			var h := panel.size.y-rise
			sluice_region(canvas,Rect2(panel.position,Vector2(panel.size.x,h)),Rect2(panel.position+Vector2(0,rise),Vector2(panel.size.x,h)))
			var lip_y := gap.position.y-1.8
			canvas.draw_line(Vector2(panel.position.x+1.0,lip_y),Vector2(panel.end.x-1.0,lip_y),Color("#847257",wet_fade),2.0,true)

	for i in 10:
		var x := 247.0+float(i*51)+sin(clock*1.3+float(i))*4.0
		var y := 101.5-float((i*9)%10)
		var pulse := 0.09+0.07*sin(clock*2.1+float(i))
		if x>=380.0 and x<=566.0: pulse *= 1.0-lift*0.88
		canvas.draw_line(Vector2(x,y),Vector2(x+12.0+float(i%3)*4.0,y),Color(0.58,0.82,0.83,pulse),1.0,true)

static func sluice_spill(canvas: CanvasItem) -> void:
	# One light in the backdrop, not a second active hazard on the deck.
	preload("res://room_view.gd").pose(canvas,Vector2(480,125),0.0,Vector2(1.0,0.55))
	for i in 6:
		canvas.draw_circle(Vector2.ZERO,65.0-float(i)*8.0,Color(0.79,0.49,0.25,0.018+float(i)*0.003))
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)

static func detour_vista(role: String) -> Dictionary:
	match role:
		"canopy": return {"cell":0,"bounds":DETOUR_FRAME}
		"yard": return {"cell":1,"bounds":DETOUR_FRAME}
	return {}

static func draw_detour_vista(canvas: CanvasItem, vista: Dictionary, clock: float) -> void:
	if vista.is_empty(): return
	var cell := int(vista.cell)
	var bounds: Rect2 = vista.bounds
	canvas.draw_texture_rect_region(DETOUR,bounds,Rect2(Vector2(0,DETOUR_CELL.y*cell),DETOUR_CELL))
	# Water and its glints remain entirely behind the physical rail.
	var anchor := Vector2(287,89) if cell == 0 else Vector2(672,89)
	var tint := Color("#7da8ae") if cell == 0 else Color("#de9740")
	for i in 5:
		var x := anchor.x + float(posmod(i*11,28)-14) + sin(clock*1.7+i)*3.0
		var y := anchor.y + float(i)*3.0
		var length := 7.0+float(i%4)*3.0
		canvas.draw_line(Vector2(x,y),Vector2(x+length,y),Color(tint,0.15+0.06*sin(clock*2.5+i)),1.0,true)

static func detour_spill(canvas: CanvasItem, cell: int) -> void:
	# Subtle reflection on walkable timber, not a mark, opening or collision.
	var origin := Vector2(306,156) if cell==0 else Vector2(667,161)
	var tint := Color("#80a2ae") if cell==0 else Color("#c88140")
	preload("res://room_view.gd").pose(canvas,origin,0.0,Vector2(1.0,0.64))
	for i in 8:
		canvas.draw_circle(Vector2.ZERO,94.0-i*9.5,Color(tint,0.019+i*0.003))
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)

static func deck_texture(role: String) -> Texture2D:
	match role:
		"canopy": return SALT_DECK
		"yard": return WET_DECK
		"forge": return FORGE_OAK
		"store": return SALT_STORE
	return DECK

static func deck(canvas: CanvasItem, finish: Color, window_reflection: bool = true, role: String = "") -> void:
	canvas.draw_rect(Rect2(30,111,900,453),Color("#101c21"))
	canvas.draw_texture_rect(deck_texture(role),DECK_RECT,false,finish)
	for j in range(5):
		var inset := float(j)*4.0
		var edge := DECK_RECT.grow(-inset)
		canvas.draw_rect(edge,Color(0.025,0.07,0.084,0.19-float(j)*0.027),false,4)
	# Off-centre reflection for ordinary rooms, not a second source in the forge.
	if not window_reflection: return
	var lamp := Vector2(684,174)
	for j in range(7):
		canvas.draw_circle(lamp,106.0-float(j)*12.0,Color(0.87,0.48,0.21,0.018+float(j)*0.003))

static func rail(canvas: CanvasItem, center: Vector2, width: float, thickness: float, angle: float) -> void:
	preload("res://room_view.gd").pose(canvas,center,angle)
	var bed := Rect2(-width*0.5,-thickness*0.5,width,thickness)
	canvas.draw_rect(bed,Color("#26383c"))
	canvas.draw_line(bed.position,bed.position+Vector2(width,0),Color("#566869"),2)
	canvas.draw_line(bed.end-Vector2(width,0),bed.end,Color("#111d21"),5)
	canvas.draw_rect(Rect2(-4,bed.position.y+2,8,thickness-6),Color("#1a292c"))
	canvas.draw_circle(Vector2(0,bed.position.y+6),1.5,Color("#85908a"))
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)

static func rear(canvas: CanvasItem, scenic: bool = false) -> void:
	if scenic:
		canvas.draw_texture_rect(DECK,Rect2(24,108,912,19),false,Color("#839ca1"))
		canvas.draw_line(Vector2(24,108),Vector2(936,108),Color("#748386"),3)
		canvas.draw_line(Vector2(24,125),Vector2(936,125),Color("#17282e"),4)
		for x in [45,221,411,549,739,915]:
			canvas.draw_rect(Rect2(x-7,104,14,25),Color("#223237"))
			canvas.draw_line(Vector2(x-5,106),Vector2(x-5,124),Color("#516469"),2)
			canvas.draw_circle(Vector2(x+2,111),2,Color("#9da296"))
		return
	canvas.draw_texture_rect(DECK,Rect2(24,79,912,48),false,Color("#839ca1"))
	canvas.draw_line(Vector2(24,80),Vector2(936,80),Color("#657f80"),3)
	canvas.draw_line(Vector2(24,125),Vector2(936,125),Color("#17282e"),4)
	for x in [45,221,411,549,739,915]:
		canvas.draw_rect(Rect2(x-8,76,16,53),Color("#223237"))
		canvas.draw_line(Vector2(x-5,79),Vector2(x-5,125),Color("#526267"),2)
		canvas.draw_circle(Vector2(x+2,86),2,Color("#9da296"))

static func bench_corner(feet: Vector2) -> Vector2:
	return feet-Vector2(BENCH_SIZE.x*0.5,BENCH_SIZE.y)

static func forge_coals(feet: Vector2) -> Vector2:
	return bench_corner(feet)+COAL_OFFSET

static func forge_reflection(canvas: CanvasItem, feet: Vector2, clock: float) -> void:
	var coals := forge_coals(feet)
	var landing := Vector2(coals.x,feet.y+13)
	var pulse := 1.0+0.10*sin(clock*3.2)+0.06*sin(clock*5.9)
	# Flatten warm spill onto the deck; the stronger near glow belongs to the embers.
	preload("res://room_view.gd").pose(canvas,landing,0.0,Vector2(1.0,0.58))
	for j in range(14):
		canvas.draw_circle(Vector2.ZERO,130.0-float(j)*8.6,Color(0.94,0.42,0.135,pulse*(0.010+float(j)*0.002)))
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
	for j in range(7):
		var y := feet.y+8.0+float(j)*10.0
		var x := coals.x + float((j*23)%54)-29.0
		var width := 12.0+float((j*17)%32)
		canvas.draw_line(Vector2(x,y),Vector2(x+width,y),Color(0.96,0.53,0.23,pulse*(0.25-float(j)*0.026)),1,true)

static func forge_bench(canvas: CanvasItem, feet: Vector2, clock: float) -> void:
	var coals := forge_coals(feet)
	canvas.draw_texture_rect(FORGE,Rect2(bench_corner(feet),BENCH_SIZE),false)
	for j in range(5):
		var life := fposmod(clock*0.62+float(j)*0.21,1.0)
		var drift := Vector2(sin(life*7.0+float(j))*8.0,-life*25.0)
		canvas.draw_circle(coals+drift,1.25,Color(1.0,0.60,0.24,sin(life*PI)*0.63))

static func title_backdrop(canvas: CanvasItem, margin: float = 0.0) -> void:
	# Cover without distorting the source or painting UI into the image.
	var size := TITLE.get_size()
	var factor := maxf(960.0/size.x,704.0/size.y)
	var scaled := size*factor
	if margin>=1.0:
		var width := 960.0+2.0*margin
		var cover := maxf(width/size.x,704.0/size.y)*size
		canvas.draw_texture_rect(TITLE,Rect2(Vector2((960.0-cover.x)*0.5,-32.0+(704.0-cover.y)*0.5),cover),false)
		canvas.draw_rect(Rect2(-margin,-32,width,704),Color(0.022,0.058,0.073,0.14))
	else:
		canvas.draw_texture_rect(TITLE,Rect2(Vector2(960.0-scaled.x,-8.0),scaled),false)
	if margin>=1.0:
		# Begin the text shade outside the old frame so there is no vertical cut.
		var shade := Color("#061016")
		canvas.draw_polygon(PackedVector2Array([Vector2(-margin,-32),Vector2(610,-32),
			Vector2(610,672),Vector2(-margin,672)]),
			PackedColorArray([Color(shade,0.91),Color(shade,0.0),Color(shade,0.0),Color(shade,0.91)]))
		var foot := Color("#051016")
		canvas.draw_polygon(PackedVector2Array([Vector2(-margin,543),Vector2(960.0+margin,543),
			Vector2(960.0+margin,672),Vector2(-margin,672)]),
			PackedColorArray([Color(foot,0.0),Color(foot,0.0),Color(foot,0.79),Color(foot,0.79)]))
	else:
		for j in range(24):
			var alpha := 0.93*pow(1.0-float(j)/24.0,1.22)
			canvas.draw_rect(Rect2(float(j)*23.0,0,23,704),Color(0.022,0.058,0.073,alpha))
		canvas.draw_rect(Rect2(0,560,960,144),Color(0.015,0.047,0.06,0.61))

static func draw_pier_bridge(canvas: CanvasItem, bridge: Dictionary) -> void:
	if bridge.is_empty(): return
	# Same hardware on both banks. Draw above the floor but below actors and rails.
	# The flat lip meets the edge of the existing passage.
	var bank := 922.0 if int(bridge.direction) == 1 else 38.0
	var outward := 1.0 if int(bridge.direction) == 1 else -1.0
	preload("res://room_view.gd").pose(canvas,Vector2(bank,333),0.0,Vector2(outward,1))
	var lowered: bool = bridge.lowered
	var fold := clampf(float(bridge.get("fold",1.0 if lowered else 0.0)),0.0,1.0)
	var stain := Color("#19292d")
	var iron := Color("#292c2a")
	var rust := Color("#836342")
	var mid := Color("#876c50")
	var rim := Color("#c29b6a")
	# One projected face at every angle, including the two endpoints.
	# Keeping the same plank geometry avoids a skin/shape pop on contact.
	var outline := PackedVector2Array([
		Vector2(2,-55).lerp(Vector2(-34,-52),fold),
		Vector2(18,-60).lerp(Vector2(44,-52),fold),
		Vector2(22,49).lerp(Vector2(44,51),fold),
		Vector2(4,56).lerp(Vector2(-34,51),fold)])
	canvas.draw_colored_polygon(outline,stain)
	for i in range(8):
		var a := float(i)/8.0
		var b := (float(i)+0.90)/8.0
		var first := outline[0].lerp(outline[3],a)
		var last := outline[1].lerp(outline[2],a)
		var corner := outline[1].lerp(outline[2],b)
		canvas.draw_colored_polygon(PackedVector2Array([first,last,corner,
			outline[0].lerp(outline[3],b)]),mid.darkened(0.31*(1.0-fold)+float((i*3)%5)*0.045))
		canvas.draw_line(first,last,rim.darkened(0.37*(1.0-fold)),1.1,true)
		canvas.draw_line(first.lerp(last,0.68),last.lerp(corner,0.58),rust.darkened(0.33),1.1,true)
	var seam := outline.duplicate()
	seam.append(outline[0])
	canvas.draw_polyline(seam,iron,2.0,true)
	canvas.draw_line(outline[0].lerp(outline[3],0.045),outline[1].lerp(outline[2],0.045),iron,3.5,true)
	canvas.draw_line(outline[0].lerp(outline[3],0.95),outline[1].lerp(outline[2],0.95),iron,3.5,true)
	for side in [-1.0,1.0]:
		var y := 74.0*float(side)
		var end := Vector2(lerpf(19.0,32.0,fold),lerpf(56.0,54.0,fold)*float(side))
		var pulley := Vector2(21,y)
		canvas.draw_line(pulley,end,iron,4.0,true)
		canvas.draw_line(pulley,end,rust,1.3,true)
		canvas.draw_rect(Rect2(15,y-8,12,16),stain)
		canvas.draw_circle(pulley,6.0,iron)
		canvas.draw_arc(pulley,5.0,0.0,TAU,16,rust,1.2,true)
		canvas.draw_circle(pulley,1.6,rim)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)

static func draw_pier_hinge(canvas: CanvasItem, bridge: Dictionary) -> void:
	var bank := 922.0 if int(bridge.direction) == 1 else 38.0
	var outward := 1.0 if int(bridge.direction) == 1 else -1.0
	preload("res://room_view.gd").pose(canvas,Vector2(bank,333),0.0,Vector2(outward,1))
	var shadow := Color("#242c2d")
	var oak := Color("#5c5448")
	var edge := Color("#a38a66")
	# The hardware is shaped as rail ends, rather than a sideways house door.
	for side in [-1.0,1.0]:
		var y := 73.0*float(side)
		canvas.draw_rect(Rect2(-13,y-22,26,44),shadow)
		canvas.draw_rect(Rect2(-10,y-20,16,39),oak)
		canvas.draw_line(Vector2(-9,y-19),Vector2(-9,y+18),edge,1.5,true)
		for band in [-12.0,11.0]:
			var by := y+float(band)
			canvas.draw_rect(Rect2(-12,by-3,24,7),Color("#3b3b36"))
			canvas.draw_circle(Vector2(-4,by),1.7,edge)
	if not bridge.passable:
		# A bar remains across the sill during combat, even after lowering.
		canvas.draw_line(Vector2(-8,-62),Vector2(-8,63),shadow,13.0,true)
		canvas.draw_line(Vector2(-11,-60),Vector2(-11,61),oak,5.0,true)
		canvas.draw_line(Vector2(-13,-60),Vector2(-13,61),edge,1.0,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)

static func draw_deck_gate(canvas: CanvasItem, gate: Dictionary) -> void:
	# Local +Y points out to water. Dimensions reference the actual step-through lip.
	var outward: Vector2 = gate.outward
	var half_mouth := float(gate.span)*0.5
	var length := 46.0 if outward==Vector2.UP else 29.0
	var side := half_mouth+11.0
	preload("res://room_view.gd").pose(canvas,gate.lip,outward.angle()-PI*0.5)
	var well := Rect2(-side,-11.0,side*2.0,length+11.0)
	canvas.draw_rect(well,Color("#14262c"))
	canvas.draw_rect(Rect2(-half_mouth,-9,half_mouth*2.0,length+7.0),Color("#324548"))
	# Six timber treads cross the recess; the edge of the deck remains visible.
	for i in 6:
		var y := -9.0+float(i)*(length+6.0)/6.0
		var depth := (length+6.0)/6.0-1.1
		var timber := Color("#665d4d") if not gate.barred else Color("#43504e")
		timber=timber.darkened(float(i)*0.031+float((i*7)%3)*0.040)
		canvas.draw_rect(Rect2(-half_mouth+1.0,y,half_mouth*2.0-2.0,depth),timber)
		canvas.draw_line(Vector2(-half_mouth+2.0,y),Vector2(half_mouth-2.0,y),Color(timber.lightened(0.31),0.65),1.0,true)
		var seam := -half_mouth+float(posmod(i*19+29,int(half_mouth*1.65)))
		canvas.draw_line(Vector2(seam,y+1.0),Vector2(seam,y+depth),timber.darkened(0.41),1.15)
		for j in 3:
			var grain := -half_mouth+6.0+float(posmod(i*31+j*37,75))
			var run := float(9+posmod(i*13+j*5,11))
			var shade := timber.lightened(0.18) if j%2==0 else timber.darkened(0.23)
			canvas.draw_line(Vector2(grain,y+depth*(0.32+float(j)*0.24)),
				Vector2(minf(half_mouth-3.0,grain+run),y+depth*(0.38+float(j)*0.24)),
				Color(shade,0.70),0.8,true)
	for sign_x in [-1.0,1.0]:
		var edge := half_mouth*float(sign_x)
		var post := edge+float(sign_x)*4.0
		canvas.draw_line(Vector2(edge,-9),Vector2(edge,length-2.0),Color("#233639"),8.0)
		canvas.draw_line(Vector2(edge,-7),Vector2(edge,length-3.0),Color("#71847b"),1.35,true)
		for anchor in [1.0,length-8.0]:
			var bolt := Vector2(post,anchor)
			canvas.draw_rect(Rect2(bolt-Vector2(5,5),Vector2(10,10)),Color("#273937"))
			canvas.draw_circle(bolt,2.2,Color("#141f21"),true,-1,true)
			canvas.draw_circle(bolt+Vector2(-0.6,-0.6),1.0,Color("#a49274"),true,-1,true)
	if gate.barred:
		var iron := Color("#796d61") if not gate.has_lock else Color("#787566")
		var deep := Color("#24292b")
		var crossbar := maxf(13.0,length*0.64)
		canvas.draw_rect(Rect2(-half_mouth,5,half_mouth*2.0,length-8.0),Color(0.045,0.065,0.075,0.44))
		for i in 9:
			var x := lerpf(-half_mouth+6.0,half_mouth-6.0,float(i)/8.0)
			canvas.draw_line(Vector2(x,5),Vector2(x,length-4.0),deep,5.0,true)
			canvas.draw_line(Vector2(x-1.0,6),Vector2(x-1.0,length-5.0),iron,1.1,true)
		canvas.draw_line(Vector2(-half_mouth-3,crossbar),Vector2(half_mouth+3,crossbar),deep,9.0,true)
		canvas.draw_line(Vector2(-half_mouth-3,crossbar-2.0),Vector2(half_mouth+3,crossbar-2.0),iron,1.4,true)
		if gate.has_lock:
			var lock_pos := Vector2(0,crossbar)
			var metal := Color("#d6aa69") if gate.key_ready else Color("#a1977d")
			canvas.draw_arc(lock_pos-Vector2(0,3),4.5,PI,TAU,12,metal,1.55,true)
			canvas.draw_rect(Rect2(lock_pos-Vector2(6,3),Vector2(12,9)),metal)
			canvas.draw_circle(lock_pos+Vector2(0,0.3),1.45,deep,true,-1,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
