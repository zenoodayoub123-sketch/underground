extends RefCounted
## Plays a one-shot sound from snd_<name>.ogg.


static func play(owner: Node, sound: String, volume_db: float = 0.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://snd_%s.ogg" % sound)
	player.volume_db = volume_db
	player.finished.connect(player.queue_free)
	owner.add_child(player)
	player.play()
