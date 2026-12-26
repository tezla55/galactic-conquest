extends TestCase

func test_collection_members_are_read_in_order() -> void:
	var manifest := '{"mods":["b.fbmod","a.fbmod"]}'.to_utf8_buffer()
	var bytes := PackedByteArray()
	bytes.resize(16)
	bytes.encode_u32(8, 16)
	bytes.encode_u32(12, manifest.size())
	bytes.append_array(manifest)
	equal(KyberHost.collection_mods(bytes), PackedStringArray(["b.fbmod", "a.fbmod"]))
	equal(KyberHost.collection_mods(PackedByteArray([1, 2])).size(), 0, "junk gives nothing")


func test_server_arguments() -> void:
	var args := KyberHost.server_args("C:/m.json", "pw")
	check(args.has("--no-dedicated"), "the host plays too")
	equal(args[args.find("--server-password") + 1], "pw")
	equal(args[args.find("--max-players") + 1], "8")
	check(not args.has("--startup-commands"), "they crash every level change")


func test_a_missing_preset_says_why() -> void:
	var res := KyberHost.preset_mods(KyberHost.PRESET_IOI, "user://no_such_folder")
	check(String(res["reason"]) != "", "not silently empty")


func test_the_host_script_quotes_and_logs() -> void:
	var text := KyberHost.host_script("C:\\a b\\cli.exe", PackedStringArray(["--map", "x y"]),
		{"KYBER_LOG_LEVEL": "debug"}, "C:\\log 100%.txt")
	check(text.contains('set "KYBER_LOG_LEVEL=debug"'), text)
	check(text.contains('"C:\\a b\\cli.exe" "--map" "x y" > "C:\\log 100%%.txt" 2>&1'), text)
	equal(KyberHost.clean_password('a"b&c 1'), "abc1")


func test_the_game_file_comes_from_the_launcher_log() -> void:
	var text := "x [launch] - Game path: E:/Games/BF II\\kyber_starwarsbattlefrontii.exe\nmore"
	equal(KyberHost.game_path_in_log(text), "E:/Games/BF II\\kyber_starwarsbattlefrontii.exe")
	equal(KyberHost.game_path_in_log("Game path: C:/a.exe\nkyber_starwarsbattlefrontii.exe"), "")
	var args := KyberHost.server_args("m.json", "pw", "E:/k.exe")
	equal(args[args.find("--game-path") + 1], "E:/k.exe")


func _write(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _pack(members: Array) -> PackedByteArray:
	var manifest := JSON.stringify({"version": "1.0", "mods": members}).to_utf8_buffer()
	var out := PackedByteArray()
	out.resize(16)
	out.encode_u32(8, 16)
	out.encode_u32(12, manifest.size())
	out.append_array(manifest)
	return out


func test_packs_are_found_whatever_their_folder_is_called() -> void:
	var dir := "user://test_mods"
	var one := PackedByteArray([1])
	_write(dir + "/battlefront-plus-1-abc/Battlefront Plus.fbcollection", _pack(["a.fbmod"]))
	_write(dir + "/battlefront-plus-1-abc/a.fbmod", one)
	_write(dir + "/ro-xyz/Realism.fbcollection", _pack(["r.fbmod"]))
	_write(dir + "/ro-xyz/r.fbmod", one)
	_write(dir + "/loose.fbmod", one)
	var preset := KyberHost.preset_mods(KyberHost.PRESET_BF_PLUS, dir)
	equal(preset["reason"], "")
	equal(preset["mods"], PackedStringArray(["battlefront-plus-1-abc/a.fbmod"]))
	equal(KyberHost.extra_choices(dir), PackedStringArray(["Realism", "loose.fbmod"]))
	equal(KyberHost.with_extras(preset["mods"], PackedStringArray(["Realism", "loose.fbmod"]), dir),
		PackedStringArray(["battlefront-plus-1-abc/a.fbmod", "ro-xyz/r.fbmod", "loose.fbmod"]))


func _make_zip(path: String, names: Array) -> void:
	var zip := ZIPPacker.new()
	zip.open(path)
	for n: String in names:
		zip.start_file(n)
		zip.write_file(n.to_utf8_buffer())
		zip.close_file()
	zip.close()


func test_the_server_tool_installs_only_a_complete_download() -> void:
	var zip := "user://test_cli.zip"
	var dir := "user://test_cli_dir"
	_make_zip(zip, ["kyber_cli.exe"])
	check(not KyberHost.install_cli(zip, dir)["ok"], "an incomplete zip is refused")
	check(not FileAccess.file_exists(dir + "/kyber_cli.exe"), "and nothing is written")
	_make_zip(zip, KyberHost.CLI_FILES + ["extra.exe"])
	check(KyberHost.install_cli(zip, dir)["ok"], "a complete zip installs")
	for n: String in KyberHost.CLI_FILES:
		check(FileAccess.file_exists(dir + "/" + n), n + " written")
		DirAccess.remove_absolute(dir + "/" + n)
	check(not FileAccess.file_exists(dir + "/extra.exe"), "extra files are ignored")
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(zip)


func test_the_server_type_follows_the_downloaded_mod() -> void:
	var dir := "user://test_ioi_only"
	DirAccess.make_dir_recursive_absolute(dir)
	var names := ["IOI - Instant Online Improvements V702.fbmod", "IOI Collection-CompatibilityPatch-1.fbmod"]
	for n: String in names:
		FileAccess.open(dir + "/" + n, FileAccess.WRITE).store_string("x")
	check(KyberHost.usable_preset(KyberHost.PRESET_BF_PLUS, dir) == KyberHost.PRESET_IOI,
		"IOI-only players get IOI")
	check(KyberHost.usable_preset(KyberHost.PRESET_IOI, dir) == KyberHost.PRESET_IOI, "saved IOI stays")
	for n: String in names:
		DirAccess.remove_absolute(dir + "/" + n)
	check(KyberHost.usable_preset(KyberHost.PRESET_BF_PLUS, dir) == KyberHost.PRESET_BF_PLUS,
		"with neither mod the saved type stays")
	DirAccess.remove_absolute(dir)
