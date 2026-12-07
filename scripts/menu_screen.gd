class_name MenuScreen
extends Control
## Every non-building screen: "menu", "copy_select", "quest_select", "gallery".
## The spinning 3D island shows behind it.

signal navigate(screen: String, cfg: Dictionary)

const WELCOME_BACK := [
	"Hi %s! Welcome back to Block Buddies!",
	"Hello %s! Welcome back! What shall we build today?",
	"Yay, %s is here! Welcome back, let's build!",
]
const WHAT_NEXT := [
	"What shall we play next, %s?",
	"Pick a game, %s!",
	"Ready to build, %s?",
]

var kind := "menu"
## The mascot on the main menu (null on other screens).
var guide: MascotGuide


func setup(p_kind: String) -> MenuScreen:
	kind = p_kind
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	match kind:
		"copy_select":
			_copy_select(margin)
		"quest_select":
			_quest_select(margin)
		"gallery":
			_gallery(margin)
		_:
			_main_menu(margin)


func _go(screen: String, cfg := {}) -> void:
	navigate.emit(screen, cfg)


func _page(parent: Control, title: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	parent.add_child(v)
	v.add_child(UiKit.header(title, _go.bind("menu", {})))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 18)
	scroll.add_child(inner)
	return inner


# ---------------------------------------------------------------- main menu

func _main_menu(parent: Control) -> void:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	center.add_child(row)

	# The mascot greets the player on the left.
	guide = MascotGuide.new(false, Vector2(280, 300), 330.0, 26)
	guide.bubble.custom_minimum_size.y = 130
	row.add_child(guide)
	var has_name := Game.player_name() != ""
	var rename := UiKit.color_button("Change Name" if has_name else "Add My Name",
		Color("#64748b"), Vector2(220, 54), 22)
	rename.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rename.pressed.connect(_go.bind("hello", {"rename": true}))
	guide.extra.add_child(rename)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	row.add_child(v)
	var title := UiKit.label("Block Buddies", 92, Color("#fde047"), 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UiKit.label("Build, copy and create in 3D!", 30, Color.WHITE, 10)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	v.add_child(grid)
	var items := [
		["Copy It!", "#2563eb", "copy_select"],
		["Build Quests", "#f97316", "quest_select"],
		["Free Build", "#16a34a", "build"],
		["My Gallery", "#a855f7", "gallery"],
	]
	for it in items:
		var b := UiKit.color_button(it[0], Color(it[1]), Vector2(320, 112), 38)
		var target: String = it[2]
		b.pressed.connect(func():
			_go(target, {"mode": "free", "creation_id": -1} if target == "build" else {}))
		grid.add_child(b)
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 12)
	stars.add_child(StarRow.new(1, 40.0, 1))
	stars.add_child(UiKit.label("%d stars" % Game.total_stars(), 34, Color.WHITE, 8))
	v.add_child(stars)
	_greet()


## A big "welcome back" the first time the menu shows; a short nudge after that.
func _greet() -> void:
	var n := Game.call_name()
	if not Game.greeted:
		Game.greeted = true
		guide.view.mascot.wave(2.5)
		Sfx.play("hello")
		guide.say(str(WELCOME_BACK.pick_random()) % n)
	else:
		guide.say(str(WHAT_NEXT.pick_random()) % n)


# ---------------------------------------------------------------- copy levels

func _copy_select(parent: Control) -> void:
	var inner := _page(parent, "Copy It!")
	inner.add_child(UiKit.label("Look at the model, then build the same thing!", 26, Color.WHITE, 8))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	inner.add_child(grid)
	for i in Levels.COPY_LEVELS.size():
		var lv: Dictionary = Levels.COPY_LEVELS[i]
		var open := Game.is_copy_unlocked(i)
		var b := _card("%d\n%s" % [i + 1, lv["title"] if open else "Locked"],
			Color("#3b82f6") if open else Color("#94a3b8"), Game.get_stars(Levels.copy_key(i)), open)
		b.pressed.connect(_go.bind("build", {"mode": "copy", "index": i}))
		grid.add_child(b)


func _card(text: String, c: Color, stars: int, open: bool, w := 210.0) -> Button:
	var b := UiKit.color_button(text, c, Vector2(w, 140), 24)
	b.disabled = not open
	# Leave room under the text for the stars.
	for s in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(s) as StyleBoxFlat
		sb.content_margin_bottom = 40
	var sr := StarRow.new(stars, 28.0)
	b.add_child(sr)
	sr.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	sr.position.y -= 10
	return b


# ---------------------------------------------------------------- quests

func _quest_select(parent: Control) -> void:
	var inner := _page(parent, "Build Quests")
	for wi in Levels.WORLDS.size():
		var w: Dictionary = Levels.WORLDS[wi]
		var open := Game.is_world_unlocked(w)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		inner.add_child(row)
		var head := UiKit.panel(14, Parts.color(w["color"]) if open else Color("#94a3b8"))
		head.custom_minimum_size = Vector2(230, 140)
		var hv := VBoxContainer.new()
		hv.alignment = BoxContainer.ALIGNMENT_CENTER
		head.add_child(hv)
		var t := UiKit.label(w["title"], 30, Color.WHITE, 8)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hv.add_child(t)
		if not open:
			hv.add_child(UiKit.label("Get %d stars to open" % w["need"], 20, Color.WHITE, 6))
		row.add_child(head)
		for qi in w["quests"].size():
			var q: Dictionary = w["quests"][qi]
			var b := _card(q["title"], Color("#ffffff") if open else Color("#cbd5e1"),
				Game.get_stars(Levels.quest_key(w["id"], q["id"])), open, 230.0)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(_go.bind("build", {"mode": "quest", "world": wi, "quest": qi}))
			row.add_child(b)


# ---------------------------------------------------------------- gallery

func _gallery(parent: Control) -> void:
	var inner := _page(parent, "My Gallery")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	inner.add_child(grid)
	var new_btn := UiKit.color_button("+ New Build", Color("#16a34a"), Vector2(270, 270), 34)
	new_btn.pressed.connect(_go.bind("build", {"mode": "free", "creation_id": -1, "from": "gallery"}))
	grid.add_child(new_btn)
	for c in Game.creations():
		var id := int(c["id"])
		var card := UiKit.panel(10)
		card.custom_minimum_size = Vector2(270, 270)
		var v := VBoxContainer.new()
		card.add_child(v)
		var pic := TextureRect.new()
		pic.texture = Game.creation_thumb(id)
		pic.custom_minimum_size = Vector2(250, 160)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		v.add_child(pic)
		var title := str(c.get("title", ""))
		var name_label := UiKit.label(title if title != "" else "My Build %d" % id, 22)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(name_label)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		var open := UiKit.color_button("Open", Color("#2563eb"), Vector2(150, 52), 22)
		open.pressed.connect(_go.bind("build", {"mode": "free", "creation_id": id, "from": "gallery"}))
		h.add_child(open)
		var del := UiKit.color_button("Delete", Color("#dc2626"), Vector2(90, 52), 18)
		del.pressed.connect(_confirm_delete.bind(del, id))
		h.add_child(del)
		grid.add_child(card)
	if Game.creations().is_empty():
		inner.add_child(UiKit.label("Nothing here yet. Press New Build and make something!", 26, Color.WHITE, 8))


## Delete needs two taps so little fingers don't remove things by accident.
func _confirm_delete(btn: Button, id: int) -> void:
	if btn.text != "Sure?":
		btn.text = "Sure?"
		return
	Game.delete_creation(id)
	_go("gallery")
