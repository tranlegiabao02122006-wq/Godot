@tool
extends TileMapLayer
## Generates terrain for all 3 biomes (forest, autumn, winter) using floor_tiles_1.png (32x32).
## Runs both in the Godot Editor (@tool) and at runtime.

const SOURCE_ID := 0
const MAP_WIDTH := 90
const BOTTOM_ROW := 14

const GREEN_OFFSET := 0
const AUTUMN_OFFSET := 6
const WINTER_OFFSET := 12

@export_enum("forest", "autumn", "winter", "forbidden", "meadow", "emerald", "ruins", "desert", "frostpeak", "citadel") var map_preset: String = "forest"


func _ready() -> void:
	build_map()


func build_map() -> void:
	clear()
	match map_preset:
		"autumn":
			_build_autumn()
		"winter":
			_build_winter()
		"forbidden":
			_build_forbidden()
		"meadow":
			_build_from_segments([[16, 10], [32, 9], [48, 8], [66, 9], [89, 10]], GREEN_OFFSET, [[20, 26, 6], [36, 42, 5], [54, 60, 6], [70, 76, 7]])
		"emerald":
			_build_from_segments([[14, 10], [26, 8], [40, 9], [56, 7], [72, 9], [89, 10]], GREEN_OFFSET, [[16, 21, 6], [30, 36, 6], [44, 50, 5], [60, 67, 5], [75, 81, 6]])
		"ruins":
			_build_from_segments([[15, 10], [28, 9], [42, 10], [58, 8], [74, 9], [89, 10]], AUTUMN_OFFSET, [[18, 24, 6], [31, 38, 7], [46, 53, 5], [62, 69, 6], [76, 82, 7]])
		"desert":
			_build_from_segments([[18, 10], [34, 9], [46, 8], [60, 9], [74, 8], [89, 10]], AUTUMN_OFFSET, [[22, 28, 6], [38, 43, 5], [50, 56, 6], [64, 70, 5], [77, 83, 6]])
		"frostpeak":
			_build_from_segments([[12, 10], [24, 9], [36, 8], [50, 7], [64, 8], [76, 7], [89, 9]], WINTER_OFFSET, [[15, 20, 6], [28, 33, 5], [40, 46, 4], [54, 60, 5], [68, 73, 4], [79, 84, 5]])
		"citadel":
			_build_from_segments([[16, 10], [30, 9], [44, 8], [62, 8], [76, 9], [89, 10]], AUTUMN_OFFSET, [[19, 25, 6], [34, 40, 5], [48, 56, 5], [66, 72, 6]])
		_:
			_build_forest()


func _build_forest() -> void:
	var heights: Array[int] = []
	heights.resize(MAP_WIDTH)
	for x in range(MAP_WIDTH):
		if x <= 25:
			heights[x] = 10
		elif x <= 31:
			heights[x] = 9
		elif x <= 38:
			heights[x] = 8
		elif x <= 44:
			heights[x] = 9
		elif x <= 49:
			heights[x] = 10
		elif x <= 55:
			heights[x] = 9
		elif x <= 63:
			heights[x] = 8
		elif x <= 68:
			heights[x] = 9
		elif x <= 73:
			heights[x] = 10
		elif x <= 84:
			heights[x] = 13
		else:
			heights[x] = 10

	for x in range(MAP_WIDTH):
		var biome_y := AUTUMN_OFFSET if (x >= 49 and x <= 71) else GREEN_OFFSET
		_paint_column(x, heights, biome_y)

	_place_platform(18, 22, 7, GREEN_OFFSET)
	_place_platform(28, 32, 6, GREEN_OFFSET)
	_place_platform(36, 41, 5, GREEN_OFFSET)
	_place_platform(45, 48, 7, GREEN_OFFSET)
	_place_platform(56, 61, 5, AUTUMN_OFFSET)
	_place_platform(73, 76, 10, GREEN_OFFSET)
	_place_platform(79, 82, 9, GREEN_OFFSET)


func _build_autumn() -> void:
	var heights: Array[int] = []
	heights.resize(MAP_WIDTH)
	for x in range(MAP_WIDTH):
		if x <= 14:
			heights[x] = 10
		elif x <= 24:
			heights[x] = 9
		elif x <= 34:
			heights[x] = 10
		elif x <= 46:
			heights[x] = 8
		elif x <= 56:
			heights[x] = 9
		elif x <= 68:
			heights[x] = 10
		elif x <= 78:
			heights[x] = 9
		else:
			heights[x] = 10

	for x in range(MAP_WIDTH):
		_paint_column(x, heights, AUTUMN_OFFSET)

	_place_platform(16, 21, 6, AUTUMN_OFFSET)
	_place_platform(26, 32, 7, AUTUMN_OFFSET)
	_place_platform(38, 43, 5, AUTUMN_OFFSET)
	_place_platform(50, 55, 6, AUTUMN_OFFSET)
	_place_platform(60, 66, 7, AUTUMN_OFFSET)
	_place_platform(70, 75, 6, AUTUMN_OFFSET)


