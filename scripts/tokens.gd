class_name Tokens
extends RefCounted


const VOID := Color("06090e")
const SURFACE := Color("121214")
const SURFACE_EDGE := Color("2b2c2f")
const LANE := Color("22384d")
const LANE_ACTIVE := Color("4fc3e8")

const FRIENDLY := Color("3d8fd1")
const HOSTILE := Color("e8593a")
const NEUTRAL := Color("6d7889")

const TEXT := Color("e4e4e6")
const TEXT_DIM := Color("8a8a8d")
const WARNING := Color("e8b23a")

const SPACE_1 := 4.0
const SPACE_2 := 8.0
const SPACE_3 := 16.0
const SPACE_4 := 24.0
const SPACE_5 := 40.0

const FONT_HEAVY := preload("res://ui/fonts/Futura-Heavy.ttf")
const FONT_BOLD := preload("res://ui/fonts/Futura-Bold.ttf")
const FONT_MEDIUM := preload("res://ui/fonts/Futura-Medium.ttf")
const FONT_BOOK := preload("res://ui/fonts/Futura-Book.ttf")
const FONT_LIGHT := preload("res://ui/fonts/Futura-Light.ttf")
const FONT_TRAJAN := preload("res://ui/fonts/Trajan-Bold.ttf")
const FONT_MAP := preload("res://ui/fonts/ZeroesThree.ttf")
const FONT_SYMBOLS := preload("res://ui/fonts/GCSymbols.ttf")


static func _static_init() -> void:
	var fb: Array[Font] = [FONT_SYMBOLS]
	for f: FontFile in [FONT_HEAVY, FONT_BOLD, FONT_MEDIUM, FONT_BOOK, FONT_LIGHT,
			FONT_TRAJAN, FONT_MAP]:
		if f.fallbacks.is_empty():
			f.fallbacks = fb

const FONT_SIZE_BASE := 15
const FONT_SIZE_SMALL := 13
const FONT_SIZE_TITLE := 22

const PLANET_RADIUS := 22.0
const RING_WIDTH := 2.0
