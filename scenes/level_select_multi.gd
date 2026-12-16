extends Control

## Rutas de las escenas de nivel. Un nivel solo se puede jugar si ya se
## completó el anterior (ver GameData.unlocked_level).
## CTRL + C desbloquea todos los niveles (modo debug, solo esta sesión).
const LEVEL_PATHS := {
	1: "res://scenes/Level1_Multi.tscn",
	2: "res://scenes/Level2_Multi.tscn",
	3: "res://scenes/Level3_Multi.tscn",
	4: "res://scenes/Level4_Multi.tscn",
	5: "res://scenes/Level5.tscn",
}

## El nivel 1 empieza con la cinemática.
const LEVEL1_INTRO := "res://scenes/cinematicMulti.tscn"

const MENU_NAV := preload("res://scripts/MenuNav.gd")

@onready var stars_label: Label = $StarsLabel
@onready var debug_label: Label = $DebugLabel
@onready var background: TextureRect = $Background
@onready var back_button: Button = $BackButton


func _ready() -> void:
	if GameData.two_players:
		background.texture = load(
			"res://assets/fondo/SeleccionMultijugador.png"
		)

	_refresh()
	_focus_first_available()


func _focus_first_available() -> void:
	for stage in LEVEL_PATHS.keys():
		var button: Button = get_node_or_null("Stage%d" % stage)
		if button != null and not button.disabled:
			button.grab_focus()
			return


func _refresh() -> void:
	for stage in LEVEL_PATHS.keys():
		var button: Button = get_node_or_null("Stage%d" % stage)
		if button == null:
			continue
		var unlocked: bool = GameData.is_level_unlocked(stage) and LEVEL_PATHS[stage] != ""
		button.disabled = not unlocked
		button.tooltip_text = "Fragmentos: %d" % GameData.get_level_stars(stage)

	stars_label.text = "Fragmentos: %d" % GameData.get_total_stars()
	debug_label.visible = GameData.debug_unlock_all
	_link_focus()


## Los niveles están repartidos sobre el fondo, así que se enlazan a mano:
## izquierda / derecha recorre 1→5 y arriba / abajo va a "Volver".
func _link_focus() -> void:
	var stages: Array = []
	for stage in LEVEL_PATHS.keys():
		var button: Button = get_node_or_null("Stage%d" % stage)
		if button != null:
			stages.append(button)
	MENU_NAV.link_level_select(stages, back_button)


func _unhandled_input(event: InputEvent) -> void:
	# Cancelar (Esc / botón B del control) vuelve al menú principal.
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()
		return
	if not (event is InputEventKey and event.pressed and not event.echo \
			and event.ctrl_pressed):
		return
	match event.keycode:
		KEY_C:
			# CTRL + C: todos los niveles + los 5 fragmentos.
			GameData.debug_unlock_all_with_fragments()
		KEY_B:
			# CTRL + B: todos los niveles, sin ningún fragmento.
			GameData.debug_unlock_all_without_fragments()
		_:
			return
	_refresh()
	get_viewport().set_input_as_handled()


func _on_stage_1_pressed() -> void:
	if GameData.is_level_unlocked(1):
		get_tree().change_scene_to_file(LEVEL1_INTRO)


func _on_stage_2_pressed() -> void:
	_go_to_level(2)


func _on_stage_3_pressed() -> void:
	_go_to_level(3)


func _on_stage_4_pressed() -> void:
	_go_to_level(4)


func _on_stage_5_pressed() -> void:
	_go_to_level(5)


func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _go_to_level(stage: int) -> void:
	if not GameData.is_level_unlocked(stage):
		return
	var path: String = LEVEL_PATHS.get(stage, "")
	if path == "":
		return
	get_tree().change_scene_to_file(path)
	
