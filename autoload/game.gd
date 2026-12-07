extends Node
## Saved progress (stars, gallery creations, settings) and read-aloud voice.

const SAVE_PATH := "user://save.json"
const THUMB_DIR := "user://thumbs"
const NAME_MAX := 12

var data := {
	"stars": {},
	"creations": [],
	"next_id": 1,
	"sound": true,
	"voice": true,
	"player_name": "",
	"met_mascot": false,
}
var _voice_id := ""
## True once the mascot has said its big hello this session.
var greeted := false


func _ready() -> void:
	load_data()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("en")
		if not voices.is_empty():
			_voice_id = voices[0]


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		data.merge(parsed, true)


func save_data() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


# ---------------------------------------------------------------- stars

func get_stars(key: String) -> int:
	return int(data["stars"].get(key, 0))


func set_stars(key: String, n: int) -> void:
	if n > get_stars(key):
		data["stars"][key] = n
		save_data()


func total_stars() -> int:
	var t := 0
	for k in data["stars"]:
		t += int(data["stars"][k])
	return t


func is_copy_unlocked(i: int) -> bool:
	return i == 0 or get_stars(Levels.copy_key(i - 1)) > 0


func is_world_unlocked(world: Dictionary) -> bool:
	return total_stars() >= int(world["need"])


# ---------------------------------------------------------------- gallery

func creations() -> Array:
	return data["creations"]


func find_creation(id: int) -> Dictionary:
	for c in data["creations"]:
		if int(c["id"]) == id:
			return c
	return {}


## Saves a build to the gallery (new when id < 0). Returns its id.
func save_creation(id: int, title: String, blocks: Array, thumb: Image) -> int:
	var entry := find_creation(id)
	if entry.is_empty():
		id = int(data["next_id"])
		data["next_id"] = id + 1
		entry = {"id": id, "title": title}
		data["creations"].push_front(entry)
	entry["blocks"] = blocks
	entry["time"] = Time.get_unix_time_from_system()
	if thumb != null and not thumb.is_empty():
		DirAccess.make_dir_recursive_absolute(THUMB_DIR)
		thumb.save_png("%s/%d.png" % [THUMB_DIR, id])
	save_data()
	return id


func delete_creation(id: int) -> void:
	data["creations"] = data["creations"].filter(func(c): return int(c["id"]) != id)
	DirAccess.remove_absolute("%s/%d.png" % [THUMB_DIR, id])
	save_data()


func creation_thumb(id: int) -> Texture2D:
	var path := "%s/%d.png" % [THUMB_DIR, id]
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	return ImageTexture.create_from_image(img) if img else null


# ---------------------------------------------------------------- player

func player_name() -> String:
	return str(data.get("player_name", ""))


## The player's name, or "friend" when they skipped it.
func call_name() -> String:
	var n := player_name()
	return n if n != "" else "friend"


## True once the player has seen the mascot's first-launch hello.
func has_met_mascot() -> bool:
	return bool(data.get("met_mascot", false))


func set_player_name(n: String) -> void:
	data["player_name"] = clean_name(n)
	data["met_mascot"] = true
	save_data()


## Tidies a typed name: letters (any language), numbers, spaces, - and ' only;
## at most NAME_MAX characters; first letter made a capital.
static func clean_name(n: String) -> String:
	var re := RegEx.create_from_string("[^\\p{L}\\p{M}\\p{N} '\\-]")
	var s := re.sub(n, "", true)
	s = RegEx.create_from_string("\\s+").sub(s, " ", true).strip_edges()
	s = s.left(NAME_MAX).strip_edges()
	if s == "":
		return ""
	return s.left(1).to_upper() + s.substr(1)


# ---------------------------------------------------------------- settings

func sound_on() -> bool:
	return bool(data["sound"])


func toggle_sound() -> void:
	data["sound"] = not sound_on()
	Sfx.set_muted(not sound_on())
	save_data()


## Reads text aloud for children who can't read yet (when the device supports it).
func speak(text: String) -> void:
	if _voice_id == "" or not bool(data["voice"]) or not sound_on():
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, _voice_id)
