extends Node2D
## Mobile input is screen-space; world coordinates are supplied by main.gd.
signal action_requested(action: String)
const PALE := Color("#e8dac0")
const GOLD := Color("#d9ad64")
const INK := Color(0.08,0.07,0.10,0.75)
const ART = preload("res://art.gd")
const RADIUS := 57.0
const DEAD := 0.18
var state: Dictionary = {}
var moving_id: int = -1
var aiming_id: int = -1
var move_origin := Vector2.ZERO
var aim_origin := Vector2.ZERO
var movement := Vector2.ZERO
var aim_direction := Vector2.RIGHT
var manual_aim := false
var attack_held := false
var attack_id: int = -1
var attack_pulse := false
var paused := false
var last_mode := ""

func size_now() -> Vector2:
	return get_viewport_rect().size

func left_center() -> Vector2:
	return Vector2(102,size_now().y-98)

func right_center() -> Vector2:
	return Vector2(size_now().x-102,size_now().y-98)

func button_center(action: String) -> Vector2:
	var s := size_now()
	match action:
		"dash": return Vector2(s.x-225,s.y-105)
		"active": return Vector2(s.x-225,s.y-197)
		"interact": return Vector2(s.x-103,s.y-219)
		"reload": return Vector2(s.x-310,s.y-62)
		"pause": return Vector2(s.x-36,36)
	return Vector2.ZERO

func clear_input() -> void:
	moving_id=-1
	aiming_id=-1
	attack_id=-1
	movement=Vector2.ZERO
	manual_aim=false
	attack_held=false
	attack_pulse=false

func sync(snapshot: Dictionary) -> void:
	state=snapshot
	var mode := str(state.get("mode",""))
	if last_mode!=mode:
		clear_input()
		paused=false
		last_mode=mode
	queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		clear_input()
		if last_mode=="run": paused=true
		queue_redraw()

static func stick(delta: Vector2) -> Vector2:
	var length := delta.length()/RADIUS
	if length<=DEAD: return Vector2.ZERO
	return delta.normalized()*clampf((length-DEAD)/(1.0-DEAD),0.0,1.0)

func fire() -> bool:
	var value := attack_held or attack_pulse or (aiming_id>=0 and manual_aim)
	attack_pulse=false
	return value

func aim(player: Vector2, enemies: Array) -> Vector2:
	if manual_aim: return player+aim_direction*200.0
	var best := INF
	var target := Vector2.ZERO
	for e in enemies:
		var p := Vector2(float(e.p.x),float(e.p.y))
		var d := player.distance_squared_to(p)
		if d<best:
			best=d
			target=p
	if best<INF:
		var direction := (target-player).normalized()
		if direction!=Vector2.ZERO: aim_direction=direction
	elif movement.length()>DEAD:
		aim_direction=movement.normalized()
	return player+aim_direction*200.0

func handle_touch(id: int, p: Vector2, pressed: bool) -> void:
	if not pressed:
		if id==moving_id:
			moving_id=-1
			movement=Vector2.ZERO
		if id==aiming_id:
			aiming_id=-1
			manual_aim=false
		if id==attack_id:
			attack_id=-1
			attack_held=false
		queue_redraw()
		return
	if last_mode!="run":
		if Rect2(size_now()*Vector2(0.35,0.54),size_now()*Vector2(0.45,0.22)).has_point(p):
			action_requested.emit("start" if last_mode=="hub" else "hub")
		return
	if paused:
		if Rect2(size_now()*Vector2(0.31,0.35),size_now()*Vector2(0.38,0.26)).has_point(p):
			paused=false
		queue_redraw()
		return
	if p.distance_to(button_center("pause"))<35.0:
		paused=true
		clear_input()
		queue_redraw()
		return
	for action in ["dash","active","interact","reload"]:
		if action=="reload" and int(state.get("weapon",{}).get("magazine",0))==0: continue
		if p.distance_to(button_center(action))<41.0:
			action_requested.emit("dash:%f:%f" % [movement.x,movement.y] if action=="dash" else action)
			return
	if p.distance_to(left_center())<82.0 and moving_id<0:
		moving_id=id
		move_origin=left_center()
		movement=stick(p-move_origin)
	elif p.distance_to(right_center())<82.0 and aiming_id<0:
		aiming_id=id
		aim_origin=right_center()
		var direction := stick(p-aim_origin)
		manual_aim=direction!=Vector2.ZERO
		if manual_aim: aim_direction=direction.normalized()
		attack_pulse=true
		attack_held=true
		attack_id=id
	queue_redraw()

