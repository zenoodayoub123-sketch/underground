extends RefCounted
## Plays a one-shot sound from snd_<name>.ogg.


static var _streams := {}


static func play(owner: Node, sound: String, volume_db: float = 0.0) -> void:
	var player := AudioStreamPlayer.new()
	if not _streams.has(sound):
		_streams[sound] = load("res://snd_%s.ogg" % sound)
	player.stream = _streams[sound]
	player.volume_db = volume_db
	player.finished.connect(player.queue_free)
	owner.add_child(player)
	player.play()
