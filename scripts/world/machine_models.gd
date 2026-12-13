class_name MachineModels
extends RefCounted
## The siege machines as data: [min, max, colour] box lists, in the units the
## placed machine uses (one block cell). ContraptionView merges each list into
## one mesh for the machine in the world; PawProps shrinks the same lists into
## the held prop, so what you hold is what you put down (docs/STYLE_GUIDE.md).
##
## Look: improvised DIY from office and art supplies. A matchbox carriage on
## bottle-cap wheels, a paper-towel-tube barrel bound with rubber bands, a
## popsicle-stick crane with a binder-clip hook, an eraser-cabbed matchbox
## dozer on rubber-band tracks pushing a bent tin lid. Team colour only as a
## tape strip.

const MATCH_RED := Color(0.8, 0.24, 0.2)       # matchbox sleeve
const LABEL := Color(0.96, 0.92, 0.8)           # the printed label panel
const STRIKER := Color(0.42, 0.28, 0.2)         # the brown striking strip
const KRAFT := Color(0.71, 0.53, 0.33)
const TUBE := Color(0.8, 0.64, 0.44)            # paper towel tube
const TUBE_SEAM := Color(0.64, 0.48, 0.3)
const BAND := Color(0.82, 0.42, 0.34)           # red rubber band
const CAP_GREEN := Color(0.3, 0.6, 0.36)        # bottle cap
const CAP_RIM := Color(0.74, 0.75, 0.8)         # its crimped steel rim
const POPSICLE := Color(0.9, 0.78, 0.52)
const MATCH_TIP := Color(0.85, 0.25, 0.2)
const TWINE := Color(0.8, 0.68, 0.46)
const TAPE := Color(0.94, 0.88, 0.68)
const ERASER := Color(0.95, 0.6, 0.62)
const BLISTER := Color(0.7, 0.86, 0.96)         # clear blister-pack window
const TIN := Color(0.74, 0.75, 0.8)
const TIN_DARK := Color(0.56, 0.57, 0.62)
const BRASS := Color(0.88, 0.68, 0.27)
const CLIP_BLACK := Color(0.16, 0.16, 0.18)
const STRAW_A := Color(0.96, 0.96, 0.94)
const STRAW_B := Color(0.86, 0.3, 0.32)
const CEREAL := Color(0.97, 0.8, 0.26)          # cereal-box card


static func _cap(out: Array, x0: float, x1: float, cy: float, cz: float, r: float, c: Color) -> void:
	## A bottle cap wheel seen side-on: a crimped steel rim with the coloured
	## top standing a little proud on the outside face.
	out.append([Vector3(x0, cy - r, cz - r), Vector3(x1, cy + r, cz + r), CAP_RIM])
	var left := x1 < 0.5
	var fx0 := x0 - 0.01 if left else x0 + 0.02
	var fx1 := x1 - 0.02 if left else x1 + 0.01
	out.append([Vector3(fx0, cy - r + 0.03, cz - r + 0.03), Vector3(fx1, cy + r - 0.03, cz + r - 0.03), c])


static func _matchbox(out: Array, a: Vector3, b: Vector3) -> void:
	## A matchbox sleeve: red, a cream label on the long sides, brown strikers
	## on the ends.
	out.append([a, b, MATCH_RED])
	var h := b.y - a.y
	out.append([Vector3(a.x + 0.06, a.y + h * 0.25, a.z - 0.01), Vector3(b.x - 0.06, b.y - h * 0.25, b.z + 0.01), LABEL])
	out.append([Vector3(a.x - 0.01, a.y + h * 0.2, a.z + 0.08), Vector3(a.x, b.y - h * 0.2, b.z - 0.08), STRIKER])
	out.append([Vector3(b.x, a.y + h * 0.2, a.z + 0.08), Vector3(b.x + 0.01, b.y - h * 0.2, b.z - 0.08), STRIKER])


# ---------------------------------------------------------------- cannon

