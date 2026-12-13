extends RefCounted

const SHELF: Texture2D = preload("res://assets/pier_supply_shelf.webp")
const CHARM_TRAY: Texture2D = preload("res://assets/pier_supply_charm_tray.webp")
const BREW_TRAY: Texture2D = preload("res://assets/pier_supply_brew_tray.webp")
const CHARM: Texture2D = preload("res://assets/pier_supply_charm.webp")
const BREW: Texture2D = preload("res://assets/pier_supply_brew.webp")
const SHELF_FEET := Vector2(305,124)
const TRAY_SIZE := Vector2(102,43)

static func draw_shelf(canvas: CanvasItem, feet: Vector2) -> void:
	# Fastened to the back rail, not a new in-room obstruction.
	var size := Vector2(179,57)
	var top := feet-Vector2(size.x*0.5,size.y)
	canvas.draw_rect(Rect2(top+Vector2(8,22),Vector2(164,37)),Color(0.035,0.065,0.074,0.62))
	canvas.draw_texture_rect(SHELF,Rect2(top,size),false,Color("#cedad6"))

static func draw_tray(canvas: CanvasItem, font: Font, tray: Dictionary) -> void:
	var feet: Vector2 = tray.p
	var remedy: bool = tray.choice=="brew"
	var texture := BREW_TRAY if remedy else CHARM_TRAY
	var bounds := Rect2(feet+Vector2(-TRAY_SIZE.x*0.5,-29),TRAY_SIZE)
	preload("res://room_view.gd").pose(canvas,feet+Vector2(0,9),0.0,Vector2(1,0.35))
	canvas.draw_circle(Vector2.ZERO,50.0,Color(0.032,0.052,0.055,0.48),true,-1,true)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
	canvas.draw_texture_rect(texture,bounds,false,Color.WHITE if tray.available else Color("#b7bfbc"))
	if not tray.available: return
	var object := BREW if remedy else CHARM
	var size := object.get_size()
	size *= minf(33.0/size.x,39.0/size.y)
	var center := feet+Vector2(0,-14)
	canvas.draw_circle(center+Vector2(0,12),10.0,Color(0.02,0.04,0.05,0.49),true,-1,true)
	canvas.draw_texture_rect(object,Rect2(center-size*0.5,size),false,Color("#fef5df"))
	var selected: bool = tray.selected
	var tint := Color("#bdd3c4") if remedy else Color("#e0b47a")
	if selected:
		canvas.draw_line(bounds.end-Vector2(bounds.size.x-8.0,6.0),bounds.end-Vector2(8.0,6.0),tint,1.4,true)
	var caption := ("Отвар" if remedy else "Оберег")+(" · F" if selected else "")
	var label := Rect2(feet+Vector2(-49,19),Vector2(98,25))
	canvas.draw_rect(label,Color("#172326"))
	canvas.draw_rect(label,tint if selected else Color("#55635d"),false,1.0)
	var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	canvas.draw_string(font,feet+Vector2(-width*0.5,36),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15,
		tint if selected else Color("#ddd4ba"))
