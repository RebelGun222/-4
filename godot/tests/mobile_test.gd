extends SceneTree
const Mobile = preload("res://mobile_controls.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var controls := Mobile.new()
	root.add_child(controls)
	controls.sync({"mode":"run","weapon":{"magazine":6},"dash":0.0,"active":1})
	var actions: Array[String] = []
	controls.action_requested.connect(func(action: String): actions.append(action))
	var ok := true
	controls.touch(0,controls.left+Vector2(45,0),true)
	controls.touch(1,controls.right+Vector2(0,-45),true)
	ok = ok and controls.movement.x>0.5 and controls.firing and controls.aim_direction.y< -0.9
	controls.drag(0,controls.left+Vector2(100,100))
	ok = ok and absf(controls.movement.length()-1.0)<0.001
	controls.touch(2,controls.button_positions()["dash"],true)
	ok = ok and actions.has("dash") and controls.firing and controls.move_id==0
	controls.touch(2,Vector2.ZERO,false)
	controls.touch(0,Vector2.ZERO,false)
	ok = ok and controls.movement==Vector2.ZERO and controls.firing
	controls.touch(1,Vector2.ZERO,false)
	ok = ok and not controls.firing
	controls.consume_fire()
	controls.touch(8,controls.right,true)
	controls.touch(8,Vector2.ZERO,false)
	ok = ok and not controls.firing and controls.consume_fire() and not controls.consume_fire()
	controls.touch(9,controls.right+Vector2(45,0),true)
	controls.drag(9,controls.right)
	ok = ok and controls.aim_direction==Vector2.ZERO
	controls.reset()
	ok = ok and not controls.consume_fire()
	controls.touch(3,controls.button_positions()["pause"],true)
	ok = ok and controls.paused and not controls.firing and controls.movement==Vector2.ZERO
	controls.touch(4,controls.menu_rect().get_center(),true)
	ok = ok and not controls.paused
	controls.sync({"mode":"hub"})
	controls.touch(5,controls.menu_rect().get_center(),true)
	ok = ok and actions.has("start")
	if not ok:
		push_error("Mobile input test failed")
		quit(1)
		return
	print("Mobile input: simultaneous sticks, independent actions, pause, release and menu passed")
	quit(0)
