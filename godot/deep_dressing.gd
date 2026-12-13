extends RefCounted
# Painted floor-edge clusters. Nothing from this file participates in combat,
# collisions, pathing or save data.
const PROPS: Texture2D = preload("res://assets/deep_props.webp")
const CELLS := {
	"sacks": Vector2(0,0),
	"weights": Vector2(256,0),
	"sieve": Vector2(256,0),
	"beams": Vector2(0,160),
	"coal": Vector2(0,160),
	"basket": Vector2(256,160),
}
const WEST := Rect2(59,427,143,84)
const EAST := Rect2(752,142,142,56)
const SALT_ROLES := {
	"entry":["brine","sacks"],
	"combat":["sieve","brine"],
	"store":["sacks","weights"],
	"forge":["weights","sacks"],
}
const ASH_ROLES := {
	"entry":["beams","coal"],
	"combat":["coal","soot"],
	"store":["basket","beams"],
	"forge":["soot","basket"],
}

static func pieces(depth: int, id: int, kind: int) -> Array:
	if depth < 2 or depth > 3 or id < 0 or kind < 0 or kind >= 3:
		return []
	var role: String = ["entry" if id == 0 else "combat","store","forge"][kind]
	var pair: Array = (SALT_ROLES if depth == 2 else ASH_ROLES)[role]
	var bounds := [WEST,EAST]
	if id%2 == 1:
		for i in bounds.size():
			var rect: Rect2 = bounds[i]
			bounds[i] = Rect2(960.0-rect.end.x,rect.position.y,rect.size.x,rect.size.y)
	return [{"motif":pair[0],"bounds":bounds[0]}, {"motif":pair[1],"bounds":bounds[1]}]

static func draw_piece(canvas: CanvasItem, piece: Dictionary) -> void:
	var bounds: Rect2 = piece.bounds
	var motif := str(piece.motif)
	if motif in ["brine","soot"]:
		preload("res://room_view.gd").pose(canvas,bounds.get_center(),0.0,Vector2(bounds.size.x/142.0,bounds.size.y/64.0))
		if motif == "brine": _brine(canvas)
		else: _soot(canvas)
		preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
		return
	var scale_factor := 0.86 if motif in ["sieve","coal"] else 1.0
	var cell_size := Vector2(256,160)
	var size := cell_size*minf(bounds.size.x/cell_size.x,bounds.size.y/cell_size.y)*scale_factor
	var tint := Color("#a4a8a5") if motif == "coal" else Color.WHITE
	if motif in ["sacks","weights","sieve"]: tint = Color("#c1c5b9")
	var cell := Rect2(Vector2(CELLS[motif]),cell_size)
	canvas.draw_texture_rect_region(PROPS,Rect2(bounds.get_center()-size/2.0,size),cell,tint)

static func _poly(canvas: CanvasItem, coords: Array[Vector2], tint: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(coords),tint)

static func _brine(canvas: CanvasItem) -> void:
	_poly(canvas,[Vector2(-61,-1),Vector2(-25,-15),Vector2(-3,-12),Vector2(32,-5),Vector2(54,6),Vector2(39,17),Vector2(8,22),Vector2(-32,12)],Color(0.17,0.28,0.30,0.31))
	for i in 19:
		var x := -56.0+float(i)*6.1
		var y := sin(float(i)*0.53)*9.0+float(i%3)*3.0
		canvas.draw_line(Vector2(x,y),Vector2(x+float(3+i%5),y+1.0),Color(0.58,0.65,0.60,0.18+0.02*float(i%5)),1.2,true)
		canvas.draw_circle(Vector2(x+0.5,y+5.0),0.9,Color("#807d6b"))

static func _soot(canvas: CanvasItem) -> void:
	_poly(canvas,[Vector2(-57,7),Vector2(-42,-8),Vector2(-9,-13),Vector2(37,-21),Vector2(63,-9),Vector2(42,9),Vector2(22,23),Vector2(-15,20)],Color(0.09,0.06,0.08,0.45))
	for i in 24:
		var q := Vector2(float(i*29%110-55),float(i*19%36-16))
		canvas.draw_line(q,q+Vector2(float(4+i%8),-2.0),Color(0.36,0.26,0.22,0.14+float(i%5)*0.045),1.4,true)
