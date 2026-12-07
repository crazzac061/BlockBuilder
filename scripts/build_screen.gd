class_name BuildScreen
extends Control
## The building screen for every mode:
##   copy  - rebuild a model (ghost guides on early levels)
##   quest - creative goals with bonus stars
##   free  - build anything, save to the gallery
## Touch: tap = use tool, drag = turn camera, pinch = zoom, two-finger drag = move.
## Mouse: click, drag, wheel. Keys: R turn, Ctrl+Z undo, 1/2/3 tools, Space dance.
## Walk: shrink to toy size and explore the build in first person (see WalkHud).

signal navigate(screen: String, cfg: Dictionary)

const TOOLS := {
	"build": {"label": "Build", "color": "#22c55e"},
	"paint": {"label": "Paint", "color": "#a855f7"},
	"erase": {"label": "Erase", "color": "#ef4444"},
}
const TOOL_H := 50
const PRAISE := ["Amazing!", "You did it!", "Super builder!", "Wow, great job!", "Fantastic!"]

var world: BuildWorld
var cfg: Dictionary
var mode := "free"
var level := {}
var world_def := {}
var parts: Array = []
var colors: Array = []
var tool := "build"
var part := "cube"
var color := "red"
var rot := 0
var actions := 0
var finished := false
var dirty := false
var creation_id := -1
var ghost_offset := Vector3i.ZERO

var _blockers: Array[Control] = []
var _touches := {}
var _touch_start := Vector2.ZERO
var _touch_ms := 0
var _dragging := false
var _pinch_dist := 0.0
var _pinch_mid := Vector2.ZERO
var _overlay: Control
var _toast: Label
var _info: PanelContainer
var _part_buttons := {}
var _color_buttons := {}
var _tool_buttons := {}
var _turn_btn: Button
var _dance_btn: Button
var _sound_btn: Button
var _finish_btn: Button
var _progress: Label
var _goal_rows: Array = []
var _goals_done := false
var _preview_model: Node3D
var _speech := ""
var _walk: WalkHud
var _hidden_for_walk: Array[Control] = []


func setup(p_world: BuildWorld, p_cfg: Dictionary) -> BuildScreen:
	world = p_world
	cfg = p_cfg
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode = cfg.get("mode", "free")
	var grid := 12
	match mode:
		"copy":
			level = Levels.COPY_LEVELS[cfg["index"]]
			var pal := Levels.copy_palette(level)
			parts = pal["parts"]
			colors = pal["colors"]
			grid = 8
		"quest":
			world_def = Levels.WORLDS[cfg["world"]]
			level = world_def["quests"][cfg["quest"]]
			parts = world_def["parts"]
			colors = Parts.COLOR_ORDER.duplicate()
			grid = int(world_def["size"])
		_:
			parts = Parts.ORDER.duplicate()
			colors = Parts.COLOR_ORDER.duplicate()
	part = parts[0]
	color = colors[0]
	world.set_dancing(false)
	world.auto_spin = false
	world.clear_target_ghosts()
	world.set_grid_size(grid)
	world.clear(false)
	world.reset_view()
	if mode == "free" and int(cfg.get("creation_id", -1)) >= 0:
		creation_id = int(cfg["creation_id"])
		var c := Game.find_creation(creation_id)
		if not c.is_empty():
			world.load_array(c["blocks"])
	if mode == "copy" and level["ghost"]:
		ghost_offset = world.centered_offset(level["blocks"])
		world.show_target_ghosts(level["blocks"], ghost_offset)
	_build_ui()
	world.changed.connect(_on_world_changed)
	Thumbs.updated.connect(_refresh_icons)
	_on_world_changed()
	dirty = false
	_intro.call_deferred()


func _exit_tree() -> void:
	if world.changed.is_connected(_on_world_changed):
		world.changed.disconnect(_on_world_changed)
	world.clear_target_ghosts()
	world.set_dancing(false)
	world.set_hover(null, "")
	Sfx.music(false)


