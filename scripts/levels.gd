class_name Levels
extends RefCounted
## All game content: "Copy It!" puzzles, "Build Quest" worlds, and the rules
## that check a child's build. A block is [x, y, z, part, color, rot].
##
## To add content, append to COPY_LEVELS or to a world's "quests" below.
## Nothing else needs to change.

const COPY_LEVELS := [
	{"title": "First Block", "ghost": true, "hint": "Tap the glowing spot to put a block there!",
		"blocks": [[0, 0, 0, "cube", "red", 0]]},
	{"title": "Two Friends", "ghost": true, "hint": "Pick a color, then tap!",
		"blocks": [[0, 0, 0, "cube", "red", 0], [1, 0, 0, "cube", "blue", 0]]},
	{"title": "Little Tower", "ghost": true, "hint": "Tap on top of a block to stack!",
		"blocks": [[0, 0, 0, "cube", "yellow", 0], [0, 1, 0, "cube", "yellow", 0], [0, 2, 0, "cube", "yellow", 0]]},
	{"title": "Traffic Light", "ghost": true, "hint": "Watch the colors!",
		"blocks": [[0, 0, 0, "cube", "black", 0], [0, 1, 0, "cube", "green", 0],
			[0, 2, 0, "cube", "yellow", 0], [0, 3, 0, "cube", "red", 0]]},
	{"title": "Snowman", "ghost": true, "hint": "Balls for the body, a tube for the hat.",
		"blocks": [[0, 0, 0, "sphere", "white", 0], [0, 1, 0, "sphere", "white", 0],
			[0, 2, 0, "cylinder", "black", 0]]},
	{"title": "Steps", "ghost": true, "hint": "Build stairs going up!",
		"blocks": [[0, 0, 0, "cube", "blue", 0], [1, 0, 0, "cube", "blue", 0], [1, 1, 0, "cube", "blue", 0],
			[2, 0, 0, "cube", "blue", 0], [2, 1, 0, "cube", "blue", 0], [2, 2, 0, "cube", "blue", 0]]},
	{"title": "Slide", "ghost": true, "hint": "Press TURN to spin the ramp!",
		"blocks": [[0, 0, 0, "cube", "green", 0], [0, 1, 0, "cube", "green", 0], [1, 0, 0, "ramp", "yellow", 1]]},
	{"title": "Gate", "ghost": false, "hint": "No glowing spots now. Look at the model and copy it!",
		"blocks": [[0, 0, 0, "cube", "gray", 0], [0, 1, 0, "cube", "gray", 0], [2, 0, 0, "cube", "gray", 0],
			[2, 1, 0, "cube", "gray", 0], [0, 2, 0, "cube", "red", 0], [1, 2, 0, "cube", "red", 0],
			[2, 2, 0, "cube", "red", 0]]},
	{"title": "Rocket", "ghost": false, "hint": "Ramps make the fins.",
		"blocks": [[0, 0, 0, "cylinder", "white", 0], [0, 1, 0, "cylinder", "white", 0],
			[0, 2, 0, "cylinder", "white", 0], [0, 3, 0, "cone", "red", 0],
			[-1, 0, 0, "ramp", "red", 3], [1, 0, 0, "ramp", "red", 1]]},
	{"title": "Little House", "ghost": false, "hint": "A door, two windows and a roof.",
		"blocks": [[0, 0, 0, "cube", "yellow", 0], [1, 0, 0, "door", "brown", 0], [2, 0, 0, "cube", "yellow", 0],
			[0, 1, 0, "window", "white", 0], [1, 1, 0, "cube", "yellow", 0], [2, 1, 0, "window", "white", 0],
			[0, 2, 0, "slab", "red", 0], [1, 2, 0, "slab", "red", 0], [2, 2, 0, "slab", "red", 0]]},
	{"title": "Robot", "ghost": false, "hint": "Wheels at the bottom, eyes on top.",
		"blocks": [[0, 0, 0, "wheel", "red", 0], [1, 0, 0, "wheel", "red", 0],
			[0, 1, 0, "cube", "gray", 0], [1, 1, 0, "cube", "gray", 0],
			[0, 2, 0, "eye", "blue", 0], [1, 2, 0, "eye", "blue", 0], [0, 3, 0, "cone", "yellow", 0]]},
	{"title": "Pyramid", "ghost": false, "hint": "Nine on the bottom, one on top.",
		"blocks": [[0, 0, 0, "cube", "orange", 0], [1, 0, 0, "cube", "orange", 0], [2, 0, 0, "cube", "orange", 0],
			[0, 0, 1, "cube", "orange", 0], [1, 0, 1, "cube", "orange", 0], [2, 0, 1, "cube", "orange", 0],
			[0, 0, 2, "cube", "orange", 0], [1, 0, 2, "cube", "orange", 0], [2, 0, 2, "cube", "orange", 0],
			[1, 1, 1, "cone", "yellow", 0]]},
	{"title": "Duck", "ghost": false, "hint": "Quack! Turn the ramp to make a beak.",
		"blocks": [[0, 0, 0, "cube", "yellow", 0], [1, 0, 0, "cube", "yellow", 0], [2, 0, 0, "cube", "yellow", 0],
			[0, 1, 0, "slab", "yellow", 0], [2, 1, 0, "cube", "yellow", 0], [2, 2, 0, "eye", "black", 0],
			[3, 1, 0, "ramp", "orange", 1]]},
	{"title": "Rainbow Bridge", "ghost": false, "hint": "Red, orange, yellow, green, blue!",
		"blocks": [[0, 0, 0, "cube", "purple", 0], [0, 1, 0, "cube", "purple", 0],
			[4, 0, 0, "cube", "purple", 0], [4, 1, 0, "cube", "purple", 0],
			[0, 2, 0, "cube", "red", 0], [1, 2, 0, "cube", "orange", 0], [2, 2, 0, "cube", "yellow", 0],
			[3, 2, 0, "cube", "green", 0], [4, 2, 0, "cube", "blue", 0]]},
	{"title": "Tree House", "ghost": false, "hint": "The biggest one! Take your time.",
		"blocks": [[0, 0, 0, "cylinder", "brown", 0], [0, 1, 0, "cylinder", "brown", 0],
			[-1, 2, 0, "cube", "brown", 0], [0, 2, 0, "cube", "brown", 0], [1, 2, 0, "cube", "brown", 0],
			[-1, 3, 0, "cube", "red", 0], [0, 3, 0, "door", "red", 0], [1, 3, 0, "cube", "red", 0],
			[-1, 4, 0, "ramp", "orange", 3], [0, 4, 0, "cube", "orange", 0], [1, 4, 0, "ramp", "orange", 1],
			[-2, 0, 0, "tree", "green", 0], [2, 0, 0, "tree", "green", 0]]},
]

