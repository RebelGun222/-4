extends SceneTree
const Art = preload("res://art.gd")

func _initialize() -> void:
	var ok: bool = Art.validate()
	ok = ok and Art.count("hero","axe")==8
	ok = ok and Art.progress_frame("hero","death",0.0)==0
	ok = ok and Art.progress_frame("hero","death",1.0)==7
	ok = ok and Art.loop_frame("hero","idle",1.0,8.0)==0
	ok = ok and Art.count("temnogob","cast")==10
	ok = ok and Art.count("effects","trap")==8
	if not ok:
		push_error("Art atlas validation failed")
		quit(1)
		return
	print("Art atlas bounds and playback checks passed (10 textures)")
	quit(0)
