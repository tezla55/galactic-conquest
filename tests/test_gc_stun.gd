extends TestCase


func test_build_binding_request_shape() -> void:
	var req := GcStun.build_binding_request()
	var packet: PackedByteArray = req["packet"]
	var txn: PackedByteArray = req["transaction_id"]
	equal(packet.size(), 20, "header only, no attributes")
	equal(packet[0], 0x00, "type high byte")
	equal(packet[1], 0x01, "type low byte — Binding Request")
	equal(packet[2], 0x00, "length high byte")
	equal(packet[3], 0x00, "length low byte — zero attributes")
	equal(packet[4], 0x21, "magic cookie byte 0")
	equal(packet[5], 0x12, "magic cookie byte 1")
	equal(packet[6], 0xA4, "magic cookie byte 2")
	equal(packet[7], 0x42, "magic cookie byte 3")
	equal(txn.size(), 12, "a 12-byte transaction id")
	equal(packet.slice(8, 20), txn, "the transaction id is embedded in the packet")

	var req2 := GcStun.build_binding_request()
	check((req2["transaction_id"] as PackedByteArray) != txn, "two requests don't reuse the same transaction id")


func _txn(seed_start: int) -> PackedByteArray:
	var b := PackedByteArray()
	for i in 12:
		b.append((seed_start + i) % 256)
	return b


func test_parses_xor_mapped_address() -> void:
	var txn := _txn(1)
	var packet := PackedByteArray([
		0x01, 0x01,
		0x00, 0x0C,
		0x21, 0x12, 0xA4, 0x42,
	])
	packet.append_array(txn)
	packet.append_array(PackedByteArray([
		0x00, 0x20,
		0x00, 0x08,
		0x00, 0x01,
		0xEB, 0x7E,
		0xEA, 0x12, 0xD5, 0x47,
	]))
	var r := GcStun.parse_binding_response(packet, txn)
	check(bool(r.get("ok", false)), "parses as ok")
	equal(String(r.get("ip", "")), "203.0.113.5")
	equal(int(r.get("port", 0)), 51820)


func test_falls_back_to_legacy_mapped_address() -> void:
	var txn := _txn(50)
	var packet := PackedByteArray([
		0x01, 0x01,
		0x00, 0x0C,
		0x21, 0x12, 0xA4, 0x42,
	])
	packet.append_array(txn)
	packet.append_array(PackedByteArray([
		0x00, 0x01,
		0x00, 0x08,
		0x00, 0x01,
		0x30, 0x39,
		0xC6, 0x33, 0x64, 0x07,
	]))
	var r := GcStun.parse_binding_response(packet, txn)
	check(bool(r.get("ok", false)), "parses as ok")
	equal(String(r.get("ip", "")), "198.51.100.7")
	equal(int(r.get("port", 0)), 12345)


func test_prefers_xor_mapped_address_when_both_present() -> void:
	var txn := _txn(90)
	var packet := PackedByteArray([
		0x01, 0x01,
		0x00, 0x18,
		0x21, 0x12, 0xA4, 0x42,
	])
	packet.append_array(txn)
	packet.append_array(PackedByteArray([
		0x00, 0x01, 0x00, 0x08, 0x00, 0x01, 0x00, 0x00, 0x01, 0x02, 0x03, 0x04,
		0x00, 0x20, 0x00, 0x08, 0x00, 0x01, 0xEB, 0x7E, 0xEA, 0x12, 0xD5, 0x47,
	]))
	var r := GcStun.parse_binding_response(packet, txn)
	equal(String(r.get("ip", "")), "203.0.113.5", "the XOR attribute wins")
	equal(int(r.get("port", 0)), 51820)


func test_rejects_error_response() -> void:
	var txn := _txn(3)
	var packet := PackedByteArray([0x01, 0x11, 0x00, 0x00, 0x21, 0x12, 0xA4, 0x42])
	packet.append_array(txn)
	var r := GcStun.parse_binding_response(packet, txn)
	check(not bool(r.get("ok", false)), "a Binding Error Response is not ok")


func test_rejects_mismatched_transaction() -> void:
	var txn := _txn(1)
	var packet := PackedByteArray([0x01, 0x01, 0x00, 0x00, 0x21, 0x12, 0xA4, 0x42])
	packet.append_array(txn)
	var r := GcStun.parse_binding_response(packet, _txn(200))
	check(not bool(r.get("ok", false)), "a reply to a DIFFERENT request is rejected, not accepted as ours")


func test_rejects_bad_magic_cookie() -> void:
	var txn := _txn(1)
	var packet := PackedByteArray([0x01, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00])
	packet.append_array(txn)
	var r := GcStun.parse_binding_response(packet, txn)
	check(not bool(r.get("ok", false)), "not a STUN message at all without the magic cookie")


func test_rejects_too_short_and_truncated() -> void:
	check(not bool(GcStun.parse_binding_response(PackedByteArray(), _txn(1)).get("ok", false)), "empty packet")
	var short_header := PackedByteArray([0x01, 0x01, 0x00, 0x00, 0x21, 0x12, 0xA4])
	check(not bool(GcStun.parse_binding_response(short_header, _txn(1)).get("ok", false)), "under 20 bytes")

	var txn := _txn(1)
	var truncated := PackedByteArray([0x01, 0x01, 0x00, 0x0C, 0x21, 0x12, 0xA4, 0x42])
	truncated.append_array(txn)
	check(not bool(GcStun.parse_binding_response(truncated, txn).get("ok", false)), "declared attribute length with no attribute bytes")


func test_rejects_ipv6_address_attribute() -> void:
	var txn := _txn(1)
	var packet := PackedByteArray([0x01, 0x01, 0x00, 0x0C, 0x21, 0x12, 0xA4, 0x42])
	packet.append_array(txn)
	packet.append_array(PackedByteArray([0x00, 0x20, 0x00, 0x08, 0x00, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]))
	var r := GcStun.parse_binding_response(packet, txn)
	check(not bool(r.get("ok", false)), "IPv6 isn't supported — rejected, not misparsed")


func test_public_servers_list_is_non_empty() -> void:
	check(not GcStun.PUBLIC_SERVERS.is_empty(), "at least one fallback STUN server is configured")
	for s in GcStun.PUBLIC_SERVERS:
		check(not String(s.get("host", "")).is_empty() and int(s.get("port", 0)) > 0, "each entry is a real host:port")
