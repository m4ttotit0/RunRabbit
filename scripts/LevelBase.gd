class_name LevelBase
extends Node2D

## Lógica común de todos los niveles: meta, muerte/screamer, estrellas,
## menú de pausa, música en loop y modo dos jugadores.
##
## Cada nivel tiene su propio script que hace `extends LevelBase` y solo
## define su número de nivel en `_init()`, por ejemplo:
##
##     extends LevelBase
##     func _init() -> void:
##         level_id = 3
##
## Nodos que busca en la escena (si alguno no existe simplemente se ignora):
##   EndPoint (Area2D), Player, Player/Camera2D, Music,
##   UI/WinPanel, UI/WinPanel/.../WinLabel, UI/Screamer, UI/StarLabel
## Las estrellas son instancias de Star.tscn (grupo "stars").

const PLAYER2_OFFSET := Vector2(60, 0)
const PAUSE_MENU_SCENE := preload("res://scenes/PauseMenu.tscn")
const ENEMIGO_SCENE := preload("res://enemigo.tscn")
const ENEMIGO_SCALE := Vector2(0.075, 0.075)
const LEVEL_SELECT_SCENE := "res://scenes/LevelSelect.tscn"
const LEVEL_SELECT_MULTI_SCENE := "res://scenes/LevelSelect_multi.tscn"
## Apariencia del jugador 2 (gato negro). Por ahora es un solo sprite sin
## animaciones: se usa la misma imagen para "idle", "running" y "jumping".
const PLAYER2_TEXTURE := preload("res://assets/characters/8a6-11f1-9440-3ff576f3e298 (1).png")

## Número del nivel (1..5). Se define en el script de cada nivel.
var level_id: int = 1
## Si es true, en modo dos jugadores se crea el jugador 2 automáticamente.
var supports_two_players: bool = false 
##Si el jugador completa el nivel, suena la musica de victoria.
var sonido_victoria: AudioStreamPlayer
const HAPPY_WHEELS_AUDIO = preload("res://assets/sounds/happy_wheels.mp3")
## Si el jugador muere por cualquiera de las trampas o rami, suena el sonido de screamer.
var sonido_screamer: AudioStreamPlayer
const SCREAMER_AUDIO = preload("res://assets/sounds/screamer_sound.mp3")
## Sonido al recoger un fragmento del cubo (el coleccionable rojo).
var sonido_cubo: AudioStreamPlayer
const CUBO_AUDIO = preload("res://assets/sounds/cubo_efecto.wav")
## Finales del juego (se muestran al terminar el último nivel).
const ENDING_SCREEN := preload("res://scripts/EndingScreen.gd")
const GOOD_ENDING_MONO_IMAGE := "res://assets/endings/GoodEndingMonoJugador.png"
const GOOD_ENDING_MULTI_IMAGE := "res://assets/endings/GoodEndingMultiJugador.png"
const BAD_ENDING_IMAGE := "res://assets/endings/bad_ending_mono.jpg"
const BAD_ENDING_MULTI_IMAGE := "res://assets/endings/bad_ending_multi.webp"
## Música de los finales (bueno / malo).
const GOOD_ENDING_MUSIC := preload("res://assets/sounds/ending_good.mp3")
const BAD_ENDING_MUSIC := preload("res://assets/sounds/ending_bad.mp3")
var ending_shown: bool = false
## Texto que aparece al llegar a la meta.
var win_text: String = "¡Final del nivel!"
## Si es true, aparece el "enemigo" que persigue al jugador copiando su
## recorrido (ver enemigo.gd). Si la escena ya tiene uno, se usa ese.
var usar_enemigo: bool = true

