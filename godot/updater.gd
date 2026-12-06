extends Node
## Downloads only successful main builds published by Actions to public Releases.
const API := "https://api.github.com/repos/RebelGun222/-4/releases/latest"
const DOWNLOAD_PREFIX := "https://github.com/RebelGun222/-4/releases/download/"
const MAX_ARCHIVE := 512*1024*1024
var status: String = ""
var busy: bool = false

static func platform_name() -> String:
	match OS.get_name():
		"Windows": return "windows"
		"Linux": return "linux"
	return ""

static func executable_name(platform: String) -> String:
	return "CursedWatch.exe" if platform=="windows" else "CursedWatch.x86_64"

static func safe_entry(name: String) -> bool:
	if name.is_empty() or name.begins_with("/") or name.contains("\\") or name.contains(":"):
		return false
	for part in name.trim_suffix("/").split("/"):
		if part.is_empty() or part=="." or part=="..": return false
	return true

static func build_number(directory: String) -> int:
	var path := directory.path_join("build-number.txt")
	if not FileAccess.file_exists(path): return 0
	var raw := FileAccess.get_file_as_string(path).strip_edges()
	return raw.to_int() if raw.is_valid_int() else 0

func fetch(url: String, timeout_seconds: float, limit: int, destination: String = "") -> Array:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout=timeout_seconds
	http.body_size_limit=limit
	http.max_redirects=5
	http.download_file=destination
	var err := http.request(url,PackedStringArray(["User-Agent: CursedWatch-Updater","Accept: application/vnd.github+json"]))
	if err!=OK:
		http.queue_free()
		return []
	var result: Array = await http.request_completed
	http.queue_free()
	if int(result[0])!=HTTPRequest.RESULT_SUCCESS or int(result[1])!=200: return []
	return result

func finish(message: String) -> void:
	status=message
	busy=false

func launch(path: String) -> bool:
	if OS.get_name()=="Linux":
		if OS.execute("chmod",PackedStringArray(["+x",path]))!=0: return false
	var pid := OS.create_process(path,PackedStringArray(["--","--updated"]),false)
	if pid<=0: return false
	get_tree().quit()
	return true

func check() -> void:
	var platform := platform_name()
	if platform.is_empty() or OS.has_feature("editor") or OS.has_feature("debug") or DisplayServer.get_name()=="headless" or "--updated" in OS.get_cmdline_user_args():
		return
	busy=true
	status="Проверка обновлений..."
	var current := build_number(OS.get_executable_path().get_base_dir())
	var response := await fetch(API,8.0,1024*1024)
	if response.is_empty():
		finish("Обновления недоступны. Играем в текущую версию.")
		return
	var release = JSON.parse_string(response[3].get_string_from_utf8())
	if not release is Dictionary or bool(release.get("draft",true)) or bool(release.get("prerelease",true)):
		finish("Подходящей сборки нет.")
		return
	var tag := str(release.get("tag_name",""))
	var number := tag.trim_prefix("build-")
	if not tag.begins_with("build-") or not number.is_valid_int() or number.to_int()<=current:
		finish("Установлена актуальная версия.")
		return
	var target_name := "cursed-watch-%s-x86_64.zip" % platform
	var asset: Dictionary = {}
	for entry in release.get("assets",[]):
		if entry is Dictionary and str(entry.get("name",""))==target_name:
			asset=entry
			break
	var url := str(asset.get("browser_download_url",""))
	var digest := str(asset.get("digest",""))
	var size := int(asset.get("size",0))
	if url!=DOWNLOAD_PREFIX+tag+"/"+target_name or not digest.begins_with("sha256:") or digest.length()!=71 or size<=0 or size>MAX_ARCHIVE:
		finish("Обновление не прошло проверку метаданных.")
		return
	var root := ProjectSettings.globalize_path("user://updates")
	var target := root.path_join(tag)
	var exe := target.path_join(executable_name(platform))
	var marker := target.path_join(".verified")
	if FileAccess.file_exists(exe) and FileAccess.file_exists(marker) and FileAccess.get_file_as_string(marker)==digest and build_number(target)==number.to_int():
		if launch(exe): return
	if DirAccess.make_dir_recursive_absolute(target)!=OK:
		finish("Не удалось создать каталог обновления.")
		return
	var zip_path := root.path_join(tag+".zip.part")
	status="Загрузка сборки "+number+"..."
	response=await fetch(url,180.0,MAX_ARCHIVE,zip_path)
	if response.is_empty() or not FileAccess.file_exists(zip_path) or "sha256:"+FileAccess.get_sha256(zip_path)!=digest:
		DirAccess.remove_absolute(zip_path)
		finish("Ошибка загрузки или контрольной суммы. Старая версия сохранена.")
		return
	status="Установка обновления..."
	var zip := ZIPReader.new()
	if zip.open(zip_path)!=OK:
		DirAccess.remove_absolute(zip_path)
		finish("Повреждённый архив.")
		return
	var ok := true
	var entries := zip.get_files()
	if entries.size()>2048: ok=false
	for name in entries:
		if not safe_entry(name): ok=false
	if ok:
		for name in entries:
			if name.ends_with("/"): continue
			var path := target.path_join(name)
			if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:
				ok=false
				break
			var file := FileAccess.open(path,FileAccess.WRITE)
			if file==null:
				ok=false
				break
			file.store_buffer(zip.read_file(name))
			file.close()
	zip.close()
	DirAccess.remove_absolute(zip_path)
	if not ok or not FileAccess.file_exists(exe) or build_number(target)!=number.to_int():
		finish("Сборка не прошла проверку установки.")
		return
	var verified := FileAccess.open(marker,FileAccess.WRITE)
	if verified==null:
		finish("Не удалось подтвердить установку.")
		return
	verified.store_string(digest)
	verified.close()
	if not launch(exe):
		finish("Не удалось запустить обновление. Старая версия сохранена.")
