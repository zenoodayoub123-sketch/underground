extends RefCounted
## The local player's saved progress. World state does not belong here.

const PATH := "user://save.cfg"
const OLD_QUEST_PATH := "user://quest.cfg"
const VERSION := 2

var player_id := ""
var coins := 0
var has_boots := false
var inventory := {}
var quest_state := 0
var quest_progress := 0
var _writable := true


func load_game() -> void:
	var file := ConfigFile.new()
	var error := file.load(PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		# Never overwrite a save that exists but cannot be read.
		_writable = false
		push_warning("Load failed: %s" % error_string(error))
		return
	coins = file.get_value("player", "coins", 0)
	has_boots = file.get_value("player", "boots", false)
	inventory = file.get_value("player", "inventory", {})
	player_id = file.get_value("player", "id", "")
	if player_id.is_empty():
		player_id = "%08x%08x" % [randi(), randi()]

	# Version 1 kept the quest in its own file.
	var quest := file
	if not file.has_section("quest"):
		quest = ConfigFile.new()
		quest.load(OLD_QUEST_PATH)
	quest_state = quest.get_value("quest", "state", 0)
	quest_progress = quest.get_value("quest", "progress", 0)
	save()


func save() -> void:
	if not _writable:
		return
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	file.set_value("player", "id", player_id)
	file.set_value("player", "coins", coins)
	file.set_value("player", "boots", has_boots)
	file.set_value("player", "inventory", inventory)
	file.set_value("quest", "state", quest_state)
	file.set_value("quest", "progress", quest_progress)
	var error := file.save(PATH)
	if error != OK:
		push_warning("Save failed: %s" % error_string(error))
