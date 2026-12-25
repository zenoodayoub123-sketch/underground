extends RefCounted
## Plays a one-shot sound from snd_<name>.ogg.


static var _streams := {}


static func play(owner: Node, sound: String, volume_db: float = 0.0) -> void:
	# One player per sound and owner, reused: creating one per footstep wastes memory.
	var key := "sfx_" + sound
	var player := owner.get_node_or_null(key) as AudioStreamPlayer
	if player == null:
		if not _streams.has(sound):
			_streams[sound] = load("res://snd_%s.ogg" % sound)
		player = AudioStreamPlayer.new()
		player.name = key
		player.stream = _streams[sound]
		owner.add_child(player)
	player.volume_db = volume_db
	player.play()
