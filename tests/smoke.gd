extends Node
## Automated checks. Run headless from the project folder:
##   godot --headless res://tests/smoke.tscn
## Exits with code 0 when everything passes, 1 otherwise.
## Note: uses the real save file location but restores it afterwards.

var fails := 0
var _saved_data := {}


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		fails += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	_saved_data = Game.data.duplicate(true)
	Game.data = {"stars": {}, "creations": [], "next_id": 1, "sound": false, "voice": false}
	await _run()
	Game.data = _saved_data
	Game.save_data()
	print("\n%s (%d failures)" % ["PASSED" if fails == 0 else "FAILED", fails])
	get_tree().quit(1 if fails else 0)


## Stands the walker at a world spot facing -Z.
func _put(wk: Walker, _ww: BuildWorld, at: Vector3) -> void:
	wk.feet = at
	wk.yaw = 0.0
	wk.vel_y = 0.0
	wk.on_floor = true


func _settle(wk: Walker) -> void:
	for i in 30:
		wk.step(1.0 / 60.0, Vector2.ZERO, 0.0, false)


func _walk(wk: Walker, seconds: float) -> void:
	for i in int(seconds * 60):
		wk.step(1.0 / 60.0, Vector2(0, 1), 0.0, false)


## Walks forward until cond() is true (or time runs out); returns the height then.
func _walk_until(wk: Walker, cond: Callable, seconds: float) -> float:
	for i in int(seconds * 60):
		wk.step(1.0 / 60.0, Vector2(0, 1), 0.0, false)
		if cond.call():
			break
	return wk.feet.y


