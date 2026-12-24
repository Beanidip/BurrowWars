class_name AdminTools
## Admin powers, used by the admin panel (F7, or Pause > Admin; scripts/ui/admin_panel.gd).
##
## Who is an admin:
##  - offline: you (it's your own game);
##  - a game hosted from the menu: the host, plus anyone the host makes admin;
##  - a dedicated server: players who log in with the server's password
##    (`--admin-password`, or the BW_ADMIN_PASSWORD environment variable).
## Only the game's OWNER may change its Rulez (the "rulez" action): you
## offline, the host, or on a dedicated server whoever gave the server's
## password (Net.owners). An admin the host made one can do the rest.
## Admin rights live on the Net autoload (Net.admins, by peer id), so they
## last across rounds; a client learns its own from the private packet ("ad").
##
## Everything here runs on the authority. A client's request goes through
## NetServer.on_act("admin", [op, rat id, text]), which calls run() for the
## player's own rat, so the check in run() is the only gate.

const OPS := ["login", "kick", "ban", "unban_all", "team", "home", "end", "bots", "say", "grant", "rulez"]
const SAY_MAX := 120
const RULEZ_MAX := 4096   # the longest "rulez" request (a JSON dictionary of overrides)


static func is_admin(m: Match, rat: Rat) -> bool:
	if rat == null:
		return false
	if m.replica:
		return rat.is_admin            # a client: what the server told us
	if rat.net_peer == 0:
		return true                    # offline, or the host's own rat
	return Net.admins.has(rat.net_peer)


static func is_owner(m: Match, rat: Rat) -> bool:
	## The owner of this game, who alone may change its Rulez: you offline,
	## the host of a game hosted from the menu, and on a dedicated server
	## whoever logged in with the server's own password. An admin the host
	## merely made one is not an owner.
	if rat == null:
		return false
	if m.replica:
		return rat.is_owner            # a client: what the server told us
	if rat.net_peer == 0:
		return true                    # offline, or the host's own rat
	return Net.owners.has(rat.net_peer)


static func can_set_rulez(m: Match, rat: Rat) -> bool:
	## The Rulez button is offered: the owner, where the rules mean something
	## (a match, or the lobby in front of one; not Free Build or the tutorial).
	return is_owner(m, rat) and (m.lobby or m.rulez_live())


static func set_rulez(m: Match, actor: Rat, text: String) -> String:
	## The "rulez" action: `text` is a JSON dictionary of overrides. In the
	## lobby it sets the match about to start; in a match it changes the rules
	## as it runs (Match.set_rulez) and the next match starts with them.
	if not is_owner(m, actor):
		return "Only the server's owner can change the Rulez."
	if not (m.lobby or m.rulez_live()):
		return "There are no Rulez to change here."
	var json := JSON.new()
	if text.length() > RULEZ_MAX or json.parse(text) != OK or not (json.data is Dictionary):
		return "Those Rulez couldn't be read."
	var want := Rulez.clean(json.data)
	var name := Rulez.preset_name(want)
	if m.lobby:
		if Rulez.overrides(want) == m.next_rulez:
			return "The Rulez are already like that."
		m.set_next_rulez(want)
		m.rulez_changed.emit(m.next_rulez)
		m.toast.emit("The Rulez for the next match changed: %s." % (name if name != "" else Rulez.summary(want, 3)), -1)
		Log.info("admin: %s set the next match's Rulez: %s" % [actor.display_name, str(m.next_rulez)])
		return ""
	var before := m.next_rulez.duplicate()
	var lines := m.set_rulez(want)
	if lines.is_empty() and before == m.next_rulez:
		return "The Rulez are already like that."
	m.rulez_changed.emit(m.next_rulez)
	Log.info("admin: %s changed the Rulez: %s" % [actor.display_name, str(m.next_rulez)])
	if lines.is_empty():
		m.toast.emit("RULEZ: the next match starts with new rules.", -1)
		return "Those rules only count when a match starts: they are set for the next one."
	var said := ", ".join(lines.slice(0, 3)) + (", +%d more" % (lines.size() - 3) if lines.size() > 3 else "")
	m.toast.emit("RULEZ changed: %s" % said, -1)
	if before != m.next_rulez and Rulez.overrides(m.rulez) != Rulez.overrides(m.arena_rules(Rulez.clean(m.next_rulez))):
		return "Changed. Some of those rules only count when a match starts: they wait for the next one."
	return ""


static func can_login(m: Match) -> bool:
	## A client on someone else's game may try the server's password.
	return m.replica


static func request(m: Match, rat: Rat, op: String, target := -1, text := "") -> String:
	## From the UI: on a client, ask the server (its answer comes back as a
	## notice); otherwise do it here.
	if m.remote != null:
		return m.remote.act("admin", [op, target, text])
	return run(m, rat, op, target, text)