@onready var end_point: Area2D = get_node_or_null("EndPoint")
@onready var win_panel: Control = get_node_or_null("UI/WinPanel")
@onready var win_label: Label = get_node_or_null("UI/WinPanel/CenterContainer/PanelContainer/VBoxContainer/WinLabel")
## Se buscan en _ready() con _find_players(): pueden estar en la raíz o dentro
## de un nodo agrupador (por ejemplo "Players" en los niveles multijugador).
var player1: CharacterBody2D = null
var camera: Camera2D = null
@onready var screamer: TextureRect = get_node_or_null("UI/Screamer")
var screamer_background: ColorRect = null
# Imágenes disponibles para los screamers
const SCREAMER_TEXTURES = [
	preload("res://scenes/1Formato16_9.png"),
	preload("res://assets/extras/ataques/screamer2.png"),
	preload("res://assets/extras/ataques/screamer3.png")]
	
@onready var star_label: Label = get_node_or_null("UI/StarLabel")
@onready var music: Node = get_node_or_null("Music")

var player2: CharacterBody2D = null
var enemigo: Node2D = null
var jugador_muerto: bool = false
var pause_menu: CanvasLayer = null
# Etiqueta que muestra las muertes
var death_label: Label = null

## Estrellas tomadas en este intento que aún no se guardan en GameData.
## Se confirman al terminar el nivel o al usar "Guardar" en la pausa.
var pending_stars: Array[String] = []

func _ready() -> void:
	_find_players()
	_setup_death_counter()
	sonido_victoria = AudioStreamPlayer.new()
	sonido_victoria.stream = HAPPY_WHEELS_AUDIO
	sonido_victoria.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sonido_victoria)
	
	sonido_screamer = AudioStreamPlayer.new()
	sonido_screamer.stream = SCREAMER_AUDIO
	sonido_screamer.process_mode =Node.PROCESS_MODE_ALWAYS
	add_child(sonido_screamer)

	sonido_cubo = AudioStreamPlayer.new()
	sonido_cubo.stream = CUBO_AUDIO
	sonido_cubo.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sonido_cubo)
	if win_panel:
		win_panel.visible = false
		# Para que los botones funcionen con el juego en pausa.
		win_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	if screamer:
		screamer.hide()

		# Crear fondo negro para el screamer 3
		screamer_background = ColorRect.new()
		screamer_background.color = Color.BLACK
		screamer_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screamer_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		var parent = screamer.get_parent()
		parent.add_child(screamer_background)
		parent.move_child(screamer_background, screamer.get_index())

		screamer_background.hide()
	
	if end_point:
		end_point.body_entered.connect(_on_end_point_body_entered)

	_setup_music()
	_restore_checkpoint()
	_setup_stars()

	pause_menu = PAUSE_MENU_SCENE.instantiate()
	add_child(pause_menu)

	if supports_two_players and GameData.two_players and player1 and player2 == null:
		_spawn_player2()

	if player2 != null:
		_setup_shared_camera()

	# Al final: el enemigo guarda la posición donde (re)apareció el jugador.
	# En multijugador (hay Player2) no hay enemigo.
	if player2 != null:
		_remove_enemigos()
	elif usar_enemigo:
		_setup_enemigo()


func _setup_death_counter() -> void:
	var ui = get_node_or_null("UI") as CanvasLayer

	if ui == null:
		return

	death_label = Label.new()

	var muertes = GameData.deaths_multi if GameData.two_players else GameData.deaths_single

	death_label.text = "Muertes: %d" % muertes

	# Posición: esquina superior derecha
	death_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	death_label.offset_left = -210
	death_label.offset_top = 15
	death_label.offset_right = -20
	death_label.offset_bottom = 55

	# Apariencia
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	death_label.add_theme_font_size_override("font_size", 24)
	death_label.add_theme_color_override("font_color", Color.WHITE)
	death_label.add_theme_color_override("font_outline_color", Color.BLACK)
	death_label.add_theme_constant_override("outline_size", 5)

	death_label.z_index = 20

	ui.add_child(death_label)


func _update_death_counter() -> void:
	if death_label:
		var muertes = GameData.deaths_multi if GameData.two_players else GameData.deaths_single
		death_label.text = "Muertes: %d" % muertes


func _find_players() -> void:
	player1 = _find_player_node("Player")
	player2 = _find_player_node("Player2")
	if player1:
		camera = player1.get_node_or_null("Camera2D")


