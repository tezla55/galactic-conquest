extends TestCase


func test_round_trips_a_real_looking_address() -> void:
	var code := JoinCode.encode("203.0.113.42", 45703)
	check(not code.is_empty(), "encodes")
	var back := JoinCode.decode(code)
	check(bool(back.get("ok", false)), "decodes")
	equal(String(back["ip"]), "203.0.113.42")
	equal(int(back["port"]), 45703)


func test_round_trips_edge_octets_and_ports() -> void:
	for pair in [["0.0.0.0", 1], ["255.255.255.255", 65535], ["127.0.0.1", 45703],
			["192.168.1.100", 1024]]:
		var ip: String = pair[0]
		var port: int = pair[1]
		var back := JoinCode.decode(JoinCode.encode(ip, port))
		equal(String(back.get("ip", "")), ip, "%s round-trips" % ip)
		equal(int(back.get("port", -1)), port, "%s:%d port round-trips" % [ip, port])


func test_code_is_grouped_and_case_insensitive_on_decode() -> void:
	var code := JoinCode.encode("10.0.0.1", 45703)
	check(code.contains("-"), "grouped for readability")
	var back := JoinCode.decode(code.to_lower())
	check(bool(back.get("ok", false)), "lowercase still decodes")
	equal(String(back["ip"]), "10.0.0.1")
	var back2 := JoinCode.decode("  %s  " % code)
	check(bool(back2.get("ok", false)), "surrounding whitespace is tolerated")


func test_rejects_malformed_input() -> void:
	check(not bool(JoinCode.decode("").get("ok", false)), "empty")
	check(not bool(JoinCode.decode("TOOSHORT").get("ok", false)), "too short")
	check(not bool(JoinCode.decode("NOTALEGALCROCKFORDSTRINGATALL!!").get("ok", false)), "garbage")
	check(not bool(JoinCode.decode("IIIIIIIIII").get("ok", false)), "excluded characters")


func test_encode_rejects_bad_addresses() -> void:
	equal(JoinCode.encode("not.an.ip", 1), "")
	equal(JoinCode.encode("1.2.3", 1), "", "only three octets")
	equal(JoinCode.encode("1.2.3.4.5", 1), "", "five octets")
	equal(JoinCode.encode("1.2.3.999", 1), "", "octet out of range")
	equal(JoinCode.encode("1.2.3.4", 0), "", "port out of range")
	equal(JoinCode.encode("1.2.3.4", 70000), "", "port out of range")


func test_every_ten_char_alphabet_string_decodes_safely() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 200:
		var s := ""
		for j in 10:
			s += JoinCode.ALPHABET[rng.randi() % JoinCode.ALPHABET.length()]
		var d := JoinCode.decode(s)
		check(d.has("ok"), "always returns a real result: %s" % s)
		if bool(d.get("ok", false)):
			check(String(d["ip"]).split(".").size() == 4, "always a 4-octet address")


func test_parse_ip_port_takes_a_vpn_address() -> void:
	var r := JoinCode.parse_ip_port("25.12.34.56")
	check(bool(r.get("ok", false)), "a plain address parses")
	equal(String(r["ip"]), "25.12.34.56")
	equal(int(r["port"]), 45703, "the default port")
	equal(String(JoinCode.decode(String(r["code"]))["ip"]), "25.12.34.56", "the code decodes back")
	var with_port := JoinCode.parse_ip_port(" 100.64.0.7:50000 ")
	equal(int(with_port["port"]), 50000, "an explicit port")


func test_parse_ip_port_rejects_junk() -> void:
	for bad in ["", "hello", "1.2.3", "300.1.1.1", "1.2.3.4:abc", "1.2.3.4:5:6", "::1"]:
		check(not bool(JoinCode.parse_ip_port(bad).get("ok", false)), "rejects '%s'" % bad)
