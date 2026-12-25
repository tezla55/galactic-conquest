class_name TestCase
extends RefCounted


var failures: Array[String] = []
var assertions: int = 0
var _current: String = ""


func begin(test_name: String) -> void:
	_current = test_name


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append("%s: %s" % [_current, message])


func equal(actual: Variant, expected: Variant, message: String = "") -> void:
	assertions += 1
	if actual != expected:
		var detail := "expected %s, got %s" % [str(expected), str(actual)]
		if message != "":
			detail = "%s (%s)" % [message, detail]
		failures.append("%s: %s" % [_current, detail])


func not_null(value: Variant, message: String = "value was null") -> void:
	check(value != null, message)


func is_null(value: Variant, message: String = "value was not null") -> void:
	check(value == null, message)
