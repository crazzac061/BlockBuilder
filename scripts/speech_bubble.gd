class_name SpeechBubble
extends PanelContainer
## A comic speech bubble whose text appears letter by letter.
## Tapping it shows the whole line at once.

signal done_typing

const CHARS_PER_SEC := 40.0

## Where the pointy tail sits: "down" (bottom middle) or "left" (left side).
var tail := "down"
var text: String:
	get:
		return _label.text
var typing := false

var _label: Label
var _shown := 0.0


func _init(p_tail := "down", font_size := 28) -> void:
	tail = p_tail
	var sb := UiKit.box(Color.WHITE, 28, 22)
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", sb)
	_label = UiKit.label("", font_size)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_label)
	set_process(false)


func say(line: String) -> void:
	_label.text = line
	_shown = 0.0
	_label.visible_characters = 0
	typing = true
	set_process(true)


func finish() -> void:
	if not typing:
		return
	typing = false
	_label.visible_characters = -1
	set_process(false)
	done_typing.emit()


func _process(delta: float) -> void:
	_shown += delta * CHARS_PER_SEC
	_label.visible_characters = int(_shown)
	if _shown >= _label.text.length():
		finish()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		finish()


func _draw() -> void:
	var pts: PackedVector2Array
	if tail == "left":
		var y := size.y * 0.5
		pts = [Vector2(4, y - 20), Vector2(4, y + 20), Vector2(-28, y + 12)]
	else:
		var x := size.x * 0.5
		pts = [Vector2(x - 20, size.y - 4), Vector2(x + 20, size.y - 4), Vector2(x - 6, size.y + 28)]
	draw_colored_polygon(pts, Color.WHITE)