func _find_label(n: Node, ends: String) -> bool:
	if n is Label and n.text.ends_with(ends):
		return true
	for c in n.get_children():
		if _find_label(c, ends):
			return true
	return false


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	print("Levels")
	for i in Levels.COPY_LEVELS.size():
		var lv: Dictionary = Levels.COPY_LEVELS[i]
		var t: Array = lv["blocks"]
		check(Levels.shapes_match(t, t), "copy level %d matches itself" % (i + 1))
		# The same build turned a quarter turn and moved must still count.
		var turned: Array = []
		for b in t:
			turned.append([int(b[2]) + 3, b[1], -int(b[0]) + 2, b[3], b[4], int(b[5]) + 1])
		check(Levels.shapes_match(turned, t), "copy level %d matches when turned" % (i + 1))
		var wrong: Array = t.duplicate(true)
		wrong[0][4] = "pink" if wrong[0][4] != "pink" else "red"
		check(not Levels.shapes_match(wrong, t), "copy level %d rejects a wrong color" % (i + 1))
		var pal := Levels.copy_palette(lv)
		for b in t:
			if not (pal["parts"].has(b[3]) and pal["colors"].has(b[4])):
				check(false, "copy level %d palette offers %s %s" % [i + 1, b[4], b[3]])
	var ramp := [[0, 0, 0, "ramp", "red", 0]]
	check(not Levels.shapes_match([[0, 0, 0, "ramp", "red", 1], [1, 0, 0, "cube", "red", 0]],
		[[0, 0, 0, "ramp", "red", 0], [1, 0, 0, "cube", "red", 0]]), "ramp facing matters next to other blocks")
	check(Levels.shapes_match([[0, 0, 0, "ramp", "red", 2]], ramp), "a lone ramp matches from any side")

	print("Quest goals")
	var robot := [[0, 0, 0, "wheel", "red", 0], [1, 0, 0, "wheel", "red", 0], [0, 1, 0, "cube", "gray", 0],
		[0, 2, 0, "eye", "blue", 0], [1, 2, 0, "eye", "blue", 0], [0, 3, 0, "cone", "yellow", 0]]
	var buddy: Dictionary = Levels.WORLDS[2]["quests"][0]
	for g in buddy["goals"]:
		check(Levels.goal_met(g, robot), "robot meets: " + Levels.goal_text(g))
	for g in buddy["bonus"]:
		check(Levels.goal_met(g, robot), "robot meets bonus: " + Levels.goal_text(g))
	check(Levels.goal_progress({"type": "width", "min": 5}, robot) == [2, 5], "width is measured")
	check(not Levels.goal_met({"type": "top", "part": "eye"}, robot), "'on top' checks the highest block")
	for w in Levels.WORLDS:
		for q in w["quests"]:
			for g in q["goals"] + q["bonus"]:
				if g.has("part"):
					check(w["parts"].has(g["part"]), "%s offers %s for %s" % [w["title"], g["part"], q["title"]])

	print("Picking")
	var bw := BuildWorld.new()
	add_child(bw)
	var down := Vector3(0, -1, 0)
	var hit := bw.voxel_pick(bw.cell_to_pos(Vector3i(2, 0, 5)) + Vector3(0, 20, 0), down)
	check(hit.get("type") == "ground" and hit.get("cell") == Vector3i(2, 0, 5), "ray straight down hits ground cell")
	bw.place(Vector3i(2, 0, 5), "cube", "red", 0)
	hit = bw.voxel_pick(bw.cell_to_pos(Vector3i(2, 0, 5)) + Vector3(0, 20, 0), down)
	check(hit.get("type") == "block" and hit.get("normal") == Vector3i(0, 1, 0), "ray hits top face of block")
	check(bw.place_target(hit) == Vector3i(2, 1, 5), "new block goes on top")
	var side := bw.voxel_pick(bw.cell_to_pos(Vector3i(2, 0, 5)) + Vector3(-20, 0.01, 0.01), Vector3(1, 0, 0))
	check(side.get("normal") == Vector3i(-1, 0, 0), "ray from the side hits the side face")
	var miss := bw.voxel_pick(Vector3(0, 30, 0), Vector3(0, 1, 0))
	check(miss.is_empty(), "ray into the sky hits nothing")
	bw.paint(Vector3i(2, 0, 5), "blue")
	check(bw.blocks[Vector3i(2, 0, 5)]["color"] == "blue", "paint changes color")
	bw.undo()
	check(bw.blocks[Vector3i(2, 0, 5)]["color"] == "red", "undo restores color")
	bw.clear(true)
	check(bw.blocks.is_empty(), "clear empties board")
	bw.undo()
	check(bw.blocks.size() == 1, "undo brings cleared blocks back")
	bw.queue_free()
	await _frames()

	print("Walking")
	var ww := BuildWorld.new()
	add_child(ww)
	await _frames()
	var wk := Walker.new(ww)
	wk.start(0.7)
	_settle(wk)
	check(wk.on_floor and is_equal_approx(wk.feet.y, 0.0) and not wk.blocked(wk.feet), "on an empty board you start standing on the ground")
	# A wall across the path. Cell z=4 covers world z 0..1; the walker starts at z=2.5 facing -Z.
	for x in [3, 4, 5]:
		ww.place(Vector3i(x, 0, 4), "cube", "red", 0)
	_put(wk, ww, Vector3(0.5, 0, 2.5))
	_walk(wk, 1.5)
	check(wk.feet.z >= 1.0 + Walker.RADIUS - 0.01, "a wall stops you")
	check(is_equal_approx(wk.feet.y, 0.0), "you can't walk up a full block")
	_put(wk, ww, Vector3(0.5, 0, 2.5))
	wk.step(1.0 / 60.0, Vector2(0, 1), 0.0, true)
	var top_y := _walk_until(wk, func(): return wk.on_floor and wk.feet.y > 0.9, 2.0)
	check(top_y > 0.99, "jumping gets you on top of a block")
	ww.clear(false)
	ww.place(Vector3i(4, 0, 4), "slab", "red", 0)
	_put(wk, ww, Vector3(0.5, 0, 2.5))
	_walk_until(wk, func(): return wk.feet.z < 0.5, 2.0)
	check(is_equal_approx(wk.feet.y, 0.5), "you walk up onto a half block")
	ww.clear(false)
	ww.place(Vector3i(4, 0, 4), "door", "brown", 0)
	ww.place(Vector3i(3, 0, 4), "cube", "red", 0)
	ww.place(Vector3i(5, 0, 4), "cube", "red", 0)
	_put(wk, ww, Vector3(0.5, 0, 2.5))
	_walk(wk, 1.5)
	check(wk.feet.z < -0.5, "you walk through a door")
	ww.clear(false)
	# Ramp (rot 0 slopes down toward +Z, the walker's side) leading onto a block.
	ww.place(Vector3i(4, 0, 4), "ramp", "yellow", 0)
	ww.place(Vector3i(4, 0, 3), "cube", "green", 0)
	_put(wk, ww, Vector3(0.5, 0, 2.5))
	_walk_until(wk, func(): return wk.feet.z < -0.5, 2.5)
	check(is_equal_approx(wk.feet.y, 1.0), "a ramp takes you up onto a block")
	ww.clear(false)
	ww.place(Vector3i(4, 2, 4), "slab", "red", 0)
	_put(wk, ww, Vector3(0.5, 0, 0.5))
	check(wk.under_roof(), "a block overhead counts as inside")
	_put(wk, ww, Vector3(0.5, 0, 2.5))
	check(not wk.under_roof(), "open sky is outside")
	wk.start(0.0)
	_settle(wk)
	wk.yaw = PI   # face away from the board, toward the island edge
	var fell := false
	for i in 300:
		if wk.step(1.0 / 60.0, Vector2(0, 1), 0.0, false) == "fell":
			fell = true
			break
	check(fell and wk.feet.is_equal_approx(wk.spawn), "falling off the island brings you back")
	ww.clear(false)
	for x in range(1, 7):
		for z in range(1, 7):
			ww.place(Vector3i(x, 0, z), "cube", "gray", 0)
	wk.start(0.7)
	_settle(wk)
	check(not wk.blocked(wk.feet) and wk.feet.y < 0.01, "you start outside a big build, on the ground")
	var to_build := Vector3(-wk.feet.x, 0, -wk.feet.z).normalized()
	check(wk.forward().dot(to_build) > 0.9, "you start facing the build")
	ww.queue_free()
	await _frames()

	print("Player name")
	check(Game.clean_name("  maya  ") == "Maya", "name is trimmed and capitalized")
	check(Game.clean_name("<b>Leo!</b>") == "BLeob", "symbols are removed from names")
	check(Game.clean_name("zoë") == "Zoë", "accented letters are kept")
	check(Game.clean_name("आरव") == "आरव", "names in other scripts are kept")
	check(Game.clean_name("Mary  Jane") == "Mary Jane", "extra spaces collapse")
	check(Game.clean_name("Abcdefghijklmnop").length() == Game.NAME_MAX, "long names are cut short")
	check(Game.clean_name("   ") == "", "blank name stays blank")
	check(Game.call_name() == "friend", "no name means 'friend'")

	print("Mascot")
	var guide := MascotGuide.new()
	add_child(guide)
	guide.say("Hello there!", false)
	check(guide.view.mascot.talking, "mascot talks while its line types out")
	guide.view.mascot.cheer(0.3)
	await get_tree().create_timer(0.7).timeout
	check(not guide.view.mascot.talking and guide.bubble.text == "Hello there!", "mascot stops talking when the line is done")
	guide._on_tapped()
	check(guide.bubble.text != "Hello there!", "tapping the mascot makes it say something new")
	guide.queue_free()

	print("Game flow")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames()
	check(main.current is HelloScreen, "first launch starts with the mascot's hello")
	var hs: HelloScreen = main.current
	check(hs.guide.bubble.text.contains(Mascot.NAME), "mascot introduces itself")
	hs.ask_name()
	await _frames()
	check(hs._ok.disabled, "can't confirm an empty name")
	hs._name_edit.text = "  maya "
	hs._name_edit.text_changed.emit(hs._name_edit.text)
	check(not hs._ok.disabled, "typing a name enables the button")
	hs._ok.pressed.emit()
	await _frames()
	check(Game.player_name() == "Maya", "the typed name is saved")
	check(hs.guide.bubble.text.begins_with("Hi Maya! Welcome to Block Buddies"), "mascot welcomes the player by name")
	hs._done()
	await _frames(3)
	check(main.current is MenuScreen and main.current.kind == "menu", "Let's Go opens the main menu")
	check(main.current.guide.bubble.text.contains("Maya"), "menu greeting uses the name")
	main.go("hello", {"rename": true})
	await _frames(3)
	hs = main.current
	check(hs._name_edit.text == "Maya", "changing the name starts with the current one")
	hs._name_edit.text = "Sam"
	hs.submit()
	check(Game.player_name() == "Sam", "the name can be changed")
	main.go("menu", {})
	await _frames(2)
	main.queue_free()
	await _frames()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames()
	check(main.current is MenuScreen, "next launch goes straight to the main menu")

	# Copy level 1 by a real (simulated) finger tap in the middle of the screen.
	main.go("build", {"mode": "copy", "index": 0})
	await _frames(5)
	var bs: BuildScreen = main.current
	main.world.snap_camera()
	await _frames(2)
	var vp_size := get_viewport().get_visible_rect().size
	# Aim at the floor of the glowing ghost cell.
	var ghost_cell: Vector3i = main.world.target_ghosts.keys()[0]
	var tap_at: Vector2 = main.world.cam.unproject_position(main.world.cell_to_pos(ghost_cell) - Vector3(0, 0.45, 0))
	print("    viewport ", vp_size, " tap ", tap_at)
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		# push_input takes window coordinates, like a real finger.
		ev.position = get_viewport().get_final_transform() * tap_at
		ev.pressed = pressed
		get_viewport().push_input(ev)
		await _frames(2)
	check(main.world.blocks.size() == 1, "a tap places a block on the board")
	await get_tree().create_timer(0.8).timeout
	check(bs.finished and bs._overlay != null, "copy level 1 completes and celebrates")
	check(_find_label(bs._overlay, "Sam!"), "celebration cheers the player by name")
	check(Game.get_stars("copy_0") == 3, "3 stars for a perfect copy (got %d)" % Game.get_stars("copy_0"))
	check(Game.is_copy_unlocked(1), "level 2 unlocks")

	# Copy level 7 (needs a turned ramp), built through the world directly.
	main.go("build", {"mode": "copy", "index": 6})
	await _frames(3)
	bs = main.current
	for b in Levels.COPY_LEVELS[6]["blocks"]:
		main.world.place(Vector3i(b[0] + 2, b[1], b[2] + 2), b[3], b[4], b[5])
	await get_tree().create_timer(0.8).timeout
	check(bs.finished, "slide level completes")

	# A quest.
	main.go("build", {"mode": "quest", "world": 2, "quest": 0})
	await _frames(3)
	bs = main.current
	check(bs._finish_btn.disabled, "finish is locked before goals are met")
	for b in robot:
		main.world.place(Vector3i(b[0] + 3, b[1], b[2] + 3), b[3], b[4], b[5])
	check(not bs._finish_btn.disabled, "finish unlocks when goals are met")
	bs._finish_quest()
	await _frames(5)
	check(Game.get_stars("quest_robot_buddy") == 3, "quest gives 1 + bonus stars")
	check(Game.creations().size() == 1, "finished quest is saved to the gallery")

	# Free build + save + gallery.
	main.go("build", {"mode": "free", "creation_id": -1})
	await _frames(3)
	bs = main.current
	main.world.place(Vector3i(6, 0, 6), "tree", "green", 0)
	await bs._save()
	check(Game.creations().size() == 2, "free build saves to the gallery")
	bs.set_walk(true)
	await _frames(3)
	check(main.world.walking and bs._walk != null, "Walk starts first-person walking")
	check(not bs._blockers[1].visible, "building panels hide while walking")
	bs._walk.look(Vector2(120, 0))
	await _frames(2)
	check(not main.world.cam.position.is_equal_approx(Vector3.ZERO) and absf(main.world.cam.position.y - Walker.EYE) < 0.1, "camera is at toy eye height")
	bs._on_back()
	await _frames(2)
	check(main.current == bs and not main.world.walking and bs._blockers[1].visible, "Back while walking returns to building")
	main.go("gallery", {})
	await _frames(3)
	check(main.current is MenuScreen and main.current.kind == "gallery", "gallery opens")
	main.go("build", {"mode": "free", "creation_id": int(Game.creations()[0]["id"])})
	await _frames(3)
	check(main.world.blocks.size() == 1, "opening a creation loads its blocks")
	for k in ["copy_select", "quest_select", "menu"]:
		main.go(k, {})
		await _frames(2)
	check(main.current is MenuScreen, "all menu screens open")
	main.queue_free()
	await _frames()
