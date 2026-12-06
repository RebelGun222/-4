extends SceneTree
const Updater = preload("res://updater.gd")

func _initialize() -> void:
	call_deferred("run")

func arg(prefix: String) -> String:
	for value in OS.get_cmdline_user_args():
		if value.begins_with(prefix): return value.trim_prefix(prefix)
	return ""

func run() -> void:
	var base := arg("--fixture-url=")
	var root_path := arg("--fixture-root=")
	var old := arg("--fixture-old=")
	var platform := Updater.platform_name()
	if base.is_empty() or root_path.is_empty() or platform.is_empty() or Updater.build_number(old)!=5:
		push_error("Missing update fixture")
		quit(1)
		return
	var updater := Updater.new()
	root.add_child(updater)
	var ok := true
	await updater.perform_update(platform,5,base+"/good/latest",base+"/good/download/",root_path.path_join("good"),true)
	ok = ok and updater.installed and Updater.build_number(root_path.path_join("good/build-6"))==6
	ok = ok and FileAccess.file_exists(root_path.path_join("good/build-6/.verified"))
	# Cached release starts without another download.
	await updater.perform_update(platform,5,base+"/good/latest",base+"/good/download/",root_path.path_join("good"),true)
	ok = ok and updater.installed
	await updater.perform_update(platform,6,base+"/good/latest",base+"/good/download/",root_path.path_join("good"),true)
	ok = ok and not updater.installed and not updater.busy
	await updater.perform_update(platform,5,base+"/bad/latest",base+"/bad/download/",root_path.path_join("bad"),true)
	ok = ok and not updater.installed and not FileAccess.file_exists(root_path.path_join("bad/build-6/.verified"))
	await updater.perform_update(platform,6,base+"/crash/latest",base+"/crash/download/",root_path.path_join("crash"),true)
	ok = ok and not updater.installed and FileAccess.file_exists(root_path.path_join("crash/build-7/.rejected"))
	# A broken release is not launched repeatedly.
	await updater.perform_update(platform,6,base+"/crash/latest",base+"/crash/download/",root_path.path_join("crash"),true)
	ok = ok and not updater.installed
	await updater.perform_update(platform,5,base+"/traversal/latest",base+"/traversal/download/",root_path.path_join("traversal"),true)
	ok = ok and not updater.installed and not FileAccess.file_exists(root_path.path_join("traversal/escape.txt"))
	create_timer(0.10).timeout.connect(updater.skip)
	await updater.perform_update(platform,5,base+"/slow/latest",base+"/slow/download/",root_path.path_join("slow"),true)
	ok = ok and updater.skipped and not updater.busy and not updater.installed
	ok = ok and Updater.build_number(old)==5 and FileAccess.file_exists(old.path_join("save.fixture"))
	if not ok:
		push_error("Updater integration test failed")
		quit(1)
		return
	print("Updater transaction: two build numbers, checksum, cached start, rollback, unsafe ZIP, skip and save preservation passed")
	quit(0)
