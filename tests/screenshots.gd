extends Node
## Saves screenshots of each screen to the folder given after "--":
##   godot res://tests/screenshots.tscn -- /path/to/folder
## Needs a real display (not --headless).

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	var saved := Game.data.duplicate(true)
	Game.data = {"stars": {"copy_0": 3, "copy_1": 2, "copy_2": 3, "copy_3": 1}, "creations": [], "next_id": 1, "sound": false, "voice": false, "player_name": "", "met_mascot": false}
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot(out, "0a_hello", 90)
	main.current.ask_name()
	main.current._name_edit.text = "Maya"
	await _shot(out, "0b_name", 30)
	main.current.submit()
	await _shot(out, "0c_welcome", 150)
	main.current._done()
	await _shot(out, "1_menu", 150)
	main.go("copy_select", {})
	await _shot(out, "2_copy_select")
	main.go("build", {"mode": "copy", "index": 4})
	await _shot(out, "3_copy_ghost", 40)
	main.go("build", {"mode": "copy", "index": 14})
	for b in [[0,0,0,"cylinder","brown",0],[0,1,0,"cylinder","brown",0],[-1,0,0,"tree","green",0]]:
		main.world.place(Vector3i(b[0] + 4, b[1], b[2] + 4), b[3], b[4], b[5])
	await _shot(out, "4_copy_model", 40)
	main.go("quest_select", {})
	await _shot(out, "5_quests")
	main.go("build", {"mode": "quest", "world": 2, "quest": 0})
	for b in [[0,0,0,"wheel","red",0],[2,0,0,"wheel","red",0],[0,1,0,"cube","gray",0],[1,1,0,"cube","gray",0],[2,1,0,"cube","gray",0],
			[0,2,0,"eye","blue",0],[2,2,0,"eye","blue",0],[1,2,0,"cube","gray",0],[1,3,0,"cone","yellow",0]]:
		main.world.place(Vector3i(b[0] + 3, b[1], b[2] + 3), b[3], b[4], b[5])
	await _shot(out, "6_quest", 40)
	main.current._finish_quest()
	await _shot(out, "7_celebrate", 70)
	main.go("build", {"mode": "free", "creation_id": -1})
	var i := 0
	for p in Parts.ORDER:
		main.world.place(Vector3i(1 + (i % 6) * 2, 0, 3 + (i / 6) * 3), p, Parts.COLOR_ORDER[i], 0)
		i += 1
	await _shot(out, "8_free", 40)
	await _walk_shots(main, out)
	main.go("gallery", {})
	await _shot(out, "9_gallery", 30)
	Game.data = saved
	Game.save_data()
	get_tree().quit()


func _shot(dir: String, name: String, frames := 30) -> void:
	for f in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])


## A little house to walk around: walls with a door and windows, a slab roof.
func _walk_shots(main: Node, out: String) -> void:
	main.go("build", {"mode": "free", "creation_id": -1})
	var w: BuildWorld = main.world
	for x in range(3, 9):
		for z in range(3, 8):
			var edge := x == 3 or x == 8 or z == 3 or z == 7
			for y in 3:
				if y == 2:
					w.place(Vector3i(x, y, z), "slab", "red", 0)
				elif edge:
					var part := "cube"
					if z == 7 and x == 5 and y == 0:
						part = "door"
					elif y == 1 and (x == 4 or x == 7) and (z == 3 or z == 7):
						part = "window"
					w.place(Vector3i(x, y, z), part, "yellow" if part == "cube" else "white", 0)
	w.place(Vector3i(5, 0, 9), "flower", "pink", 0)
	w.place(Vector3i(6, 0, 9), "flower", "purple", 0)
	w.place(Vector3i(1, 0, 6), "tree", "green", 0)
	w.place(Vector3i(9, 0, 9), "tree", "green", 0)
	w.place(Vector3i(5, 0, 10), "slab", "gray", 0)
	w.yaw = 0.0
	main.current.set_walk(true)
	var hud: WalkHud = main.current._walk
	hud.walker.feet = Vector3(-0.5, 0, 5.2)
	hud.walker.yaw = 0.0
	hud.walker.pitch = 0.05
	await _shot(out, "10_walk_outside", 40)
	hud.walker.feet = Vector3(0.2, 0, 0.6)
	hud.walker.yaw = 0.25
	hud.walker.pitch = 0.2
	await _shot(out, "11_walk_inside", 40)
	main.current.set_walk(false)
