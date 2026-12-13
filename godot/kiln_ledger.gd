extends RefCounted
## An optional story object, not a pickup, hitbox, or floor gate.
const POINT := Vector2(735,425)
const REACH := 66.0
const COMMENT := {
	"burn": "Дарья: строка под свежей копотью.",
	"return": "Дарья: долг закрыт. Имя снято со счёта.",
	"found": "Дарья: долг не погашен."
}

static func anchor(snapshot: Dictionary) -> Variant:
	if snapshot.get("mode")!="run" or int(snapshot.get("floor",0))!=2:
		return null
	var index := int(snapshot.get("room",-1))
	var map: Array = snapshot.get("map",[])
	if index<0 or index>=map.size(): return null
	if int(map[index].kind)!=3 or not bool(map[index].cleared) or not snapshot.get("enemies",[]).is_empty():
		return null
	return POINT

static func near(snapshot: Dictionary) -> bool:
	if anchor(snapshot)==null: return false
	var player: Dictionary = snapshot.get("player",{})
	return Vector2(float(player.x),float(player.y)).distance_to(POINT)<=REACH

static func lines(snapshot: Dictionary) -> Array[String]:
	var fate := str(snapshot.get("name_fate","found"))
	return [
		"За тепло Печи каждый дом отдавал по имени.",
		"Дома утонули. Печь долг не списала.",
		str(COMMENT.get(fate,COMMENT.found))
	]

static func draw_world(canvas: CanvasItem, point: Vector2, close: bool) -> void:
	preload("res://room_view.gd").pose(canvas,point,-0.09)
	var frame := Rect2(-29,-15,58,31)
	canvas.draw_rect(frame.grow(3),Color(0.04,0.042,0.042,0.82))
	canvas.draw_rect(frame,Color("#584c40"))
	canvas.draw_rect(frame.grow(-3),Color("#967759"))
	canvas.draw_line(Vector2(-24,-9),Vector2(23,-9),Color("#b99c75"),1.5)
	canvas.draw_line(Vector2(-24,7),Vector2(23,7),Color("#695344"),1.1)
	for x in [-21.0,-15.0,-5.0,1.0,10.0,18.0]:
		canvas.draw_line(Vector2(x,-5),Vector2(x-1.5,5),Color("#4e362a"),1.15,true)
	for x in [-26.0,26.0]:
		canvas.draw_circle(Vector2(x,-11),1.4,Color("#d3ac77"))
		canvas.draw_circle(Vector2(x,10),1.4,Color("#d3ac77"))
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO)
	if close:
		canvas.draw_arc(point+Vector2(0,-26),5.5,0,TAU,16,Color("#c8ae85"),1.25,true)
