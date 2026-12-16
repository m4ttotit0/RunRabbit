extends CanvasLayer

## Pantalla final del juego (Good / Bad ending). Primero aparece el nombre del
## final sobre fondo negro ("Good Ending" / "Bad Ending"), luego el texto se
## desvanece y la ilustración aparece lentamente. No tiene botones: ya con la
## ilustración visible, cualquier tecla, clic o botón del control vuelve al menú
## principal.

const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
## Segundos que tarda en aparecer el nombre del final.
const TITLE_FADE_IN := 1.2
## Segundos que se queda el nombre del final en pantalla.
const TITLE_HOLD := 1.8
## Segundos que tarda en desaparecer el nombre del final.
const TITLE_FADE_OUT := 1.0
## Segundos que tarda en aparecer la ilustración.
const IMAGE_FADE_IN := 3.5
## Segundos, una vez visible la ilustración, antes de aceptar una tecla
## (evita cerrarla sin querer).
const INPUT_DELAY := 1.0

var _can_exit := false
var _title: Label = null
var _image: TextureRect = null


## Crea la pantalla ya configurada con el nombre del final, su ilustración y
## la música que suena mientras está abierta.
static func create(texture: Texture2D, title_text: String = "", music_stream: AudioStream = null) -> CanvasLayer:
	var screen := CanvasLayer.new()
	screen.set_script(load("res://scripts/EndingScreen.gd"))
	screen.layer = 100
	screen.process_mode = Node.PROCESS_MODE_ALWAYS

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(black)

	if texture != null:
		var image := TextureRect.new()
		image.name = "Image"
		image.texture = texture
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.modulate.a = 0.0
		screen.add_child(image)

	var title := Label.new()
	title.name = "Title"
	title.text = title_text
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.modulate.a = 0.0
	screen.add_child(title)

	if music_stream != null:
		# Se llama "EndingMusic" (no "Music") para que el autoload MusicLoop no
		# la toque; el loop se activa aquí.
		if "loop" in music_stream:
			music_stream.loop = true
		var music := AudioStreamPlayer.new()
		music.name = "EndingMusic"
		music.stream = music_stream
		music.volume_db = -40.0
		screen.add_child(music)
	return screen


func _ready() -> void:
	_title = get_node_or_null("Title") as Label
	_image = get_node_or_null("Image") as TextureRect
	var music := get_node_or_null("EndingMusic") as AudioStreamPlayer
	if music != null:
		music.play()
		# La música entra suavemente junto con el nombre del final.
		var fade := create_tween()
		fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_property(music, "volume_db", 0.0, TITLE_FADE_IN)
	_play_sequence()


func _play_sequence() -> void:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	# 1) El nombre del final aparece, se mantiene y se desvanece.
	if _title != null and _title.text != "":
		tween.tween_property(_title, "modulate:a", 1.0, TITLE_FADE_IN)
		tween.tween_interval(TITLE_HOLD)
		tween.tween_property(_title, "modulate:a", 0.0, TITLE_FADE_OUT)

	# 2) La ilustración aparece lentamente.
	if _image != null:
		tween.tween_property(_image, "modulate:a", 1.0, IMAGE_FADE_IN) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween.tween_interval(INPUT_DELAY)
	tween.tween_callback(func() -> void: _can_exit = true)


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
