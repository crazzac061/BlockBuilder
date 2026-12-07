extends Node
## Owns the one 3D world and swaps screens on top of it.

var world: BuildWorld
var ui: CanvasLayer
var current: Control
var _theme: Theme
## What the island behind the menus shows now: "", "empty" or "build".
var _showcasing := ""


func _ready() -> void:
	_theme = UiKit.make_theme()
	world = BuildWorld.new()
	add_child(world)
	ui = CanvasLayer.new()
	add_child(ui)
	go("menu" if Game.has_met_mascot() else "hello", {})


func go(screen: String, cfg: Dictionary) -> void:
	if current:
		current.free()
		current = null
	world.clear_confetti()
	if screen == "build":
		_showcasing = ""
		current = BuildScreen.new().setup(world, cfg)
	elif screen == "hello":
		_showcase(true)
		current = HelloScreen.new().setup(cfg)
	else:
		_showcase()
		current = MenuScreen.new().setup(screen)
	current.theme = _theme
	# Deferred so a screen is never freed while its own button signal is running.
	current.navigate.connect(go, CONNECT_DEFERRED)
	ui.add_child(current)


## A slowly spinning creation behind the menus: the newest gallery build, or a robot.
## `empty` shows just the island (so nothing competes with the mascot's hello).
func _showcase(empty := false) -> void:
	var want := "empty" if empty else "build"
	if _showcasing == want:
		return
	_showcasing = want
	var blocks: Array = Levels.COPY_LEVELS[10]["blocks"]
	if empty:
		blocks = []
	elif not Game.creations().is_empty():
		blocks = Game.creations()[0]["blocks"]
	world.set_dancing(false)
	world.clear_target_ghosts()
	world.set_grid_size(8)
	var shown := []
	var off := world.centered_offset(blocks)
	for b in blocks:
		shown.append([int(b[0]) + off.x, int(b[1]) + off.y, int(b[2]) + off.z, b[3], b[4], int(b[5])])
	world.load_array(shown)
	world.reset_view()
	world.dist += 2.0
	world.pitch = 0.45
	world.auto_spin = true


func _notification(what: int) -> void:
	# Android back button / gesture.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current is BuildScreen:
			current._on_back()
		elif current is HelloScreen and current.rename:
			go("menu", {})
		elif current is MenuScreen and current.kind != "menu":
			go("menu", {})
		else:
			get_tree().quit()
