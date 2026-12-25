extends RefCounted
## The local player's saved progress. World state does not belong here.

const PATH := "user://save.cfg"
const OLD_QUEST_PATH := "user://quest.cfg"
const VERSION := 3
## Web only: a second copy in localStorage, written at once, so a page reload cannot lose it.
const BACKUP_KEY := "underground_save"

var player_id := ""
var coins := 0
var has_boots := false
var inventory := {}
## Crafted items and how many of each.
var items := {}
## Id of the last completed story step.
var quest_step := ""
var quest_progress := 0
## Where the player was last; INF before the first save of it.
var position := Vector3.INF
var _writable := true


func load_game() -> void:
	var file := ConfigFile.new()
	var error := file.load(PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		# Never overwrite a save that exists but cannot be read.
		_writable = false
		push_warning("Load failed: %s" % error_string(error))
		return
	var backup := _read_backup()
	if backup and backup.get_value("meta", "time", 0.0) > file.get_value("meta", "time", 0.0):
		file = backup
	coins = file.get_value("player", "coins", 0)
	has_boots = file.get_value("player", "boots", false)
	inventory = file.get_value("player", "inventory", {})
	items = file.get_value("player", "items", {})
	player_id = file.get_value("player", "id", "")
	position = file.get_value("player", "position", Vector3.INF)
	if player_id.is_empty():
		player_id = "%08x%08x" % [randi(), randi()]

	if file.get_value("meta", "version", 1) >= 3:
		quest_step = file.get_value("quest", "step", "")
		quest_progress = file.get_value("quest", "progress", 0)
	else:
		_migrate_quest(file)
	save()


func save() -> void:
	if not _writable:
		return
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	file.set_value("meta", "time", Time.get_unix_time_from_system())
	file.set_value("player", "id", player_id)
	file.set_value("player", "coins", coins)
	file.set_value("player", "boots", has_boots)
	file.set_value("player", "inventory", inventory)
	file.set_value("player", "items", items)
	file.set_value("player", "position", position)
	file.set_value("quest", "step", quest_step)
	file.set_value("quest", "progress", quest_progress)
	var error := file.save(PATH)
	if error != OK:
		push_warning("Save failed: %s" % error_string(error))
	_write_backup()


static func erase() -> void:
	DirAccess.remove_absolute(PATH)
	DirAccess.remove_absolute(OLD_QUEST_PATH)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.removeItem('%s') } catch (e) {}" % BACKUP_KEY)


func _write_backup() -> void:
	if not OS.has_feature("web"):
		return
	var text := JSON.stringify(FileAccess.get_file_as_string(PATH))
	JavaScriptBridge.eval("try { localStorage.setItem('%s', %s) } catch (e) {}" % [BACKUP_KEY, text])


## The localStorage copy, or null when there is none.
func _read_backup() -> ConfigFile:
	if not OS.has_feature("web"):
		return null
	var text: Variant = JavaScriptBridge.eval(
			"(function () { try { return localStorage.getItem('%s') } catch (e) { return null } })()"
			% BACKUP_KEY)
	if not text is String:
		return null
	var file := ConfigFile.new()
	return file if file.parse(text) == OK else null


## Versions 1 and 2 stored a single mission as a state number (version 1 in its own file).
func _migrate_quest(file: ConfigFile) -> void:
	var quest := file
	if not file.has_section("quest"):
		quest = ConfigFile.new()
		quest.load(OLD_QUEST_PATH)
	var state: int = quest.get_value("quest", "state", 0)
	var progress: int = quest.get_value("quest", "progress", 0)
	if state == 2:
		quest_step = "return_sami"
	elif state == 1 and progress >= 3:
		quest_step = "collect_scrap"
	elif state == 1:
		quest_step = "meet_sami"
		quest_progress = progress
