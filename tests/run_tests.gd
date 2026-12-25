extends SceneTree


func _initialize() -> void:
	var report := TestRunner.run_all()
	for line in report["lines"]:
		print(line)
	quit(0 if report["passed"] else 1)