func _build_winter() -> void:
	var heights: Array[int] = []
	heights.resize(MAP_WIDTH)
	for x in range(MAP_WIDTH):
		if x <= 12:
			heights[x] = 10
		elif x <= 22:
			heights[x] = 9
		elif x <= 34:
			heights[x] = 8
		elif x <= 44:
			heights[x] = 9
		elif x <= 58:
			heights[x] = 8
		elif x <= 70:
			heights[x] = 7
		elif x <= 80:
			heights[x] = 8
		else:
			heights[x] = 9

	for x in range(MAP_WIDTH):
		_paint_column(x, heights, WINTER_OFFSET)

	_place_platform(14, 19, 6, WINTER_OFFSET)
	_place_platform(25, 31, 5, WINTER_OFFSET)
	_place_platform(37, 42, 6, WINTER_OFFSET)
	_place_platform(48, 54, 5, WINTER_OFFSET)
	_place_platform(61, 67, 4, WINTER_OFFSET)
	_place_platform(73, 78, 5, WINTER_OFFSET)


func _build_forbidden() -> void:
	var heights: Array[int] = []
	heights.resize(MAP_WIDTH)
	for x in range(MAP_WIDTH):
		if x <= 14:
			heights[x] = 10
		elif x <= 26:
			heights[x] = 9
		elif x <= 38:
			heights[x] = 8
		elif x <= 50:
			heights[x] = 9
		elif x <= 64:
			heights[x] = 8
		elif x <= 76:
			heights[x] = 9
		else:
			heights[x] = 10

	for x in range(MAP_WIDTH):
		_paint_column(x, heights, WINTER_OFFSET)

	_place_platform(17, 23, 6, WINTER_OFFSET)
	_place_platform(30, 36, 5, WINTER_OFFSET)
	_place_platform(43, 49, 6, WINTER_OFFSET)
	_place_platform(54, 60, 5, WINTER_OFFSET)
	_place_platform(67, 73, 6, WINTER_OFFSET)


func _build_from_segments(segments: Array, biome_y: int, platforms: Array) -> void:
	var heights: Array[int] = []
	heights.resize(MAP_WIDTH)
	for x in range(MAP_WIDTH):
		var h: int = 10
		for seg_var: Variant in segments:
			var seg: Array = seg_var as Array
			if x <= int(seg[0]):
				h = int(seg[1])
				break
		heights[x] = h

	for x in range(MAP_WIDTH):
		_paint_column(x, heights, biome_y)

	for plat_var: Variant in platforms:
		var p: Array = plat_var as Array
		_place_platform(int(p[0]), int(p[1]), int(p[2]), biome_y)


func _paint_column(x: int, heights: Array[int], biome_y: int) -> void:
	var top_y := heights[x]
	var left_higher := (x > 0 and heights[x - 1] < top_y)
	var right_higher := (x < MAP_WIDTH - 1 and heights[x + 1] < top_y)
	var left_lower := (x > 0 and heights[x - 1] > top_y)
	var right_lower := (x < MAP_WIDTH - 1 and heights[x + 1] > top_y)

	for y in range(top_y, BOTTOM_ROW + 1):
		var atlas := Vector2i(1, 1 + biome_y)
		if y == top_y:
			if left_lower and not right_lower:
				atlas = Vector2i(0, 0 + biome_y)
			elif right_lower and not left_lower:
				atlas = Vector2i(2, 0 + biome_y)
			else:
				atlas = Vector2i(1, 0 + biome_y)
		else:
			var exposed_left := (x > 0 and y < heights[x - 1])
			var exposed_right := (x < MAP_WIDTH - 1 and y < heights[x + 1])
			if exposed_left and not left_higher:
				atlas = Vector2i(0, 1 + biome_y)
			elif exposed_right and not right_higher:
				atlas = Vector2i(2, 1 + biome_y)
			else:
				atlas = Vector2i(1, 1 + biome_y)

		set_cell(Vector2i(x, y), SOURCE_ID, atlas)


func _place_platform(x_start: int, x_end: int, y: int, biome_y: int) -> void:
	for x in range(x_start, x_end + 1):
		var atlas_x := 7
		if x == x_start:
			atlas_x = 6
		elif x == x_end:
			atlas_x = 8
		set_cell(Vector2i(x, y), SOURCE_ID, Vector2i(atlas_x, 5 + biome_y))