func _find_player_node(node_name: String) -> CharacterBody2D:
	var n := get_node_or_null(node_name)
	if n == null:
		n = find_child(node_name, true, false)
	return n as CharacterBody2D


## Multijugador: una sola cámara (la del jugador 1, con el mismo zoom y
## límites que en un jugador) centrada entre los dos. La Camera2D que trae
## Player2.tscn se elimina para que no le quite el lugar de cámara activa.
func _setup_shared_camera() -> void:
	var cam2 := player2.get_node_or_null("Camera2D") as Camera2D
	if cam2 and cam2 != camera:
		cam2.enabled = false
		cam2.queue_free()
	if camera == null:
		return
	camera.top_level = true
	camera.enabled = true
	camera.make_current()
	camera.global_position = _players_center()
	camera.reset_smoothing()


func _remove_enemigos() -> void:
	for e in get_tree().get_nodes_in_group("enemigo_perseguidor"):
		if is_ancestor_of(e):
			e.queue_free()
	enemigo = null


func _process(_delta: float) -> void:
	if player2 != null and camera:
		camera.global_position = _players_center()


## CTRL + P: lleva al jugador (o a los dos) al final del nivel.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo \
			and event.ctrl_pressed and event.keycode == KEY_P):
		return
	get_viewport().set_input_as_handled()
	_go_to_end_of_level()


func _go_to_end_of_level() -> void:
	if end_point == null or jugador_muerto or ending_shown \
			or (win_panel and win_panel.visible):
		return
	var target: Vector2 = end_point.global_position
	for p in [player1, player2]:
		if is_instance_valid(p):
			p.global_position = target
			p.velocity = Vector2.ZERO
	if camera:
		camera.reset_smoothing()
	# La meta se activa sola al tocarla; si algo lo impide, se fuerza.
	await get_tree().create_timer(0.3).timeout
	_win()


# ---------------------------------------------------------------------------
# Música: suena en loop hasta el final del nivel
# ---------------------------------------------------------------------------

func _setup_music() -> void:
	if music == null or not ("stream" in music) or music.stream == null:
		return
	var stream: AudioStream = music.stream
	if "loop" in stream:
		stream.loop = true
	# El autoload MusicLoop se encarga de reiniciarla si termina (ej. WAV).
	if not music.playing:
		music.play()


# ---------------------------------------------------------------------------
# Estrellas
# ---------------------------------------------------------------------------

func _setup_stars() -> void:
	for star in get_tree().get_nodes_in_group("stars"):
		if not is_ancestor_of(star):
			continue
		var star_id := _star_id(star)
		if GameData.is_star_collected(level_id, star_id) or star_id in pending_stars:
			# Ya se tomó en una partida anterior (o antes del checkpoint):
			# no vuelve a aparecer.
			star.queue_free()
		elif star.has_signal("collected"):
			star.collected.connect(_on_star_collected.bind(star_id))
	_update_star_label()


func _star_id(star: Node) -> String:
	return str(get_path_to(star))


func _on_star_collected(star_id: String) -> void:
	if sonido_cubo:
		sonido_cubo.play()
	if not star_id in pending_stars:
		pending_stars.append(star_id)
	_update_star_label()


func _commit_pending_stars() -> void:
	GameData.add_collected_stars(level_id, pending_stars)
	pending_stars.clear()


func _update_star_label() -> void:
	if star_label:
		var level_stars := GameData.get_level_stars(level_id) + pending_stars.size()
		star_label.text = "Fragmentos: %d" % level_stars


# ---------------------------------------------------------------------------
# Checkpoints
# ---------------------------------------------------------------------------
# Morir con un checkpoint tomado es una derrota normal: la escena se recarga
# entera (todas las trampas, anclas, cañones, etc. vuelven a su estado
# inicial) y solo la posición del jugador sale del checkpoint, que se guarda
# en GameData para sobrevivir a la recarga.

