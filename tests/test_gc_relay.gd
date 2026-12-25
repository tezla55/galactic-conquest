extends TestCase


func test_codes_are_typeable_and_distinct() -> void:
	var a := GcRelay.new_code()
	equal(a.length(), 8)
	for ch in a:
		check(GcRelay.CODE_ALPHABET.contains(ch), "only unambiguous characters: %s" % ch)
	check(a != GcRelay.new_code(), "random")
	equal(GcRelay.new_key().length(), 32, "host key: 16 random bytes as hex")


func test_typed_codes_are_forgiving_but_strict_about_content() -> void:
	equal(GcRelay.normalise_code(" abcd-2345 "), "ABCD2345")
	equal(GcRelay.normalise_code("ABCD234"), "", "too short")
	equal(GcRelay.normalise_code("ABCD234O"), "", "O is never issued")
	equal(GcRelay.normalise_code(""), "")


func test_relay_addresses_use_tls_except_on_this_machine() -> void:
	equal(GcRelay.normalise_base("gc-relay.me.workers.dev/"), "wss://gc-relay.me.workers.dev")
	equal(GcRelay.normalise_base("https://gc-relay.me.workers.dev"), "wss://gc-relay.me.workers.dev")
	equal(GcRelay.normalise_base("ws://gc-relay.me.workers.dev"), "wss://gc-relay.me.workers.dev", "never plaintext over the internet")
	equal(GcRelay.normalise_base("http://127.0.0.1:8787"), "ws://127.0.0.1:8787")
	equal(GcRelay.normalise_base("   "), "")


func test_room_urls_put_the_key_only_on_the_host_side() -> void:
	equal(GcRelay.room_url("x.dev", "ABCD2345"), "wss://x.dev/r/ABCD2345")
	equal(GcRelay.room_url("x.dev", "ABCD2345", "00ff"), "wss://x.dev/r/ABCD2345?host=00ff")


func test_only_a_host_publishes() -> void:
	var r := GcRelay.new()
	r.publish({"turn": 1})
	equal(r.take_view(), {}, "an idle link holds nothing")
