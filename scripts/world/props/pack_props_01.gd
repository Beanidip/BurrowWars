extends RefCounted
## Map pack props, batch 1 (arenas 1-5): the kitchen counter, under the bed,
## the living room, the garden and the office desk. See PackProps for the
## shape format (microvoxel coordinates, 7 per block edge).

const DEFS := {
	# ------------------------------------------------ Giant Kitchen: Toaster Wars
	"mini_toaster": ["Mini Toaster", Vector3i(2, 2, 1), [
		["box", 0, 1, 0, 13, 9, 6, "light_grey"],
		["box", 1, 10, 1, 12, 10, 5, "light_grey"],
		["box", 2, 8, 2, 5, 10, 4, "air"], ["box", 8, 8, 2, 11, 10, 4, "air"],
		["box", 3, 7, 2, 4, 12, 4, "peach"], ["box", 9, 7, 2, 10, 11, 4, "peach"],
		["box", 3, 12, 2, 4, 12, 4, "orange"], ["box", 9, 11, 2, 10, 11, 4, "orange"],
		["box", 0, 6, 6, 1, 7, 6, "black"], ["box", 0, 2, 6, 1, 3, 6, "dark_grey"],
		["box", 0, 0, 0, 1, 0, 1, "black"], ["box", 12, 0, 0, 13, 0, 1, "black"],
		["box", 0, 0, 5, 1, 0, 6, "black"], ["box", 12, 0, 5, 13, 0, 6, "black"],
		["box", 6, 2, 0, 7, 3, 0, "red"]]],
	"butter_dish": ["Butter Dish", Vector3i(2, 1, 1), [
		["box", 0, 0, 0, 13, 1, 6, "white"],
		["box", 3, 2, 1, 10, 4, 5, "yellow"],
		["box", 3, 4, 1, 4, 4, 5, "gold"],
		["box", 1, 2, 0, 12, 2, 0, "sky"], ["box", 1, 2, 6, 12, 2, 6, "sky"]]],
	"salt_shaker": ["Salt Shaker", Vector3i(1, 2, 1), [
		["cyl", 3.5, 3.5, 2.6, 0, 9, "white"],
		["cyl", 3.5, 3.5, 2.6, 10, 12, "light_grey"],
		["cyl", 3.5, 3.5, 1.6, 13, 13, "light_grey"],
		["box", 3, 13, 2, 3, 13, 2, "dark_grey"], ["box", 2, 13, 4, 2, 13, 4, "dark_grey"],
		["box", 4, 13, 4, 4, 13, 4, "dark_grey"],
		["cyl", 3.5, 3.5, 2.7, 3, 3, "sky"]]],
	"spice_jar": ["Spice Jar", Vector3i(1, 1, 1), [
		["cyl", 3.5, 3.5, 2.8, 0, 4, "maroon"],
		["cyl", 3.5, 3.5, 2.9, 1, 3, "white"],
		["box", 1, 2, 0, 5, 2, 1, "red"],
		["cyl", 3.5, 3.5, 2.6, 5, 6, "black"]]],
	"cheese_grater": ["Cheese Grater", Vector3i(1, 2, 1), [
		["box", 0, 0, 0, 6, 11, 6, "light_grey"],
		["box", 1, 0, 1, 5, 11, 5, "air"],
		["box", 2, 3, 0, 2, 3, 0, "black"], ["box", 4, 5, 0, 4, 5, 0, "black"], ["box", 2, 7, 0, 2, 7, 0, "black"],
		["box", 4, 9, 0, 4, 9, 0, "black"], ["box", 0, 4, 2, 0, 4, 2, "black"], ["box", 0, 8, 4, 0, 8, 4, "black"],
		["box", 6, 6, 3, 6, 6, 3, "black"], ["box", 3, 2, 6, 3, 2, 6, "black"],
		["box", 1, 12, 3, 5, 12, 3, "black"], ["box", 1, 13, 3, 5, 13, 3, "black"],
		["box", 2, 0, 2, 4, 1, 4, "yellow"]]],
	"ceramic_mug": ["Ceramic Mug", Vector3i(1, 1, 1), [
		["tube", 3.0, 3.5, 2.7, 1.8, 0, 6, "sky"],
		["cyl", 3.0, 3.5, 2.7, 0, 0, "sky"],
		["box", 0, 2, 0, 6, 2, 6, "air"],
		["tube", 3.0, 3.5, 2.7, 1.8, 2, 2, "white"],
		["cyl", 3.0, 3.5, 1.8, 4, 4, "brown"],
		["rod", 6, 1.5, 3.5, 6, 4.5, 3.5, 0.5, "sky"]]],
	"wooden_spoon": ["Wooden Spoon", Vector3i(2, 1, 1), [
		["rod", 0.5, 1, 3.5, 8.5, 1.5, 3.5, 0.8, "brown"],
		["ball", 10.5, 1.6, 3.5, 2.8, 1.3, 2.4, "brown"],
		["ball", 10.5, 2.4, 3.5, 2.0, 0.9, 1.6, "air"],
		["box", 0, 1, 3, 1, 1, 3, "maroon"]]],
	"bread_loaf": ["Bread Loaf", Vector3i(2, 1, 1), [
		["box", 0, 0, 1, 13, 3, 5, "peach"],
		["ball", 6.5, 3.5, 3.5, 7.0, 2.8, 2.7, "orange"],
		["box", 0, 0, 1, 0, 3, 5, "peach"],
		["box", 3, 6, 2, 3, 6, 4, "peach"], ["box", 7, 6, 2, 7, 6, 4, "peach"], ["box", 11, 5, 2, 11, 5, 4, "peach"]]],
	"clothespin_anchor": ["Clothespin Anchor", Vector3i(1, 2, 1), [
		["box", 0, 0, 0, 6, 1, 6, "brown"],
		["box", 2, 2, 2, 2, 13, 4, "peach"], ["box", 4, 2, 2, 4, 13, 4, "peach"],
		["box", 3, 9, 2, 3, 13, 4, "air"],
		["xcyl", 7, 3.5, 1.6, 1, 5, "light_grey"],
		["box", 1, 1, 1, 5, 1, 1, "red"]]],
	"sponge_block": ["Sponge Block", Vector3i(1, 1, 1), [
		["box", 0, 0, 1, 6, 3, 5, "yellow"],
		["box", 0, 4, 1, 6, 4, 5, "green"],
		["box", 1, 1, 1, 1, 1, 1, "air"], ["box", 4, 2, 5, 4, 2, 5, "air"], ["box", 6, 1, 3, 6, 1, 3, "air"],
		["box", 2, 2, 1, 2, 2, 1, "gold"], ["box", 0, 2, 4, 0, 2, 4, "gold"]]],

	# ------------------------------------------------ Under the Bed
	"dust_bunny_cluster": ["Dust Bunny Cluster", Vector3i(1, 1, 1), [
		["ball", 3.5, 2.5, 3.5, 3.3, 2.5, 3.2, "light_grey"],
		["ball", 1.8, 1.6, 5.0, 1.6, 1.6, 1.6, "grey"],
		["ball", 5.3, 1.6, 1.8, 1.5, 1.5, 1.5, "grey"],
		["box", 2, 3, 0, 2, 3, 0, "black"], ["box", 4, 3, 0, 4, 3, 0, "black"],
		["rod", 3.5, 4.5, 3.5, 4.5, 6.5, 2.5, 0.4, "light_grey"]]],
	"lost_sneaker": ["Lost Sneaker", Vector3i(2, 1, 1), [
		["box", 0, 0, 0, 13, 1, 6, "white"],
		["ball", 6.0, 2.5, 3.5, 6.2, 3.0, 3.2, "red"],
		["box", 0, 0, 0, 13, 0, 6, "white"],
		["ball", 4.0, 5.5, 3.5, 2.6, 1.4, 1.8, "air"],
		["box", 7, 4, 3, 7, 4, 3, "white"], ["box", 9, 4, 3, 9, 4, 3, "white"], ["box", 11, 3, 3, 11, 3, 3, "white"],
		["box", 12, 1, 1, 13, 2, 5, "white"]]],
	"rolled_sock": ["Rolled Sock", Vector3i(1, 1, 1), [
		["xcyl", 3.0, 3.5, 3.0, 0, 6, "white"],
		["xcyl", 3.0, 3.5, 3.1, 2, 2, "blue"], ["xcyl", 3.0, 3.5, 3.1, 4, 4, "red"],
		["xcyl", 3.0, 3.5, 1.4, 0, 0, "light_grey"]]],
	"cardboard_shoebox": ["Cardboard Shoebox", Vector3i(2, 1, 1), [
		["box", 0, 0, 0, 13, 4, 6, "brown"],
		["box", 1, 1, 1, 12, 4, 5, "air"],
		["box", 2, 1, 2, 4, 2, 4, "gold"],
		["box", 6, 5, 0, 13, 6, 6, "peach"],
		["box", 7, 6, 1, 12, 6, 5, "white"]]],
	"wooden_bedpost": ["Wooden Bedpost", Vector3i(1, 3, 1), [
		["cyl", 3.5, 3.5, 2.0, 0, 16, "brown"],
		["cyl", 3.5, 3.5, 3.0, 0, 2, "maroon"],
		["cyl", 3.5, 3.5, 2.6, 8, 9, "maroon"],
		["ball", 3.5, 18.5, 3.5, 2.8, 2.5, 2.8, "brown"],
		["cyl", 3.5, 3.5, 1.0, 20, 20, "gold"]]],
	"alarm_clock": ["Alarm Clock", Vector3i(1, 1, 1), [
		["zcyl", 3.5, 3.5, 2.9, 1, 5, "red"],
		["zcyl", 3.5, 3.5, 2.3, 1, 1, "white"],
		["rod", 3.5, 3.5, 1, 3.5, 5.5, 1, 0.4, "black"], ["rod", 3.5, 3.5, 1, 5.0, 3.5, 1, 0.4, "black"],
		["ball", 1.5, 6.0, 3.5, 1.2, 0.9, 1.2, "gold"], ["ball", 5.5, 6.0, 3.5, 1.2, 0.9, 1.2, "gold"],
		["box", 1, 0, 3, 1, 0, 4, "black"], ["box", 5, 0, 3, 5, 0, 4, "black"]]],
	"desk_lamp": ["Desk Lamp", Vector3i(1, 2, 1), [
		["cyl", 3.5, 3.5, 3.0, 0, 1, "black"],
		["rod", 3.5, 2, 3.5, 1.5, 8.5, 3.5, 0.7, "black"],
		["rod", 1.5, 8.5, 3.5, 4.5, 11.5, 3.5, 0.7, "black"],
		["ball", 4.8, 11.0, 3.5, 2.0, 1.6, 2.2, "yellow"],
		["ball", 5.2, 10.0, 3.5, 1.0, 0.8, 1.0, "white"]]],
	"plush_bear": ["Plush Bear", Vector3i(1, 2, 1), [
		["ball", 3.5, 3.0, 3.5, 3.0, 3.0, 2.8, "brown"],
		["ball", 3.5, 3.0, 1.2, 1.8, 1.8, 0.8, "peach"],
		["ball", 3.5, 8.0, 3.5, 2.6, 2.4, 2.4, "brown"],
		["ball", 1.3, 10.0, 3.5, 1.0, 1.0, 0.8, "brown"], ["ball", 5.7, 10.0, 3.5, 1.0, 1.0, 0.8, "brown"],
		["ball", 3.5, 7.4, 1.3, 1.1, 0.9, 0.7, "peach"],
		["box", 2, 9, 1, 2, 9, 1, "black"], ["box", 4, 9, 1, 4, 9, 1, "black"], ["box", 3, 7, 0, 3, 7, 0, "black"],
		["box", 1, 5, 1, 5, 5, 1, "red"]]],
	"spring_mouse_trap": ["Spring Mouse Trap", Vector3i(2, 1, 1), [
		["box", 0, 0, 0, 13, 0, 6, "peach"],
		["rod", 2, 1, 1, 2, 1, 5, 0.4, "light_grey"],
		["rod", 2, 1, 1, 9, 1, 1, 0.4, "light_grey"], ["rod", 2, 1, 5, 9, 1, 5, 0.4, "light_grey"],
		["xcyl", 1.5, 3.5, 1.0, 1, 3, "light_grey"],
		["box", 10, 1, 2, 12, 1, 4, "light_grey"],
		["box", 10, 2, 2, 12, 3, 4, "yellow"],
		["box", 11, 3, 3, 11, 3, 3, "gold"]]],
	"pillow_fort_block": ["Pillow Fort Block", Vector3i(2, 1, 2), [
		["ball", 3.5, 3.0, 3.5, 3.4, 3.0, 3.4, "white"],
		["ball", 10.5, 3.0, 3.5, 3.4, 3.0, 3.4, "sky"],
		["ball", 3.5, 3.0, 10.5, 3.4, 3.0, 3.4, "sky"],
		["ball", 10.5, 3.0, 10.5, 3.4, 3.0, 3.4, "white"],
		["box", 1, 5, 1, 12, 6, 12, "lavender"],
		["box", 5, 0, 0, 8, 4, 7, "air"]]],

	# ------------------------------------------------ The Living Room (Cat Attack)
	"tv_remote": ["TV Remote", Vector3i(1, 1, 2), [
		["box", 1, 0, 0, 5, 1, 13, "charcoal"],
		["box", 3, 2, 11, 3, 2, 11, "red"],
		["box", 2, 2, 8, 2, 2, 8, "light_grey"], ["box", 4, 2, 8, 4, 2, 8, "light_grey"],
		["box", 2, 2, 6, 2, 2, 6, "light_grey"], ["box", 4, 2, 6, 4, 2, 6, "light_grey"],
		["box", 2, 2, 4, 2, 2, 4, "light_grey"], ["box", 4, 2, 4, 4, 2, 4, "light_grey"],
		["box", 3, 2, 1, 3, 2, 2, "sky"]]],
	"coaster_stack": ["Coaster Stack", Vector3i(1, 1, 1), [
		["cyl", 3.5, 3.5, 3.0, 0, 0, "brown"], ["cyl", 3.6, 3.4, 3.0, 1, 1, "maroon"],
		["cyl", 3.4, 3.6, 3.0, 2, 2, "brown"], ["cyl", 3.5, 3.5, 3.0, 3, 3, "olive"],
		["cyl", 3.5, 3.5, 2.0, 3, 3, "peach"]]],
	"house_slipper": ["House Slipper", Vector3i(2, 1, 1), [
		["ball", 6.5, 0.8, 3.5, 6.6, 0.9, 3.0, "pink"],
		["ball", 9.0, 2.0, 3.5, 3.8, 2.2, 3.0, "pink"],
		["ball", 9.0, 3.4, 3.5, 3.0, 1.3, 2.4, "white"],
		["box", 0, 1, 1, 13, 1, 5, "pink"]]],
	"tissue_box": ["Tissue Box", Vector3i(1, 1, 1), [
		["box", 0, 0, 0, 6, 4, 6, "sky"],
		["box", 0, 2, 0, 6, 2, 6, "white"],
		["box", 2, 4, 2, 4, 4, 4, "air"],
		["ball", 3.5, 5.6, 3.5, 1.6, 1.4, 1.0, "white"]]],
	"yarn_ball": ["Yarn Ball", Vector3i(1, 1, 1), [
		["ball", 3.5, 3.2, 3.5, 3.1, 3.1, 3.1, "red"],
		["rod", 0.8, 2, 1.5, 6.2, 5, 5.5, 0.5, "maroon"],
		["rod", 1, 5, 2, 6, 1.5, 5, 0.5, "maroon"],
		["rod", 3.5, 0.5, 6.4, 6.4, 0.5, 6.4, 0.4, "red"]]],
	"coffee_mug": ["Coffee Mug", Vector3i(1, 1, 1), [
		["tube", 3.0, 3.5, 2.7, 1.8, 0, 6, "white"],
		["cyl", 3.0, 3.5, 2.7, 0, 0, "white"],
		["cyl", 3.0, 3.5, 1.8, 4, 5, "brown"],
		["tube", 3.0, 3.5, 2.75, 1.8, 3, 3, "red"],
		["rod", 6, 1.5, 3.5, 6, 4.5, 3.5, 0.5, "white"]]],
	"cat_collar_bell": ["Cat Collar Bell", Vector3i(1, 1, 1), [
		["box", 0, 5, 2, 6, 6, 4, "red"],
		["ball", 3.5, 2.6, 3.5, 2.5, 2.5, 2.5, "gold"],
		["box", 1, 1, 3, 5, 1, 3, "black"],
		["box", 3, 0, 3, 3, 1, 3, "black"]]],
	"magazine_stack": ["Magazine Stack", Vector3i(1, 1, 1), [
		["box", 0, 0, 0, 6, 0, 5, "blue"], ["box", 1, 1, 0, 6, 1, 6, "white"],
		["box", 0, 2, 1, 5, 2, 6, "coral"], ["box", 0, 3, 0, 6, 3, 5, "yellow"],
		["box", 1, 4, 1, 6, 4, 6, "teal"], ["box", 2, 5, 2, 4, 5, 3, "black"]]],
	"throw_pillow": ["Throw Pillow", Vector3i(2, 1, 1), [
		["ball", 7.0, 3.0, 3.5, 6.8, 3.0, 3.3, "coral"],
		["ball", 7.0, 3.0, 3.5, 6.9, 0.6, 3.4, "peach"],
		["box", 0, 2, 0, 0, 3, 0, "gold"], ["box", 13, 2, 6, 13, 3, 6, "gold"],
		["box", 0, 2, 6, 0, 3, 6, "gold"], ["box", 13, 2, 0, 13, 3, 0, "gold"]]],
	"potted_fern": ["Potted Fern", Vector3i(1, 2, 1), [
		["tube", 3.5, 3.5, 3.0, 2.2, 0, 5, "orange"],
		["cyl", 3.5, 3.5, 2.2, 0, 4, "brown"],
		["rod", 3.5, 5, 3.5, 0.5, 10, 0.5, 0.5, "green"], ["rod", 3.5, 5, 3.5, 6.5, 10, 0.5, 0.5, "green"],
		["rod", 3.5, 5, 3.5, 0.5, 9, 6.5, 0.5, "green"], ["rod", 3.5, 5, 3.5, 6.5, 11, 6.5, 0.5, "lime"],
		["rod", 3.5, 5, 3.5, 3.5, 13, 3.5, 0.5, "lime"]]],

	# ------------------------------------------------ The Garden (Gnome Cannons)
	"ceramic_gnome": ["Ceramic Gnome", Vector3i(1, 2, 1), [
		["cyl", 3.5, 3.5, 2.8, 0, 5, "blue"],
		["cyl", 3.5, 3.5, 2.9, 3, 3, "brown"],
		["ball", 3.5, 7.0, 3.5, 2.2, 1.8, 2.2, "peach"],
		["ball", 3.5, 5.5, 1.8, 1.8, 2.0, 1.0, "white"],
		["cyl", 3.5, 3.5, 2.5, 8, 9, "red"], ["cyl", 3.5, 3.5, 1.8, 10, 11, "red"], ["cyl", 3.5, 3.5, 1.0, 12, 13, "red"],
		["box", 3, 7, 1, 3, 7, 1, "coral"]]],
	"terracotta_pot": ["Terracotta Pot", Vector3i(1, 1, 1), [
		["tube", 3.5, 3.5, 2.9, 2.0, 0, 5, "orange"],
		["tube", 3.5, 3.5, 3.4, 2.4, 5, 6, "orange"],
		["cyl", 3.5, 3.5, 2.0, 0, 4, "dirt"],
		["box", 3, 5, 3, 3, 6, 3, "green"]]],
	"garden_trowel": ["Garden Trowel", Vector3i(1, 1, 2), [
		["rod", 3.5, 1, 0.5, 3.5, 1, 5.5, 0.9, "brown"],
		["rod", 3.5, 1, 5.5, 3.5, 1, 7.5, 0.5, "light_grey"],
		["ball", 3.5, 0.8, 10.5, 2.6, 0.7, 3.2, "light_grey"],
		["box", 3, 1, 0, 3, 1, 0, "red"]]],
	"watering_can": ["Watering Can", Vector3i(2, 1, 1), [
		["cyl", 3.5, 3.5, 3.0, 0, 5, "green"],
		["cyl", 3.5, 3.5, 2.0, 5, 5, "dark_grey"],
		["rod", 6, 1.5, 3.5, 12, 5, 3.5, 0.8, "green"],
		["ball", 12.5, 5.3, 3.5, 1.2, 1.2, 1.5, "light_grey"],
		["rod", 1, 5, 3.5, 3.5, 6.5, 3.5, 0.5, "green"], ["rod", 3.5, 6.5, 3.5, 6, 5, 3.5, 0.5, "green"]]],
	"red_tomato": ["Red Tomato", Vector3i(1, 1, 1), [
		["ball", 3.5, 3.0, 3.5, 3.2, 2.8, 3.2, "red"],
		["rod", 3.5, 5.8, 3.5, 1.5, 5.8, 3.5, 0.4, "green"], ["rod", 3.5, 5.8, 3.5, 5.5, 5.8, 3.5, 0.4, "green"],
		["rod", 3.5, 5.8, 3.5, 3.5, 5.8, 1.5, 0.4, "green"], ["rod", 3.5, 5.8, 3.5, 3.5, 5.8, 5.5, 0.4, "green"],
		["box", 3, 6, 3, 3, 6, 3, "olive"]]],
	"acorn_cluster": ["Acorn Cluster", Vector3i(1, 1, 1), [
		["ball", 2.0, 1.6, 2.0, 1.6, 1.6, 1.6, "brown"], ["ball", 2.0, 3.0, 2.0, 1.7, 0.8, 1.7, "maroon"],
		["ball", 5.0, 1.6, 2.5, 1.6, 1.6, 1.6, "gold"], ["ball", 5.0, 3.0, 2.5, 1.7, 0.8, 1.7, "maroon"],
		["ball", 3.5, 1.6, 5.0, 1.6, 1.6, 1.6, "brown"], ["ball", 3.5, 3.0, 5.0, 1.7, 0.8, 1.7, "maroon"],
		["box", 2, 4, 2, 2, 4, 2, "olive"]]],
	"wooden_fence_post": ["Wooden Fence Post", Vector3i(1, 2, 1), [
		["box", 2, 0, 2, 4, 11, 4, "brown"],
		["box", 3, 12, 3, 3, 12, 3, "brown"],
		["box", 0, 8, 3, 6, 9, 3, "peach"], ["box", 0, 3, 3, 6, 4, 3, "peach"],
		["box", 3, 9, 2, 3, 9, 2, "dark_grey"], ["box", 3, 4, 2, 3, 4, 2, "dark_grey"]]],
	"snail_shell": ["Snail Shell", Vector3i(1, 1, 1), [
		["box", 0, 0, 2, 6, 0, 4, "light_grey"],
		["ball", 3.8, 3.0, 3.5, 2.6, 2.6, 2.2, "peach"],
		["ball", 3.8, 3.0, 3.5, 1.6, 1.6, 2.3, "coral"],
		["ball", 3.8, 3.0, 3.5, 0.8, 0.8, 2.4, "brown"],
		["rod", 0.5, 1, 3, 0.5, 3, 2.5, 0.4, "light_grey"], ["rod", 0.5, 1, 4, 0.5, 3, 4.5, 0.4, "light_grey"]]],
	"seed_packet": ["Seed Packet", Vector3i(1, 1, 1), [
		["box", 1, 0, 3, 5, 6, 3, "white"],
		["box", 1, 0, 4, 5, 6, 4, "peach"],
		["ball", 3.0, 3.5, 2.6, 1.4, 1.4, 0.6, "red"],
		["box", 4, 4, 2, 4, 4, 2, "green"],
		["box", 1, 1, 2, 5, 1, 2, "green"]]],
	"hose_nozzle": ["Hose Nozzle", Vector3i(1, 1, 2), [
		["zcyl", 3.5, 3.0, 1.8, 0, 8, "lime"],
		["zcyl", 3.5, 3.0, 2.6, 9, 12, "yellow"],
		["zcyl", 3.5, 3.0, 1.2, 13, 13, "light_grey"],
		["box", 3, 0, 5, 4, 1, 7, "black"],
		["rod", 3.5, 4.5, 2, 3.5, 5.5, 7, 0.5, "black"]]],

	# ------------------------------------------------ The Office Desk (Printer Pads)
	"desktop_printer": ["Desktop Printer", Vector3i(2, 1, 2), [
		["box", 0, 0, 1, 13, 5, 12, "white"],
		["box", 1, 6, 2, 12, 6, 11, "light_grey"],
		["box", 2, 2, 0, 11, 2, 1, "light_grey"],
		["box", 3, 3, 0, 10, 3, 0, "white"],
		["box", 11, 5, 12, 12, 5, 12, "lime"],
		["box", 2, 6, 12, 11, 6, 13, "white"],
		["box", 3, 3, 12, 10, 3, 12, "black"]]],
	"stapler": ["Stapler", Vector3i(2, 1, 1), [
		["box", 0, 0, 1, 13, 1, 5, "black"],
		["rod", 1, 3, 3.5, 12, 2.5, 3.5, 1.4, "red"],
		["box", 0, 2, 2, 2, 4, 4, "dark_grey"],
		["box", 11, 1, 3, 12, 1, 4, "light_grey"]]],
	"tape_dispenser": ["Tape Dispenser", Vector3i(1, 1, 1), [
		["box", 0, 0, 1, 6, 2, 5, "charcoal"],
		["ball", 3.0, 3.0, 3.5, 3.0, 2.0, 2.0, "charcoal"],
		["zcyl", 2.6, 4.0, 2.2, 2, 4, "peach"],
		["zcyl", 2.6, 4.0, 1.1, 2, 4, "white"],
		["box", 6, 3, 2, 6, 3, 4, "light_grey"]]],
	"sticky_note_pad": ["Sticky-Note Pad", Vector3i(1, 1, 1), [
		["box", 0, 0, 0, 6, 3, 6, "yellow"],
		["box", 0, 1, 0, 6, 1, 6, "gold"],
		["rod", 0.5, 4.5, 0.5, 6.5, 4.5, 6.5, 0.4, "yellow"],
		["box", 0, 4, 1, 6, 4, 6, "yellow"],
		["box", 5, 5, 0, 6, 5, 1, "yellow"]]],
	"paperclip_cup": ["Paperclip Cup", Vector3i(1, 1, 1), [
		["tube", 3.5, 3.5, 3.0, 2.2, 0, 5, "navy"],
		["cyl", 3.5, 3.5, 3.0, 0, 0, "navy"],
		["cyl", 3.5, 3.5, 2.2, 1, 3, "light_grey"],
		["rod", 2.5, 3, 3, 1.5, 6.5, 2, 0.4, "light_grey"], ["rod", 4.5, 3, 4, 5.5, 6.5, 5, 0.4, "light_grey"],
		["rod", 3.5, 3, 3.5, 3.5, 6.5, 4.5, 0.4, "sky"]]],
	"binder_clip": ["Binder Clip", Vector3i(1, 1, 1), [
		["box", 0, 0, 1, 6, 1, 5, "black"],
		["box", 1, 2, 1, 5, 2, 5, "black"],
		["box", 2, 3, 1, 4, 3, 5, "black"],
		["box", 2, 0, 2, 4, 2, 4, "air"],
		["rod", 1.5, 3.5, 1, 0.5, 6.5, 1, 0.4, "light_grey"], ["rod", 5.5, 3.5, 1, 6.5, 6.5, 1, 0.4, "light_grey"],
		["rod", 0.5, 6.5, 1, 6.5, 6.5, 1, 0.4, "light_grey"]]],
	"pencil_sharpener": ["Pencil Sharpener", Vector3i(1, 1, 1), [
		["box", 1, 0, 1, 5, 4, 5, "red"],
		["zcyl", 3.5, 2.5, 1.2, 0, 1, "black"],
		["box", 5, 1, 2, 5, 3, 2, "light_grey"],
		["box", 1, 5, 1, 5, 5, 5, "maroon"],
		["rod", 3.5, 2.5, 0, 3.5, 2.5, -2, 0.6, "yellow"]]],
	"desk_calendar": ["Desk Calendar", Vector3i(1, 1, 1), [
		["rod", 0.5, 0.5, 3.5, 3.5, 5.5, 3.5, 0.7, "white"], ["rod", 6.5, 0.5, 3.5, 3.5, 5.5, 3.5, 0.7, "white"],
		["box", 0, 0, 1, 6, 0, 6, "white"],
		["box", 1, 1, 1, 5, 4, 1, "white"],
		["box", 1, 4, 1, 5, 4, 1, "red"],
		["box", 2, 2, 1, 2, 2, 1, "grey"], ["box", 4, 2, 1, 4, 2, 1, "grey"], ["box", 3, 3, 1, 3, 3, 1, "grey"]]],
	"origami_rat": ["Origami Rat", Vector3i(1, 1, 1), [
		["box", 1, 0, 2, 4, 1, 4, "light_grey"],
		["box", 2, 2, 2, 4, 2, 4, "white"],
		["box", 3, 3, 3, 4, 3, 3, "white"],
		["rod", 0.5, 1, 3.5, 0.5, 2.5, 3.5, 0.4, "light_grey"],
		["box", 5, 1, 3, 6, 1, 3, "white"],
		["box", 5, 2, 2, 5, 3, 2, "pink"], ["box", 5, 2, 4, 5, 3, 4, "pink"],
		["box", 6, 1, 3, 6, 1, 3, "black"],
		["rod", 1, 0.5, 3.5, -1, 0.5, 6, 0.4, "pink"]]],
}

const SETS := {
	"giant_kitchen_toaster": ["mini_toaster", "butter_dish", "salt_shaker", "spice_jar", "cheese_grater",
		"ceramic_mug", "wooden_spoon", "bread_loaf", "clothespin_anchor", "sponge_block"],
	"bedroom_underbed": ["dust_bunny_cluster", "lost_sneaker", "rolled_sock", "cardboard_shoebox", "wooden_bedpost",
		"alarm_clock", "desk_lamp", "plush_bear", "spring_mouse_trap", "pillow_fort_block"],
	"inside_house_cat_attack": ["tv_remote", "coaster_stack", "house_slipper", "tissue_box", "yarn_ball",
		"coffee_mug", "cat_collar_bell", "magazine_stack", "throw_pillow", "potted_fern"],
	"garden_gnome_cannon": ["ceramic_gnome", "terracotta_pot", "garden_trowel", "watering_can", "red_tomato",
		"acorn_cluster", "wooden_fence_post", "snail_shell", "seed_packet", "hose_nozzle"],
	"office_desk_printer": ["desktop_printer", "stapler", "tape_dispenser", "sticky_note_pad", "coffee_mug",
		"paperclip_cup", "binder_clip", "pencil_sharpener", "desk_calendar", "origami_rat"],
}
