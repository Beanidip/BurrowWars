class_name MenagerieNews
extends RefCounted
## What the Menagerie tells the colony: how big tonight's raid is, how many
## machines are still to come, a vault nearly empty, which sentry fell.
##
## The numbers read MenagerieSystem's own functions, so they follow its rules.
## They work in a joined player's game too (from the nests, the day and the
## clock it already has). Only the authority says lines and pins markers.

const LOW := 3               # cheese left in the vault when it counts as nearly empty
const WRECK_MARK := 10.0     # seconds a wrecked sentry stays marked (less if it's mended)
const SENTRY := {"scrap": "Scrap Sentry", "glue": "Glue Sentry", "stapler": "Stapler Sentry"}
const WRECKED := " wrecked"  # a wreck's marker reads "Glue Sentry wrecked"

var m: Match
var _low_told := false
var _low_t := -100.0
var _turn_key := ""            # what _turn_size was worked out for (the HUD asks every frame)
var _turn_size := 1.0
var _wrecks: Dictionary = {}   # cell -> match time its marker ends


func _init(p_match: Match) -> void:
	m = p_match


# ---------------------------------------------------------------- how many

func tonight() -> int:
	## About how many machines the nests standing now send in one night.
	var mm := m.menagerie
	return 0 if mm.nests.is_empty() else machines(mm.raid_total(mm.nests.size()))


func coming() -> int:
	## About how many machines are still to come tonight.
	var mm := m.menagerie
	if not mm.night or mm.nests.is_empty():
		return 0
	if not m.replica:
		return machines(mm.wave_left)
	# (a joined player isn't told: how much of each wave is still ahead, by the clock)
	var at := 1.0 - mm.phase_t / maxf(mm.night_length(mm.day), 1.0)
	var ahead := 0.0
	for w: Array in MenagerieSystem.WAVES:
		ahead += float(w[3]) * (1.0 - clampf(inverse_lerp(float(w[1]), float(w[2]), at), 0.0, 1.0))
	var walking := mm.guard_count() * mm.nests.size()   # (the nests' guards set off at dusk: out already)
	return machines(roundi(maxi(0, mm.raid_total(mm.nests.size()) - walking) * ahead))


func machines(turns: int) -> int:
	## The raid counts a trio of Clampers as one: the machines you'll really meet.
	return roundi(turns * _per_turn())


func _per_turn() -> float:
	var mm := m.menagerie
	var key := "%d%s" % [mm.day, mm.theme if mm.night else ""]
	if key != _turn_key:
		_turn_key = key
		_turn_size = _work_out_turn()
	return _turn_size


func _work_out_turn() -> float:
	var mm := m.menagerie
	var mix := Vector3.ZERO
	for w: Array in MenagerieSystem.WAVES:
		var part := mm.wave_mix(mm.day, String(w[0]))
		mix += part / (part.x + part.y + part.z) * float(w[3])
	var share := {"follower": mix.x, "specialist": mix.y, "breacher": mix.z}
	var n := 0.0
	for cat: String in share:
		var weight := 0.0
		var sum := 0.0
		for k: String in MenagerieSystem.ROSTER:
			var d: Dictionary = MenagerieSystem.ROSTER[k]
			if String(MenagerieSystem.CATEGORY.get(k, "")) == cat and int(d["day"]) <= mm.day:
				weight += float(d["weight"])
				sum += float(d["weight"]) * float(d.get("group", 1))
		n += float(share[cat]) * (sum / weight if weight > 0.0 else 1.0)
	n /= maxf(mix.x + mix.y + mix.z, 0.01)
	if mm.night and mm.theme != "":   # (half a themed raid is the theme's own machines)
		var pool: Array = MenagerieSystem.THEMES[mm.theme][1]
		var own := 0.0
		for k: String in pool:
			own += float(MenagerieSystem.ROSTER[k].get("group", 1))
		n = lerpf(n, own / pool.size(), 0.5)
	return n


func vault_low() -> bool:
	return m.menagerie.on and m.scores[0] <= LOW


static func a(kind_name: String) -> String:
	## "a Hound", "an Inkling", "Iron Tom", "the Shredder".
	if kind_name == "Iron Tom":
		return kind_name
	if kind_name.begins_with("The "):
		return "t" + kind_name.substr(1)
	return ("an " if kind_name.left(1) in ["A", "E", "I", "O", "U"] else "a ") + kind_name


static func thief(auto: Automaton, did: String) -> String:
	## "An Inkling stole a cheese! Stop it!"
	var who := a(String(auto.def["name"]))
	return "%s%s %s" % [who.left(1).to_upper(), who.substr(1), did]


static func is_wreck(text: String) -> bool:
	return text.ends_with(WRECKED)


# ---------------------------------------------------------------- said out loud (the authority)

func dusk() -> void:
	var mm := m.menagerie
	var bits: Array[String] = []
	if mm.theme != "":
		bits.append("%s!" % MenagerieSystem.THEMES[mm.theme][0])
	bits.append("about %d machines%s" % [tonight(), " and %s!" % String(MenagerieSystem.ROSTER[mm.boss_kind()]["name"]).to_upper() if mm.boss_tonight else " are coming!"])
	_say("NIGHT %d: %s" % [mm.day, " ".join(bits)])


func wave(kind: String) -> void:
	var n := coming()
	if kind == "siege":
		_say("MIDNIGHT SIEGE! About %d more. Guard your walls!" % n)
	elif kind == "frenzy":
		_say("FINAL RUSH! About %d more. Hold on until sunrise!" % n)


func nest_down(was: int, lost: int) -> void:
	## `was`: tonight's raid before the nest fell; `lost`: turns of tonight's that never come.
	var mm := m.menagerie
	if mm.sandbox:
		_say("Nest wrecked!")
	elif mm.night:
		_say("Nest wrecked! %s" % ("%d fewer machines tonight." % machines(lost) if lost > 0 else "%d left." % mm.nests.size()))
	elif mm.nests.is_empty():
		_say("Last nest wrecked! No machines tonight.")
	else:
		_say("Nest wrecked! Tonight: %d machines, not %d." % [tonight(), was])


func sentry_down(s: MenagerieSystem.Sentry) -> void:
	_say("Your %s is wrecked! Fix it with the wrench." % SENTRY[s.kind])
	_wrecks[s.cell] = m.time + WRECK_MARK
	m.add_marker(_mark_at(s.cell), SENTRY[s.kind] + WRECKED, 0, WRECK_MARK)


func step() -> void:
	_watch_vault()
	for c: Vector3i in _wrecks.keys():
		var s: MenagerieSystem.Sentry = m.menagerie.sentries.get(c)
		if m.time >= float(_wrecks[c]) or s == null or s.hp > 0.0:   # (mended, or gone: nothing to fix)
			_wrecks.erase(c)
			for i in range(m.markers.size() - 1, -1, -1):
				if is_wreck(String(m.markers[i]["text"])) and m.markers[i]["pos"] == _mark_at(c):
					m.markers.remove_at(i)


func _watch_vault() -> void:
	## Nearly empty: said once, and again only after it has recovered and fallen back.
	if not vault_low():
		_low_told = false
	elif not _low_told and m.time - _low_t >= Config.BEAT_GAP and m.scores[0] > 0:
		_low_told = true
		_low_t = m.time
		m.fx.emit("mm_low", MapGenerator.base_center(0), m.scores[0])
		_say("VAULT LOW! Only %d cheese left." % m.scores[0])


func _mark_at(c: Vector3i) -> Vector3:
	return Vector3(c) + Vector3(0.5, 1.8, 0.5)


func _say(text: String) -> void:
	m.toast.emit(text, -1)
