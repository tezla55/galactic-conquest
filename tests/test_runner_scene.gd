extends Node


func _ready() -> void:
	print("")
	print("=== Galactic Conquest test suite ===")
	var report := TestRunner.run_all()
	for line in report["lines"]:
		print(line)
	if not report["passed"]:
		push_error("Test suite failed. See the Output panel.")
	print("=== Close this window to return to the editor. ===")
