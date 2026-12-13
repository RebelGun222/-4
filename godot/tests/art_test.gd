extends SceneTree
const Art = preload("res://art.gd")

func _initialize() -> void:
	var ok: bool = Art.validate()
	for path in ["res://assets/ash_coffer.webp","res://assets/ash_brazier.webp"]:
		var texture: Texture2D = load(path)
		var image := texture.get_image()
		ok = ok and image.get_width()<=236 and image.get_height()<=139
		ok = ok and image.get_pixel(0,0).a<0.02 and image.get_pixel(image.get_width()-1,image.get_height()-1).a<0.02
		ok = ok and image.get_used_rect().size.x>image.get_width()*0.85
	ok = ok and Art.count("ferryman","idle")==4
	ok = ok and Art.count("ferryman","death")==4
	ok = ok and Art.count("ferryman","strike")==4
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
