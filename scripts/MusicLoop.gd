extends Node

## Autoload: hace que TODA la música del juego (cualquier AudioStreamPlayer
## llamado "Music") vuelva a empezar cuando termina, en menú, selección de
## niveles y niveles.


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is AudioStreamPlayer and node.name == &"Music":
		_configurar(node)


func _configurar(player: AudioStreamPlayer) -> void:
	var stream: AudioStream = player.stream
	# MP3 / OGG: loop sin cortes.
	if stream and "loop" in stream:
		stream.loop = true
	# WAV y cualquier otro: si termina, se vuelve a reproducir.
	if not player.finished.is_connected(_reiniciar.bind(player)):
		player.finished.connect(_reiniciar.bind(player))


func _reiniciar(player: AudioStreamPlayer) -> void:
	if is_instance_valid(player) and player.is_inside_tree():
		player.play()
