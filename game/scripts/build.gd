class_name Build
extends RefCounted
## Which build of the game this is. Online, every machine must run the host's build, because two builds can step the
## same game in different ways, and then their games drift apart.
##
## An exported game reads the build from res://scripts/build_id.gd, which the export scripts write just before they
## export, and delete after. A game that runs from the project asks git for its commit, and adds "+changes" when the
## game's files have changes that are not in a commit. Without git, it is "unknown".

const _ID_SCRIPT := "res://scripts/build_id.gd"
## The longest build that a message carries, in bytes.
const MOST_BYTES := 64

static var _id := ""


## This game's build, such as "0.2.0 3f9c2a1".
static func id() -> String:
	if _id == "":
		_id = _read_id().left(MOST_BYTES)
	return _id


static func _read_id() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	if ResourceLoader.exists(_ID_SCRIPT):
		var script: GDScript = load(_ID_SCRIPT)
		if script != null and script.get_script_constant_map().has("ID"):
			return "%s %s" % [version, script.get_script_constant_map()["ID"]]
	var game_folder := ProjectSettings.globalize_path("res://")
	var output := []
	if OS.execute("git", ["-C", game_folder, "rev-parse", "--short", "HEAD"], output) != 0 or output.is_empty():
		return "%s unknown" % version
	var commit := str(output[0]).strip_edges()
	output.clear()
	OS.execute("git", ["-C", game_folder, "status", "--porcelain", "--", "."], output)
	var changed := not output.is_empty() and str(output[0]).strip_edges() != ""
	return "%s %s%s" % [version, commit, "+changes" if changed else ""]
