extends Area2D

## Arrastra aquí el nodo destino (otro Portal o un Marker2D) en el Inspector
@export var destino: Node2D
## Si está en true, mantiene la velocidad de caída/salto al salir (ideal para el portal aéreo)
@export var conservar_impulso: bool = true

var en_cooldown: Array[Node2D] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if destino == null or body in en_cooldown:
		return
	
	if body.name == "Player" or body.name == "Player2" or body.is_in_group("jugador"):
		# Si el destino también es otro Portal, lo ponemos en cooldown para evitar teletransporte infinito
		if "en_cooldown" in destino:
			destino.en_cooldown.append(body)
		
		en_cooldown.append(body)
		
		# Teletransporta al jugador (usamos call_deferred para evitar conflictos con las físicas de Godot)
		body.set_deferred("global_position", destino.global_position)
		
		if not conservar_impulso and "velocity" in body:
			body.velocity = Vector2.ZERO
		
		# Pequeña pausa antes de permitir volver a usar el portal
		await get_tree().create_timer(0.4).timeout
		en_cooldown.erase(body)
		if "en_cooldown" in destino:
			destino.en_cooldown.erase(body)
