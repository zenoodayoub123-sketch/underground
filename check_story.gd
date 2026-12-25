extends SceneTree
## Fails the build when story.json has a mistake.

const Story := preload("res://story.gd")
const Main := preload("res://main.gd")
const Character := preload("res://character.gd")


func _init() -> void:
	var errors: PackedStringArray = []
	var map := "".join(Main.MAP)
	var npcs: Dictionary = Story.data().get("npcs", {})
	var seen := {}
	var looks: Array = [["medium", "adventurer"]]
	for npc: Dictionary in npcs.values():
		looks.append([npc.get("model", ""), npc.get("skin", "")])
	for look: Array in looks:
		var character := Character.new()
		character.setup(look[0], look[1])
		if not character.is_animated():
			errors.append("character %s has no animations" % look[0])
		character.free()
	for id: String in npcs:
		if not map.contains(npcs[id]["spot"]):
			errors.append("npc %s: spot not on map" % id)
	for step: Dictionary in Story.steps():
		var id: String = step.get("id", "")
		var type: String = step.get("type", "")
		if id.is_empty() or seen.has(id):
			errors.append("missing or repeated step id: '%s'" % id)
		seen[id] = true
		if type not in ["talk", "collect", "sell", "find", "evade", "craft"] or not step.has("objective"):
			errors.append("%s: bad type or no objective" % id)
		if type == "talk" and not npcs.has(step.get("npc")):
			errors.append("%s: unknown npc" % id)
		if type == "collect" and int(step.get("count", 0)) < 1:
			errors.append("%s: needs count" % id)
		if type == "find" and not map.contains(step.get("spot", "?")):
			errors.append("%s: spot not on map" % id)
		if type == "craft" and not Story.data().get("recipes", {}).has(step.get("item")):
			errors.append("%s: unknown recipe" % id)
	if seen.is_empty():
		errors.append("no steps loaded")
	for error in errors:
		printerr("STORY ERROR: " + error)
	quit(1 if errors.size() > 0 else 0)