func _intro() -> void:
	match mode:
		"copy":
			_speech = "Copy the model! " + str(level.get("hint", ""))
		"quest":
			var goals: Array = level["goals"].map(func(g): return Levels.goal_text(g))
			_speech = "%s. %s Goals: %s." % [level["title"], level["story"], ", ".join(goals)]
		_:
			_speech = "Free build! Make anything you can imagine."
	Game.speak(_speech)


# ================================================================ UI

func _place(c: Control, anchors: Array, offsets: Array,
		grow_h := Control.GROW_DIRECTION_END, grow_v := Control.GROW_DIRECTION_END) -> void:
	add_child(c)
	c.anchor_left = anchors[0]
	c.anchor_top = anchors[1]
	c.anchor_right = anchors[2]
	c.anchor_bottom = anchors[3]
	c.offset_left = offsets[0]
	c.offset_top = offsets[1]
	c.offset_right = offsets[2]
	c.offset_bottom = offsets[3]
	c.grow_horizontal = grow_h
	c.grow_vertical = grow_v
	_blockers.append(c)


func _build_ui() -> void:
	# --- top bar
	var top := UiKit.panel(8)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	top.add_child(hb)
	var back := UiKit.color_button("Back", Color("#64748b"), Vector2(110, 58))
	back.pressed.connect(_on_back)
	hb.add_child(back)
	var title := UiKit.label(_title_text(), 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb.add_child(title)
	if mode != "free":
		var info_btn := UiKit.color_button("Goal", Color("#f59e0b"), Vector2(100, 58), 22)
		info_btn.pressed.connect(func(): _info.visible = not _info.visible)
		hb.add_child(info_btn)
	var say := UiKit.color_button("Listen", Color("#0ea5e9"), Vector2(110, 58), 22)
	say.pressed.connect(func(): Game.speak(_speech))
	hb.add_child(say)
	_sound_btn = UiKit.color_button("", Color("#8b5cf6"), Vector2(150, 58), 22)
	_sound_btn.pressed.connect(func():
		Game.toggle_sound()
		_update_sound_btn())
	hb.add_child(_sound_btn)
	_update_sound_btn()
	_place(top, [0, 0, 1, 0], [10, 10, -10, 78])

	# --- part palette (left)
	var left := UiKit.panel(8)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	scroll.add_child(pv)
	for p in parts:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 92)
		b.text = Parts.display_name(p)
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_NONE
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.pressed.connect(_select_part.bind(p))
		pv.add_child(b)
		_part_buttons[p] = b
	_place(left, [0, 0, 0, 1], [10, 88, 128, -100])

	# --- colors (bottom)
	var bottom := UiKit.panel(8)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 6)
	bottom.add_child(ch)
	for c in colors:
		var b := UiKit.button("", Vector2(60, 60))
		b.pressed.connect(_select_color.bind(c))
		ch.add_child(b)
		_color_buttons[c] = b
	_place(bottom, [0.5, 1, 0.5, 1], [0, -92, 0, -10], Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)

	# --- tools (right)
	var right := UiKit.panel(8)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	right.add_child(tv)
	for t in TOOLS:
		var b := UiKit.button(TOOLS[t]["label"], Vector2(128, TOOL_H))
		b.pressed.connect(_select_tool.bind(t))
		tv.add_child(b)
		_tool_buttons[t] = b
	_turn_btn = UiKit.color_button("Turn", Color("#f59e0b"), Vector2(128, TOOL_H), 24)
	_turn_btn.pressed.connect(_turn)
	tv.add_child(_turn_btn)
	var undo := UiKit.color_button("Undo", Color("#64748b"), Vector2(128, TOOL_H), 24)
	undo.pressed.connect(_undo)
	tv.add_child(undo)
	var view := UiKit.color_button("View", Color("#0ea5e9"), Vector2(128, TOOL_H), 24)
	view.pressed.connect(world.reset_view)
	tv.add_child(view)
	var walk := UiKit.color_button("Walk", Color("#6366f1"), Vector2(128, TOOL_H), 24)
	walk.pressed.connect(set_walk.bind(true))
	tv.add_child(walk)
	_dance_btn = UiKit.color_button("Dance", Color("#ec4899"), Vector2(128, TOOL_H), 24)
	_dance_btn.pressed.connect(func(): _set_dance(not world.dancing))
	tv.add_child(_dance_btn)
	if mode == "free":
		var save := UiKit.color_button("Save", Color("#16a34a"), Vector2(128, TOOL_H), 24)
		save.pressed.connect(func(): _save())
		tv.add_child(save)
		var clear := UiKit.color_button("Clear", Color("#dc2626"), Vector2(128, TOOL_H), 24)
		clear.pressed.connect(func():
			if not world.blocks.is_empty():
				world.clear(true)
				Sfx.play("erase")
				_show_toast("All gone! Press Undo to bring it back."))
		tv.add_child(clear)
	_place(right, [1, 0, 1, 0], [-148, 88, -10, 0], Control.GROW_DIRECTION_BEGIN)

	# --- goal / model panel
	_info = UiKit.panel(12)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	_info.add_child(iv)
	if mode == "copy":
		_build_copy_info(iv)
	elif mode == "quest":
		_build_quest_info(iv)
	if mode != "free":
		_place(_info, [0, 0, 0, 0], [138, 88, 138 + 310, 0])

	# --- toast
	_toast = UiKit.label("", 30, Color.WHITE, 10)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# Sits just above the color bar, between the side panels, so it never covers buttons.
	_place(_toast, [0.5, 1, 0.5, 1], [-380, -200, 380, -100])

	_refresh_icons()
	_refresh_selection()


