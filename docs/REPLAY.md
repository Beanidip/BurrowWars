# Replays: the match recorder, the Ant Farm and the highlight reel

Added 2026-12-20 (branch `claude/project-thread-b0vt3a`, off `main` at `a2ec554`).

## What it is

- **`MatchRecorder`** (autoload, `scripts/core/match_recorder.gd`) records every real match as a
  `ReplayLog` (`scripts/match/replay_log.gd`): events, not video. Solo, the host and a
  dedicated server record; a player's game (a replica) never does. The lobby, Free Build and
  Learn to Play are not recorded.
- **Ant Farm replay** (`scripts/ui/replay_screen.gd`, `ReplayScreen`; the picture is
  `scripts/ui/ant_farm_view.gd`, `AntFarmView`): the whole burrow side-on, tunnels tinted by the
  team that dug them, rats as team-coloured paper markers with name tags. Play / pause, 1x / 4x /
  16x, a scrub bar, Timelapse (the whole match in 30 s), Whole burrow. Wherever a gizmo moved a
  cheese (a Cheese Express run) a **rainbow chalk trail** follows it, red where the first gizmo
  took it and violet where it ended, with the cheese riding the front; the chalk stays, settling
  paler 8 s after the run ends (`AntFarmView._draw_trails`). From the results screen
  ("Ant Farm replay") and Achievements > Ant Farm Replays.
- **Highlight reel** (`scripts/ui/highlight_reel.gd`, `HighlightReel`; the awards are
  `scripts/match/highlights.gd`, `Highlights`): plays over the results screen by itself, any
  button skips it. A cardboard title card per award, stamped down with paper confetti, then a
  clip in the Ant Farm framed on the player; it ends on the Pivotal Moment and a timelapse of the
  wrecked burrow. 8 highlights is 42.4 s.

## Where each stat comes from (the authority only)

| Stat | Source | Notes |
|---|---|---|
| Cheese Express score | `CheeseExpress.bank` -> `tally(r, "express", bonus scrap)` | **new tally**; `rib["engineer"]` and `Match.express_scrap[team]` already existed |
| Damage dealt to mobs | `MenagerieSystem.damage_auto(a, dmg, by)` -> `tally(by, "mob_dmg", round(dmg))` | **new tally**; before, only the last hitter and kills (`stats["machines"]`) were kept |
| Bonks / times bonked | `Match.try_bonk` -> `stats["bonks"]`, `stats["bonked"]`, plus a `K_BONK` row (who hit whom, where) | |
| Cheese | `stats` `mined`, `stolen`, `banked`, `captures`, `returns`; `rib["dropped"]`; fx `pickup`, `deposit`, `express_bank`, `moon_bank`, `vault_save` | |
| Deaths | `Match.respawn` -> `K_DEATH` | **new**: every trip home (lava, a fall, an eviction, Ctrl+K) goes through it |
| Digging | `VoxelWorld.block_changed` (every change) with `Match.edit_by` set by `_break` and `blast`, and `_mark_placed` claiming a built cell | **new**: who made the change; `stats["blocks"]` is the Master Digger count |
| Team scores | `Match.scores`, `score_changed` -> `K_SCORE` | |
| Phases | start, `SetupPhase.finish` (the setup wall drops), the end with the winner | |
| Gear / abilities | `Match.try_use_equipped`, `Match.use_ability` (now thin wrappers round `_use_equipped` / `_use_ability`) -> `K_GEAR` | |

Every `Match.tally` and `Match.count` (except the per-frame seconds `air_s`, `emote_s`) is also a
`K_STAT` row, so a new tally shows up in the log with no extra work.

## The log format (`ReplayLog.VERSION` 1)

A dictionary of plain packed arrays (`var_to_bytes` never decodes objects):

| Key | Type | Contents |
|---|---|---|
| `meta` | Dictionary | `v`, `game` (version), `protocol`, `settings` (plain copy), `mode`, `seed`, `goal`, `started` (UTC), `map_hash` (MD5 of the map as recording began), `duration_ms`, `winner`, `scores`, `players` [{id, name, team, class, bot}], `teams`, `record_usec`, `record_ticks` |
| `keys` | PackedStringArray | the string table the ids below point into |
| `ev` | PackedInt32Array | fixed rows of 5: `[ms, kind, a, b, c]` |
| `vx` | PackedInt32Array | voxel edits batched per tick: `ms, n`, then n pairs `[cell index, old | new << 8 | (who + 1) << 16]` |
| `ps` | PackedByteArray | rat positions at 5 Hz (200 ms): per sample `u32 ms, u8 count`, then per rat `u16 id, u8 flag`; flag 0: three s8 deltas, flag 1: three s16 absolute; units 1/8 block; a keyframe (all absolute) every 5 s; a jump too big for a delta is absolute |
| `cx` | PackedInt32Array | cheese a gizmo moved (2026-12-21): rows of 4 `[ms, run, packed position, team + 1 \| gizmos << 4]`: where the Express run started (`express_start`, the tick it began), a point every 200 ms, and its last spot the tick it ends (banked, picked up, cleared). Optional: a log without it opens with no runs, so `VERSION` stays 1 and no protocol bump. Read with `ReplayLog.cheese_runs()` |

