extends TestCase


func test_note_and_as_text() -> void:
	GcLog.clear()
	GcLog.note("t", "hello")
	GcLog.note("t", "world")
	equal(GcLog.entries().size(), 2)
	var text := GcLog.as_text()
	check(text.contains("[t]  hello"), "renders tag and text")
	check(text.contains("world"), "keeps every line")


func test_ring_buffer_keeps_the_newest() -> void:
	GcLog.clear()
	for i in GcLog.MAX_ENTRIES + 50:
		GcLog.note("x", str(i))
	equal(GcLog.entries().size(), GcLog.MAX_ENTRIES, "capped")
	equal(String(GcLog.entries()[0]["text"]), "50", "oldest 50 dropped")
	equal(String(GcLog.entries()[-1]["text"]), str(GcLog.MAX_ENTRIES + 49), "newest kept")


func test_clear() -> void:
	GcLog.note("x", "y")
	GcLog.clear()
	equal(GcLog.entries().size(), 0)
	equal(GcLog.as_text(), "")