func _wrap_label(text: String, font_size := 22) -> Label:
	var l := UiKit.label(text, font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(286, 0)
	return l


func _build_copy_info(iv: VBoxContainer) -> void:
	iv.add_child(UiKit.label("Build this!", 28))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(286, 190)
	iv.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	vp.add_child(sun)
	_preview_model = Node3D.new()
	vp.add_child(_preview_model)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for b in level["blocks"]:
		var p := Vector3(b[0], b[1], b[2])
		lo = lo.min(p)
		hi = hi.max(p)
	var center := (lo + hi) / 2.0
	for b in level["blocks"]:
		var n := Parts.build(b[3], b[4])
		n.position = Vector3(b[0], b[1], b[2]) - center
		n.rotation.y = int(b[5]) * PI / 2.0
		_preview_model.add_child(n)
	var cam := Camera3D.new()
	var reach := ((hi - lo) + Vector3.ONE).length()
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, reach * 0.55 + 0.6, reach * 1.25 + 1.6), Vector3.ZERO, Vector3.UP)
	_progress = UiKit.label("", 26)
	iv.add_child(_progress)
	iv.add_child(_wrap_label(str(level.get("hint", "")), 20))


func _build_quest_info(iv: VBoxContainer) -> void:
	iv.add_child(_wrap_label(level["story"], 22))
	iv.add_child(UiKit.label("Goals", 26))
	for g in level["goals"]:
		iv.add_child(_goal_row(g, false))
	iv.add_child(UiKit.label("Bonus stars", 22))
	for g in level["bonus"]:
		iv.add_child(_goal_row(g, true))
	_finish_btn = UiKit.color_button("Finish!", Color("#16a34a"), Vector2(0, 60), 28)
	_finish_btn.pressed.connect(_finish_quest)
	iv.add_child(_finish_btn)


func _goal_row(goal: Dictionary, bonus: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(26, 26)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var l := UiKit.label("", 20)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, 0)
	row.add_child(l)
	_goal_rows.append([goal, dot, l, bonus])
	return row


func _title_text() -> String:
	match mode:
		"copy":
			return "Level %d: %s" % [int(cfg["index"]) + 1, level["title"]]
		"quest":
			return "%s: %s" % [world_def["title"], level["title"]]
	return "Free Build"


