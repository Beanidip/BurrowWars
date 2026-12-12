# Recast Navigation for bots and Menagerie machines: findings

Looked into on 2026-12-12 on `printer2`. Question: should the bots (`BotPath` / `BotBrain`) and the
Menagerie machines (`MenagerieSystem.NavField`) navigate with
[recastnavigation](https://github.com/recastnavigation/recastnavigation)?

**Short answer: not as a replacement.** Recast is already inside Godot. A navmesh cannot express
what our movers do (dig, build, team-only passages, gizmo hops), and the current planners are not
the bottleneck. A navmesh could still help in one narrow role, described at the end.

## 1. What "adding Recast" would mean here

The library has three parts:

- **Recast:** turns level geometry into a navmesh.
- **Detour:** path queries on that mesh, plus `DetourTileCache` for fast re-bakes around moving
  obstacles.
- **DetourCrowd:** steers many agents along their paths without bumping.

Godot 4 already ships Recast. `NavigationServer3D.bake_from_source_geometry_data` is Recast
under the hood. Godot uses its own polygon A* instead of Detour, and its own RVO avoidance instead
of DetourCrowd. All of it is in the stock engine and callable from GDScript.

So the choice is:

| Route | Cost to add | Platforms |
|---|---|---|
| **A. Godot's built-in navigation** (Recast bake + Godot queries + RVO avoidance) | GDScript only, no new dependency | Every platform the game ships on. The web build should work (the stock templates include navigation) but was not tested |
| **B. The recastnavigation repo itself**, as a C++ GDExtension (for Detour queries, TileCache, DetourCrowd) | A C++ toolchain plus one build per platform: Windows, macOS (signed), Linux and Web. A web GDExtension needs the dlink web template, a bigger and slower download for the itch build | Each build has to be kept up per Godot version |

Licence is not a problem: recastnavigation is zlib.

## 2. Measured on a real arena

Measured with rig `tests/dev/nav_probe.tscn`: The Office Desk, seed 4242, headless, this
container (4 cores, software only). The navmesh used 0.25-block cells, a 1-block climb, and an
agent 0.25 wide and 1 tall. Each block face facing air was fed in as geometry.

| What | Time |
|---|---|
| Collect the whole map's geometry in GDScript (168,608 triangles) | 1.7 s |
| Recast bake of the whole map (9,069 polygons out) | 0.23-0.28 s |
| Re-bake one 16 x 16 chunk column: geometry / Recast | 25 ms / 2 ms |
| Navigation map ready after adding the mesh (synchronous sync, frames included) | 64 ms |
| **Navmesh path, base to base** (89 points, 166 blocks) | **1.2 ms a query** |
| `BotPath.find`, base to base, walk only (216 steps) | 9-13 ms |
| `BotPath.find`, base to base, dig and build allowed | 10-17 ms |
| `NavField`, one full Menagerie build | 100 ms, spread over 69 ticks (about 1.5 ms a tick) |

Notes on the numbers:

- `BotPath` is sliced: all bots share `BOT_PLAN_SLICE` (120 cells) per tick. A 10 ms search
  therefore costs about 1 ms a tick over several ticks. It is not a frame spike, and the earlier
  perf work keeps host ticks flat with 16 bots (`docs/PERF_AUDIT.md`).
- Godot's queries run in C++, so they are about 8x faster per call. But every terrain edit
  means a re-bake: about 27 ms per chunk now, mostly collecting geometry in GDScript.
- The map also has to sync again. In the probe that took 64 ms of wall time, measured with async
  sync off. With async sync on (the default) it moves to a thread, and queries see the old mesh
  for a few frames.
- TNT and digging edit chunks constantly in this game.

## 3. Why a navmesh doesn't fit the core planners

| What our movers do today | Navmesh |
|---|---|
| **Dig through blocks** as a costed move (`BotPath` "dig" steps, machines tunnelling when stuck) | Not possible. A navmesh only knows open space; a "this wall is diggable, cost 8" edge has no place in it |
| **Build** stairs, bridges and pillars (`BOT_STAIR_DIRT`), lay springs at cliffs | Not possible; the planner would need a second, grid-based fallback anyway |
| **Team-only passability:** own gates and own Team Blocks open, enemy traps cost 60, teammates' blocks avoided | One mesh per team (twice the bakes), and still no per-cell trap costs without many small regions |
| **One-way drops of up to 4 blocks; 1 block up** | Recast's climb is the same up and down; drops would need thousands of one-way `NavigationLink3D`s |
| **Gizmo hops:** springs, Paper Airplane glides, printers, clotheslines | Fits: one `NavigationLink3D` each. But `BotPath` already does all of these (`_special_moves`) |
| **60 machines to one vault** (Menagerie) | A flow field is the right tool: one breadth-first search serves every machine. A navmesh would mean 60 path queries, about 70 ms a refresh |
| Microvoxel-carved blocks, belts 0.08 tall, ladders, water | Each needs special geometry rules in the bake |

In short, Recast would cover the easy part (walking over open ground). We would have to keep
`BotPath` and `NavField` for everything that makes bots and machines interesting, and maintain a
re-bake pipeline that runs on every block edit on top of that.

## 4. Where it could genuinely help (if wanted)

1. **Smoother walking legs (Route A, small).** A navmesh path is straight lines, not grid steps.
   Bots could string-pull a `BotPath` route's long walk sections over a navmesh and look less
   robotic. This is a polish job; a cheap alternative with no navmesh is line-of-sight smoothing
   of `BotPath` routes on the grid.
2. **Crowd steering for machines (Route A).** If Menagerie machines visibly pile up in tunnels or
   at the vault, Godot's built-in RVO avoidance (`NavigationServer3D` agents with avoidance, no
   navmesh needed) is the one Detour-like feature worth trying. It is a few dozen lines in
   `MenagerieSystem._step_autos` and does not need Route B.
3. **Route B (the repo as a GDExtension)** only pays off if we drop the voxel planners entirely,
   which section 3 rules out. I don't recommend it.

## 5. Recommendation

Keep `BotPath` and `NavField` as the planners. Do not add the recastnavigation repo.

If bot or machine movement looks bad in playtests, try these in order:

1. Grid line-of-sight smoothing of bot routes. No new systems, about a day.
2. Godot RVO avoidance for crowded machines.
3. Only then, a navmesh for walk-leg smoothing.

Rig: `tests/dev/nav_probe.tscn` (prints `NAVPROBE` lines; reads the world, changes nothing).
