# Menagerie: the page against the game

What `docs/MENAGERIE_ONE_PAGE.html` showed was wrong, strongest first, and what was done (branch
`design-fixes`). Each was confirmed in games that bots played (`tests/dev/menagerie_probe`;
`docs/menagerie_pace.json`).

| # | The game did | Now |
|---|---|---|
| 1 | A rat that only wrecks nests ended the raids from night 3 on. No bosses either | Nests have 2 to 4 guards by day, and call more. They grow back by morning. A boss comes anyway |
| 2 | Nights got longer, not busier | +8 machines a night (was +2), +15 s (was +30). The last night x1.25 |
| 3 | 3 TNT scrapped Iron Tom | About 10. TNT does 120 to a machine, 90 to a boss (was 300) |
| 4 | A Scrap Sentry let a lone Hound past | It scraps it: 8 damage a second (was 5) |
| 5 | Sentry tier 3 added 18% for 150 scrap | 76%: 8, 20, 36 a second by tier (was 5, 15, 18) |
| 6 | The Shredder never came in 5 nights | Iron Tom on night 3, the Shredder on night 5 |
| 7 | A themed night in 3 games of 10 | Night 4, every game |
| 8 | You weren't told how big the raid is, that the vault is low, or which sentry fell | Said, shown and heard |
| 9 | Your best night wasn't kept | Kept, for each difficulty |
| 10 | Bots never wrecked a nest or bought a sentry | They do both. Relaxed ones don't |

What it came to:

@@TABLE@@

Left for Beani: is Normal too easy for two? Should a wrecked nest stay wrecked?

@@CHECK@@
