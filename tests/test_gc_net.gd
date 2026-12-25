extends TestCase


func test_hello_assigns_the_opponent_faction_and_carries_the_initial_state() -> void:
	var net := GcNet.new()
	var seen := []
	net.joined.connect(func(host_faction, my_faction, campaign_id, state):
		seen.append([host_faction, my_faction, campaign_id, state]))
	net._ingest('{"type":"hello","host_faction":"republic","campaign_id":"clone_wars","state":{"turn":1}}\n')
	equal(seen.size(), 1, "joined fired once")
	equal(seen[0][0], &"republic", "host's own faction")
	equal(seen[0][1], &"separatist", "the joiner gets the opponent")
	equal(net.my_faction, &"separatist", "and GcNet remembers it")
	equal(seen[0][2], &"clone_wars")
	equal((seen[0][3] as Dictionary).get("turn"), 1)


func test_state_message_is_queued_via_signal() -> void:
	var net := GcNet.new()
	var seen := []
	net.state_received.connect(func(d): seen.append(d))
	net._ingest('{"type":"state","state":{"turn":3,"active_faction":"separatist"}}\n')
	equal(seen.size(), 1)
	equal((seen[0] as Dictionary).get("turn"), 3)
	equal((seen[0] as Dictionary).get("active_faction"), "separatist")


func test_intent_message_is_queued_via_signal() -> void:
	var net := GcNet.new()
	var seen := []
	net.intent_received.connect(func(a): seen.append(a))
	net._ingest('{"type":"intent","action":{"type":"move","fleet_id":"fleet_1","dest":"beta"}}\n')
	equal(seen.size(), 1)
	equal((seen[0] as Dictionary).get("type"), "move")
	equal((seen[0] as Dictionary).get("fleet_id"), "fleet_1")


func test_error_message_is_queued_via_signal() -> void:
	var net := GcNet.new()
	var seen := []
	net.error_received.connect(func(reason): seen.append(reason))
	net._ingest('{"type":"error","reason":"Not your turn yet."}\n')
	equal(seen.size(), 1)
	equal(seen[0], "Not your turn yet.")


func test_ingest_splits_multiple_messages_across_chunks() -> void:
	var net := GcNet.new()
	var states := []
	net.state_received.connect(func(d): states.append(d))
	net._ingest('{"type":"state","state":{"turn":1}}\n{"type":"state","state":')
	equal(states.size(), 1, "the complete first message fired already")
	net._ingest('{"turn":2}}\n')
	equal(states.size(), 2, "the rest of the split second message completed it")
	equal((states[1] as Dictionary).get("turn"), 2)


func test_ingest_ignores_unparsable_or_non_object_lines() -> void:
	var net := GcNet.new()
	var fired := false
	net.state_received.connect(func(_d): fired = true)
	net.intent_received.connect(func(_a): fired = true)
	net.joined.connect(func(_a, _b, _c, _d): fired = true)
	net._ingest('not json at all\n')
	net._ingest('"just a string"\n')
	net._ingest('42\n')
	net._ingest('{"type":"something_unknown"}\n')
	check(not fired, "garbage and unrecognised types are silently dropped, not crashed on")


func test_host_and_join_set_role_and_reset_state() -> void:
	var net := GcNet.new()
	net.my_faction = &"stale"
	net.peer_connected = true
	check(net.host(45899, Faction.REPUBLIC), "listens on an ephemeral test port")
	equal(net.role, GcNet.Role.HOST)
	equal(net.my_faction, Faction.REPUBLIC)
	check(not net.peer_connected, "a fresh host() call starts disconnected")
	net.close()
	equal(net.role, GcNet.Role.NONE, "close() resets role")


func test_send_without_a_connected_peer_fails_quietly() -> void:
	var net := GcNet.new()
	check(not net.send_state({"turn": 1}), "no peer yet — nothing to send to")
	check(not net.send_intent({"type": "end_turn"}), "same for an intent")


func test_already_full_reason_is_a_real_message() -> void:
	check(not GcNet.ALREADY_FULL_REASON.is_empty(), "there is a real rejection message")
	check(GcNet.ALREADY_FULL_REASON.contains("two players"), "says why, in plain language")


func test_udp_host_learns_peer_from_first_punch_hello() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.HOST
	var joins := [0]
	net.peer_joined.connect(func(): joins[0] += 1)
	net._handle_punch_hello("203.0.113.9", 41000)
	check(net.peer_connected, "the host now considers the peer connected")
	equal(joins[0], 1, "peer_joined fired once")
	net._handle_punch_hello("203.0.113.9", 41000)
	equal(joins[0], 1, "a retry from the SAME peer does not re-fire peer_joined")