static func cannon_deck(team: Color) -> Array:
	## The carriage, in cell space (0..1): a matchbox on four bottle caps.
	var out: Array = []
	_matchbox(out, Vector3(0.12, 0.14, 0.1), Vector3(0.88, 0.42, 0.9))
	out.append([Vector3(0.12, 0.42, 0.1), Vector3(0.88, 0.46, 0.2), team])     # team tape front
	out.append([Vector3(0.12, 0.42, 0.8), Vector3(0.88, 0.46, 0.9), team])     # and back
	for wz: float in [0.25, 0.75]:
		_cap(out, -0.02, 0.1, 0.18, wz, 0.18, CAP_GREEN)
		_cap(out, 0.9, 1.02, 0.18, wz, 0.18, CAP_GREEN)
		out.append([Vector3(-0.04, 0.15, wz - 0.03), Vector3(1.04, 0.21, wz + 0.03), POPSICLE])   # popsicle axle
	return out


static func cannon_turret() -> Array:
	## The swivel: a roll of masking tape lying flat, a kraft block in its hole.
	return [[Vector3(-0.3, 0, -0.3), Vector3(0.3, 0.16, 0.3), TAPE],
		[Vector3(-0.18, 0.0, -0.18), Vector3(0.18, 0.42, 0.18), KRAFT],
		[Vector3(-0.2, 0.3, -0.2), Vector3(0.2, 0.36, 0.2), BAND]]


static func cannon_barrel() -> Array:
	## A paper towel tube (seam stripes), rubber bands round it, a tape cuff at
	## the muzzle and a striped drinking-straw fuse at the back. Points -Z.
	var out: Array = [[Vector3(-0.21, -0.21, -1.2), Vector3(0.21, 0.21, 0.35), TUBE]]
	for z: float in [-1.0, -0.62, -0.24, 0.14]:   # the spiral seam, one stripe per wind
		out.append([Vector3(-0.215, 0.05, z), Vector3(0.215, 0.09, z + 0.05), TUBE_SEAM])
	for z: float in [-0.7, -0.1]:
		out.append([Vector3(-0.23, -0.23, z), Vector3(0.23, 0.23, z + 0.06), BAND])
	out.append([Vector3(-0.25, -0.25, -1.3), Vector3(0.25, 0.25, -1.12), TAPE])   # tape cuff on the muzzle
	out.append([Vector3(-0.15, -0.15, -1.31), Vector3(0.15, 0.15, -1.3), STRIKER])   # the dark bore
	out.append([Vector3(-0.22, -0.22, 0.3), Vector3(0.22, 0.22, 0.36), LABEL])    # card cap on the back
	for i in 4:   # the striped straw fuse
		var y := 0.2 + i * 0.05
		out.append([Vector3(-0.025, y, 0.26), Vector3(0.025, y + 0.05, 0.31), STRAW_A if i % 2 == 0 else STRAW_B])
	return out


# ---------------------------------------------------------------- crane

static func crane_base(team: Color, mast: float) -> Array:
	## A cereal-box base, a popsicle-stick lattice mast with matchstick rungs,
	## twine lashings.
	var out: Array = [[Vector3(0.05, 0, 0.05), Vector3(0.95, 0.5, 0.95), CEREAL],
		[Vector3(0.04, 0.2, 0.04), Vector3(0.96, 0.3, 0.96), MATCH_RED],          # the box's printed band
		[Vector3(0.2, 0.5, 0.2), Vector3(0.8, 0.56, 0.8), team]]
	for p: Vector2 in [Vector2(0.36, 0.36), Vector2(0.56, 0.36), Vector2(0.36, 0.56), Vector2(0.56, 0.56)]:
		out.append([Vector3(p.x, 0.5, p.y), Vector3(p.x + 0.08, mast, p.y + 0.08), POPSICLE])
	var y := 0.9
	while y < mast - 0.2:   # matchstick rungs with red tips, alternating sides
		out.append([Vector3(0.34, y, 0.43), Vector3(0.66, y + 0.04, 0.47), POPSICLE])
		out.append([Vector3(0.66, y - 0.01, 0.42), Vector3(0.71, y + 0.05, 0.48), MATCH_TIP])
		y += 0.7
	for ly: float in [mast * 0.5, mast - 0.25]:
		out.append([Vector3(0.34, ly, 0.34), Vector3(0.66, ly + 0.08, 0.66), TWINE])
	return out


