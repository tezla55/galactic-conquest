#!/usr/bin/env python3
"""Generates the three cross-era ("Galactic War") campaigns from the existing, verified
single-era data. Run from the repo root:

    python tools/build_cross_era.py

Writes data/campaigns/cross_<era>/{planets,maps}.json and (re)writes the three cross
entries in data/campaigns.json. The output is committed; EDIT THIS FILE, not the output.

Design (the user's spec):
  * The player picks an era, then one of that era's two factions; the AI plays the other.
  * Every non-home world from all three campaigns is on the map (12 worlds). Only the
    chosen era's two HOME worlds appear, as the two capitals.
  * Offline-only: the battle panel shows Instant Action settings, nothing is sent to KYBER.
  * A neutral world's Galactic Assault is replaced by Blast / Co-op (a GA map is built around
    its native factions, e.g. Naboo's CIS MTT, so it makes no sense cross-era). Home worlds
    keep their era-native Galactic Assault.
  * Space lanes are unchanged: the chosen era's capital-ship boarding co-op (GCW uses the
    offline MC85 / First Order Star Destroyer co-ops).

Nothing here invents a map: every entry is copied from a catalog verified against real KYBER
exports, with only `trigger` / `held_by` re-pointed (held_by is mapped light<->light,
dark<->dark onto the chosen era's own two factions).
"""
import json
import math
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")

CENTER = (500.0, 400.0)
HALF = (400.0, 330.0)

ERAS = {
	"clone_wars": ("clone_wars", "kamino", "geonosis", "republic", "separatist", "Clone Wars"),
	"galactic_civil_war": ("galactic_civil_war", "hoth", "death_star_ii", "rebellion", "empire", "Galactic Civil War"),
	"sequel_era": ("sequel_era", "crait", "starkiller_base", "resistance", "first_order", "First Order / Resistance"),
}

DARK = {"separatist", "empire", "first_order"}
LIGHT = {"republic", "rebellion", "resistance"}

LAYOUT_CONSTS = {"clone_wars": "GALAXY_LAYOUT", "galactic_civil_war": "GCW_LAYOUT", "sequel_era": "SEQUEL_LAYOUT"}
SHARED = ["naboo", "kashyyyk", "felucia", "endor", "bespin", "kessel", "scarif", "tatooine",
	"yavin_iv", "jakku", "takodana", "ajan_kloss"]
MAP_SPREAD = (13.6, 5.6)

NEUTRALS = {
	"naboo": [("clone_wars", "naboo_supremacy", {}),
		("clone_wars", "naboo_blast", {"trigger": "garrison", "held_by": None})],
	"kashyyyk": [("clone_wars", "kashyyyk_supremacy", {}),
		("clone_wars", "kashyyyk_blast", {"trigger": "garrison", "held_by": None})],
	"felucia": [("clone_wars", "felucia_supremacy", {}), ("clone_wars", "felucia_coop", {})],
	"endor": [("galactic_civil_war", "endor_blast", {"trigger": "any", "held_by": None})],
	"bespin": [("galactic_civil_war", "bespin_blast", {})],
	"kessel": [("galactic_civil_war", "kessel_blast", {}),
		("galactic_civil_war", "kessel_coop", {"held_by": "@dark"}),
		("galactic_civil_war", "kessel_extraction", {"held_by": "@light"})],
	"scarif": [("galactic_civil_war", "scarif_supremacy", {}),
		("galactic_civil_war", "scarif_coop", {"held_by": "@dark"})],
	"yavin_iv": [("galactic_civil_war", "yavin_blast", {})],
	"tatooine": [("galactic_civil_war", "tatooine_supremacy", {}),
		("galactic_civil_war", "tatooine_coop", {"held_by": "@dark"}),
		("galactic_civil_war", "tatooine_blast", {"trigger": "garrison", "held_by": "@light"})],
	"jakku": [("sequel_era", "jakku_supremacy", {}), ("sequel_era", "jakku_blast", {}),
		("sequel_era", "jakku_coop", {"held_by": "@light"})],
	"takodana": [("sequel_era", "takodana_supremacy", {}), ("sequel_era", "takodana_blast", {}),
		("sequel_era", "takodana_coop", {"held_by": "@light"})],
	"ajan_kloss": [("sequel_era", "ajankloss_supremacy", {}),
		("sequel_era", "ajankloss_coop", {"held_by": "@light"})],
}