func _update_sound_btn() -> void:
	_sound_btn.text = "Sound On" if Game.sound_on() else "Sound Off"


func _refresh_icons() -> void:
	for p in _part_buttons:
		_part_buttons[p].icon = Thumbs.icon(p)


func _refresh_selection() -> void:
	for p in _part_buttons:
		var sel: bool = p == part and tool == "build"
		UiKit.paint(_part_buttons[p], Color("#fef3c7") if sel else Color.WHITE, UiKit.GOLD if sel else Color.TRANSPARENT)
	for c in _color_buttons:
		var sel: bool = c == color and tool != "erase"
		UiKit.paint(_color_buttons[c], Parts.color(c), UiKit.INK if sel else Color(1, 1, 1, 0.9))
		_color_buttons[c].scale = Vector2.ONE
	for t in _tool_buttons:
		var sel: bool = t == tool
		UiKit.paint(_tool_buttons[t], Color(TOOLS[t]["color"]) if sel else Color("#e2e8f0"),
			UiKit.INK if sel else Color.TRANSPARENT)
	_turn_btn.disabled = Parts.rot_mod(part) == 1 or tool != "build"


func _show_toast(text: String) -> void:
	_toast.text = text
	var tw := _toast.create_tween()
	_toast.modulate.a = 1.0
	tw.tween_interval(2.2)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


# ================================================================ actions

func _select_part(p: String) -> void:
	part = p
	tool = "build"
	if rot % Parts.rot_mod(p) != rot:
		rot = 0
	_refresh_selection()


func _select_color(c: String) -> void:
	color = c
	if tool == "erase":
		tool = "build"
	_refresh_selection()


func _select_tool(t: String) -> void:
	tool = t
	_refresh_selection()
	if t == "paint":
		_show_toast("Tap a block to paint it")
	elif t == "erase":
		_show_toast("Tap a block to remove it")


func _turn() -> void:
	rot = (rot + 1) % 4
	Sfx.play("turn")
	_show_toast("Turned! Look at the see-through block.")


func _undo() -> void:
	if world.undo():
		Sfx.play("erase")
	else:
		Sfx.play("error")


## Walk mode: hide the building panels and explore the build in first person.
func set_walk(on: bool) -> void:
	if on == (_walk != null):
		return
	if on:
		if world.dancing:
			_set_dance(false)
		_hidden_for_walk.clear()
		for c in _blockers:
			if c != _toast and c.visible:
				c.visible = false
				_hidden_for_walk.append(c)
		_walk = WalkHud.new().setup(world)
		# Deferred: Done is pressed inside the HUD, which this frees.
		_walk.done.connect(set_walk.bind(false), CONNECT_DEFERRED)
		_walk.message.connect(_show_toast)
		add_child(_walk)
		move_child(_walk, _toast.get_index())
	else:
		_walk.queue_free()
		_walk = null
		for c in _hidden_for_walk:
			c.visible = true
		_hidden_for_walk.clear()


func _set_dance(on: bool) -> void:
	world.set_dancing(on)
	Sfx.music(on)
	_dance_btn.text = "Stop" if on else "Dance"


func _tap(pos: Vector2) -> void:
	if world.dancing:
		_set_dance(false)
		return
	var hit := world.pick(pos)
	if hit.is_empty():
		return
	match tool:
		"build":
			var c = world.place_target(hit)
			if c != null and world.place(c, part, color, rot):
				actions += 1
				Sfx.play("place")
			else:
				Sfx.play("error")
		"paint":
			if hit["type"] == "block" and world.paint(hit["cell"], color):
				actions += 1
				Sfx.play("paint")
		"erase":
			if hit["type"] == "block" and world.erase(hit["cell"]):
				actions += 1
				Sfx.play("erase")
	_hover(pos)


