class_name HelloScreen
extends Control
## First-launch welcome: the mascot says hi, asks the player's name,
## then greets them by name. Also opened from the menu to change the name
## (cfg {"rename": true}), which skips straight to the name question.

signal navigate(screen: String, cfg: Dictionary)

var rename := false
var guide: MascotGuide
var _name_edit: LineEdit
var _ok: Button


func setup(cfg: Dictionary) -> HelloScreen:
	rename = bool(cfg.get("rename", false))
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Top-aligned, so a phone's on-screen keyboard never covers the name box.
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 40)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide = MascotGuide.new(true, Vector2(360, 440), 560.0, 34)
	guide.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_child(guide)
	if rename:
		ask_name()
	else:
		_intro()


func _clear_extra() -> void:
	for c in guide.extra.get_children():
		c.queue_free()


func _intro() -> void:
	_clear_extra()
	Sfx.play("hello")
	guide.view.mascot.wave(3.0)
	guide.say("Hi there! I'm %s, your building buddy!" % Mascot.NAME)
	var b := UiKit.color_button("Hi %s!" % Mascot.NAME, Color("#16a34a"), Vector2(320, 96), 38)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(ask_name)
	guide.extra.add_child(b)


func ask_name() -> void:
	_clear_extra()
	guide.view.mascot.wave(1.2)
	guide.say("What should I call you?" if rename else "What's your name?")
	_name_edit = LineEdit.new()
	_name_edit.custom_minimum_size = Vector2(520, 88)
	_name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_edit.max_length = Game.NAME_MAX
	_name_edit.placeholder_text = "Type your name"
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.add_theme_font_size_override("font_size", 42)
	_name_edit.add_theme_color_override("font_color", UiKit.INK)
	_name_edit.add_theme_color_override("caret_color", UiKit.INK)
	_name_edit.add_theme_color_override("font_placeholder_color", Color("#94a3b8"))
	var normal := UiKit.box(Color.WHITE, 22, 14)
	normal.set_border_width_all(4)
	normal.border_color = Color("#cbd5e1")
	_name_edit.add_theme_stylebox_override("normal", normal)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = Color("#2563eb")
	_name_edit.add_theme_stylebox_override("focus", focus)
	if rename:
		_name_edit.text = Game.player_name()
	_name_edit.text_changed.connect(func(_t): _refresh_ok())
	_name_edit.text_submitted.connect(func(_t): submit())
	guide.extra.add_child(_name_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	guide.extra.add_child(row)
	_ok = UiKit.color_button("That's me!", Color("#16a34a"), Vector2(320, 84), 34)
	_ok.pressed.connect(submit)
	row.add_child(_ok)
	var skip := UiKit.color_button("Cancel" if rename else "Skip", Color("#64748b"), Vector2(180, 84), 28)
	skip.pressed.connect(skip_name)
	row.add_child(skip)
	_refresh_ok()
	_name_edit.grab_focus.call_deferred()


func _refresh_ok() -> void:
	_ok.disabled = Game.clean_name(_name_edit.text) == ""


func submit() -> void:
	if Game.clean_name(_name_edit.text) == "":
		Sfx.play("error")
		return
	Game.set_player_name(_name_edit.text)
	_welcome()


func skip_name() -> void:
	if rename:
		_done()
		return
	Game.set_player_name("")
	_welcome()


func _welcome() -> void:
	_clear_extra()
	_name_edit = null
	DisplayServer.virtual_keyboard_hide()
	Sfx.play("win")
	guide.view.mascot.cheer(2.5)
	var n := Game.player_name()
	if n == "":
		guide.say("That's okay! Welcome to Block Buddies, friend! Let's build something amazing together!")
	elif rename:
		guide.say("Okay, %s! Let's get back to building!" % n)
	else:
		guide.say("Hi %s! Welcome to Block Buddies! Let's build something amazing together!" % n)
	var b := UiKit.color_button("Let's Go!", Color("#f97316"), Vector2(320, 96), 38)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(_done)
	guide.extra.add_child(b)


func _done() -> void:
	Game.greeted = true
	navigate.emit("menu", {})
