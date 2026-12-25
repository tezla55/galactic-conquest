extends TestCase


func test_auto_style_follows_family() -> void:
	equal(ControllerGlyphs.style_for(ControllerDevice.Family.XBOX_360, "auto"),
		ControllerGlyphs.Style.XBOX_360)
	equal(ControllerGlyphs.style_for(ControllerDevice.Family.PS5, "auto"),
		ControllerGlyphs.Style.PS5)
	equal(ControllerGlyphs.style_for(ControllerDevice.Family.GENERIC, "auto"),
		ControllerGlyphs.Style.GENERIC)


func test_override_style() -> void:
	equal(ControllerGlyphs.style_for(ControllerDevice.Family.XBOX, "ps5"),
		ControllerGlyphs.Style.PS5)
	equal(ControllerGlyphs.style_for(ControllerDevice.Family.PS5, "xbox360"),
		ControllerGlyphs.Style.XBOX_360)
	equal(ControllerGlyphs.style_for(ControllerDevice.Family.PS4, "nonsense"),
		ControllerGlyphs.Style.PS4, "unknown override falls back to detected family")


func test_ps_shapes() -> void:
	equal(ControllerGlyphs.shape_for(ControllerGlyphs.Style.PS5,
		ControllerGlyphs.ACTION_CONFIRM), ControllerGlyphs.Shape.CROSS)
	equal(ControllerGlyphs.shape_for(ControllerGlyphs.Style.PS4,
		ControllerGlyphs.ACTION_CANCEL), ControllerGlyphs.Shape.CIRCLE)
	equal(ControllerGlyphs.shape_for(ControllerGlyphs.Style.PS5,
		ControllerGlyphs.ACTION_WEST), ControllerGlyphs.Shape.SQUARE)
	equal(ControllerGlyphs.shape_for(ControllerGlyphs.Style.PS4,
		ControllerGlyphs.ACTION_NORTH), ControllerGlyphs.Shape.TRIANGLE)


func test_xbox_and_generic_marks() -> void:
	equal(ControllerGlyphs.face_letter(ControllerGlyphs.ACTION_CONFIRM), "A")
	equal(ControllerGlyphs.face_letter(ControllerGlyphs.ACTION_CANCEL), "B")
	equal(ControllerGlyphs.face_letter(ControllerGlyphs.ACTION_WEST), "X")
	equal(ControllerGlyphs.face_letter(ControllerGlyphs.ACTION_NORTH), "Y")
	equal(ControllerGlyphs.face_number(ControllerGlyphs.ACTION_CONFIRM), "1")
	equal(ControllerGlyphs.face_number(ControllerGlyphs.ACTION_NORTH), "4")


func test_system_and_shoulder_labels() -> void:
	equal(ControllerGlyphs.chip_text(ControllerGlyphs.Style.PS4,
		ControllerGlyphs.ACTION_HELP), "Share")
	equal(ControllerGlyphs.chip_text(ControllerGlyphs.Style.PS5,
		ControllerGlyphs.ACTION_HELP), "Create")
	equal(ControllerGlyphs.chip_text(ControllerGlyphs.Style.XBOX,
		ControllerGlyphs.ACTION_HELP), "View")
	equal(ControllerGlyphs.chip_text(ControllerGlyphs.Style.XBOX_360,
		ControllerGlyphs.ACTION_HELP), "Back")
	equal(ControllerGlyphs.chip_text(ControllerGlyphs.Style.XBOX,
		ControllerGlyphs.ACTION_MENU), "Menu")
	equal(ControllerGlyphs.chip_text(ControllerGlyphs.Style.PS5,
		ControllerGlyphs.ACTION_MENU), "Options")


func test_action_labels() -> void:
	equal(ControllerGlyphs.action_label(ControllerGlyphs.Style.PS5,
		ControllerGlyphs.ACTION_CONFIRM), "Cross")
	equal(ControllerGlyphs.action_label(ControllerGlyphs.Style.XBOX,
		ControllerGlyphs.ACTION_CONFIRM), "A")
	equal(ControllerGlyphs.action_label(ControllerGlyphs.Style.GENERIC,
		ControllerGlyphs.ACTION_CONFIRM), "1")


func test_colors_are_platform_specific() -> void:
	check(ControllerGlyphs.face_color(ControllerGlyphs.Style.PS4,
		ControllerGlyphs.ACTION_CONFIRM) != ControllerGlyphs.face_color(
			ControllerGlyphs.Style.PS5, ControllerGlyphs.ACTION_CONFIRM),
		"PS4 cross is coloured, PS5 is monochrome")
	check(ControllerGlyphs.face_color(ControllerGlyphs.Style.XBOX_360,
		ControllerGlyphs.ACTION_CONFIRM) != ControllerGlyphs.face_color(
			ControllerGlyphs.Style.XBOX, ControllerGlyphs.ACTION_CONFIRM),
		"360 A is coloured, Xbox One is monochrome")
	check(ControllerGlyphs.filled_face(ControllerGlyphs.Style.XBOX_360), "360 is filled")
	check(not ControllerGlyphs.filled_face(ControllerGlyphs.Style.PS5), "PS is outlined")
