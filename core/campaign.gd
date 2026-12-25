class_name CampaignDef
extends RefCounted


var id: StringName = &""
var display_name: String = ""
var era: StringName = &""
var factions: Array[StringName] = []
var light_side: StringName = &""
var planets_path: String = ""
var maps_path: String = ""
var cross_era: bool = false
var offline_only: bool = false

const LAYOUT_CENTER := Vector2(500.0, 400.0)
const LAYOUT_HALF := Vector2(400.0, 330.0)


static func from_dict(d: Dictionary) -> CampaignDef:
	var c := CampaignDef.new()
	c.id = StringName(d.get("id", ""))
	c.display_name = String(d.get("display_name", ""))
	c.era = StringName(d.get("era", ""))
	for f in d.get("factions", []):
		c.factions.append(StringName(f))
	c.light_side = StringName(d.get("light_side", c.factions[0] if not c.factions.is_empty() else ""))
	c.planets_path = String(d.get("planets", ""))
	c.maps_path = String(d.get("maps", ""))
	c.cross_era = bool(d.get("cross_era", false))
	c.offline_only = bool(d.get("offline_only", false))
	return c


static func layout_from_position(pos: Vector2) -> Vector2:
	return Vector2((pos.x - LAYOUT_CENTER.x) / LAYOUT_HALF.x, (LAYOUT_CENTER.y - pos.y) / LAYOUT_HALF.y)


func other_faction(faction: StringName) -> StringName:
	for f in factions:
		if f != faction:
			return f
	return Faction.NEUTRAL