func _hover(pos: Vector2) -> void:
	if _over_ui(pos) or world.dancing:
		world.set_hover(null, "")
		return
	var hit := world.pick(pos)
	if tool == "build":
		world.set_hover(world.place_target(hit), tool, part, color, rot)
	elif not hit.is_empty() and hit["type"] == "block":
		world.set_hover(hit["cell"], tool, part, color, rot)
	else:
		world.set_hover(null, "")


# ================================================================ input

func _over_ui(pos: Vector2) -> bool:
	if _overlay:
		return true
	for c in _blockers:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(pos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if _overlay or _walk or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touches.is_empty() and _over_ui(event.position):
				return
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_touch_start = event.position
				_touch_ms = Time.get_ticks_msec()
				_dragging = false
			else:
				_dragging = true
				_pinch_start()
		elif _touches.has(event.index):
			_touches.erase(event.index)
			if _touches.is_empty() and not _dragging and Time.get_ticks_msec() - _touch_ms < 700:
				_tap(event.position)
			elif _touches.size() >= 2:
				_pinch_start()
	elif event is InputEventScreenDrag:
		if not _touches.has(event.index):
			return
		_touches[event.index] = event.position
		if _touches.size() == 1:
			if not _dragging and event.position.distance_to(_touch_start) > 14.0:
				_dragging = true
			if _dragging:
				world.orbit(event.relative)
		else:
			var pts: Array = _touches.values()
			var d: float = pts[0].distance_to(pts[1])
			var mid: Vector2 = (pts[0] + pts[1]) / 2.0
			if _pinch_dist > 1.0 and d > 1.0:
				world.zoom(_pinch_dist / d)
			world.pan(mid - _pinch_mid)
			_pinch_dist = d
			_pinch_mid = mid
	elif event is InputEventMouseButton and event.pressed:
		if _over_ui(event.position):
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			world.zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			world.zoom(1.1)
	elif event is InputEventMouseMotion and event.button_mask == 0:
		_hover(event.position)
	elif event is InputEventMagnifyGesture:
		world.zoom(1.0 / event.factor)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				if not _turn_btn.disabled:
					_turn()
			KEY_Z:
				if event.ctrl_pressed or event.meta_pressed:
					_undo()
			KEY_1:
				_select_tool("build")
			KEY_2:
				_select_tool("paint")
			KEY_3:
				_select_tool("erase")
			KEY_SPACE:
				_set_dance(not world.dancing)


func _pinch_start() -> void:
	var pts: Array = _touches.values()
	_pinch_dist = pts[0].distance_to(pts[1])
	_pinch_mid = (pts[0] + pts[1]) / 2.0


# ================================================================ progress

func _on_world_changed() -> void:
	dirty = true
	if mode == "copy":
		_update_copy()
	elif mode == "quest":
		_update_quest()


func _update_copy() -> void:
	var target: Array = level["blocks"]
	var built := world.to_array()
	if level["ghost"]:
		var matched := 0
		for b in target:
			var c := Vector3i(b[0], b[1], b[2]) + ghost_offset
			if world.blocks.has(c):
				var d: Dictionary = world.blocks[c]
				var m := Parts.rot_mod(b[3])
				if d["part"] == b[3] and d["color"] == b[4] and int(d["rot"]) % m == int(b[5]) % m:
					matched += 1
		_progress.text = "%d of %d done" % [matched, target.size()]
	else:
		_progress.text = "%d of %d blocks" % [built.size(), target.size()]
	if not finished and Levels.shapes_match(built, target):
		finished = true
		var n := target.size()
		var stars := 3 if actions <= n + 1 else (2 if actions <= n * 2 + 2 else 1)
		Game.set_stars(Levels.copy_key(cfg["index"]), stars)
		var next := {}
		if int(cfg["index"]) + 1 < Levels.COPY_LEVELS.size():
			next = {"mode": "copy", "index": int(cfg["index"]) + 1}
		await get_tree().create_timer(0.45).timeout
		if is_inside_tree():
			_celebrate(stars, next)


func _update_quest() -> void:
	var built := world.to_array()
	var all_met := true
	for row in _goal_rows:
		var goal: Dictionary = row[0]
		var prog := Levels.goal_progress(goal, built)
		var met: bool = prog[0] >= prog[1]
		if not row[3] and not met:
			all_met = false
		var dot: Panel = row[1]
		var st := UiKit.box(Color("#22c55e") if met else Color.WHITE, 13, 0)
		st.set_border_width_all(3)
		st.border_color = Color("#15803d") if met else Color("#94a3b8")
		dot.add_theme_stylebox_override("panel", st)
		var lbl: Label = row[2]
		var count := "" if goal["type"] == "top" else "  (%d/%d)" % [mini(prog[0], prog[1]), prog[1]]
		lbl.text = Levels.goal_text(goal) + count
		lbl.add_theme_color_override("font_color", Color("#15803d") if met else UiKit.INK)
	_finish_btn.disabled = not all_met
	if all_met and not _goals_done:
		Sfx.play("star")
		_show_toast("All goals done! Press Finish, or keep building.")
	_goals_done = all_met


func _finish_quest() -> void:
	var built := world.to_array()
	var stars := 1
	for g in level["bonus"]:
		if Levels.goal_met(g, built):
			stars += 1
	Game.set_stars(Levels.quest_key(world_def["id"], level["id"]), stars)
	var img: Image = await Thumbs.render(built)
	Game.save_creation(-1, level["title"], built, img)
	var next := {}
	var qi := int(cfg["quest"]) + 1
	if qi < world_def["quests"].size():
		next = {"mode": "quest", "world": cfg["world"], "quest": qi}
	_celebrate(stars, next)


func _save() -> void:
	if world.blocks.is_empty():
		_show_toast("Build something first!")
		return
	var built := world.to_array()
	var img: Image = await Thumbs.render(built)
	creation_id = Game.save_creation(creation_id, "", built, img)
	dirty = false
	Sfx.play("star")
	_show_toast("Saved to My Gallery!")


func _on_back() -> void:
	if _walk:
		set_walk(false)
		return
	if mode == "free" and dirty and not world.blocks.is_empty():
		await _save()
	match mode:
		"copy":
			navigate.emit("copy_select", {})
		"quest":
			navigate.emit("quest_select", {})
		_:
			navigate.emit(cfg.get("from", "menu"), {})


func _celebrate(stars: int, next: Dictionary) -> void:
	world.celebrate()
	_set_dance(true)
	Sfx.play("win")
	_overlay = Control.new()
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.3)
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.panel(28)
	center.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	p.add_child(hb)
	# The mascot cheers along; tap it for a silly line.
	var cheer := MascotView.new(Vector2(190, 250))
	cheer.mascot.cheer(3.0)
	cheer.tapped.connect(func():
		cheer.mascot.hop()
		Sfx.play("boing"))
	hb.add_child(cheer)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	hb.add_child(v)
	var praise: String = PRAISE.pick_random()
	if Game.player_name() != "":
		praise = "%s, %s!" % [praise.trim_suffix("!"), Game.player_name()]
	var t := UiKit.label(praise, 56)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sr := StarRow.new(stars, 72.0)
	sr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(sr)
	sr.animate()
	if mode == "quest":
		var saved := UiKit.label("Saved to My Gallery", 22)
		saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(saved)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	if not next.is_empty():
		var nb := UiKit.color_button("Next", Color("#16a34a"), Vector2(170, 72), 30)
		nb.pressed.connect(func(): navigate.emit("build", next))
		row.add_child(nb)
	var keep := UiKit.color_button("Keep Building", Color("#0ea5e9"), Vector2(230, 72), 26)
	keep.pressed.connect(_close_overlay)
	row.add_child(keep)
	var menu := UiKit.color_button("Levels", Color("#f59e0b"), Vector2(150, 72), 26)
	menu.pressed.connect(_on_back)
	row.add_child(menu)
	Game.speak(praise)


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null
	_set_dance(false)


func _process(delta: float) -> void:
	if _preview_model:
		_preview_model.rotation.y += delta * 0.7