## Worlds unlock with total stars. Goals must all be met; each bonus met = +1 star.
const WORLDS := [
	{"id": "toytown", "title": "Toy Town", "color": "orange", "need": 0, "size": 8,
		"parts": ["cube", "slab", "ramp", "cylinder", "cone", "sphere"],
		"quests": [
			{"id": "tower", "title": "Tall Tower", "story": "Build a tower that reaches the sky!",
				"goals": [{"type": "height", "min": 5}],
				"bonus": [{"type": "colors", "min": 3}, {"type": "top", "part": "cone"}]},
			{"id": "rainbow", "title": "Rainbow Wall", "story": "Make a wall with lots and lots of colors.",
				"goals": [{"type": "count", "min": 10}, {"type": "colors", "min": 5}],
				"bonus": [{"type": "width", "min": 6}, {"type": "colors", "min": 7}]},
			{"id": "snow", "title": "Snow Friend", "story": "Brrr! Build a friend made of snow balls.",
				"goals": [{"type": "part", "part": "sphere", "min": 3}, {"type": "height", "min": 3}],
				"bonus": [{"type": "part", "part": "cylinder", "min": 1}, {"type": "color", "color": "white", "min": 3}]},
			{"id": "bridge", "title": "Bridge", "story": "Help the toy cars cross the river!",
				"goals": [{"type": "width", "min": 5}, {"type": "part", "part": "ramp", "min": 2}],
				"bonus": [{"type": "count", "min": 12}, {"type": "height", "min": 3}]},
		]},
	{"id": "house", "title": "Dream House", "color": "pink", "need": 6, "size": 10,
		"parts": ["cube", "slab", "ramp", "window", "door", "cone", "tree", "flower"],
		"quests": [
			{"id": "cottage", "title": "Cozy Cottage", "story": "Build a little home with a door and windows.",
				"goals": [{"type": "part", "part": "door", "min": 1}, {"type": "part", "part": "window", "min": 2},
					{"type": "count", "min": 12}],
				"bonus": [{"type": "top", "part": "ramp"}, {"type": "part", "part": "flower", "min": 2}]},
			{"id": "garden", "title": "Pretty Garden", "story": "Plant trees and flowers everywhere!",
				"goals": [{"type": "part", "part": "tree", "min": 3}, {"type": "part", "part": "flower", "min": 5}],
				"bonus": [{"type": "colors", "min": 4}, {"type": "count", "min": 15}]},
			{"id": "twofloor", "title": "Two-Floor Home", "story": "A big house with an upstairs!",
				"goals": [{"type": "height", "min": 5}, {"type": "part", "part": "window", "min": 4},
					{"type": "part", "part": "door", "min": 1}],
				"bonus": [{"type": "count", "min": 30}, {"type": "top", "part": "cone"}]},
		]},
	{"id": "robot", "title": "Robot Workshop", "color": "blue", "need": 12, "size": 8,
		"parts": ["cube", "slab", "cylinder", "sphere", "cone", "eye", "wheel"],
		"quests": [
			{"id": "buddy", "title": "Robot Buddy", "story": "Build a robot friend. Then press DANCE!",
				"goals": [{"type": "part", "part": "eye", "min": 2}, {"type": "part", "part": "wheel", "min": 2},
					{"type": "height", "min": 3}],
				"bonus": [{"type": "colors", "min": 3}, {"type": "top", "part": "cone"}]},
			{"id": "dog", "title": "Robot Dog", "story": "Woof! A long robot dog on four wheels.",
				"goals": [{"type": "part", "part": "wheel", "min": 4}, {"type": "width", "min": 4},
					{"type": "part", "part": "eye", "min": 2}],
				"bonus": [{"type": "count", "min": 15}, {"type": "part", "part": "cylinder", "min": 1}]},
			{"id": "giant", "title": "Giant Robot", "story": "The biggest robot in town!",
				"goals": [{"type": "height", "min": 7}, {"type": "part", "part": "eye", "min": 2}],
				"bonus": [{"type": "count", "min": 25}, {"type": "colors", "min": 4}]},
		]},
	{"id": "zoo", "title": "Creature Zoo", "color": "green", "need": 18, "size": 8,
		"parts": ["cube", "slab", "ramp", "sphere", "cone", "cylinder", "eye"],
		"quests": [
			{"id": "pet", "title": "Silly Pet", "story": "Invent a pet nobody has ever seen!",
				"goals": [{"type": "part", "part": "eye", "min": 2}, {"type": "part", "part": "sphere", "min": 3}],
				"bonus": [{"type": "colors", "min": 3}, {"type": "part", "part": "cone", "min": 2}]},
			{"id": "monster", "title": "Many-Eyed Monster", "story": "A friendly monster with LOTS of eyes.",
				"goals": [{"type": "part", "part": "eye", "min": 5}],
				"bonus": [{"type": "height", "min": 4}, {"type": "colors", "min": 4}]},
			{"id": "dragon", "title": "Dragon", "story": "A dragon with spikes on its back!",
				"goals": [{"type": "count", "min": 20}, {"type": "part", "part": "eye", "min": 2},
					{"type": "part", "part": "cone", "min": 3}],
				"bonus": [{"type": "width", "min": 6}, {"type": "part", "part": "ramp", "min": 2}]},
		]},
	{"id": "island", "title": "Tiny Island", "color": "sky", "need": 24, "size": 12,
		"parts": ["cube", "slab", "ramp", "sphere", "cylinder", "cone", "tree", "flower", "door", "window"],
		"quests": [
			{"id": "beach", "title": "Palm Beach", "story": "Make a sandy beach with trees and water.",
				"goals": [{"type": "color", "color": "sand", "min": 8}, {"type": "part", "part": "tree", "min": 2}],
				"bonus": [{"type": "color", "color": "sky", "min": 6}, {"type": "part", "part": "flower", "min": 3}]},
			{"id": "mountain", "title": "Mountain", "story": "Build a tall mountain with snow on top.",
				"goals": [{"type": "height", "min": 6}, {"type": "count", "min": 25}],
				"bonus": [{"type": "color", "color": "white", "min": 3}, {"type": "part", "part": "tree", "min": 3}]},
			{"id": "village", "title": "Island Village", "story": "Lots of little houses for the islanders!",
				"goals": [{"type": "part", "part": "door", "min": 3}, {"type": "part", "part": "tree", "min": 3},
					{"type": "count", "min": 30}],
				"bonus": [{"type": "part", "part": "window", "min": 4}, {"type": "part", "part": "flower", "min": 4}]},
		]},
]

