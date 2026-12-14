# Branch archive

Branches deleted from GitHub on 2026-12-14 in a clean-up. Every one was already contained in
`a1-mobile` (its work is all there), so nothing was lost. To bring one back:

```bash
git push origin <commit>:refs/heads/<branch>
```

| Branch | Last commit | Date | Last commit message |
|---|---|---|---|
| `feat/printer-style-pass` | `814111c090e96ef39612ea8b94f8fee05ac2c733` | 2026-12-14 | Living-diorama juice: drop-in placement and stepped VFX |
| `feat/70-map-mega-pack` | `bfcbb71f28c0f2cb39f0c0e98c04868e8e92db4e` | 2026-12-13 | Map pack: bed ramp reaches the mattress top; gnome counts as a hollow |
| `fix/quick-wins` | `69b882d607fea5ebb9fb3efd35ab0a847389d4c5` | 2026-12-13 | DEV_GUIDE: protocol 28 and the omitted snapshot keys |
| `fix/speed-budget` | `6da83f48bf0cd1ee870152fcfd57139b7b7d266d` | 2026-12-13 | Anti-cheat: sideways speed budget (catches speed hacks) |
| `printer` | `e76728721a04e2549631b684f73970ecd5eb1cfb` | 2026-12-12 | Playtest report: the TNT block is a weapon by design |
| `printer2` | `5a859aab2ee32b9d09def2772738c7ab2950af4f` | 2026-12-12 | Remove placement undo; scoreboard numbers roll to new scores |
| `feat/clothespin-zipline` | `683f74e761e6cc568f6d34de6dc9fca7c9ccc93e` | 2026-12-11 | Clothespin Zip-Line: a two-click clothesline that carries cheese and rats |
| `feat/celestial-moon-cheese` | `a3ef0e161fe84eb6d2a744cdbe3b9a71c955dc76` | 2026-12-09 | Moon Cheese: single-block snapping, 30 s idle fade, no_moon mutator |
| `feat/capture-the-cheese` | `487f726f9a117ab60d9d153505bf861ff7724fa1` | 2026-12-09 | Add Capture the Cheese mode |
| `feat/cheese-express` | `6a5d66382de560d12ad6ae6120386b4a38a57295` | 2026-12-09 | Cheese Express: contraption cheese delivery with bonus scrap |
| `feat/menagerie-chalk-pathing` | `353badd57f121e3cc434a56bd762a137929fc6ca` | 2026-12-09 | Five new toys: paperweight traps, White-Out, crumple overlay, Stapler Sentry, Magnet |
| `feat/paper-office-ui-theme` | `2f35e572960dd1dfb9ce06b4fff0069528df8a9c` | 2026-12-09 | Spectator camera, hide-HUD key and admin panel |
| `feat/ui-ux-controls-overhaul` | `1a461accc854202f72d6f4ea4762b3cf0fb5a5bc` | 2026-12-08 | Pockets: Tools / Favorites / Blocks / Gizmos, stars, one category list |
| `chore/fast-check-gate` | `571132fd397ed6bfc031f6cc7051a4a540f71cfd` | 2026-12-09 | docs: record the full and fast gate runs at 358d687 |
| `uifix` | `89bbb4b113e1a3a555fb8d0aa9c642f32dc8dd9f` | 2026-12-08 | Bonking a mob stuns it, knocks its cheese loose and dents it; Paper Airplane open/closed |
| `code-review` | `342a18e27f248ca7fd227d02550a9a1d4dd5e3b2` | 2026-12-07 | HUD: square hotbar slots; the bottom bar in every mode |
| `MM-paper` | `2820f024d10205411ecd7941881d7f3ca2f6e079` | 2026-12-05 | Rat civilisation: secrets test, side dens, docs |
| `stable` | `2820f024d10205411ecd7941881d7f3ca2f6e079` | 2026-12-05 | Rat civilisation: secrets test, side dens, docs |
| `mechanical-menagerie` | `ac23613e574222866889b3ebd1bf0c6175db2404` | 2026-12-02 | Menagerie: slowing Pump Gun, tougher and bigger waves, dearer sentries, respawn rules, smarter digging |
| `experimental` | `a0d5127a40e9317fbe1bf9cf4421911eb2106297` | 2026-12-02 | Notes for the future art importer |
| `base2` | `69c17cf05ea5676dfac83ea373929cb18b2c5fd2` | 2026-12-02 | Mushroom Bag gear; paint / chisel / pantograph on 5 6 8; alerts top right |
| `controller-network-web` | `69c17cf05ea5676dfac83ea373929cb18b2c5fd2` | 2026-12-02 | Mushroom Bag gear; paint / chisel / pantograph on 5 6 8; alerts top right |
| `phase-a-foundations` | `f679ada98a271b1cac383e336e171e4424c4964d` | 2026-11-19 | Changelog and release review: Phase A done |
| `water-and-multiplayer` | `77ce45e6af99bc73565b92da13ccc02aef727a64` | 2026-11-19 | Release review: add your decisions and a revised plan |

`feat/clothespin-zipline`'s one commit was an earlier copy of the Zip-Line; the feature came in
through `printer` as commit `dd03918`.

Kept: `a1-mobile`, `a2-sauce`, `a1-sauce` (last fully playtested), `main`, `legacy-build`,
`photorealism` and `exp/creative-prototype-pass` (both hold work that was never merged).