LANE_COOP_KEYS = {
	"clone_wars": ["coop_venator_defend", "coop_venator_attack", "coop_dreadnought_defend", "coop_dreadnought_attack"],
	"galactic_civil_war": ["coop_mc85_defend", "coop_mc85_attack", "coop_fosd_defend", "coop_fosd_attack"],
	"sequel_era": ["coop_mc85_defend", "coop_mc85_attack", "coop_fosd_defend", "coop_fosd_attack"],
}


def load(path):
	with open(os.path.join(DATA, path), encoding="utf-8") as f:
		return json.load(f)


def dump(path, obj):
	full = os.path.join(DATA, path)
	os.makedirs(os.path.dirname(full), exist_ok=True)
	text = json.dumps(obj, indent=2, ensure_ascii=False)
	str_re = r'"(?:[^"\\]|\\.)*"'
	text = re.sub(r'\[\s*(' + str_re + r'(?:,\s*' + str_re + r')*)\s*\]',
		lambda m: "[" + re.sub(r',\s+(?=")', ", ", m.group(1)) + "]", text)
	with open(full, "w", encoding="utf-8", newline="\n") as f:
		f.write(text + "\n")


def to_xy(nx, ny):
	return round(CENTER[0] + nx * HALF[0], 2), round(CENTER[1] - ny * HALF[1], 2)


def parse_layouts():
	"""{const name: {planet id: (nx, ny)}} read from scripts/main.gd."""
	with open(os.path.join(ROOT, "scripts", "main.gd"), encoding="utf-8") as f:
		text = f.read()
	out = {}
	for name in LAYOUT_CONSTS.values():
		start = text.index("const %s := {" % name)
		end = text.index(chr(10) + "}", start)
		block = text[start:end]
		out[name] = {m.group(1): (float(m.group(2)), float(m.group(3)))
			for m in re.finditer(r'&"([a-z_0-9]+)":\s*Vector2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)', block)}
	return out


def build_layout(src_id, light_home, dark_home, layouts):
	"""Each world's position from the campaign it belongs to (homes from the chosen era)."""
	pos = {}
	for era, const in LAYOUT_CONSTS.items():
		for pid in SHARED:
			if pid in layouts[const] and pid not in pos:
				pos[pid] = layouts[const][pid]
	for home in (light_home, dark_home):
		pos[home] = layouts[LAYOUT_CONSTS[src_id]][home]
	return pos


MIN_ROUTES = 3
MAX_ROUTES = 5
MAX_LENGTH = 11.0
LONG_LENGTH = 16.0
CLEARANCE = 0.8
MIN_ANGLE = 17.0
HOP = 3.6


NUDGE = {
	"kamino": (52.0, 439.6),
	"bespin": (920.0, 497.0),
	"kashyyyk": (660.0, 150.0),
	"jakku": (292.0, 232.0),
	"tatooine": (700.0, 594.7),
	"endor": (272.0, 431.5),
	"takodana": (302.0, 631.0),
	"death_star_ii": (112.0, 482.0),
	"crait": (560.0, 622.0),
	"felucia": (576.0, 492.0),
}
REMOVED = [("endor", "takodana"), ("takodana", "tatooine"), ("geonosis", "tatooine"),
	("felucia", "hoth"), ("hoth", "scarif"),
	("crait", "yavin_iv"), ("naboo", "starkiller_base")]
