extends TestCase


func test_script_names_every_window_and_stops_by_itself() -> void:
	var text := WindowKeeper.script_text(WindowKeeper.IMAGES, 90)
	for image in WindowKeeper.IMAGES:
		check(text.contains("'%s'" % image), "watches %s" % image)
	check(text.contains("AddSeconds(90)"), "gives up after the time asked")
	check(text.contains("ShowWindowAsync($h, 7)"), "minimises without activating")


func test_each_window_is_only_minimised_once() -> void:
	var text := WindowKeeper.script_text(WindowKeeper.IMAGES, 30)
	check(text.contains("$seen.ContainsKey"), "a window the player restores is left alone")


func test_the_script_ends_when_its_stop_file_appears() -> void:
	var text := WindowKeeper.script_text(WindowKeeper.IMAGES, 150, "C:/x/gc.stop")
	check(text.contains("Test-Path -LiteralPath 'C:/x/gc.stop'"), "checks the stop file every pass")
	check(text.contains("break"), "and leaves the loop")
	check(not WindowKeeper.script_text(WindowKeeper.IMAGES, 150).contains("Test-Path"), "no stop file, no check")
