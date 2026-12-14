extends CanvasLayer

## Pantalla final del juego (Good / Bad ending). Solo muestra la imagen del
## final obtenido, sin botones de reintentar ni de menú. Pasado un instante,
## cualquier tecla, clic o botón del control vuelve al menú principal.

const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
## Segundos antes de aceptar una tecla (evita cerrarla sin querer al llegar).
const INPUT_DELAY := 1.5

var _can_exit := false


## Crea la pantalla ya configurada con la imagen del final.
static func create(texture: Texture2D) -> CanvasLayer:
	var screen := CanvasLayer.new()
	screen.set_script(load("res://scripts/EndingScreen.gd"))
	screen.layer = 100
	screen.process_mode = Node.PROCESS_MODE_ALWAYS

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(black)

	if texture != null:
		var image := TextureRect.new()
		image.texture = texture
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		screen.add_child(image)
	return screen


func _ready() -> void:
	await get_tree().create_timer(INPUT_DELAY, true).timeout
	_can_exit = true


func _input(event: InputEvent) -> void:
	if not _can_exit:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventJoypadButton and event.pressed)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	_can_exit = false
	GameData.clear_checkpoint()
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