Event kinds: `K_STAT` (rat, key id, amount), `K_BONK` (attacker, target, packed position),
`K_SCORE` (blue, red), `K_PHASE` (`PH_START` / `PH_SETUP_DROP` with the wall's x / `PH_END` with
the winner), `K_DEATH` (rat, packed position), `K_GEAR` (rat, key id: the item, or
`ability:<name>`), `K_FX` (fx kind id, packed position, team or -1). A packed position is x and z
in 1/8 block in 10 bits each and y + 8 in 1/8 block in 10 bits.

On disk (`user://replays/<date>-<time>_<mode>_<seed>.bwreplay`): `"BWRP"`, u32 unpacked size,
then the zstd-compressed bytes. The newest 20 are kept (`MatchRecorder.KEEP`). A dedicated server
saves none. `ReplayLog.from_bytes` refuses a damaged or oversized file (16 MB unpacked).

**Rebuilding the start.** A saved replay rebuilds the map from its settings and seed
(`MatchRecorder.start_map`: a headless `Match.setup`, nothing recorded) and checks it against
`map_hash` (a warning if another version made a different map). On the results screen the start
is the final map with every logged edit undone (`ReplayLog.undo_all`), which also works for a
player who joined late. A `.bwmap` match can only be rebuilt while that map file is there.

## Network

Nothing travels during play. At the win the server sends the finished log once, in 48 KB
parts as each connection has room (`Net.send_replay`, `_s_replay`, after any map still being
sent). The player's game decodes it (`MatchRecorder.received`), saves it and hands it to the
results screen, which starts the reel if it arrives within 20 s. `Net.PROTOCOL` 40 (with the map gizmos, on `a3-sauce`).

## Cost (measured headless, 4 cores)

- Recording: 0.0025 ms a tick on average over a 3-minute 4v4 bot match (the match tick itself
  ~1 ms); the budget is 0.5 ms. The test `replay_recorder_hooks` fails over 0.5 ms.
- Recording over a whole 15-minute bot match (`tests/dev/replay_probe.tscn`, `SECS=900`): 4v4
  0.0025 ms a tick, 16v16 0.0073 ms a tick (the match tick itself 1.0 / 3.9 ms).
- Size of a 15-minute match, packed: **123 KB** for 4v4 (7,052 block edits, 6,466 events, 243 KB
  of positions before compression), **475 KB** for 16v16 (22,641 edits, 28,947 events). Target
  under 2 MB. The fake 10-minute match is 56 KB.
- Drawing: one 128 x 64 `ImageTexture`, about 20 draw calls; seeking applies only the batches
  between two times and repaints only the touched columns. No shader, no new mesh, no post pass:
  🟢 on every graphics level.

## Awards (`Highlights.pick`)

In order: Cheese Express Champion (`express`), Exterminator (`mob_dmg`), Bonk King (`bonks`),
Master Digger (`blocks`); then the funny ones, first come first served (three, or two when all
four main awards were given, so the reel stays under 45 s): Longest Fall (from positions: the
longest run of falling samples, 3 blocks or more), Most Bonked (`bonked`), Butterpaws
(`dropped`), Frequent Returner (deaths); then the Pivotal Moment; then the timelapse.

- Zero for everyone: skipped. A tie: the earliest to reach the winning total. A rat that already
  holds two awards gives a tie to a tied rat who doesn't (an outright win is still theirs).
- A clip is 4 s round the middle of that player's best 5-second window for the stat.
- Pivotal Moment: for each score change, |change in lead| / goal x (1 + 2 x (time / length)^2),
  x2 for a lead change (or a draw made or broken), x1.5 for a steal or a capture, x1.5 more for a
  steal in the last tenth, x1.5 for the score that decided it (the winner's last move from not
  leading to leading). Not in the Menagerie (one colony, no lead).

## Debug and tests

- `MatchRecorder.fake_log(minutes, seed)`: a made-up match on a real seed map through the real
  hooks (eight bots digging, bonking, banking, falling, a late steal that turns it). In a debug
  build: Achievements > Ant Farm Replays > "Fake 10-min match (debug)".
- Rigs: `tests/dev/replay_shot.tscn` (screenshots of the replay and the reel; `OUT`, `BW_SIZE`),
  `tests/dev/replay_probe.tscn` (headless: log size, recording cost and the rebuild check on a
  bot match; `SECS`, `TEAM`).
- Unit tests: `highlight_awards` (selection, ties, spreading, zero skipping, best window, funny
  awards), `highlight_pivotal`, `replay_save_load` (round trip, damaged bytes, prune to 20),
  `replay_recorder_hooks` (every hook, the 0.5 ms budget, replicas don't record),
  `replay_determinism` (seed map + log = the real final map; the Ant Farm forward and back),
  `replay_screens` (timelapse speed, 1x/4x/16x, scrub, 12 px text, the reel's length and skip).
  The multiplayer steps check the host records and the player receives the log
  (`tests/net_host_test.gd`, `tests/net_client_test.gd` round).

## Sound hooks

`HighlightReel.stamped(id)` fires as each card lands. `reel_stamp.wav` and `reel_confetti.wav`
in `assets/sfx/` play if present; none ship yet.

## Not done / open

- The Ant Farm shows every tunnel at once (looking along z through the whole map), not a thin
  slice: a slice misses most tunnels. Overlapping tunnels at different depths share a pixel.
- Microvoxel carving (chisel), paint and Grape Jam are not in the log; the cutaway shows whole
  blocks only.
- Saved replays of an imported `.bwmap` need that file; Menagerie machines are not drawn.
