# Code review response (branch `code-review`)

Two outside reviews were checked line by line against the code. Each finding
was reproduced or reasoned through before anything changed; what read true
was fixed, with a regression test, and gameplay was kept as it was except
where the finding *was* the gameplay bug. The regression tests are
`review_fixes_menagerie`, `review_fixes_world` and `review_fixes_workshop`
in `tests/test_runner.gd`.

## Defect review (reproductions)

| Finding | Verdict | What changed |
|---|---|---|
| Match completion fires more than once (last sunrise + last cheese in one tick) | True | One terminal transition: the Menagerie stops stepping once the match is over; `_finish` is idempotent. |
| Results screen opens before the full snapshot is applied | True | The client applies the whole payload (scores, stats, Menagerie state) before `won`; stats ride in every terminal message. |
| Joining after victory misses the results | True | The welcome snapshot carries the stats; the HUD opens results at once if the match is already over. |
| Automatons outlive the match | True | `MenagerieSystem.teardown()` frees every body (live and dead) when the match is freed. |
| Population cap bypassed by groups and shaken-off mites | True | `spawn()` refuses at the cap (the boss alone may force it); groups, summons and mites stop there. |
| Colony flip does nothing | True | The no-op second rotation was removed: the colony always takes team 0's base (documented in ARENAS.md). |
| Nest pays 15 against 14 | True | Exact split of quotient and remainder. |
| Recovering the last stolen cheese can lose the match | True | Vault cheese is tracked through drops, pickups and rats' arms; defeat needs none of it left anywhere. |
| Wrecked nest keeps its raid | True | Its queued raid is called off at once. |
| Cached dawn nest site without support | True | Cave slots must have a floor and headroom. |
| Carrier loses its destination when the route fails | True | The fallback steers to the chosen goal, not the vault; an empty field is unpublished. |
| Stale tether detaches another machine | True | Every tether end-point goes through one detach that only clears matching ends. |
| Wrench through stone walls | True | Wrench targets need line of sight. |
| Sentries fire through carved walls | True | Line of sight walks carved blocks microvoxel by microvoxel. |
| Manual respawn during knockout | True | Refused while downed; the countdown (seconds, not a flag) is in the snapshot. |
| Joining a downed seat restarts the countdown, loses stun | True | The seconds left and the stun come from the server's record. |
| Raid theme hides the stolen-cheese warning | True | The theme label yields to the warning. |
| Ready vote survives a seat change; nobody re-checks | True | A seat change clears the vote and re-checks unanimity. |
| First terminal snapshot undercounts career / new occupant inherits a bot's tallies | True | Career records from a per-occupant baseline. |
| Nest scrap doesn't count as scrap earned | True | Fresh loot is marked `earned`. |
| "Bonks landed" counts kills, misses shoves | True | Tallied on the authoritative bonk. |
| Refilling the last hole leaves the client's block carved | True | `set_shape(cell, block, null)` clears an old carving even with the same material. |
| Chisel aims through painted microvoxels | True | Every carved-mask query uses non-zero occupancy. |
| Preparing a carved map makes its snapshot unreadable | True | Base stamping drops carvings and gate layers in the stamped cells. |
| Custom race map with zero cheese | True | Cheese goes on floors, in mirrored pairs, when there's no natural ground. |
| Imported/quick-loaded maps skip nests, sentries, TNT, bubbles, teleporters | True | `Match.index_world()` rebuilds everything kept beside the grid after any whole-world load; teleporter pairs are saved. |
| Machine on a highway erases the road on save | True | `under` is saved and restored. |
| Late joiner's papercraft terrain loses "dug" faces | True | The world snapshot carries what each changed cell first held. |
| Crystal glow doesn't follow a quick-load; light budget not live | True | Reindexed on `world_replaced`; the pool is fixed-size and the budget read live. |
| Full pack erases a dropped stash | True | Only what fits moves; the rest stays for the next rat. |
| Workshop charges for units that don't fit | True | One quote (`Match.buy_quote`) sells only what fits, at its share of the price, shown before buying. |
| Workshop prices / funds disagree with checkout | True | Rows, Buy button and checkout share that quote; spendable scrap (pocket + colony) is shown. |
| Teleporter pads ignore colony scrap | True | Paid through the same quote and payment path. |
| Held toolbelt key survives a dialog | True | Opening a dialog or losing window focus cancels holds and closes the wheel without picking. |
| Paint hint names removed bindings | True | Hints name the Build toolbelt key; the Ice description and the Colour help were fixed the same way. |
| Merged machine meshes lose normals | True | Normals are carried through the inverse-transpose of each part's transform. |

