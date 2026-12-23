# Known issues

Checked against the code on 2026-12-16 (v2.4.0). None of these block finishing a match.

| Issue | How to see it | Notes |
|---|---|---|
| Legacy art and sound still in the build | Rat side views, menu art strips, most sound effects | Marked "must not ship" in `docs/ASSET_LICENSES.md`; the developer is redrawing and redoing them. `docs/ART_TO_MAKE.md` and `docs/SOUND_LIST.md` list every file. |
| No public servers yet | Play Online | `servers.json` is empty, so the server list is empty and browser players can't play online. Hosted and LAN games work. |
| Hosting from home needs port forwarding | Host behind a home router | UDP 24565. No relay or NAT punch-through; a dedicated server avoids it. |
| No in-game bug report link | - | Players need to be told where to send bugs and where the log file is. |
| Team score can pass the goal | Bank 3 cheese when 1 short | Cosmetic: "9 / 8". |
| Gizmo paths assume a rat keeps running the way it was thrown | R on, or a gizmo in hand | A rat that lets go of the stick mid-air comes down a little short of the chalk; one that runs on lands a little past it. Loose cheese has its own dot where it differs by more than a block. Not shown: chained gizmos past the next launcher for gizmos already placed (each draws its own; the one in your hand, or pinned, traces the whole chain in gold), highways, zip-lines. The gold chain rolls cheese off belts the cheese's way but follows fans, arms and launchers by their chalk, so a near miss at a gizmo's edge can still read as a hit. |
| You cannot stand on a spring | Walk onto one | Any contact launches. Intended as a trap, awkward as furniture. |
| Bots use a subset of the toys | Any match | Team-mode bots dig, carry, bonk, bridge, dash, buy and fire jetpacks or glide on Paper Airplanes, bounce off springs (and lay their own at cliffs), step through their team's teleporters, ride their team's clotheslines, walk straight across open ground on planned routes, mine and bank scrap, fall for decoys and chase Wind-up Decoys, ping, and send Moon Cheese home with Angle Springs, catapults and belts (no fans, grabbers, sticky hands or grenades; on Ocean, The Sewer and Garage Workbench they rarely reach the drop in time). They never use class abilities, machines (cannon, crane, bulldozer), Mobile TNT, White-Out, paperweights, the Magnet, the chisel or the pantograph. Menagerie colony bots fight with the wrench and Pump Gun, repair and upgrade the colony's sentries and buy their own tool upgrades, but never buy sentries. |
| Textures and objects are reported as leaked when the game quits | Quit from a console window | Lines such as "Texture ... leaked" and "ObjectDB instances were leaked at exit" print as the process ends. The system frees all of it; nothing leaks while playing. `tools/check.sh` ignores those lines. |
| A late joiner doesn't see a printer trip in progress | Join while a rat is being printed | The rat stands on the scanner, then pops out at the exit (1.5 s at most). |
| Two Sticky Hands can take turns on one rat | Face two hands at one shaft | Each hand has its own cooldown; untested whether a ring of hands can juggle a rat. |
| Bots treat carved blocks as solid | Carve a low tunnel | They dig through rather than use it. |
| Bots go the long way round their team's builds | Teammates built walls, traps or gizmos across the way | On purpose: bots never break, dig out or build over their teammates' work (`Match.bot_spares`), nor fill a hole a teammate dug unless they are stuck in it. The other team's bots show neither courtesy. |
| A badly stuck bot respawns | Rare; after about 24 s without moving | It leaves its cheese where it stood. `tests/bot_soak.tscn` prints any wait over 15 s as `slow`; none on its three maps since the shaft-lip fix (2026-12-20). |
| Machines are one block big | Place a crane | They read as toys rather than "heavy". Bigger footprints would need multi-cell transport. |
| Pantograph copies building materials only | Copy a room with ladders | Gadgets are left out; the message says so. |
| Chisel edits one microvoxel at a time | Carve a doorway | No brush sizes yet; big carvings are slow. |
| Third-person camera pulls in inside one-block tunnels | Dig a tunnel and walk in | It becomes near first person. V (first person) is nicer underground. |
| Steam features not started | - | No Steam lobbies, invites, achievements or Deck on-screen keyboard yet (needs a Steamworks account and GodotSteam). |
| macOS build unsigned | Open it on a Mac | Gatekeeper warns until it is signed and notarised (Apple Developer ID). |
| Windows build unsigned | First run | SmartScreen: More info > Run anyway. |