func test_udp_client_connects_only_on_a_message_from_the_dialled_address() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.CLIENT
	net._remote_ip = "203.0.113.9"
	net._remote_port = 41000
	var seen := []
	net.joined.connect(func(hf, mf, cid, st): seen.append([hf, mf, cid, st]))
	net._handle_udp_datagram('{"type":"hello","host_faction":"empire","campaign_id":"galactic_civil_war","state":{}}'.to_utf8_buffer(),
		"198.51.100.1", 9999)
	check(not net.peer_connected, "a message from an unexpected address is dropped, not trusted")
	equal(seen.size(), 0)
	net._handle_udp_datagram('{"type":"hello","host_faction":"empire","campaign_id":"galactic_civil_war","state":{"turn":1}}'.to_utf8_buffer(),
		"203.0.113.9", 41000)
	check(net.peer_connected, "now connected")
	equal(seen.size(), 1)
	equal(seen[0][1], &"rebellion", "we get the opponent's faction")


func test_udp_datagram_dispatches_like_tcp_lines() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.CLIENT
	net._remote_ip = "1.2.3.4"
	net._remote_port = 9
	net.peer_connected = true
	var seen := []
	net.state_received.connect(func(d): seen.append(d))
	net._handle_udp_datagram('{"type":"state","state":{"turn":4},"_seq":0}'.to_utf8_buffer(), "1.2.3.4", 9)
	equal(seen.size(), 1)
	equal((seen[0] as Dictionary).get("turn"), 4)


func test_udp_datagram_dedupes_by_seq() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.CLIENT
	net._remote_ip = "1.2.3.4"
	net._remote_port = 9
	net.peer_connected = true
	var seen := []
	net.state_received.connect(func(d): seen.append(d))
	net._handle_udp_datagram('{"type":"state","state":{"turn":1},"_seq":5}'.to_utf8_buffer(), "1.2.3.4", 9)
	net._handle_udp_datagram('{"type":"state","state":{"turn":1},"_seq":5}'.to_utf8_buffer(), "1.2.3.4", 9)
	equal(seen.size(), 1, "the duplicate is dropped")
	net._handle_udp_datagram('{"type":"state","state":{"turn":2},"_seq":6}'.to_utf8_buffer(), "1.2.3.4", 9)
	equal(seen.size(), 2, "a genuinely new seq still comes through")
	net._handle_udp_datagram('{"type":"state","state":{"turn":99},"_seq":3}'.to_utf8_buffer(), "1.2.3.4", 9)
	equal(seen.size(), 2, "a stale/late seq (lower than the highest already seen) is dropped too")


func test_udp_datagram_ignores_traffic_from_the_wrong_address_once_connected() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.HOST
	net._remote_ip = "1.2.3.4"
	net._remote_port = 9
	net.peer_connected = true
	var seen := []
	net.intent_received.connect(func(a): seen.append(a))
	net._handle_udp_datagram('{"type":"intent","action":{"type":"end_turn"},"_seq":0}'.to_utf8_buffer(), "9.9.9.9", 1)
	equal(seen.size(), 0, "an intent from someone other than our settled peer is dropped")
	net._handle_udp_datagram('{"type":"intent","action":{"type":"end_turn"},"_seq":0}'.to_utf8_buffer(), "1.2.3.4", 9)
	equal(seen.size(), 1, "the real peer still gets through")


func test_send_udp_requires_a_bound_socket_and_a_connected_peer() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.HOST
	net._transport = GcNet.Transport.UDP
	check(not net.send_state({"turn": 1}), "no bound socket yet — fails quietly, not a crash")
	net.peer_connected = true
	check(not net.send_state({"turn": 1}), "still no socket — peer_connected alone isn't enough")


func test_relay_host_sees_the_player_arrive_and_leave() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.HOST
	net._transport = GcNet.Transport.RELAY
	var log := []
	net.peer_joined.connect(func(): log.append("joined"))
	net.disconnected.connect(func(): log.append("left"))
	net._handle_message({"type": "relay", "event": "peer_joined"})
	check(net.peer_connected, "a player is here")
	net._handle_message({"type": "relay", "event": "peer_left"})
	check(not net.peer_connected, "and gone again")
	equal(log, ["joined", "left"])
	net._handle_message({"type": "relay", "event": "peer_left"})
	equal(log.size(), 2, "a second leave is not announced twice")


func test_relay_client_is_told_when_the_game_is_unreachable() -> void:
	for event in ["no_host", "host_gone"]:
		var net := GcNet.new()
		net.role = GcNet.Role.CLIENT
		net._transport = GcNet.Transport.RELAY
		net._client_active = true
		var drops := []
		net.disconnected.connect(func(): drops.append(1))
		net._handle_message({"type": "relay", "event": event})
		equal(drops.size(), 1, "%s ends the join" % event)
	var full := GcNet.new()
	full.role = GcNet.Role.CLIENT
	full._transport = GcNet.Transport.RELAY
	full._client_active = true
	var reasons := []
	full.error_received.connect(func(r): reasons.append(r))
	full._handle_message({"type": "relay", "event": "full"})
	equal(reasons, [GcNet.ALREADY_FULL_REASON], "a third player gets the real reason")


func test_relay_host_does_not_send_before_a_player_is_there() -> void:
	var net := GcNet.new()
	net.role = GcNet.Role.HOST
	net._transport = GcNet.Transport.RELAY
	check(not net.send_state({"turn": 1}), "nothing to send to yet")
