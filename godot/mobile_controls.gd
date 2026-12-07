extends Node2D
## Separate finger ownership permits movement, aim, and actions at the same time.
signal action_requested(action: String)
const GOLD := Color("#d9ad64")
const PALE := Color("#e8dac0")
const RADIUS := 57.0
const DEADZONE := 0.16
var movement := Vector2.ZERO
var aim_direction := Vector2.RIGHT
var firing := false
var fire_pending := false
var move_id := -1
var aim_id := -1
var action_ids: Dictionary = {}
var mode := "hub"
var paused := false
var info: Dictionary = {}
var left := Vector2(90,610)
var right := Vector2(865,610)
var safe := Rect2(0,0,960,704)
var font := ThemeDB.fallback_font

func _ready() -> void:
	set_process_input(true)
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	# Screen safe area is in physical pixels; scale into logical viewport.
	var visible := get_viewport().get_visible_rect()
	safe=visible
	if OS.get_name()=="Android":
		var display := Vector2(DisplayServer.window_get_size())
		var region := DisplayServer.get_display_safe_area()
		if display.x>0.0 and display.y>0.0 and region.size.x>0 and region.size.y>0:
			var scale_factor := visible.size/display
			safe=Rect2(Vector2(region.position)*scale_factor,Vector2(region.size)*scale_factor).intersection(visible)
			if safe.size.x<visible.size.x*0.6 or safe.size.y<visible.size.y*0.6: safe=visible
	left=Vector2(safe.position.x+85.0,safe.end.y-87.0)
	right=Vector2(safe.end.x-85.0,safe.end.y-87.0)
	reset()
	queue_redraw()

func reset() -> void:
	move_id=-1
	aim_id=-1
	movement=Vector2.ZERO
	firing=false
	fire_pending=false
	aim_direction=Vector2.ZERO
	action_ids.clear()

func consume_fire() -> bool:
	var requested := firing or fire_pending
	fire_pending=false
	return requested

func toggle_pause() -> void:
	if mode!="run": return
	paused=not paused
	reset()
	queue_redraw()

func sync(state: Dictionary) -> void:
	var next := str(state.get("mode","hub"))
	if next!=mode:
		reset()
		paused=false
	mode=next
	info=state
	queue_redraw()

func button_positions() -> Dictionary:
	return {"dash":right+Vector2(-104,-8),"active":right+Vector2(-85,-87),"interact":right+Vector2(0,-110),"reload":right+Vector2(-164,-8),"pause":Vector2(safe.end.x-28,safe.position.y+28)}

func button_visible(action: String) -> bool:
	if action=="reload": return int(info.get("weapon",{}).get("magazine",0))>0
	return true

func menu_rect() -> Rect2:
	return Rect2(safe.get_center()+Vector2(-140,75),Vector2(280,54))

func stick_value(p: Vector2, center: Vector2) -> Vector2:
	var raw := (p-center)/RADIUS
	if raw.length()<DEADZONE: return Vector2.ZERO
	return raw.limit_length(1.0)

func touch(index: int, p: Vector2, pressed: bool) -> void:
	if not pressed:
		if move_id==index:
			move_id=-1
			movement=Vector2.ZERO
		if aim_id==index:
			aim_id=-1
			firing=false
		action_ids.erase(index)
		return
	if mode!="run":
		if menu_rect().has_point(p): action_requested.emit("start" if mode=="hub" else "hub")
		return
	if paused:
		if menu_rect().has_point(p): toggle_pause()
		return
	if index==move_id or index==aim_id or action_ids.has(index): return
	for action in button_positions():
		if button_visible(action) and p.distance_to(button_positions()[action])<=30.0:
			action_ids[index]=action
			if action=="pause":
				toggle_pause()
			else:
				action_requested.emit(action)
			return
	if move_id<0 and p.distance_to(left)<=RADIUS+20.0:
		move_id=index
		movement=stick_value(p,left)
	elif aim_id<0 and p.distance_to(right)<=RADIUS+20.0:
		aim_id=index
		firing=true
		fire_pending=true
		var direction := stick_value(p,right)
		if direction!=Vector2.ZERO: aim_direction=direction.normalized()
		else: aim_direction=Vector2.ZERO

func drag(index: int,p: Vector2) -> void:
	if paused or mode!="run": return
	if index==move_id:
		movement=stick_value(p,left)
	elif index==aim_id:
		var direction := stick_value(p,right)
		aim_direction=direction.normalized()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch(event.index,event.position,event.pressed and not event.canceled)
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif event is InputEventScreenDrag:
		drag(event.index,event.position)
		get_viewport().set_input_as_handled()
		queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and mode=="run":
		toggle_pause()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		reset()
		if mode=="run": paused=true
		queue_redraw()

func label(value: String,p: Vector2,size: int=16,color: Color=PALE) -> void:
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_CENTER,-1,size,color)

func centered(value: String,p: Vector2,size: int=16,color: Color=PALE) -> void:
	var width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	label(value,p-Vector2(width*0.5,-size*0.32),size,color)

func stick(center: Vector2, value: Vector2, name: String) -> void:
	draw_circle(center,RADIUS,Color(0.06,0.05,0.08,0.62))
	draw_arc(center,RADIUS,0,TAU,48,Color(0.76,0.60,0.37,0.82),2.0,true)
	draw_circle(center+value*RADIUS*0.62,24.0,Color(0.57,0.43,0.28,0.68))
	draw_arc(center+value*RADIUS*0.62,24.0,0,TAU,32,GOLD,1.5,true)
	centered(name,center+Vector2(0,RADIUS+13),14)

func draw_button(action: String,p: Vector2) -> void:
	var titles := {"dash":"Рывок","active":"Отвар","interact":"Взять","reload":"Болты","pause":"II"}
	var available := true
	if action=="dash": available=float(info.get("dash",0.0))<=0.0
	if action=="active": available=int(info.get("active",0))>0
	if action=="reload": available=float(info.get("reload",0.0))<=0.0
	draw_circle(p,30.0,Color(0.07,0.06,0.09,0.82))
	draw_arc(p,30.0,0,TAU,32,GOLD if available else Color("#675c58"),2.0,true)
	centered(titles[action],p,13,PALE if available else Color("#998d85"))
	if action=="dash" and not available:
		draw_arc(p,25.0,-PI*0.5,-PI*0.5+TAU*(1.0-clampf(float(info.dash)/1.5,0.0,1.0)),32,GOLD,3.0,true)
	if action=="active":
		centered(str(int(info.get("active",0))),p+Vector2(0,17),11,GOLD)

func _draw() -> void:
	if mode=="run" and not paused:
		stick(left,movement,"Движение")
		stick(right,aim_direction if firing else Vector2.ZERO,"Атака")
		for action in button_positions():
			if button_visible(action): draw_button(action,button_positions()[action])
	else:
		if paused:
			draw_rect(safe,Color(0.02,0.02,0.03,0.74))
			centered("ПАУЗА",safe.get_center()-Vector2(0,28),34,GOLD)
		var rect := menu_rect()
		draw_style_box(make_style(),rect)
		centered("Продолжить" if paused else ("Начать забег" if mode=="hub" else "В главное меню"),rect.get_center(),21,GOLD)

func make_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#28202a")
	style.border_color=GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	return style
