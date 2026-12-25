extends Node3D
## A Kenney character with a skin and the shared idle and run animations.

const SCALE := 0.42

var _animation: AnimationPlayer


func setup(model: String, skin: String) -> void:
	var root: Node3D = (load("res://char_%s.glb" % model) as PackedScene).instantiate()
	root.scale = Vector3.ONE * SCALE
	add_child(root)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://skin_%s.png" % skin)
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material

	var skeletons := root.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		push_error("No skeleton in %s" % model)
		return
	var path := str(root.get_path_to(skeletons[0]))
	var library := AnimationLibrary.new()
	for wanted: String in ["idle", "run"]:
		_load_animation(library, wanted, path)
	_animation = AnimationPlayer.new()
	root.add_child(_animation)
	_animation.add_animation_library("", library)
	play("idle")


func play(animation: String) -> void:
	if _animation and _animation.has_animation(animation) \
			and _animation.current_animation != animation:
		_animation.play(animation, 0.15)


func is_animated() -> bool:
	return _animation != null and _animation.has_animation("idle") \
			and _animation.has_animation("run")


## Copies one animation from its file and points its tracks at our skeleton.
func _load_animation(library: AnimationLibrary, wanted: String, skeleton: String) -> void:
	var source: Node = (load("res://anim_%s.glb" % wanted) as PackedScene).instantiate()
	for player: AnimationPlayer in source.find_children("*", "AnimationPlayer", true, false):
		for found: String in player.get_animation_list():
			if not found.to_lower().contains(wanted) or library.has_animation(wanted):
				continue
			var animation: Animation = player.get_animation(found).duplicate()
			animation.loop_mode = Animation.LOOP_LINEAR
			for track in animation.get_track_count():
				var target := animation.track_get_path(track)
				if target.get_subname_count() > 0:
					animation.track_set_path(track,
							NodePath("%s:%s" % [skeleton, target.get_subname(0)]))
			library.add_animation(wanted, animation)
	source.free()