static func crane_jib(reach: float) -> Array:
	## The jib (points -Z from the mast top): a popsicle stick with a washi-tape
	## stripe, a binder clip at the tip, an eraser counterweight held on with a
	## rubber band.
	return [[Vector3(-0.12, -0.1, -reach), Vector3(0.12, 0.12, 0.9), POPSICLE],
		[Vector3(-0.13, 0.12, -reach * 0.6), Vector3(0.13, 0.14, -reach * 0.4), TAPE],
		[Vector3(-0.16, -0.22, -reach - 0.08), Vector3(0.16, 0.16, -reach + 0.14), CLIP_BLACK],   # binder clip
		[Vector3(-0.1, 0.16, -reach - 0.02), Vector3(0.1, 0.3, -reach + 0.02), TIN],          # its steel handle
		[Vector3(-0.3, -0.35, 0.5), Vector3(0.3, 0.2, 1.0), ERASER],
		[Vector3(-0.31, -0.1, 0.5), Vector3(0.31, -0.02, 1.01), BAND]]


static func crane_cable() -> Array:
	return [[Vector3(-0.03, -0.5, -0.03), Vector3(0.03, 0.5, 0.03), TWINE]]


# ---------------------------------------------------------------- dozer

static func dozer_tracks() -> Array:
	## Rubber-band tracks over bottle caps, in cell space.
	var out: Array = [[Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.06, 1.0), STRIKER]]
	for x: Array in [[-0.01, 0.16], [0.84, 1.01]]:
		out.append([Vector3(x[0], 0.02, -0.01), Vector3(x[1], 0.18, 1.01), BAND])
		for z: float in [0.2, 0.5, 0.8]:
			out.append([Vector3(x[0] - 0.01, 0.05, z - 0.07), Vector3(x[1] + 0.01, 0.15, z + 0.07), CAP_RIM])
	return out


static func dozer_body(team: Color) -> Array:
	## Centred on the cell: a matchbox body, an eraser cab with a blister-pack
	## window, a team tape strip, a straw exhaust, a brass push bar.
	var out: Array = []
	_matchbox(out, Vector3(-0.42, 0.18, -0.3), Vector3(0.42, 0.75, 0.46))
	out.append_array([
		[Vector3(-0.3, 0.75, 0.0), Vector3(0.3, 1.2, 0.42), ERASER],
		[Vector3(-0.31, 1.1, -0.01), Vector3(0.31, 1.16, 0.43), team],
		[Vector3(-0.22, 0.86, -0.02), Vector3(0.22, 1.06, 0.0), BLISTER],
		[Vector3(0.3, 0.75, 0.3), Vector3(0.36, 1.35, 0.36), STRAW_A],
		[Vector3(0.295, 1.0, 0.295), Vector3(0.365, 1.08, 0.365), STRAW_B],
		[Vector3(0.295, 1.2, 0.295), Vector3(0.365, 1.28, 0.365), STRAW_B],
		[Vector3(-0.1, 0.3, -0.5), Vector3(0.1, 0.5, -0.3), BRASS]])
	return out


static func dozer_blade() -> Array:
	## A bent tin lid with a tape edge and two brass fasteners. Its footprint
	## matches SiegeSystem's blade cells.
	return [[Vector3(-1.48, 0.02, -0.14), Vector3(1.48, 1.7, 0.0), TIN],
		[Vector3(-1.48, 0.02, -0.26), Vector3(1.48, 0.3, -0.14), TIN_DARK],
		[Vector3(-1.49, 1.6, -0.16), Vector3(1.49, 1.72, 0.01), TAPE],
		[Vector3(-0.8, 0.8, 0.0), Vector3(-0.66, 0.94, 0.04), BRASS],
		[Vector3(0.66, 0.8, 0.0), Vector3(0.8, 0.94, 0.04), BRASS]]
