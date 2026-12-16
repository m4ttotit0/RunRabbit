extends Control

const MENU_NAV := preload("res://scripts/MenuNav.gd")

@onready var mode_panel: Control = $ModePanel
@onready var control_panel: Control = $ControlPanel
@onready var load_panel: Control = $LoadPanel
@onready var play_button: Button = $LevelSelectButton
@onready var quit_button: Button = $QuitButton
@onready var load_yes_button: Button = $LoadPanel/CenterContainer/PanelContainer/VBoxContainer/LoadYesButton
@onready var one_player_button: Button = $ModePanel/CenterContainer/PanelContainer/VBoxContainer/OnePlayerButton
@onready var keyboard_button: Button = $ControlPanel/CenterContainer/PanelContainer/VBoxContainer/KeyboardButton
@onready var control_hint_label: Label = $ControlPanel/CenterContainer/PanelContainer/VBoxContainer/ControlHintLabel

# Botón para activar o desactivar los screamers
@onready var screamer_toggle: CheckButton = $ScreamerToggle

const HINT_NORMAL_COLOR := Color(0.85, 0.9, 1.0)
const HINT_WARNING_COLOR := Color(1.0, 0.55, 0.55)


func _ready() -> void:
	mode_panel.visible = false
	control_panel.visible = false

	# Configurar la opción de los screamers
	screamer_toggle.button_pressed = GameData.screamers_enabled
	_actualizar_texto_screamer()
	screamer_toggle.toggled.connect(_on_screamer_toggle_toggled)

	# Al abrir el juego se pregunta (una sola vez) si cargar la partida.
	load_panel.visible = not GameData.load_prompt_shown

	_sync_background_focus()
	_link_focus()

	if load_panel.visible:
		load_yes_button.grab_focus()
	else:
		play_button.grab_focus()

	Input.joy_connection_changed.connect(_on_joy_connection_changed)


## Enlaza el foco a mano para que las flechas / D-pad se muevan de forma
## predecible: Play ↔ Exit en fila, el interruptor de screamers arriba, y las
## listas de los paneles dan la vuelta (de la última opción a la primera).
func _link_focus() -> void:
	play_button.focus_neighbor_right = play_button.get_path_to(quit_button)
	play_button.focus_neighbor_left = play_button.get_path_to(quit_button)
	quit_button.focus_neighbor_left = quit_button.get_path_to(play_button)
	quit_button.focus_neighbor_right = quit_button.get_path_to(play_button)
	for b in [play_button, quit_button]:
		b.focus_neighbor_top = b.get_path_to(screamer_toggle)
		b.focus_neighbor_bottom = b.get_path_to(screamer_toggle)
	screamer_toggle.focus_neighbor_top = screamer_toggle.get_path_to(quit_button)
	screamer_toggle.focus_neighbor_bottom = screamer_toggle.get_path_to(quit_button)
	screamer_toggle.focus_neighbor_left = screamer_toggle.get_path_to(play_button)

	for panel in [mode_panel, control_panel, load_panel]:
		var buttons: Array = []
		for node in panel.find_children("*", "Button", true, false):
			buttons.append(node)
		MENU_NAV.wrap_vertical(buttons)


func _sync_background_focus() -> void:
	var panel_open := mode_panel.visible or control_panel.visible or load_panel.visible
	var mode := Control.FOCUS_NONE if panel_open else Control.FOCUS_ALL
	play_button.focus_mode = mode
	quit_button.focus_mode = mode
	# El interruptor de screamers también es del fondo: sin esto el foco se
	# "escapaba" hacia él desde los paneles.
	screamer_toggle.focus_mode = mode


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if control_panel.visible:
		_on_control_back_button_pressed()
	elif mode_panel.visible:
		_on_mode_back_button_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_load_yes_button_pressed() -> void:
	GameData.load_game()
	GameData.load_prompt_shown = true
	load_panel.visible = false
	_sync_background_focus()
	play_button.grab_focus()


func _on_load_no_button_pressed() -> void:
	GameData.delete_save_and_start_new()
	GameData.load_prompt_shown = true
	load_panel.visible = false
	_sync_background_focus()
	play_button.grab_focus()


func _on_level_select_button_pressed() -> void:
	mode_panel.visible = true
	_sync_background_focus()
	one_player_button.grab_focus()


func _on_one_player_button_pressed() -> void:
	_open_control_panel(false)


func _on_two_players_button_pressed() -> void:
	_open_control_panel(true)


func _on_mode_back_button_pressed() -> void:
	mode_panel.visible = false
	_sync_background_focus()
	play_button.grab_focus()


func _open_control_panel(two_players: bool) -> void:
	GameData.two_players = two_players
	mode_panel.visible = false
	control_panel.visible = true
	_sync_background_focus()
	_update_control_hint()
	keyboard_button.grab_focus()


func _on_keyboard_button_pressed() -> void:
	GameData.input_mode = GameData.InputMode.KEYBOARD
	_go_to_level_select()


func _on_gamepad_button_pressed() -> void:
	if Input.get_connected_joypads().is_empty():
		_update_control_hint()
		return
	GameData.input_mode = GameData.InputMode.GAMEPAD
	_go_to_level_select()


func _on_control_back_button_pressed() -> void:
	control_panel.visible = false
	mode_panel.visible = true
	one_player_button.grab_focus()


func _go_to_level_select() -> void:
	if GameData.two_players:
		get_tree().change_scene_to_file("res://scenes/LevelSelect_multi.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	if control_panel.visible:
		_update_control_hint()


func _update_control_hint() -> void:
	var pads := Input.get_connected_joypads()
	var warning := false
	var text := ""

	if pads.is_empty():
		text = "No se detectó ningún control. Conéctalo para usar \"Control de juego\"."
		warning = true
	elif not GameData.two_players:
		text = "Control detectado: %s" % Input.get_joy_name(pads[0])
	elif pads.size() == 1:
		text = "Jugador 1: control · Jugador 2: teclado (A, D, W)"
	else:
		text = "Jugador 1: control 1 · Jugador 2: control 2"

	control_hint_label.text = text
	control_hint_label.add_theme_color_override(
		"font_color", HINT_WARNING_COLOR if warning else HINT_NORMAL_COLOR
	)


func _on_quit_button_pressed() -> void:
	get_tree().quit()


# Actualizar el estado de los screamers
func _on_screamer_toggle_toggled(pressed: bool) -> void:
	GameData.screamers_enabled = pressed
	_actualizar_texto_screamer()


# Cambiar el texto del botón
func _actualizar_texto_screamer() -> void:
	if GameData.screamers_enabled:
		screamer_toggle.text = "Screamers: ACTIVADOS"
	else:
		screamer_toggle.text = "Screamers: DESACTIVADOS"