## Lo llama checkpoint.gd al tocar una bandera.
func actualizar_checkpoint(nueva_pos: Vector2) -> void:
	GameData.set_checkpoint(level_id, nueva_pos, pending_stars)


func _restore_checkpoint() -> void:
	if not GameData.has_checkpoint(level_id):
		# Entrada nueva al nivel (o checkpoint de otro nivel): se descarta.
		GameData.clear_checkpoint()
		return

	var pos := GameData.checkpoint_position
	if player1:
		player1.global_position = pos
		player1.velocity = Vector2.ZERO
	if player2:
		player2.global_position = pos + PLAYER2_OFFSET
		player2.velocity = Vector2.ZERO
	if camera:
		camera.reset_smoothing()

	# Estrellas que se tomaron antes del checkpoint siguen tomadas.
	for star_id in GameData.checkpoint_stars:
		if not star_id in pending_stars:
			pending_stars.append(star_id)

	# La bandera ya tomada se muestra activada y no vuelve a avisar.
	for cp in get_tree().get_nodes_in_group("checkpoints"):
		if is_ancestor_of(cp) and cp.global_position.distance_to(pos) < 1.0 \
				and cp.has_method("marcar_activado"):
			cp.marcar_activado()

# ---------------------------------------------------------------------------
# Enemigo perseguidor
# ---------------------------------------------------------------------------

func _setup_enemigo() -> void:
	for e in get_tree().get_nodes_in_group("enemigo_perseguidor"):
		if is_ancestor_of(e):
			enemigo = e
			return
	enemigo = ENEMIGO_SCENE.instantiate()
	enemigo.name = "Enemigo"
	enemigo.scale = ENEMIGO_SCALE
	add_child(enemigo)


# ---------------------------------------------------------------------------
# Pausa / guardado (lo llama PauseMenu)
# ---------------------------------------------------------------------------

func can_pause() -> bool:
	return not jugador_muerto and not (win_panel and win_panel.visible)


## Botón "Guardar" del menú de pausa.
func save_progress() -> bool:
	_commit_pending_stars()
	_update_star_label()
	return GameData.save_game()


# ---------------------------------------------------------------------------
# Jugador 2
# ---------------------------------------------------------------------------

func _spawn_player2() -> void:
	player2 = player1.duplicate()
	player2.name = "Player2"
	player2.player_id = 2
	player2.position = player1.position + PLAYER2_OFFSET

	var cam2: Node = player2.get_node_or_null("Camera2D")
	if cam2:
		player2.remove_child(cam2)
		cam2.free()

	_apply_player2_skin()

	add_child(player2)

	if camera:
		camera.top_level = true
		camera.global_position = _players_center()
		camera.reset_smoothing()


func _apply_player2_skin() -> void:
	var sprite: AnimatedSprite2D = player2.get_node_or_null("AnimatedSprite2D")
	if sprite == null:
		return
	var frames := SpriteFrames.new()
	for anim in ["idle", "running", "jumping"]:
		if not frames.has_animation(anim):
			frames.add_animation(anim)
		frames.add_frame(anim, PLAYER2_TEXTURE)
	sprite.sprite_frames = frames
	sprite.play("idle")


func _players_center() -> Vector2:
	return (player1.global_position + player2.global_position) / 2.0


# ---------------------------------------------------------------------------
# Meta / reintentar / menú
# ---------------------------------------------------------------------------

func _on_end_point_body_entered(body: Node) -> void:
	if jugador_muerto:
		return
	if not (body.name == "Player" or body.is_in_group("jugador") or body.is_in_group("player")):
		return
	_win()


func _win() -> void:
	if jugador_muerto or ending_shown or (win_panel and win_panel.visible):
		return

	_commit_pending_stars()
	GameData.clear_checkpoint()
	GameData.complete_level(level_id)
	GameData.autosave()
	_update_star_label()

	# Activa el sonido de Happy Wheels
	if sonido_victoria:
		sonido_victoria.play()

	# Último nivel: en vez del panel de reintentar/menú se muestra el final.
	if level_id == GameData.TOTAL_LEVELS:
		_show_ending()
		return

	if win_panel:
		if win_label:
			win_label.text = win_text
		win_panel.visible = true
		get_tree().paused = true
		var retry := win_panel.get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/HBoxContainer/RetryButton") as Button
		if retry:
			retry.grab_focus()
	else:
		get_tree().change_scene_to_file(_level_select_path())


