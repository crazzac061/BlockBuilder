class_name MascotGuide
extends BoxContainer
## The mascot plus its speech bubble, ready to drop into any screen.
##   side = false: bubble above the mascot (used on the main menu)
##   side = true:  mascot on the left, bubble to its right, and an `extra`
##                 box under the bubble for buttons (used on the hello screen)
## say() shows the line, moves the mascot's mouth and reads it aloud.
## Tapping the mascot makes it hop and say something silly.

const TAP_LINES := [
	"Hee hee, that tickles!",
	"Boing! Boing!",
	"I love building with you, {name}!",
	"Let's make something really BIG!",
	"Guess what? I'm made of blocks too!",
	"High five, {name}!",
]

var view: MascotView
var bubble: SpeechBubble
## Holds buttons under the bubble in side layout (under the mascot otherwise).
var extra: VBoxContainer


func _init(side := false, view_size := Vector2(260, 300), bubble_width := 320.0, font_size := 28) -> void:
	vertical = not side
	alignment = BoxContainer.ALIGNMENT_CENTER
	# Side: leave room for the bubble's tail. Above: the tail can dip into the
	# empty space over the mascot's head (kept free for hops and waves).
	add_theme_constant_override("separation", 40 if side else 0)
	view = MascotView.new(view_size)
	view.tapped.connect(_on_tapped)
	bubble = SpeechBubble.new("left" if side else "down", font_size)
	bubble.custom_minimum_size.x = bubble_width
	bubble.done_typing.connect(func(): view.mascot.talking = false)
	extra = VBoxContainer.new()
	extra.add_theme_constant_override("separation", 18)
	if side:
		add_child(view)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 28)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(col)
		col.add_child(bubble)
		col.add_child(extra)
	else:
		add_child(bubble)
		add_child(view)
		extra.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(extra)
		view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func say(line: String, voice := true) -> void:
	bubble.say(line)
	view.mascot.talking = true
	if voice:
		Game.speak(line)


func _on_tapped() -> void:
	view.mascot.hop()
	Sfx.play("boing")
	say(str(TAP_LINES.pick_random()).replace("{name}", Game.call_name()))
