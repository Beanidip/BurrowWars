# The page against the game

What drawing `docs/ONE_PAGE.html` showed was wrong, worst first, and what was done. Numbers: 24
matches of Normal bots, 2 vs 2, first to 8 (`docs/pace.json`; `tests/dev/pace_probe.tscn`).

| # | The page says | The game did | Now |
|---|---|---|---|
| 1 | Moon Cheese is the big prize | 3 s warning. Bots set off 25 s early | A clock under the score, and a marker 20 s before |
| 2 | The last cheese is the best part | "Final stretch" music for the last 2:30. No words | Saved for the last trip. `RED NEEDS 2` on the score |
| 3 | You can hear who scored | Both teams' banks sounded the same | Theirs has its own low sound |
| 4 | A stolen cheese hurts | The score just dropped | A red -1 and a sound |
| 5 | You know who is winning | Lead changes passed in silence | Said out loud, with a sound |
| 6 | The winning cheese is a chase | Nobody knew it was moving | Named to all, marked for the other team. Bots chase it |
| 7 | Teams fight over the middle | No bonk at all in 6 of 24 matches | Bots fight for the drop. Better, not solved |
| 8 | Behind? Raid | No stolen cheese in 15 of 24 | "Next:" and a marker say so. Bots raid on the last trip |
| 9 | First buy, first Moon Cheese | 6 scrap to start; the spring that throws it cost 7 | It costs 6 |
| 10 | A match tells a story | Results showed only the final score | Both scores, drawn over time |

Found on the way:

| The page says | The game did | Now |
|---|---|---|
| Five ways to score | Nothing in the game lists them. How to Play had lost its Goal page | On the loading screen and How to Play > Goal |
| Read it in five seconds | How to Play: 8,500 letters. Workshop texts: 210 each | 3,700. 115 each |
| A match lasts 5 to 7 min | True on generated maps. Small arenas: 2:30 to 4:00 | The setup page says how long, for every map and team size |
| Bonk, grab, run | Two bots stood on one cheese bonking it to and fro for minutes | No bot pauses with an enemy near |
| Moon Cheese gets fought over | Bots tunnelled through hills to it, fell off the block it lay on, or watched it float in a puddle until it crumbled | They walk round, build where they stand, and bonk rivals off it |

What it came to, old game against new:

| 24 bot matches | Was | Now |
|---|---|---|
| Bonks in a match (middle value) | 3 | 8 |
| Middle Moon Cheese that gets home | 26% | 35% |
| The last cheese takes | 0:12 | 0:50 |
| A match lasts | 5:54 | 5:37 |
| No bonk at all | 6 of 24 | 5 of 24 |
| A cheese stolen | 9 of 24 | 10 of 24 |

Second pass (2026-12-26, branch `design-fixes`). Why teams hardly met: raiders dug straight through
hills, a block a second, and rarely arrived. Tuned on matches 1-24, checked on 25-48:

| | 1-24 was | 1-24 now | 25-48 was | 25-48 now |
|---|---|---|---|---|
| No bonk at all | 5 | 0 | 6 | 1 |
| Matches with a stolen cheese | 10 | 17 | 7 | 15 |
| Side Moon Cheese that gets home | 17% | 25% | 18% | 22% |
| Middle Moon Cheese that gets home | 35% | 38% | 45% | 37% |
| A match lasts | 5:37 | 5:43 | 4:52 | 5:28 |

- Bots walk round hills, chase thieves, and leave a fight they've lost.
- The big Moon Cheese fell into a cave under a lake on 1 map in 11: now there's an island.
- Side ones fell inside a hill on 1 map in 6: now always under open sky.

Left alone:

- Side Moon Cheese (worth 1) still mostly crumbles: with 2 a team, one bot goes, and it picks the middle.
- Striped cells in "Five ways to score": a class with nothing special there. A choice, not a bug.
- Arena matches are short to 8. Raising the goal there is Beani's call.

Checked: `tools/check.sh`, full pass on `41fd854` (523 of 523 tests, bots, leaks, controller, online). Only
docs came after it.