ERA_NUDGE = {"crait": {"takodana": (330.0, 631.0)}}
ADDED = {("bespin", "scarif"): 1}
ERA_ADDED = {"hoth": {("scarif", "tatooine"): 1}, "crait": {("endor", "takodana"): 1}}
EXTRA_LINKS = [("jakku", "ajan_kloss_naboo_space_3")]
NODE_COUNT = {("bespin", "tatooine"): 1, ("crait", "takodana"): 1}
SHARED_NODE = "endor_kessel_space"
FELUCIA_NODE = ("felucia_takodana_space", (477.0, 528.0))
SHARED_NODE_AT = (376.0, 474.0)
YAVIN_BRANCH = ("kashyyyk_naboo_space", (530.0, 216.0), ["kashyyyk", "naboo", "yavin_iv"])
ARCS = {
	("ajan_kloss", "naboo"): [(498.0, -121.0), (420.0, -62.0), (386.0, 74.0)],
	("ajan_kloss", "geonosis"): [(705.0, -127.0), (817.0, -55.0), (901.0, 94.0)],
	("ajan_kloss", "kashyyyk"): [(668.0, -48.0), (705.0, 40.0)],
	("ajan_kloss", "scarif"): [(742.0, -72.0), (816.0, 72.0)],
	("ajan_kloss", "starkiller_base"): [(433.0, -158.0), (359.0, -120.0)],
}
KAMINO_PATHS = {
	"kamino_jakku_space": ((172.0, 378.0), ["kamino", "jakku"]),
	"kamino_space": ((172.0, 522.0), ["kamino", "endor", "takodana"]),
}


TRUNK_ROADS = [("crait", "takodana"), ("takodana", "tatooine"), ("takodana", "felucia"),
	("kashyyyk", "naboo"),
	("endor", "kessel"), ("ajan_kloss", "geonosis"), ("felucia", "hoth")]


def _crosses(p1, p2, p3, p4):
	def o(a, b, c):
		return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
	return o(p3, p4, p1) * o(p3, p4, p2) < 0 and o(p1, p2, p3) * o(p1, p2, p4) < 0


def _distance_to_segment(p, a, b):
	dx, dy = b[0] - a[0], b[1] - a[1]
	t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
	return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def route_edges(pos, homes):
	"""A planar web of paths over the fixed world positions, with choices everywhere: short paths
	first (the Gabriel graph's), then more until every world has MIN_ROUTES where geometry allows."""
	ids = sorted(pos)
	w = {i: (pos[i][0] * MAP_SPREAD[0], pos[i][1] * MAP_SPREAD[1]) for i in ids}
	length = lambda e: math.hypot(w[e[0]][0] - w[e[1]][0], w[e[0]][1] - w[e[1]][1])
	pairs = sorted([(a, b) for n, a in enumerate(ids) for b in ids[n + 1:]], key=length)
	edges = []
	degree = {i: 0 for i in ids}

	def angle(at, x, y):
		a = math.atan2(w[x][1] - w[at][1], w[x][0] - w[at][0])
		b = math.atan2(w[y][1] - w[at][1], w[y][0] - w[at][0])
		d = abs(math.degrees(a - b)) % 360
		return min(d, 360 - d)

	def fits(e, min_angle):
		a, b = e
		if e in edges or degree[a] >= MAX_ROUTES or degree[b] >= MAX_ROUTES:
			return False
		if any(_distance_to_segment(w[c], w[a], w[b]) < CLEARANCE for c in ids if c not in e):
			return False
		for c, d in edges:
			if len({a, b, c, d}) == 4 and _crosses(w[a], w[b], w[c], w[d]):
				return False
			for at, other in ((a, b), (b, a)):
				if at in (c, d) and angle(at, other, d if at == c else c) < min_angle:
					return False
		return True

	def add(e):
		edges.append(e)
		degree[e[0]] += 1
		degree[e[1]] += 1

	for home in homes:
		for e in pairs:
			if degree[home] >= MIN_ROUTES:
				break
			if home in e and fits(e, MIN_ANGLE):
				add(e)
	for a, b in TRUNK_ROADS:
		road = (a, b) if a < b else (b, a)
		if road[0] in pos and road[1] in pos and fits(road, 9.0):
			add(road)
	for e in pairs:
		a, b = e
		mx, my = (w[a][0] + w[b][0]) / 2, (w[a][1] + w[b][1]) / 2
		r2 = (length(e) / 2) ** 2
		if all(((w[c][0] - mx) ** 2 + (w[c][1] - my) ** 2) >= r2 - 1e-9 for c in ids if c not in e) \
				and length(e) <= LONG_LENGTH and fits(e, MIN_ANGLE):
			add(e)
	for limit, min_angle in ((MAX_LENGTH, MIN_ANGLE), (LONG_LENGTH, MIN_ANGLE), (LONG_LENGTH, 11.0)):
		for world in sorted(ids, key=lambda i: (i not in homes, degree[i], i)):
			for e in pairs:
				if degree[world] >= MIN_ROUTES:
					break
				if world in e and length(e) <= limit and fits(e, min_angle):
					add(e)
	for _ in range(len(ids)):
		cut = _split_by_losing_one(ids, edges)
		if cut is None:
			break
		gone, side = cut
		bridge = next((e for e in pairs if gone not in e and len(set(e) & side) == 1 and fits(e, 9.0)), None)
		assert bridge is not None, "cannot route around " + gone
		add(bridge)
	for e in pairs:
		if length(e) <= 7.0 and degree[e[0]] < 4 and degree[e[1]] < 4 and fits(e, 28.0):
			add(e)

	_check_routes(ids, edges, homes)
	return sorted(edges)


