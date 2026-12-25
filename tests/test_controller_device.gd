extends TestCase


func test_xbox_names() -> void:
	equal(ControllerDevice.family_from_strings("Xbox 360 Controller", ""),
		ControllerDevice.Family.XBOX_360, "Xbox 360")
	equal(ControllerDevice.family_from_strings("Xbox One Controller", ""),
		ControllerDevice.Family.XBOX, "Xbox One")
	equal(ControllerDevice.family_from_strings("Xbox Series X Controller", ""),
		ControllerDevice.Family.XBOX, "Xbox Series")
	equal(ControllerDevice.family_from_strings("XInput Controller", ""),
		ControllerDevice.Family.XBOX, "XInput")


func test_playstation_names() -> void:
	equal(ControllerDevice.family_from_strings("DualSense Wireless Controller", ""),
		ControllerDevice.Family.PS5, "DualSense")
	equal(ControllerDevice.family_from_strings("PS5 Controller", ""),
		ControllerDevice.Family.PS5, "PS5 generic name")
	equal(ControllerDevice.family_from_strings("DualShock 4", ""),
		ControllerDevice.Family.PS4, "DualShock 4")
	equal(ControllerDevice.family_from_strings("PS4 Controller", ""),
		ControllerDevice.Family.PS4, "PS4 generic name")


func test_vendor_guid_wins_for_sony_generic_name() -> void:
	equal(ControllerDevice.family_from_strings("Wireless Controller",
		"030000004c050000cc09000011810000"), ControllerDevice.Family.PS4,
		"Wireless Controller + Sony GUID")
	equal(ControllerDevice.family_from_strings("Wireless Controller", ""),
		ControllerDevice.Family.GENERIC, "no vendor, no family")


func test_dual_sense_product_id_beats_generic_name() -> void:
	equal(ControllerDevice.family_from_strings("Wireless Controller",
		"030000004c050000e60c000011810000"), ControllerDevice.Family.PS5,
		"DualSense product id")
	equal(ControllerDevice.family_from_strings("Controller",
		"030000004c050000cc09000011810000"), ControllerDevice.Family.PS4,
		"DualShock 4 product id")


func test_microsoft_guid() -> void:
	equal(ControllerDevice.family_from_strings("Controller",
		"030000005e040000d102000000000000"), ControllerDevice.Family.XBOX,
		"Microsoft Xbox One GUID")
	equal(ControllerDevice.family_from_strings("Controller",
		"030000005e0400008e02000000000000"), ControllerDevice.Family.XBOX_360,
		"Microsoft 360 product id")
	equal(ControllerDevice.family_from_strings("Xbox 360 Controller",
		"030000005e0400008e02000000000000"), ControllerDevice.Family.XBOX_360,
		"360 name beats Microsoft fallback")


func test_unknown_and_empty() -> void:
	equal(ControllerDevice.family_from_strings("", ""), ControllerDevice.Family.GENERIC)
	equal(ControllerDevice.family_from_strings("Some Generic Gamepad", "deadbeef"),
		ControllerDevice.Family.GENERIC)


func test_ui_accept_and_cancel_get_joypad_bindings() -> void:
	ControllerDevice._ensure_ui_joy_bindings()
	var accept_ok := false
	for e in InputMap.action_get_events("ui_accept"):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			accept_ok = true
	var cancel_ok := false
	for e in InputMap.action_get_events("ui_cancel"):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_B:
			cancel_ok = true
	check(accept_ok, "ui_accept has A/Cross")
	check(cancel_ok, "ui_cancel has B/Circle")


func test_small_mouse_jitter_does_not_leave_gamepad_mode() -> void:
	var c := ControllerDevice.new()
	c.mode = ControllerDevice.Mode.GAMEPAD
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(1, 0)
	for i in 4:
		c._input(mm)
	equal(c.mode, ControllerDevice.Mode.GAMEPAD, "tiny motion stays in gamepad mode")
	mm.relative = Vector2(12, 0)
	c._input(mm)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "real motion switches")
	c.free()


func test_single_mouse_motion_spike_does_not_switch() -> void:
	var c := ControllerDevice.new()
	c.mode = ControllerDevice.Mode.GAMEPAD
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(200, 0)
	c._input(mm)
	equal(c.mode, ControllerDevice.Mode.GAMEPAD, "one spike stays in gamepad mode")
	mm.relative = Vector2(1, 0)
	c._input(mm)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "a second event completes the switch")
	c.free()


func test_keyboard_and_mouse_click_switch_immediately() -> void:
	var c := ControllerDevice.new()
	c.mode = ControllerDevice.Mode.GAMEPAD
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_A
	c._input(key)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "key switches")
	c.mode = ControllerDevice.Mode.GAMEPAD
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	c._input(click)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "mouse click switches")
	c.free()


func test_stick_input_switches_to_gamepad() -> void:
	var c := ControllerDevice.new()
	c.mode = ControllerDevice.Mode.KEYBOARD_MOUSE
	var jm := InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_X
	jm.axis_value = 0.8
	c._input(jm)
	equal(c.mode, ControllerDevice.Mode.GAMEPAD, "stick switches to gamepad")
	c.free()


func test_unfocused_window_ignores_gamepad() -> void:
	var c := ControllerDevice.new()
	c.mode = ControllerDevice.Mode.KEYBOARD_MOUSE
	c.set_window_focused(false)
	var jb := InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	jb.pressed = true
	c._input(jb)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "button ignored while unfocused")
	var jm := InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_X
	jm.axis_value = 0.9
	c._input(jm)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "stick ignored while unfocused")
	c.set_window_focused(true)
	c._input(jb)
	equal(c.mode, ControllerDevice.Mode.GAMEPAD, "gamepad accepted after focus returns")
	c.free()


func test_a_live_match_blocks_the_pad_even_when_gc_has_focus() -> void:
	var c := ControllerDevice.new()
	c.mode = ControllerDevice.Mode.KEYBOARD_MOUSE
	c.set_window_focused(true)
	c.block_pad = true
	var jb := InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	jb.pressed = true
	c._input(jb)
	equal(c.mode, ControllerDevice.Mode.KEYBOARD_MOUSE, "pad ignored while a match is live")
	c.block_pad = false
	c._input(jb)
	equal(c.mode, ControllerDevice.Mode.GAMEPAD, "pad works again once the match is over")
	c.free()