static func can_ban(addr: String, others: Array) -> bool:
	## A ban goes by address. Behind a proxy everyone has the proxy's, and
	## friends in one house share theirs: banning that shuts all of them out.
	return addr != "" and not addr.begins_with("127.") and addr != "::1" and addr != "0:0:0:0:0:0:0:1" and not others.has(addr)


static func run(m: Match, actor: Rat, op: String, target_id := -1, text := "") -> String:
	## Does one admin action for `actor`. Returns what to tell them.
	if not OPS.has(op):
		return "Unknown admin action."
	if op == "login":
		if actor.net_peer == 0:
			return "You're already the admin here."
		return Net.admin_login(actor.net_peer, text)
	if not is_admin(m, actor):
		return "Only an admin can do that."
	var target := m.rat_by_id(target_id) if target_id >= 0 else null
	match op:
		"kick", "ban":
			if target == null:
				return "That player has gone."
			if target.is_bot:
				return "%s is a bot: bots can't be kicked." % target.display_name
			if target.net_peer == 0:
				return "The host can't be kicked."
			if target == actor:
				return "You can't kick yourself."
			var peer := target.net_peer
			var who := target.display_name
			if op == "ban":
				var addr := Net.peer_address(peer)
				if not can_ban(addr, Net.hellos.keys().filter(func(id: int) -> bool: return id != peer).map(func(id: int) -> String: return Net.peer_address(id))):
					Net.drop_peer(peer, "You were kicked by an admin.")
					m.toast.emit("%s was kicked by an admin." % who, -1)
					Log.info("admin: %s kicked %s (a ban would hit everyone at %s)" % [actor.display_name, who, addr])
					return "%s kicked, not banned: here a ban would shut out other players too." % who
				Net.banned[addr] = who
				Net.drop_peer(peer, "You were banned from this server by an admin (until it restarts).")
				m.toast.emit("%s was banned by an admin." % who, -1)
			else:
				Net.drop_peer(peer, "You were kicked by an admin.")
				m.toast.emit("%s was kicked by an admin." % who, -1)
			Log.info("admin: %s %s %s" % [actor.display_name, "banned" if op == "ban" else "kicked", who])
			return ""
		"unban_all":
			var n := Net.banned.size()
			Net.banned.clear()
			return "Lifted %d ban%s." % [n, "" if n == 1 else "s"]
		"team":
			if target == null:
				return "That player has gone."
			return switch_team(m, target)
		"home":
			if target == null:
				return "That player has gone."
			m.respawn(target)
			return "Sent %s back to base." % target.display_name
		"end":
			return end_match(m)
		"bots":
			m.bots_paused = not m.bots_paused
			m.toast.emit("An admin %s the bots." % ("paused" if m.bots_paused else "woke up"), -1)
			return ""
		"say":
			var line := clean_say(text)
			if line == "":
				return "Type a message first."
			m.toast.emit("Admin: " + line, -1)
			return ""
		"grant":
			if actor.net_peer != 0 or m.replica:
				return "Only the host can make someone an admin."
			if target == null or target.is_bot or target.net_peer == 0:
				return "Pick a connected player."
			if Net.admins.has(target.net_peer):
				Net.admins.erase(target.net_peer)
				return "%s is no longer an admin." % target.display_name
			Net.admins[target.net_peer] = true
			return "%s is now an admin." % target.display_name
		"rulez":
			return set_rulez(m, actor, text)
	return ""


static func clean_say(text: String) -> String:
	var line := text.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()
	return line.substr(0, SAY_MAX)


static func switch_team(m: Match, r: Rat) -> String:
	## Moves a rat (player or bot) to the other team and sends it to its new
	## base, dropping whatever it carried.
	if m.menagerie.on:
		return "Everyone is on one team in the Mechanical Menagerie."
	m.siege.release(r)
	if r.in_barrel != -1:
		m.siege.climb_out(r)
	m.release_grip(r)
	m.capture.drop(r)   # (Capture the Cheese: a carried wheel falls too)
	if r.carried > 0:
		m.drop_carried(r, r.carried, 0.0)
	m.disown_pads(r)
	m.zip.disown(r)
	r.team = 1 - r.team
	if Net.hellos.has(r.net_peer):
		Net.hellos[r.net_peer]["team"] = r.team   # (still so next round)
	m.respawn(r)
	r.net_dirty = true
	m.toast.emit("%s moved to the %s team." % [r.display_name, Match.TEAM_NAMES[r.team]], -1)
	return ""


static func end_match(m: Match) -> String:
	## Ends a race now: the team ahead wins.
	if m.over:
		return "The match is already over."
	if m.menagerie.on:
		return "The Menagerie ends when the colony survives or falls."
	if m.lobby or m.free_mode:
		return "There's no score to end on here."
	if m.scores[0] == m.scores[1]:
		return "The scores are level: end it once a team is ahead."
	var team := 0 if m.scores[0] > m.scores[1] else 1
	m.over = true
	m.winner = team
	m.end_note = "An admin ended the match."   # (on the results screen)
	m.won.emit(team)
	return ""