def path_points(a, b, pos, xy):
	"""Where the star-nodes of the path a-b go, ordered from a to b. `pos` (vanilla) decides how
	many there are; `xy` (after NUDGE) decides where."""
	if (a, b) in ARCS:
		return ARCS[(a, b)]
	if (a, b) in ADDED or (a, b) in NODE_COUNT:
		count = ADDED.get((a, b), NODE_COUNT.get((a, b)))
	else:
		length = math.hypot((pos[a][0] - pos[b][0]) * MAP_SPREAD[0], (pos[a][1] - pos[b][1]) * MAP_SPREAD[1])
		count = max(0, int(length / HOP + 0.5) - 1)
	out = []
	for n in range(1, count + 1):
		t = n / (count + 1.0)
		out.append((round(xy[a][0] + (xy[b][0] - xy[a][0]) * t, 2), round(xy[a][1] + (xy[b][1] - xy[a][1]) * t, 2)))
	return out


def _split_by_losing_one(ids, edges):
	"""(world, the worlds cut off from the rest without it), or None if no world is a chokepoint."""
	near = {i: set() for i in ids}
	for a, b in edges:
		near[a].add(b)
		near[b].add(a)
	for gone in ids:
		left = [i for i in ids if i != gone]
		seen, queue = {left[0]}, [left[0]]
		while queue:
			for n in near[queue.pop()]:
				if n != gone and n not in seen:
					seen.add(n)
					queue.append(n)
		if len(seen) < len(left):
			return gone, seen
	return None


def _check_routes(ids, edges, homes):
	near = {i: set() for i in ids}
	for a, b in edges:
		near[a].add(b)
		near[b].add(a)
	assert all(len(near[i]) >= 2 for i in ids), "a world is a dead end"
	assert all(len(near[h]) >= 3 for h in homes), "a home has fewer than three ways out"
	cut = _split_by_losing_one(ids, edges)
	assert cut is None, "%s is a chokepoint for the whole map" % (cut and cut[0])


def side_faction(token, light_f, dark_f):
	return light_f if token == "@light" else dark_f