const EXTRA_COLORS := ["red", "blue", "yellow", "green"]


## Parts and colors a copy level offers: what the model uses, plus a few extra
## colors so choosing the right one is part of the puzzle.
static func copy_palette(level: Dictionary) -> Dictionary:
	var parts: Array = []
	var colors: Array = []
	for b in level["blocks"]:
		if not parts.has(b[3]):
			parts.append(b[3])
		if not colors.has(b[4]):
			colors.append(b[4])
	if not parts.has("cube"):
		parts.push_front("cube")
	for c in EXTRA_COLORS:
		if colors.size() >= 6:
			break
		if not colors.has(c):
			colors.append(c)
	var ordered_parts := Parts.ORDER.filter(func(p): return parts.has(p))
	var ordered_colors := Parts.COLOR_ORDER.filter(func(c): return colors.has(c))
	return {"parts": ordered_parts, "colors": ordered_colors}


## Canonical form of a build turned k quarter turns and slid to the origin.
static func canon(blocks: Array, k: int) -> Array:
	var pts: Array = []
	for b in blocks:
		var x := int(b[0])
		var z := int(b[2])
		var r := int(b[5])
		for i in k:
			var nx := z
			var nz := -x
			x = nx
			z = nz
			r += 1
		pts.append([x, int(b[1]), z, str(b[3]), str(b[4]), r % Parts.rot_mod(str(b[3]))])
	if pts.is_empty():
		return []
	var mn: Array = [pts[0][0], pts[0][1], pts[0][2]]
	for p in pts:
		for a in 3:
			mn[a] = mini(mn[a], p[a])
	var out: Array = []
	for p in pts:
		out.append("%d,%d,%d,%s,%s,%d" % [p[0] - mn[0], p[1] - mn[1], p[2] - mn[2], p[3], p[4], p[5]])
	out.sort()
	return out


