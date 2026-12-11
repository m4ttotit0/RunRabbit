extends Control

# Arrastra tus imágenes aquí desde el panel FileSystem en el Inspector
@export var imagenes_cinematica: Array[Texture2D] = []
# Escribe aquí los subtítulos solo para el modo monojugador (en el mismo orden)
@export_multiline var subtitulos_monojugador: Array[String] = []

@onready var texture_rect: TextureRect = $TextureRect
@onready var label: Label = $Label
@onready var subtitulo_label: Label = $Subtitulos

var indice_actual: int = 0

func _ready() -> void:
	if GameData.uses_gamepad():
		label.text = "Presiona cualquier botón para continuar"
	
	# Oculta el subtítulo si estamos en multijugador
	subtitulo_label.visible = not GameData.two_players
	
	if imagenes_cinematica.size() > 0:
		actualizar_escena()
	else:
		print("¡No hay imágenes asignadas a la cinemática!")

func _input(event: InputEvent) -> void:
	# Avanza al hacer clic izquierdo o presionar la barra espaciadora / Enter
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventJoypadButton and event.pressed):
		siguiente_imagen()

func actualizar_escena() -> void:
	texture_rect.texture = imagenes_cinematica[indice_actual]
	if not GameData.two_players and indice_actual < subtitulos_monojugador.size():
		subtitulo_label.text = subtitulos_monojugador[indice_actual]
	else:
		subtitulo_label.text = ""

func siguiente_imagen() -> void:
	indice_actual += 1
	
	if indice_actual < imagenes_cinematica.size():
		# Cambia a la siguiente imagen
		actualizar_escena()
	else:
		# Cuando se acaben las imágenes, pasa al juego principal
		if GameData.two_players:
			get_tree().change_scene_to_file("res://scenes/Level1_Multi.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/Level1.tscn")
