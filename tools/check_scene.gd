extends SceneTree


func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		printerr("check_scene: main.tscn failed to load (see the SCRIPT ERROR above for the " +
			"real cause). If it says \"Identifier ... not declared,\" a class_name script needs " +
			"the global class cache rebuilt — run with --import once first.")
		quit(1)
		return
	var inst := packed.instantiate()
	if inst == null:
		printerr("check_scene: main.tscn loaded but refused to instantiate.")
		quit(1)
		return
	var ok := inst.get_script() != null and inst.has_method("_refresh")
	inst.free()
	if not ok:
		printerr("check_scene: main.tscn's script didn't attach (or is missing _refresh) — " +
			"a GDScript parse error in main.gd is almost certainly the cause. Scroll up for " +
			"the real \"SCRIPT ERROR\"/\"Failed to load script\" lines.")
		quit(1)
		return
	print("check_scene: main.tscn loads and instantiates cleanly.")
	quit(0)