## True when the build is the same shape as the target, from any side and anywhere on the board.
static func shapes_match(build: Array, target: Array) -> bool:
	if build.size() != target.size():
		return false
	var want := canon(target, 0)
	for k in 4:
		if canon(build, k) == want:
			return true
	return false


## Returns [have, need] for one quest goal.
static func goal_progress(goal: Dictionary, blocks: Array) -> Array:
	var need := int(goal.get("min", 1))
	match goal["type"]:
		"count":
			return [blocks.size(), need]
		"height":
			var h := 0
			for b in blocks:
				h = maxi(h, int(b[1]) + 1)
			return [h, need]
		"width":
			if blocks.is_empty():
				return [0, need]
			var lo := Vector2i(999, 999)
			var hi := Vector2i(-999, -999)
			for b in blocks:
				lo = Vector2i(mini(lo.x, int(b[0])), mini(lo.y, int(b[2])))
				hi = Vector2i(maxi(hi.x, int(b[0])), maxi(hi.y, int(b[2])))
			return [maxi(hi.x - lo.x, hi.y - lo.y) + 1, need]
		"part":
			return [blocks.filter(func(b): return b[3] == goal["part"]).size(), need]
		"color":
			return [blocks.filter(func(b): return b[4] == goal["color"]).size(), need]
		"colors":
			var seen := {}
			for b in blocks:
				seen[b[4]] = true
			return [seen.size(), need]
		"top":
			var top := -1
			for b in blocks:
				top = maxi(top, int(b[1]))
			var ok := blocks.any(func(b): return int(b[1]) == top and b[3] == goal["part"])
			return [1 if ok else 0, 1]
	return [0, need]


static func goal_met(goal: Dictionary, blocks: Array) -> bool:
	var p := goal_progress(goal, blocks)
	return p[0] >= p[1]


static func goal_text(goal: Dictionary) -> String:
	var n := int(goal.get("min", 1))
	match goal["type"]:
		"count":
			return "Use %d blocks" % n
		"height":
			return "Build %d blocks tall" % n
		"width":
			return "Make it %d blocks long" % n
		"part":
			if n == 1:
				return "Add a %s" % Parts.display_name(goal["part"]).to_lower()
			return "Add %d %s" % [n, Parts.plural(goal["part"])]
		"color":
			return "Use %d %s blocks" % [n, goal["color"]]
		"colors":
			return "Use %d different colors" % n
		"top":
			return "Put a %s on top" % Parts.display_name(goal["part"]).to_lower()
	return "?"


static func copy_key(i: int) -> String:
	return "copy_%d" % i


static func quest_key(world_id: String, quest_id: String) -> String:
	return "quest_%s_%s" % [world_id, quest_id]
