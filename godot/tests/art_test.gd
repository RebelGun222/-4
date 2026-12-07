extends SceneTree
const Art = preload("res://art.gd")

func _initialize() -> void:
	var ok: bool = Art.validate()
	ok = ok and Art.count("hero_native","idle")==4
	ok = ok and Art.count("hero_native","death")==4
	ok = ok and Art.count("hero_strike","strike")==4
	ok = ok and Art.wall_column(true,false,true)==1 and Art.wall_column(false,false,true)==2
	ok = ok and Art.wall_column(true,true,true)==3 and Art.wall_column(true,false,false)==0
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
	print("Art atlas bounds and playback checks passed (%d textures)" % Art.SHEETS.size())
	quit(0)
