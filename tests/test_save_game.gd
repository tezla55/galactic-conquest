extends TestCase


const TEST_DIR := "user://saves_test"


func after_each_cleanup() -> void:
	for s in ["t1", "bad", "future"]:
		SaveGame.delete(s, TEST_DIR)
		var tmp := "%s/slot_%s.json.tmp" % [TEST_DIR, s]
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)


func test_round_trips_a_state_exactly() -> void:
	var s := ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 7, Difficulty.DEFAULT, false)
	s.turn = 5
	s.credits[Faction.REPUBLIC] = 1234
	check(SaveGame.save("t1", s, TEST_DIR), "wrote the file")
	check(SaveGame.exists("t1", TEST_DIR), "exists")
	var back := SaveGame.load_state("t1", TEST_DIR)
	check(back != null, "loads")
	equal(back.to_dict(), s.to_dict(), "the state survives the disk round trip unchanged")
	check(SaveGame.describe("t1", TEST_DIR).contains("Turn 5"), "describe names the turn")
	after_each_cleanup()


func test_missing_and_corrupt_slots_are_null_not_a_crash() -> void:
	check(SaveGame.load_state("nope", TEST_DIR) == null, "missing slot")
	check(SaveGame.describe("nope", TEST_DIR) == "", "no description for a missing slot")
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var f := FileAccess.open(TEST_DIR + "/slot_bad.json", FileAccess.WRITE)
	f.store_string("{ this is not json")
	f = null
	check(SaveGame.load_state("bad", TEST_DIR) == null, "corrupt slot")
	after_each_cleanup()


func test_overwriting_a_slot_is_atomic_and_loadable() -> void:
	var s := ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 7, Difficulty.DEFAULT, false)
	s.turn = 3
	check(SaveGame.save("t1", s, TEST_DIR), "first write")
	s.turn = 9
	check(SaveGame.save("t1", s, TEST_DIR), "overwrite")
	check(not FileAccess.file_exists(TEST_DIR + "/slot_t1.json.tmp"),
		"the temp file is renamed away, not left behind")
	var back := SaveGame.load_state("t1", TEST_DIR)
	check(back != null, "still loadable")
	equal(back.turn, 9, "the new state won")
	after_each_cleanup()


func test_a_save_from_a_newer_build_is_refused() -> void:
	var s := ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 1, Difficulty.DEFAULT, false)
	SaveGame.save("future", s, TEST_DIR)
	var path := TEST_DIR + "/slot_future.json"
	var parser := JSON.new()
	parser.parse(FileAccess.get_file_as_string(path))
	var d: Dictionary = parser.data
	d["state"]["version"] = GalaxyState.SAVE_VERSION + 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f = null
	check(SaveGame.load_state("future", TEST_DIR) == null, "won't guess at a newer format")
	after_each_cleanup()
