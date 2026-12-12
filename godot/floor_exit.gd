extends RefCounted

const TIMBER: Texture2D = preload("res://assets/flooded_deck.webp")
const SALT: Texture2D = preload("res://assets/salt_floor.webp")
const BRICK: Texture2D = preload("res://assets/underfloor.webp")
const CAPTIONS := {"salt_cellars":"В Соляные кладовые", "undercroft":"В Подклеть", "surface":"На поверхность"}
const INKS := {"salt_cellars":Color("#ebbf8b"), "undercroft":Color("#bce0dd"), "surface":Color("#ffd9a2")}

static func caption(mark: Dictionary) -> String:
	return str(CAPTIONS.get(mark.get("destination",""),""))

static func texture_shape(canvas: CanvasItem, pts: PackedVector2Array, area: Rect2, tex: Texture2D, tint: Color) -> void:
	var tex_span := Vector2(0.37,0.29)
	var uvs := PackedVector2Array()
	for p in pts: uvs.append((p-area.position)/area.size*tex_span+Vector2(0.15,0.23))
	canvas.draw_polygon(pts,PackedColorArray([tint]),uvs,tex)

static func draw_board(canvas: CanvasItem, at: Vector2, r: float, dest: String) -> void:
	var brown := Color("#8b765b")
	var steel := Color("#364449")
	var thick := Rect2(at-Vector2(1.9*r,1.0*r),Vector2(3.8*r,2.0*r))
	var throat := thick.grow(-8.0)
	canvas.draw_rect(thick.grow(4.0),Color("#10191b"))
	canvas.draw_texture_rect(TIMBER,thick,false,Color("#b79876"))
	canvas.draw_rect(throat,Color("#11191a"))
	canvas.draw_rect(throat,Color("#718785"),false,2.0)
	for i in 5:
		var y := throat.position.y+4.0+7.4*i
		var w := throat.size.x-9.0-7.0*i
		var plank := Rect2(at.x-w*0.5,y,w,6.0)
		canvas.draw_texture_rect(TIMBER,plank,false,brown.darkened(i*0.11))
		canvas.draw_line(plank.position,plank.position+Vector2(w,0),brown.darkened(i*0.095),1.5,true)
	for side in [-1,1]:
		var x := at.x+float(side)*(r*1.9-6.0)
		canvas.draw_rect(Rect2(x-4.0,at.y-28.0,8,55),steel)
		for dy in [-22,-7,8,22]:
			canvas.draw_circle(Vector2(x,at.y+dy),1.8,Color("#a5a39b"))
	var glow := Color(INKS[dest],0.24)
	canvas.draw_line(throat.position+Vector2(6,0),throat.position+Vector2(throat.size.x-6,0),glow,2.0,true)

static func draw_stone(canvas: CanvasItem, at: Vector2, r: float, rising: bool) -> void:
	var tex := BRICK if rising else SALT
	var ink := Color("#a8886b") if rising else Color("#91a6a4")
	var shade := Color("#201c1c") if rising else Color("#10191c")
	var outline := PackedVector2Array([at+Vector2(-1.35*r,-1.15*r),at+Vector2(1.35*r,-1.15*r),
		at+Vector2(1.95*r,0.92*r),at+Vector2(1.74*r,1.12*r),at+Vector2(-1.69*r,1.12*r),at+Vector2(-1.95*r,0.92*r)])
	var area := Rect2(at-Vector2(1.95*r,1.15*r),Vector2(3.9*r,2.27*r))
	canvas.draw_colored_polygon(outline,shade.darkened(0.30))
	texture_shape(canvas,outline,area,tex,ink)
	var mouth := PackedVector2Array([at+Vector2(-1.01*r,-0.88*r),at+Vector2(1.01*r,-0.88*r),
		at+Vector2(1.54*r,0.88*r),at+Vector2(-1.54*r,0.88*r)])
	canvas.draw_colored_polygon(mouth,shade)
	for i in 6:
		var t := float(i)/5.0
		var y := at.y+lerpf(-0.81*r,0.68*r,t)
		var w := lerpf(0.98*r,1.43*r,t)
		var light := lerpf(0.96,0.25,t) if rising else lerpf(0.26,0.86,t)
		var tread := Rect2(Vector2(at.x-w,y),Vector2(2.0*w,6.4))
		canvas.draw_texture_rect(tex,tread,false,ink.darkened(1.0-light))
		canvas.draw_line(tread.position,tread.position+Vector2(tread.size.x,0),ink.darkened((1.0-light)*0.8),1.7,true)
	for side in [-1,1]:
		var a := at+Vector2(side*1.15*r,-r)
		var b := at+Vector2(side*1.75*r,r)
		for i in 4:
			var p := a.lerp(b,(float(i)+0.5)/4.0)
			canvas.draw_line(p-Vector2(0,3),p+Vector2(side*7.0,-8),shade,1.9,true)
	if rising:
		var top := at+Vector2(0,-0.94*r)
		for i in 6:
			var alpha := 0.10-float(i)*0.011
			canvas.draw_line(top-Vector2(0.94*r,float(i)*2.0),top+Vector2(0.94*r,-float(i)*2.0),Color(1.0,0.73,0.42,alpha),2.5,true)

static func draw_floor(canvas: CanvasItem, at: Vector2, r: float, dest: String) -> void:
	match dest:
		"salt_cellars": draw_board(canvas,at,r,dest)
		"undercroft": draw_stone(canvas,at,r,false)
		"surface": draw_stone(canvas,at,r,true)

static func draw_sign(canvas: CanvasItem, font: Font, at: Vector2, r: float, mark: Dictionary) -> void:
	var text := caption(mark)
	if text.is_empty(): return
	var tint: Color = INKS[mark.destination]
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var start := at-Vector2(w*0.5,r+20)
	var sign_rect := Rect2(start-Vector2(9,18),Vector2(w+18,26))
	canvas.draw_rect(sign_rect,Color("#162127"),true)
	canvas.draw_rect(sign_rect,Color(tint,0.65),false,1.0)
	canvas.draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