## Final del juego (se llama al terminar el nivel 5). Con los 5 fragmentos
## se muestra el Good Ending del modo actual; si no, el Bad Ending (artwork).
func _show_ending() -> void:
	ending_shown = true
	var multiplayer_mode: bool = GameData.two_players or player2 != null
	var path: String = BAD_ENDING_MULTI_IMAGE if multiplayer_mode else BAD_ENDING_IMAGE
	var ending_name := "Bad Ending"
	var ending_music: AudioStream = BAD_ENDING_MUSIC
	if GameData.has_all_fragments():
		path = GOOD_ENDING_MULTI_IMAGE if multiplayer_mode else GOOD_ENDING_MONO_IMAGE
		ending_name = "Good Ending"
		ending_music = GOOD_ENDING_MUSIC
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("No se pudo cargar la imagen del final: %s" % path)
	# Primero aparece el nombre del final y luego la ilustración, poco a poco.
	# Se silencia la música del nivel y el sonido de victoria: el final trae la suya.
	if music is AudioStreamPlayer:
		music.stop()
	if sonido_victoria:
		sonido_victoria.stop()
	add_child(ENDING_SCREEN.create(texture, ending_name, ending_music))
	get_tree().paused = true


## Menú de selección que corresponde al modo actual (1 o 2 jugadores).
func _level_select_path() -> String:
	return LEVEL_SELECT_MULTI_SCENE if GameData.two_players else LEVEL_SELECT_SCENE


func _on_retry_button_pressed() -> void:
	GameData.clear_checkpoint()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	GameData.clear_checkpoint()
	get_tree().paused = false
	get_tree().change_scene_to_file(_level_select_path())


# ---------------------------------------------------------------------------
# Muerte
# ---------------------------------------------------------------------------


## Probabilidad de que salga un screamer al morir por caída o trampas.
const SCREAMER_CHANCE := 0.3

## `por_enemigo` = true cuando lo mata el "enemigo": siempre sale el screamer
## "1Formato16_9" (índice 0), sin azar ni elección aleatoria de imagen.
## (Sigue respetando el interruptor "Screamers" del menú principal.)
func mostrar_screamer(por_enemigo: bool = false) -> void:
	if jugador_muerto or (win_panel and win_panel.visible):
		return

	jugador_muerto = true
	if GameData.two_players:
		GameData.deaths_multi += 1
	else:
		GameData.deaths_single += 1

	_update_death_counter()

	for p in [player1, player2]:
		if is_instance_valid(p):
			p.velocity = Vector2.ZERO
			p.set_physics_process(false)
			p.set_process_input(false)

	if GameData.screamers_enabled and screamer and (por_enemigo or randf() < SCREAMER_CHANCE):
		# El enemigo siempre usa 1Formato16_9; las demás muertes eligen al azar.
		var indice := 0 if por_enemigo else randi_range(0, SCREAMER_TEXTURES.size() - 1)

		screamer.texture = SCREAMER_TEXTURES[indice]
		screamer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screamer.modulate = Color.WHITE

		if indice == 2:
			# Screamer 3: araña completa con fondo negro
			screamer_background.show()
			screamer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

		elif indice == 1:
			# Screamer 2: ocupar toda la pantalla sin cortar esquinas
			screamer_background.hide()
			screamer.stretch_mode = TextureRect.STRETCH_SCALE

		else:
			# Screamer 1: mantener configuración original
			screamer_background.hide()
			screamer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

		screamer.show()

		if sonido_screamer:
			sonido_screamer.play(0.3)

		await get_tree().create_timer(1.5).timeout

	# Recargar el nivel
	get_tree().call_deferred("reload_current_scene")
