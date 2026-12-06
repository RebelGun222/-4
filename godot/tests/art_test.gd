extends SceneTree
const Art = preload("res://art.gd")
const FloorTiles = preload("res://floor_tiles.gd")
const Updater = preload("res://updater.gd")
const Cursor = preload("res://assets/cursor_states.svg")

func _initialize() -> void:
	var ok: bool = Art.validate()
	ok = ok and Art.count("hero_native","idle")==4
	ok = ok and Art.count("hero_native","death")==4
	ok = ok and Art.door_row(0)==0 and Art.door_row(1)==1 and Art.door_row(2)==3 and Art.door_row(3)==2
	ok = ok and Art.door_column(true,false,true)==0 and Art.door_column(false,false,true)==1
	ok = ok and Art.door_column(true,true,true)==2 and Art.door_column(true,false,false)==3
	ok = ok and Art.count("hero","axe")==8
	ok = ok and Art.count("axe_combo","reverse")==8 and Art.count("axe_combo","crush")==8
	ok = ok and Art.progress_frame("axe_combo","crush",0.625)==5
	ok = ok and Art.progress_frame("hero","death",0.0)==0
	ok = ok and Art.progress_frame("hero","death",1.0)==7
	ok = ok and Art.loop_frame("hero","idle",1.0,8.0)==0
	ok = ok and Art.count("temnogob","cast")==10
	ok = ok and Art.count("effects","trap")==8
	var floors := FloorTiles.new()
	floors.build()
	ok = ok and floors.tiles.size()==30
	ok = ok and Cursor.get_width()==640 and Cursor.get_height()==128
	ok = ok and Updater.safe_entry("bin/cursed_watch.dll") and not Updater.safe_entry("../outside") and not Updater.safe_entry("C:/outside") and not Updater.safe_entry("/outside")
	for f in range(3):
		var base: Image = floors.tiles[f*10].get_image()
		for variant in range(10):
			var image: Image = floors.tiles[f*10+variant].get_image()
			for i in range(128):
				var top := image.get_pixel(i,0)
				var bottom := base.get_pixel(i,127)
				var left := image.get_pixel(0,i)
				var right := base.get_pixel(127,i)
				ok = ok and absf(top.r-bottom.r)<0.009 and absf(top.g-bottom.g)<0.009 and absf(top.b-bottom.b)<0.009
				ok = ok and absf(left.r-right.r)<0.009 and absf(left.g-right.g)<0.009 and absf(left.b-right.b)<0.009
	var sid := FloorTiles.room_seed("0000000000000123",0,2)
	for f in range(3):
		var mosaic := floors.compose(f,sid)
		ok = ok and mosaic.get_width()==1536 and mosaic.get_height()==768
		for x in range(1,12):
			for y in range(768):
				ok = ok and mosaic.get_pixel(x*128-1,y)==mosaic.get_pixel(x*128,y)
		for y in range(1,6):
			for x in range(1536):
				ok = ok and mosaic.get_pixel(x,y*128-1)==mosaic.get_pixel(x,y*128)
		ok = ok and floors.tile_images[f*10].get_data()!=floors.tile_images[f*10+1].get_data()
	ok = ok and sid==FloorTiles.room_seed("0000000000000123",0,2)
	ok = ok and sid!=FloorTiles.room_seed("0000000000000123",0,3)
	if not ok:
		push_error("Art atlas validation failed")
		quit(1)
		return
	print("Art atlas bounds and playback checks passed (14 atlases, 30 tiles, 72-cell mosaic and cursor)")
	quit(0)
