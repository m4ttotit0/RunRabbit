extends Node2D

@export var retraso_segundos: float = 2.0

@onready var bloque: Node2D = $bloque
@onready var colision_bloque: CollisionShape2D = $bloque/CollisionShape2D
@onready var anim_player: AnimationPlayer = $bloque/AnimationPlayer
@onready var sensor_pisar: Area2D = $SensorPisar

var activado: bool = false

func _ready() -> void:
	if bloque:
		bloque.visible = false
	if colision_bloque:
		colision_bloque.set_deferred("disabled", true)
	
	if anim_player and anim_player.has_animation("animacionSubida"):
		# Coloca el bloque en el frame 0 (abajo) desde el inicio sin reproducir
		anim_player.play("animacionSubida")
		anim_player.seek(0.0, true)
		anim_player.stop()
	
	if sensor_pisar and not sensor_pisar.body_entered.is_connected(_on_sensor_pisar_body_entered):
		sensor_pisar.body_entered.connect(_on_sensor_pisar_body_entered)

func _on_sensor_pisar_body_entered(body: Node2D) -> void:
	if activado:
		return

	if body.name == "Player" or body.name == "Player2" or body.is_in_group("jugador"):
		activado = true
		
		await get_tree().create_timer(retraso_segundos).timeout
		
		if anim_player and anim_player.has_animation("animacionSubida"):
			anim_player.play("animacionSubida")
			# Espera 1 frame de física para que el bloque ya esté en su posición inicial
			await get_tree().physics_frame
		
		if bloque:
			bloque.visible = true
		if colision_bloque:
			colision_bloque.set_deferred("disabled", false)