func handle_drag(id: int, p: Vector2) -> void:
	if id==moving_id: movement=stick(p-move_origin)
	if id==aiming_id:
		var direction := stick(p-aim_origin)
		manual_aim=direction!=Vector2.ZERO
		if manual_aim: aim_direction=direction.normalized()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		handle_touch(event.index,event.position,event.pressed and not event.canceled)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		handle_drag(event.index,event.position)
		get_viewport().set_input_as_handled()

func label(value: String, p: Vector2, font_size: int = 18, color: Color = PALE) -> void:
	draw_string(ThemeDB.fallback_font,p,value,HORIZONTAL_ALIGNMENT_CENTER,-1,font_size,color)

func centered(value: String, p: Vector2, font_size: int = 18, color: Color = PALE) -> void:
	var w := ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	label(value,p-Vector2(w*0.5,0),font_size,color)

func pad(center: Vector2, direction: Vector2, title: String) -> void:
	draw_circle(center,RADIUS+3.0,INK)
	draw_arc(center,RADIUS,0,TAU,48,GOLD,2.0,true)
	draw_circle(center+direction*38.0,23.0,Color(0.48,0.38,0.24,0.76))
	draw_arc(center+direction*38.0,23.0,0,TAU,32,PALE,1.5,true)
	centered(title,center+Vector2(0,77),15)

func action_button(action: String, title: String, icon_name: String, ratio: float = 0.0, enabled: bool = true) -> void:
	var p := button_center(action)
	draw_circle(p,37,INK)
	draw_arc(p,36,0,TAU,40,GOLD if enabled else Color("#675b57"),2.0,true)
	if not icon_name.is_empty(): ART.still(self,"ui",icon_name,p-Vector2(0,5),Vector2(40,40),Color.WHITE if enabled else Color(0.45,0.45,0.45))
	if ratio>0.0: draw_arc(p,32,-PI*0.5,-PI*0.5+TAU*clampf(ratio,0.0,1.0),40,Color("#c46b48"),4.0,true)
	centered(title,p+Vector2(0,29),13)

func _draw() -> void:
	if state.is_empty(): return
	var s := size_now()
	if last_mode!="run":
		var r := Rect2(s*Vector2(0.41,0.565),s*Vector2(0.29,0.10))
		draw_rect(r,Color("#382933"))
		draw_rect(r,GOLD,false,2)
		centered("Начать забег" if last_mode=="hub" else "Вернуться",r.get_center()+Vector2(0,7),24,GOLD)
		return
	if paused:
		draw_rect(Rect2(Vector2.ZERO,s),Color(0.06,0.05,0.08,0.8))
		centered("ПАУЗА",s*Vector2(0.5,0.38),36,GOLD)
		centered("Коснитесь, чтобы продолжить",s*Vector2(0.5,0.53),23)
		return
	pad(left_center(),movement,"Движение")
	pad(right_center(),aim_direction if manual_aim else Vector2.ZERO,"Атака / прицел")
	action_button("dash","Рывок","dash",float(state.dash)/1.5,float(state.dash)<=0.0)
	action_button("active","Отвар %d" % int(state.active),"brew",0.0,int(state.active)>0)
	action_button("interact","Взять / E","key")
	var w: Dictionary = state.weapon
	if int(w.magazine)>0:
		action_button("reload","%d/%d" % [int(state.ammo),int(w.magazine)],"bow",float(state.reload)/maxf(0.01,float(w.reload_time)),float(state.reload)<=0.0)
	var p := button_center("pause")
	draw_circle(p,27,INK)
	draw_arc(p,26,0,TAU,32,GOLD,2,true)
	centered("II",p+Vector2(0,8),22,GOLD)
