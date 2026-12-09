class_name Ribbons
extends RefCounted
## End-of-match ribbons: a silly little award for (almost) everyone, shown on
## the results screen. The authority counts each rat's moments during the
## match (Match.count -> Rat.rib) and awards at the end: each ribbon, in
## priority order, goes to the player with the highest count for it who has
## reached its threshold and doesn't have a ribbon yet - one ribbon a player.

## [id, counter, threshold, title, blurb], highest priority first
const LIST := [
	["engineer", "engineer", 10.0, "CHEESE ENGINEER", "%d bonus scrap from Cheese Express deliveries"],
	["pancake", "squished", 2.0, "PANCAKE", "Squished by the cat %d times"],
	["baiter", "baited", 2.0, "MASTER BAITER", "Fooled %d enemies with decoys"],
	["fodder", "cannon", 2.0, "CANNON FODDER", "Fired from a cannon %d times"],
	["airmail", "air_mail", 3.0, "AIR MAIL", "%d relay passes thrown or caught"],
	["flyer", "air_s", 25.0, "FREQUENT FLYER", "%d seconds off the ground"],
	["osha", "osha", 3.0, "OSHA VIOLATOR", "%d self-inflicted mishaps"],
	["roadcrew", "road", 10.0, "ROAD CREW", "Laid %d highways, conveyors and springs"],
	["showoff", "emote_s", 8.0, "SHOW-OFF", "%d seconds of emoting"],
	["butterpaws", "dropped", 4.0, "BUTTERPAWS", "Dropped the cheese %d times"],
	["tunnel", "tunnel", 60.0, "TUNNEL VISION", "Dug %d blocks, banked no cheese"],
]


static func info(id: String) -> Array:
	for e: Array in LIST:
		if e[0] == id:
			return e
	return []


static func title(id: String) -> String:
	var e := info(id)
	return String(e[3]) if not e.is_empty() else ""


static func blurb(id: String, r: Rat) -> String:
	var e := info(id)
	if e.is_empty():
		return ""
	return String(e[4]) % int(float(r.rib.get(String(e[1]), 0.0)) if r != null else 0)


static func qualifies(id: String, r: Rat) -> bool:
	var e := info(id)
	if e.is_empty():
		return false
	if id == "tunnel" and int(r.stats.get("banked", 0)) > 0:
		return false   # (the whole point: nothing banked)
	return float(r.rib.get(String(e[1]), 0.0)) >= float(e[2])


static func award(rats: Array[Rat]) -> Dictionary:
	## rat id -> ribbon id, for the rats that earned one.
	var out: Dictionary = {}
	for e: Array in LIST:
		var best: Rat = null
		var bv := -1.0
		for r in rats:
			if out.has(r.id) or not qualifies(String(e[0]), r):
				continue
			var v := float(r.rib.get(String(e[1]), 0.0))
			if v > bv:
				bv = v
				best = r
		if best != null:
			out[best.id] = String(e[0])
	return out
