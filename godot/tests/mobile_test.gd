extends SceneTree
const Mobile = preload("res://mobile_controls.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var mobile := Mobile.new()
	root.add_child(mobile)
	mobile.sync({"mode":"run","dash":0.0,"active":1,"weapon":{"magazine":0},"ammo":0,"reload":0.0})
	var actions: Array[String] = []
	mobile.action_requested.connect(func(action: String): actions.append(action))
	var left := mobile.left_center()
	var right := mobile.right_center()
	mobile.handle_touch(0,left,true)
	mobile.handle_drag(0,left+Vector2(70,0))
	mobile.handle_touch(1,right,true)
	mobile.handle_drag(1,right+Vector2(0,-70))
	var ok := mobile.movement.x>0.99 and mobile.manual_aim and mobile.aim_direction.y< -0.99 and mobile.fire()
	mobile.handle_touch(2,mobile.button_center("dash"),true)
	ok = ok and actions.size()==1 and actions[0].begins_with("dash:1.")
	mobile.handle_touch(1,right,false)
	ok = ok and not mobile.fire() and mobile.movement.x>0.99
	mobile.handle_touch(0,left,false)
	ok = ok and mobile.movement==Vector2.ZERO
	mobile.handle_touch(3,right,true)
	var target := mobile.aim(Vector2(100,100),[{"p":{"x":200,"y":100}},{"p":{"x":110,"y":130}}])
	ok = ok and target.y>target.x and mobile.fire()
	mobile.handle_touch(3,right,false)
	mobile.handle_touch(4,mobile.button_center("pause"),true)
	ok = ok and mobile.paused and not mobile.fire()
	mobile.sync({"mode":"hub"})
	ok = ok and not mobile.paused and mobile.movement==Vector2.ZERO
	mobile.handle_touch(5,mobile.size_now()*Vector2(0.55,0.61),true)
	ok = ok and actions.back()=="start"
	if not ok:
		push_error("Mobile control regression")
		quit(1)
		return
	print("Mobile multitouch, aim, dash, release, pause and menu passed")
	quit(0)
