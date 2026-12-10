extends Area2D

# Evita que se active varias veces
var activada: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("jugador") and not activada:
		activada = true
		var nivel := get_tree().current_scene
		if nivel.has_method("mostrar_screamer"):
			nivel.call_deferred("mostrar_screamer")
		else:
			get_tree().call_deferred("reload_current_scene")
