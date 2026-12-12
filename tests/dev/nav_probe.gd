extends Node
## Probe: how fast does Godot's built-in navmesh baker (Recast inside) handle a
## Burrow Wars arena, a one-chunk re-bake, and path queries, against BotPath
## and the Menagerie's NavField? Findings: docs/NAVIGATION_RECAST.md.
##   godot --headless --path . res://tests/dev/nav_probe.tscn   (prints NAVPROBE lines)
## Reads the world only; changes nothing.

var m: Match

func faces_for(x0: int, z0: int, x1: int, z1: int) -> PackedVector3Array:
	var f := PackedVector3Array()
	var w := m.world
	for y in VoxelWorld.SY:
		for z in range(z0, z1):
			for x in range(x0, x1):
				if Blocks.SOLID[w.get_block(x, y, z)] == 0:
					continue
				var p := Vector3(x, y, z)
				# top
				if y + 1 < VoxelWorld.SY and Blocks.SOLID[w.get_block(x, y + 1, z)] == 0:
					var a := p + Vector3(0, 1, 0); var b := p + Vector3(1, 1, 0); var c := p + Vector3(1, 1, 1); var d := p + Vector3(0, 1, 1)
					f.append_array([a, b, c, a, c, d])
				# bottom (ceilings matter for clearance)
				if y > 0 and Blocks.SOLID[w.get_block(x, y - 1, z)] == 0:
					var a2 := p; var b2 := p + Vector3(0, 0, 1); var c2 := p + Vector3(1, 0, 1); var d2 := p + Vector3(1, 0, 0)
					f.append_array([a2, b2, c2, a2, c2, d2])
				# sides
				for n: Vector3i in [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,0,1), Vector3i(0,0,-1)]:
					if Blocks.SOLID[w.get_block(x + n.x, y, z + n.z)] != 0:
						continue
					var o := p + Vector3(maxf(n.x, 0), 0, maxf(n.z, 0))
					var t := Vector3(absf(n.z), 0, absf(n.x))
					var up := Vector3(0, 1, 0)
					f.append_array([o, o + t, o + t + up, o, o + t + up, o + up])
	return f

func settings() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_height = 1.0
	nm.agent_radius = 0.25
	nm.agent_max_climb = 1.0
	nm.agent_max_slope = 50.0
	nm.region_min_size = 2.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	return nm

func bake(x0: int, z0: int, x1: int, z1: int) -> Array:
	var t0 := Time.get_ticks_usec()
	var f := faces_for(x0, z0, x1, z1)
	var t1 := Time.get_ticks_usec()
	var src := NavigationMeshSourceGeometryData3D.new()
	src.add_faces(f, Transform3D.IDENTITY)
	var nm := settings()
	if x1 - x0 < VoxelWorld.SX:
		nm.filter_baking_aabb = AABB(Vector3(x0, 0, z0), Vector3(x1 - x0, VoxelWorld.SY, z1 - z0))
		nm.border_size = 1.0
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var t2 := Time.get_ticks_usec()
	return [nm, f.size() / 3, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0]

func _ready() -> void:
	m = Match.new()
	add_child(m)
	m.setup({"mode": "race", "seed": 4242, "goal": 30, "arena": "the_office_desk", "team": 0, "class": "builder", "team_size": 1}, false)
	var whole := bake(0, 0, VoxelWorld.SX, VoxelWorld.SZ)
	var nm: NavigationMesh = whole[0]
	print("NAVPROBE whole map: %d triangles in, geometry %.0f ms, Recast bake %.0f ms, %d polygons, %d vertices out" % [whole[1], whole[2], whole[3], nm.get_polygon_count(), nm.get_vertices().size()])
	var chunk := bake(48, 48, 64, 64)
	print("NAVPROBE one 16x16 chunk column (with border): %d triangles in, geometry %.1f ms, bake %.1f ms, %d polygons" % [chunk[1], chunk[2], chunk[3], (chunk[0] as NavigationMesh).get_polygon_count()])
	# path queries on the whole-map mesh
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.25)
	NavigationServer3D.map_set_active(map, true)
	var reg := NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(reg, map)
	NavigationServer3D.region_set_navigation_mesh(reg, nm)
	if NavigationServer3D.has_method("map_set_use_async_iterations"):
		NavigationServer3D.call("map_set_use_async_iterations", map, false)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(map, 0.01)
	var it0 := NavigationServer3D.map_get_iteration_id(map)
	var tw := Time.get_ticks_usec()
	for i in 600:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > it0 + 1:
			break
	print("NAVPROBE map ready after %.0f ms wall time (frames included), iteration %d" % [(Time.get_ticks_usec() - tw) / 1000.0, NavigationServer3D.map_get_iteration_id(map)])
	print("NAVPROBE map regions %d, region enabled %s, map active %s, nm polys %d" % [NavigationServer3D.map_get_regions(map).size(), NavigationServer3D.region_get_enabled(reg), NavigationServer3D.map_is_active(map), nm.get_polygon_count()])
	var a := m.spawn_point(0)
	var b := m.spawn_point(1)
	var ca := NavigationServer3D.map_get_closest_point(map, a)
	var cb := NavigationServer3D.map_get_closest_point(map, b)
	print("NAVPROBE closest mesh points: blue %s (%.2f off), red %s (%.2f off); map iteration %d" % [ca, ca.distance_to(a), cb, cb.distance_to(b), NavigationServer3D.map_get_iteration_id(map)])
	var t0 := Time.get_ticks_usec()
	var path := PackedVector3Array()
	for i in 20:
		path = NavigationServer3D.map_get_path(map, a, b, true)
	var t1 := Time.get_ticks_usec()
	var plen := 0.0
	for i in range(1, path.size()):
		plen += path[i].distance_to(path[i - 1])
	print("NAVPROBE navmesh path base to base: %d points, %.0f blocks long, %.3f ms a query (avg of 20); ends at %s (goal %s)" % [path.size(), plen, (t1 - t0) / 20000.0, path[-1] if path.size() > 0 else "-", b])
	var bp := BotPath.new(m, 0)
	bp.builds = false
	var goal := AABB(b - Vector3(1.5, 0.5, 1.5), Vector3(3, 2, 3))
	t0 = Time.get_ticks_usec()
	var r := bp.find(Vector3i(a.floor()), goal, 200000)
	t1 = Time.get_ticks_usec()
	print("NAVPROBE BotPath base to base (no building): %d steps, %.1f ms, reached=%s" % [r.size(), (t1 - t0) / 1000.0, str(not r.is_empty())])
	bp.builds = true
	t0 = Time.get_ticks_usec()
	r = bp.find(Vector3i(a.floor()), goal, 200000)
	t1 = Time.get_ticks_usec()
	print("NAVPROBE BotPath base to base (dig/build allowed): %d steps, %.1f ms" % [r.size(), (t1 - t0) / 1000.0])
	# Menagerie flow field: one full build, all slices at once
	var nf := MenagerieSystem.NavField.new(m.world)
	nf.goals = [Vector3i(b.floor())]
	t0 = Time.get_ticks_usec()
	var guard := 0
	while not nf.ready and guard < 100000:
		nf.step(0.016)
		guard += 1
	t1 = Time.get_ticks_usec()
	print("NAVPROBE NavField full build: %.0f ms over %d ticks (%d cells a tick)" % [(t1 - t0) / 1000.0, guard, MenagerieSystem.NavField.STEPS_PER_TICK])
	NavigationServer3D.free_rid(reg)
	NavigationServer3D.free_rid(map)
	print("NAVPROBE done")
	get_tree().quit()
