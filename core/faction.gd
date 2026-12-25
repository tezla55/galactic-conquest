class_name Faction
extends RefCounted


const REPUBLIC := &"republic"
const SEPARATIST := &"separatist"
const EMPIRE := &"empire"
const REBELLION := &"rebellion"
const FIRST_ORDER := &"first_order"
const RESISTANCE := &"resistance"
const NEUTRAL := &"neutral"

const ALL: Array[StringName] = [REPUBLIC, SEPARATIST, EMPIRE, REBELLION, FIRST_ORDER, RESISTANCE]


static func display_name(faction: StringName) -> String:
	match faction:
		REPUBLIC:
			return "Galactic Republic"
		SEPARATIST:
			return "Separatist Alliance"
		EMPIRE:
			return "Galactic Empire"
		REBELLION:
			return "Rebel Alliance"
		FIRST_ORDER:
			return "First Order"
		RESISTANCE:
			return "The Resistance"
		NEUTRAL:
			return "Unaligned"
	return "Unknown"


static func sentence_name(faction: StringName) -> String:
	return "Rebel Alliance" if faction == REBELLION else short_name(faction)


static func short_name(faction: StringName) -> String:
	match faction:
		REPUBLIC:
			return "Republic"
		SEPARATIST:
			return "CIS"
		EMPIRE:
			return "Empire"
		REBELLION:
			return "Rebels"
		FIRST_ORDER:
			return "First Order"
		RESISTANCE:
			return "Resistance"
		NEUTRAL:
			return "Unaligned"
	return "Unknown"


static func opponent(faction: StringName) -> StringName:
	match faction:
		REPUBLIC:
			return SEPARATIST
		SEPARATIST:
			return REPUBLIC
		EMPIRE:
			return REBELLION
		REBELLION:
			return EMPIRE
		FIRST_ORDER:
			return RESISTANCE
		RESISTANCE:
			return FIRST_ORDER
	return NEUTRAL


static func is_playable(faction: StringName) -> bool:
	return faction in ALL


static func is_light_side(faction: StringName) -> bool:
	return faction == REPUBLIC or faction == REBELLION or faction == RESISTANCE


static func is_dark_side(faction: StringName) -> bool:
	return faction == SEPARATIST or faction == EMPIRE or faction == FIRST_ORDER


static func team_side(faction: StringName) -> int:
	if is_light_side(faction):
		return 1
	if is_dark_side(faction):
		return 2
	return 0