## Structural review

| Finding | Verdict | What changed |
|---|---|---|
| Test list is stringly dispatched; a missed entry silently never runs | True | The runner validates its list at startup (every `test_` function listed once, every name a real test) and refuses to run otherwise; each case prints `RUN <name>` first. |
| `check.sh` budget is host-sensitive (120 s for the whole suite) | True | Per-step limits (`BW_SUITE_TIMEOUT`, `BW_STEP_TIMEOUT`), elapsed times, and a timeout names the case it was in. |
| `_tick` simulates rats in two copied loops | True | One `Match._simulate_rat`; the only difference left is who plays the results. |
| Motion-event flag protocol is fragile | True | The resets live in `Rat._clear_motion_events()`, with their consumers documented beside it. |
| Underscore-private Match methods are public API | True | `find_blocks`, `damage_block`, `drop_carried`. |
| Mode vocabulary fragmented; `--mode menagerie` silently becomes race | True | `Match.mode_name()` feeds the status page and the health log; `ServerList.MODES` knows the Menagerie; an unsupported `--mode` is logged once. |
| Magic stair-dirt number in bots | True | `Config.BOT_STAIR_DIRT`. |
| Doc drift (world size, test tallies, fresh-clone import) | True | ARCHITECTURE, GAME_DESIGN, TEST_RESULTS and README updated. |
| Undocumented dev harness | True | `tests/dev/bot_debug.gd` has its header. |
| Split `match.gd` / `menagerie.gd` / `hud.gd` / `test_runner.gd`; mode-policy seam; typed state systems; settings schema; statics-as-config | Accurate as design advice, not done here | These are large moves of working code with no behaviour to fix; done blind they risk exactly the gameplay this branch must keep, and they would conflict with every other open branch. Worth doing one at a time, each on its own branch with the full suite as the gate. |
| Single-character wire keys in the Menagerie snapshot | Defensible | Bandwidth-motivated and validated on decode; left as is. |
| `chunk_mesher.build_arrays` length | Agreed it stays | The reviewer's own anti-refactor note: a benchmarked hot path. |
| Empty shipped server list / default URL on `main` | A decision, not a defect | Left for the release plan. |

## Our own review of this branch

After the fixes above, the branch's own diff (`stable..code-review`) was
reviewed again with a "thermo-nuclear" code-quality pass: does the change
make the code simpler, or did it only bolt fixes on? Findings in priority
order; nothing here changes how the game plays.

| Priority | Finding | What changed |
|---|---|---|
| Structural regression | The tether lived at both ends (`tethers[rat]` and `Automaton.pumped_by`), and the CR2 fix added two detach helpers just to keep them agreeing. The "stale tether" bug existed *because* there were two records. | One record. `pumped_by`, `_untether` and `_untether_auto` are gone; `MenagerieSystem.holder(a)` derives the other end from `tethers` (a handful of entries), so the two ends can't disagree. |
| Structural regression | `Arenas._build` passed its RNG out through the result dictionary (`"rng"`) so `generate` could fish it out for nest siting and then erase it. | `_build` finishes its own job through `_ways` (routes, then nests from the same field); the side channel is gone. |
| Boundary | `Match.buy_quote` returned an untyped `{"qty","cost","why"}` read by string key in three files. | A typed `Match.BuyQuote`; the HUD, checkout and tests read fields. |
| Spaghetti | CR2's carrier fallback made `_steer` a nested if/else with the vault fallback written twice. | One flat decision: cheese home on the nest field, direct to a near goal, the field's next step, else straight for the goal (or the vault). One edge also behaves better: a carrier on a nest field that is mid-rebuild now keeps heading for its nest instead of the vault. |
| Spaghetti | After `_simulate_rat` absorbed the match-over input reset, `_tick` still did it too. | Removed from `_tick`. Remote players' inputs are never written on the server (clients send positions), so the copy there did nothing. |
| Declined | `line_of_sight` walks microvoxels with a second DDA (`_micro_segment_hits`) beside `raycast_micro`. | Kept. `raycast_micro` uses a different opacity table (glass counts) and skips the first microvoxel, and sampling instead would miss rays that clip a corner. Merging them changes what sentries can see. |
| Declined | The vault-cheese decrement is written twice in `Match` (`drop_carried`, `drop_cheese`). | Two lines; a helper would add more than it removes. |
| Declined | `Rat.vault_cheese` counts against `carried` for rats and `cheese` for machines. | Documented on the field; the one reader (`vault_cheese_out`) handles both. |
