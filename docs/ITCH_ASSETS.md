# Free itch.io assets (`itch-assets`)

Nothing in the game has changed yet: the pack files aren't here. This is the checked list and the
tool that swaps them in.

**This repo is public.** Files in it can be downloaded by anyone, so only packs marked CC0 (public
domain) are used. Many "free" packs forbid passing the files on.

## The 11 packs

Each page was read on 2026-12-26: free, CC0, and "No generative AI was used" (except Paper
Textures, whose page has no AI row: they are photos of paper, up since at least May 2022).

| Pack | By | For |
|---|---|---|
| [400 Sounds Pack](https://ci.itch.io/400-sounds-pack) | Chequered Ink | Most sounds |
| [200 Free SFX](https://kronbits.itch.io/freesfx) | Kronbits | Machines, cartoon hits |
| [FREE Music Loop Bundle](https://tallbeard.itch.io/music-loop-bundle) | Tallbeard Studios | Music |
| [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack) | pixel-boy and AAA | Small effects |
| [Explosion Animations Pack](https://ansimuz.itch.io/explosion-animations-pack) | ansimuz | Explosion |
| [1-bit Pixel Icons](https://nikoichu.itch.io/pixel-icons) | Nikoichu | Icons |
| [Coins & Gems & Chests & More](https://greatdocbrown.itch.io/coins-gems-etc) | greatdocbrown | Crystal and star icons |
| [Vector Hats](https://rhosgfx.itch.io/vector-hats) | RhosGFX | 10 of 12 hats |
| [Foliage Sprites](https://kenney-assets.itch.io/foliage-sprites) | Kenney | Grass, flowers, tree tops |
| [Input Prompts](https://kenney-assets.itch.io/input-prompts) | Kenney | D-pad, key cap |
| [Paper Textures](https://screwylightbulb.itch.io/paper-textures) | Screwy Lightbulb | Paper panels, buttons, tabs |

## What gets replaced

Every file: [tools/itch/mapping.csv](../tools/itch/mapping.csv).

| | Clear match | Likely: pick once the files are here | Stays |
|---|---|---|---|
| Sounds |  | 107 |  |
| Music |  | 5 |  |
| Icons |  | 34 | 43 |
| Menus | 35 |  | 23 |
| Hats | 10 |  | 2 |
| Scenery | 3 | 7 | 13 |
| Effects | 1 | 14 | 7 |
| Rats |  |  | 12 |
| Blocks |  |  | 3 |
| Fonts |  |  | 2 |
| **Total (321)** | **49** | **167** | **105** |

**Stays, and why**
- **Rats:** no free pack has 9 actions, 3 sides, clothes and team colours.
- **42 icons and the sheet that holds them:** BurrowWars-only items (Stapler Sentry, White-Out, ...) and blocks. No pack draws them.
- **Desk objects:** binder clip, tape, push pin, stamp, coaster. No free AI-free pack has them.
- **Logo, title, app icon, team banners:** the game's own name and cheese.
- **6 effects:** dizzy stars, firework, jetpack, both shields, lava splash. The current ones are MIT.
- **Fonts:** already free.

**Music:** the five tracks are listed as your own (docs/ASSET_LICENSES.md).

## The 46 packs in the handoff list

Its "Tier 1 - Human-Made" label was wrong for at least 10 packs. Many addresses were wrong too.

| # | Pack | Result |
|---|---|---|
| 1 | RATS! (Micax) | Real page is micaxx.itch.io/rats. Free. Real four-legged rats, no clothes, only walk. Doesn't fit |
| 2 | Rat tag page | Not a pack. None of the rats read there fits: too few actions, or can't be passed on |
| 3 | Dog, Cat and Mouse | Not found |
| 4 | 500+ Pixel Hats (RehanDev) | AI-assisted. Only 15 are free. Replaced by Vector Hats |
| 5 | Hopwick VFX | AI-assisted |
| 6 | 100 Smoke, Dust & Dash | AI-assisted, can't be passed on |
| 7 | Impact VFX (Cole Foster) | Not found |
| 8 | Spellspark Free | CC0, but drawn by a script written with AI help |
| 9 | inkharbor flipbooks | AI-assisted (the one page read) |
| 10 | Skulitom explosion | Not found. The creator's other pack is paid and AI-assisted |
| 11 | Northleaf explosion | Page didn't open |
| 12 | Pixel Explosions Pack 3 | Creator's page is at another address. Not checked further |
| 13 | Little Dungeons explosions | Couldn't read the page |
| 14 | PVFX Foundry | CC0 and complete, but its code was refined with AI. **Your call**, see below |
| 15 | Paper Cutout UI Kit (Playswap) | Not free: $1.99 on sale, $4.99 normally |
| 16 | Cardboard Craft UI | AI-assisted, can't be passed on |
| 17 | UI: 01 Paper Theme | By Admurin, not JulioVII. 200 free pieces, can't be passed on |
| 18 | Paper Keys V2.0 | CC BY-SA: changed versions must carry the same licence. Kenney's is simpler |
| 19 | Input Prompts (Kenney) | **Used**, from kenney-assets.itch.io |
| 20 | Gamepad UI (greatdocbrown) | CC0. Not needed next to Kenney's |
| 21 | Paper textures (Odds & Ents) | Free, but no reselling as stock. Replaced by a CC0 one |
| 22 | 1-bit Pixel Icons | **Used**, from its real address |
| 23 | Coins & Gems & Chests | **Used**, from its real address |
| 24 | ssugmi RPG pack | Can't be passed on |
| 25 | HoaKit RPG icons | CC0, AI-assisted code |
| 26 | Pixel Farming Tools | Can't be passed on |
| 27 | GG Studio Sampler | AI-assisted, can't be passed on |
| 28 | Bombs and stuff! | No licence on the page |
| 29 | Flower & Plant Pack | AI-assisted, can't be passed on |
| 30 | Wind Wood trees | Not found |
| 31 | Cozy Material Textures | Not free: $3.89 on sale |
| 32 | Mini Meadow | CC0. Block tiles, but blocks are drawn in code |
| 33 | Sengoku Pixel Pack | Not found |
| 34 | Kenney 2D kits | **Used**: Foliage Sprites. kenney.itch.io itself sells one $19.99 bundle |
| 35 | Cartoonish Music (free part) | Free with credit. Nothing said on passing it on |
| 36 | Kids Music Pack | Exists. Price and licence not read |
| 37 | Spooky Playtime | By David KBD, not Nuallan. CC BY, no AI. A good spare for Mr Bones |
| 38 | A Welcome Haunting | Not on the creator's page |
| 39 | Music Loop Bundle | **Used** |
| 40 | Kawaii Comedy Loops | Not on the creator's page |
| 41 | FilmCow sounds | No AI. Page is silent on passing files on; the terms are in a PDF not read |
| 42 | Shapeforms sounds | No AI, but can't be passed on |
| 43 | Kenney audio packs | Not on either Kenney itch.io page |
| 44 | Toon Box | Not found under that maker |
| 45 | Leohpaz RPG Essentials | Can't be passed on. JDSherbert's not read |
| 46 | Retro Mecha SFX | CC BY, no AI. A good spare for the machines |

## Your calls

1. **PVFX Foundry** ([page](https://nerijs.itch.io/pvfx-foundry)): CC0, and it could cover all the
   effects at once. No image AI, but the maker says AI helped refine the code that draws them.
2. **Your music:** swap your own five tracks for free loops, or keep them?

## Swapping them in

1. Unzip each pack into `itch_packs/<folder>` (folder names: `tools/itch/packs.json`).
2. Fill in `source` for each row of `tools/itch/mapping.csv`. `python3 tools/itch/swap.py --find hat` lists files.
3. `python3 tools/itch/swap.py --sheet before_after.png`
4. Open the project once, then `tools/check.sh`.
5. Move the credits below into the game, and update docs/ASSET_LICENSES.md.

New files keep the old name, size, format and loudness. `swap.py` refuses packs that aren't in
`packs.json`. Undo: `git checkout -- assets`. Its own test: `python3 tools/itch/test_swap.py`.

## Credits draft (for `scripts/ui/credits.gd`, once files are in)

CC0 asks for no credit. The game names every source anyway.

```gdscript
	["Sound effects", "400 Sounds Pack by Chequered Ink; 200 Free SFX by Kronbits", "CC0"],
	["Music", "FREE Music Loop Bundle by Tallbeard Studios", "CC0"],
	["Effects", "Explosion Animations Pack by ansimuz; Ninja Adventure by pixel-boy and AAA", "CC0"],
	["Icons", "1-bit Pixel Icons by Nikoichu; Coins & Gems & Chests & More by greatdocbrown", "CC0"],
	["Hats", "Vector Hats by RhosGFX", "CC0"],
	["Plants and button prompts", "Foliage Sprites and Input Prompts by Kenney", "CC0"],
	["Paper", "Paper Textures by Screwy Lightbulb", "CC0"],
```
