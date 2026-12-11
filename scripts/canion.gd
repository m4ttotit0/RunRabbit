extends StaticBody2D

@export var bala_scene: PackedScene = preload("res://scenes/bala_canon.tscn")

@export var disparar_a_la_derecha: bool = false

@onready var timer: Timer = find_child("Timer", false, false)
@onready var punto_de_disparo: Marker2D = $PuntoDisparo
@onready var zona_proximidad: Area2D = find_child("ZonaProximidad", false, false)

var disparado: bool = false

func _ready() -> void:
	if timer:
		if not timer.timeout.is_connected(_on_timer_timeout):
			timer.timeout.connect(_on_timer_timeout)
		timer.start()
	
	if zona_proximidad:
		zona_proximidad.body_entered.connect(_on_zona_proximidad_body_entered)

func _on_timer_timeout() -> void:
	disparar()

func _on_zona_proximidad_body_entered(body: Node2D) -> void:
	if (body.name == "Player" or body.name == "Player2" or body.is_in_group("jugador")) and not disparado:
		disparado = true
		await get_tree().create_timer(0.08).timeout
		disparar()

func disparar() -> void:
	if bala_scene and punto_de_disparo:
		var bala = bala_scene.instantiate()
		
		get_tree().current_scene.add_child(bala)
		bala.global_position = punto_de_disparo.global_position
		bala.global_rotation = global_rotation
		
		var dir: float = 1.0 if disparar_a_la_derecha else -1.0
		
		# Buscamos el nodo que tiene el script bala_canon.gd
		var nodo_bala = bala if "direccion" in bala else null
		if nodo_bala == null:
			for hijo in bala.find_children("*", "", true, false):
				if "direccion" in hijo:
					nodo_bala = hijo
					break
		
		if nodo_bala:
			nodo_bala.direccion = dir
			nodo_bala.global_rotation = global_rotation
		
		# Volteamos solo el sprite visual cuando dispara a la derecha
		if disparar_a_la_derecha:
			var sprite = bala.find_child("Sprite2D", true, false)
			if sprite:
				sprite.flip_h = true