def build_era(suffix, spec, sources, planet_src, layouts):
	src_id, light_home, dark_home, light_f, dark_f, label = spec
	cid = "cross_" + suffix
	pos = build_layout(src_id, light_home, dark_home, layouts)
	src_planets = {p["id"]: p for p in planet_src[src_id]["planets"]}
	src_all = {}
	for s, d in planet_src.items():
		for p in d["planets"]:
			if p.get("capturable", True):
				src_all[p["id"]] = p

	lane_keys = LANE_COOP_KEYS[suffix]
	nodes = {}
	order = []

	def add_planet(pid, owner, home):
		p = src_all[pid] if pid in src_all else src_planets[pid]
		d = {"id": pid, "display_name": p["display_name"], "owner": owner}
		if home:
			d["capital_faction"] = owner
		d["income"] = p["income"]
		d["garrison"] = p["garrison"]
		crowded = (pid == "bespin" and "hoth" in pos) or (pid == "felucia" and "crait" in pos)
		d["x"], d["y"] = to_xy(*pos[pid]) if crowded else NUDGE.get(pid, to_xy(*pos[pid]))
		for marker, moves in ERA_NUDGE.items():
			if marker in pos and pid in moves:
				d["x"], d["y"] = moves[pid]
		d["connections"] = []
		d["map_pool"] = []
		d["home_defence"] = bool(home)
		nodes[pid] = d
		order.append(pid)

	add_planet(light_home, light_f, True)
	for pid in SHARED:
		add_planet(pid, "neutral", False)
	add_planet(dark_home, dark_f, True)

	names = {pid: nodes[pid]["display_name"] for pid in nodes}
	xy = {pid: (nodes[pid]["x"], nodes[pid]["y"]) for pid in nodes}

	def add_node(lid, label, point, connections):
		nodes[lid] = {"id": lid, "display_name": label, "owner": "neutral", "capturable": False,
			"income": 0, "garrison": 0, "x": point[0], "y": point[1],
			"connections": connections, "map_pool": list(lane_keys)}
		order.append(lid)

	edges = [e for e in route_edges(pos, (light_home, dark_home))
		if e not in [tuple(sorted(r)) for r in REMOVED]]
	edges += [e for e in ADDED if e[0] in pos and e[1] in pos and e not in edges]
	era_added = {e: n for marker, more in ERA_ADDED.items() if marker in pos for e, n in more.items()}
	edges += [e for e in era_added if e not in edges]
	if "kamino" in pos:
		edges = [e for e in edges if "kamino" not in e]
	share = ("felucia", "takodana") in edges and ("endor", "kessel") in edges
	if share:
		edges = [e for e in edges if e not in (("felucia", "takodana"), ("endor", "kessel"))]
	branch_id, branch_at, branch_ends = YAVIN_BRANCH
	edges = [e for e in edges if e != ("kashyyyk", "naboo")]
	add_node(branch_id, "%s hyperlane" % "–".join(names[e] for e in branch_ends), branch_at, list(branch_ends))
	for end in branch_ends:
		nodes[end]["connections"].append(branch_id)
	for a, b in sorted(edges):
		points = path_points(a, b, pos, xy)
		base = "%s_%s_space" % (a, b)
		ids = [base if len(points) == 1 else "%s_%d" % (base, n + 1) for n in range(len(points))]
		chain = [a] + ids + [b]
		for n, lid in enumerate(ids):
			add_node(lid, "%s–%s hyperlane" % (names[a], names[b]), points[n], [chain[n], chain[n + 2]])
		nodes[a]["connections"].append(chain[1])
		nodes[b]["connections"].append(chain[-2])
	if share:
		far_id, far_point = FELUCIA_NODE
		add_node(SHARED_NODE, "Endor–Takodana–Kessel hyperlane", SHARED_NODE_AT, ["endor", "kessel", "takodana", far_id])
		add_node(far_id, "Takodana–Felucia hyperlane", far_point, [SHARED_NODE, "felucia"])
		for end in ("endor", "kessel", "takodana"):
			nodes[end]["connections"].append(SHARED_NODE)
		nodes["felucia"]["connections"].append(far_id)
	if "kamino" in pos:
		for lid, (point, ends) in KAMINO_PATHS.items():
			add_node(lid, "%s hyperlane" % "–".join(names[e] for e in ends), point, list(ends))
			for end in ends:
				nodes[end]["connections"].append(lid)

	for world, node in EXTRA_LINKS:
		if world in nodes and node in nodes:
			nodes[world]["connections"].append(node)
			nodes[node]["connections"].append(world)

	cats = {s: load("campaigns/%s/maps.json" % s) for s in ERAS_SRC}
	by_key = {s: {m["key"]: m for m in c["maps"]} for s, c in cats.items()}
	maps = []
	used = set()

	def take(src, key, overrides, light_f, dark_f):
		m = json.loads(json.dumps(by_key[src][key]))
		for k, v in overrides.items():
			if v is None:
				m.pop(k, None)
			elif isinstance(v, str) and v in ("@light", "@dark"):
				m[k] = side_faction(v, light_f, dark_f)
			else:
				m[k] = v
		if "held_by" in m and m["held_by"] in (LIGHT | DARK) and "held_by" not in overrides:
			m["held_by"] = light_f if m["held_by"] in LIGHT else dark_f
		return m

	for home in (light_home, dark_home):
		for m in cats[src_id]["maps"]:
			if m.get("planet") == home and m.get("trigger") != "lane":
				mm = json.loads(json.dumps(m))
				maps.append(mm)
				nodes[home]["map_pool"].append(mm["key"])
				used.add(mm["key"])
	for pid, entries in NEUTRALS.items():
		for src, key, ov in entries:
			m = take(src, key, ov, light_f, dark_f)
			assert m["key"] not in used, "duplicate key " + m["key"]
			used.add(m["key"])
			maps.append(m)
			nodes[pid]["map_pool"].append(m["key"])
	for key in lane_keys:
		m = json.loads(json.dumps(by_key[src_id][key]))
		assert key not in used, "lane key clashes with a planet key: " + key
		used.add(key)
		maps.append(m)

	maps_doc = {
		"_warning": cats[src_id]["_warning"],
		"_selection": ("GENERATED by tools/build_cross_era.py — edit the generator, not this file. "
			"Cross-era (Offline-only): a neutral world's Galactic Assault is replaced by Blast/Co-op "
			"(GA maps are built around their native factions); home worlds keep their era-native "
			"Galactic Assault; space lanes are the chosen era's capital-ship boarding co-op. Every entry is "
			"copied from a verified single-era catalog, with only trigger/held_by re-pointed."),
		"schema_verified": cats[src_id].get("schema_verified", True),
		"maps": maps,
	}
	planets_doc = {
		"era": src_id,
		"_note": ("GENERATED by tools/build_cross_era.py. 14 worlds: the 12 shared non-home worlds from all "
			"three eras plus this era's two homes, each at the position it has in its own campaign's "
			"layout in main.gd; the hyperlane nodes/paths between them are generated (route_edges). "
			"x/y are an affine image of the normalised layout (x = 500 + nx*400, y = 400 - ny*330)."),
		"starting_fleets": [
			{"owner": light_f, "location": light_home, "strength": 5},
			{"owner": dark_f, "location": dark_home, "strength": 5},
		],
		"planets": [nodes[i] for i in order],
	}
	dump("campaigns/%s/planets.json" % cid, planets_doc)
	dump("campaigns/%s/maps.json" % cid, maps_doc)
	return {
		"id": cid,
		"display_name": "Galactic War — %s" % label,
		"era": src_id,
		"factions": [light_f, dark_f],
		"light_side": light_f,
		"cross_era": True,
		"offline_only": True,
		"planets": "res://data/campaigns/%s/planets.json" % cid,
		"maps": "res://data/campaigns/%s/maps.json" % cid,
	}


ERAS_SRC = ["clone_wars", "galactic_civil_war", "sequel_era"]


def main():
	planet_src = {s: load("campaigns/%s/planets.json" % s) for s in ERAS_SRC}
	layouts = parse_layouts()
	entries = []
	for suffix, spec in ERAS.items():
		entries.append(build_era(suffix, spec, ERAS_SRC, planet_src, layouts))
	idx = load("campaigns.json")
	idx["campaigns"] = [c for c in idx["campaigns"] if not c.get("cross_era")] + entries
	dump("campaigns.json", idx)
	print("wrote", ", ".join(e["id"] for e in entries))


if __name__ == "__main__":
	main()
