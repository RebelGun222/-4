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

const COFFER: Texture2D = preload("res://assets/ash_coffer.webp")
const BRAZIER: Texture2D = preload("res://assets/ash_brazier.webp")
const COFFER_SIZE := Vector2(110,65)
const BRAZIER_SIZE := Vector2(82,55)

static func heat(status: String) -> float:
	match status:
		"waiting": return 0.23
		"fighting": return 1.0
	return 0.0

static func draw_ground(canvas: CanvasItem, feet: Vector2, radius: Vector2, tint: Color) -> void:
	var shape := PackedVector2Array()
	for i in 24:
		var theta := TAU*i/24.0
		shape.append(feet+Vector2(cos(theta),sin(theta))*radius)
	canvas.draw_colored_polygon(shape,tint)

static func draw_coffer(canvas: CanvasItem, feet: Vector2) -> void:
	draw_ground(canvas,feet-Vector2(0,3),Vector2(56,10),Color(0.045,0.031,0.029,0.63))
	canvas.draw_texture_rect(COFFER,Rect2(feet-Vector2(COFFER_SIZE.x*0.5,COFFER_SIZE.y),COFFER_SIZE),false)

static func draw_bowl(canvas: CanvasItem, feet: Vector2, status: String, t: float) -> void:
	var level := heat(status)
	var rim := feet-Vector2(0,41)
	var beat := 0.90+0.10*sin(t*7.3)+0.06*sin(t*11.7)
	draw_ground(canvas,feet-Vector2(0,4),Vector2(43,10),Color(0.04,0.029,0.031,0.70))
	if level>0.0:
		for i in range(6):
			draw_ground(canvas,feet,Vector2(64.0-i*8.0,21.0-i*2.5),Color(0.92,0.50,0.22,0.044*level*beat))
	canvas.draw_texture_rect(BRAZIER,Rect2(feet-Vector2(BRAZIER_SIZE.x*0.5,BRAZIER_SIZE.y),BRAZIER_SIZE),false)
	if level<=0.0: return
	for i in range(4):
		draw_ground(canvas,rim,Vector2(25.0-i*4.0,8.0-i*1.4),Color(0.92,0.46,0.18,0.14*level*beat))
	for i in range(9 if status=="fighting" else 4):
		var center := rim+Vector2(float(i*17%45-22),float(i*11%9-4))
		var hot := (0.85+0.15*sin(t*8.0+i))*level
		canvas.draw_circle(center,1.3+0.35*float(i%3),Color(1.0,0.62,0.29,0.85*hot))
	if status!="fighting": return
	for i in range(9):
		var phase := fposmod(t*(0.74+0.06*float(i))+0.14*float(i),1.0)
		var spark := rim+Vector2(float(i*17%33-16)+5.0*sin(phase*4.0+i),-phase*28.0)
		canvas.draw_circle(spark,1.4,Color(0.95,0.68,0.36,(1.0-phase)*0.82))
