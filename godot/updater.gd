extends Node
## Downloads only successful main builds published by Actions to public Releases.
const API := "https://api.github.com/repos/RebelGun222/-4/releases/latest"
const DOWNLOAD_PREFIX := "https://github.com/RebelGun222/-4/releases/download/"
const MAX_ARCHIVE := 512*1024*1024
var status: String = ""
var busy: bool = false
var can_skip: bool = false
var skipped: bool = false
var active_request: HTTPRequest
var expected_bytes: int = 0
var installed: bool = false

func progress() -> float:
	if expected_bytes<=0 or not is_instance_valid(active_request): return 0.0
	return clampf(float(active_request.get_downloaded_bytes())/float(expected_bytes),0.0,1.0)

func skip() -> void:
	if not busy or not can_skip: return
	skipped=true
	if is_instance_valid(active_request):
		var request := active_request
		request.cancel_request()
		request.request_completed.emit(HTTPRequest.RESULT_REQUEST_FAILED,0,PackedStringArray(),PackedByteArray())
	else:
		finish("Обновление пропущено.")

static func ticket_path(ticket: String) -> String:
	if ticket.length()!=32 or not ticket.is_valid_hex_number(): return ""
	return "user://updates/ready-"+ticket

# A child acknowledges only after its scene, core and assets have initialized.
func acknowledge_startup() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--update-ticket="): continue
		var ticket := arg.trim_prefix("--update-ticket=")
		var path := ticket_path(ticket)
		if path.is_empty(): return
		await get_tree().create_timer(1.0).timeout
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://updates"))
		var file := FileAccess.open(path,FileAccess.WRITE)
		if file!=null:
			file.store_string(ticket)
			file.close()
		return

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

static func archive_size(path: String) -> int:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null: return -1
	var length := file.get_length()
	file.close()
	return length

static func build_number(directory: String) -> int:
	var path := directory.path_join("build-number.txt")
	if not FileAccess.file_exists(path): return 0
	var raw := FileAccess.get_file_as_string(path).strip_edges()
	return raw.to_int() if raw.is_valid_int() else 0

func fetch(url: String, timeout_seconds: float, limit: int, destination: String = "") -> Array:
	var http := HTTPRequest.new()
	add_child(http)
	active_request=http
	http.timeout=timeout_seconds
	http.body_size_limit=limit
	http.max_redirects=5
	http.download_file=destination
	var err := http.request(url,PackedStringArray(["User-Agent: CursedWatch-Updater","Accept: application/vnd.github+json"]))
	if err!=OK:
		active_request=null
		http.queue_free()
		return []
	var result: Array = await http.request_completed
	active_request=null
	http.queue_free()
	if int(result[0])!=HTTPRequest.RESULT_SUCCESS or int(result[1])!=200: return []
	return result

func finish(message: String) -> void:
	status=message
	busy=false
	can_skip=false
	expected_bytes=0

func launch(path: String, test_mode: bool = false) -> bool:
	can_skip=false
	status="Проверка запуска новой версии..."
	if OS.get_name()=="Linux":
		if OS.execute("chmod",PackedStringArray(["+x",path]))!=0: return false
	var ticket := Crypto.new().generate_random_bytes(16).hex_encode()
	var ready := ticket_path(ticket)
	if ready.is_empty(): return false
	var args := PackedStringArray(["--","--updated","--update-ticket="+ticket])
	if test_mode: args.insert(0,"--headless")
	var pid := OS.create_process(path,args,false)
	if pid<=0: return false
	var deadline := Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<deadline:
		await get_tree().create_timer(0.1).timeout
		if not OS.is_process_running(pid): break
		if FileAccess.file_exists(ready) and FileAccess.get_file_as_string(ready)==ticket:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ready))
			if test_mode:
				OS.kill(pid)
			else:
				get_tree().quit()
			return true
	if OS.is_process_running(pid): OS.kill(pid)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ready))
	return false

func reject(path: String, digest: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file!=null:
		file.store_string(digest)
		file.close()

func check() -> void:
	var platform := platform_name()
	if platform.is_empty() or OS.has_feature("editor") or OS.has_feature("debug") or DisplayServer.get_name()=="headless" or "--updated" in OS.get_cmdline_user_args():
		return
	await perform_update(platform,build_number(OS.get_executable_path().get_base_dir()),API,DOWNLOAD_PREFIX,ProjectSettings.globalize_path("user://updates"))

# The headless integration test supplies a local fixture server; the game always uses
# the fixed HTTPS GitHub endpoints above, never values from user input.
func perform_update(platform: String, current: int, api: String, download_prefix: String, root: String, test_mode: bool = false) -> void:
	busy=true
	can_skip=true
	skipped=false
	installed=false
	status="Проверка обновлений..."
	var response := await fetch(api,8.0,1024*1024)
	if skipped:
		finish("Обновление пропущено.")
		return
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
	if url!=download_prefix+tag+"/"+target_name or not digest.begins_with("sha256:") or digest.length()!=71 or size<=0 or size>MAX_ARCHIVE:
		finish("Обновление не прошло проверку метаданных.")
		return
	var target := root.path_join(tag)
	var exe := target.path_join(executable_name(platform))
	var marker := target.path_join(".verified")
	var rejected := target.path_join(".rejected")
	if FileAccess.file_exists(rejected) and FileAccess.get_file_as_string(rejected)==digest:
		finish("Новая сборка не запустилась ранее. Играем в старую.")
		return
	if FileAccess.file_exists(exe) and FileAccess.file_exists(marker) and FileAccess.get_file_as_string(marker)==digest and build_number(target)==number.to_int():
		if await launch(exe,test_mode):
			installed=true
			finish("Обновление запущено.")
			return
		reject(rejected,digest)
		finish("Новая сборка не запустилась. Возврат к текущей.")
		return
	if DirAccess.make_dir_recursive_absolute(target)!=OK:
		finish("Не удалось создать каталог обновления.")
		return
	var zip_path := root.path_join(tag+".zip.part")
	status="Загрузка сборки "+number+"..."
	expected_bytes=size
	response=await fetch(url,180.0,MAX_ARCHIVE,zip_path)
	if skipped:
		DirAccess.remove_absolute(zip_path)
		finish("Обновление пропущено.")
		return
	can_skip=false
	expected_bytes=0
	if response.is_empty() or not FileAccess.file_exists(zip_path) or archive_size(zip_path)!=size or "sha256:"+FileAccess.get_sha256(zip_path)!=digest:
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
	if await launch(exe,test_mode):
		installed=true
		finish("Обновление запущено.")
	else:
		reject(rejected,digest)
		finish("Не удалось запустить обновление. Старая версия сохранена.")
