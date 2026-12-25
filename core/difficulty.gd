class_name Difficulty
extends RefCounted


const EASY := &"easy"
const NORMAL := &"normal"
const HARD := &"hard"
const ALL: Array[StringName] = [EASY, NORMAL, HARD]
const DEFAULT := NORMAL


static func ai_starting_bonus(level: StringName) -> int:
	match level:
		HARD:
			return 1000
		NORMAL:
			return 600
	return 0


static func ai_income_bonus(level: StringName) -> int:
	match level:
		HARD:
			return 150
		NORMAL:
			return 75
	return 0


static func display_name(level: StringName) -> String:
	match level:
		EASY:
			return "Easy"
		HARD:
			return "Hard"
	return "Normal"


static func blurb(level: StringName) -> String:
	match level:
		EASY:
			return "Both sides start even."
		HARD:
			return "AI gets bonus credits and attacks more."
	return "AI gets bonus credits."


static func normalise(level: StringName) -> StringName:
	return level if level in ALL else DEFAULT
