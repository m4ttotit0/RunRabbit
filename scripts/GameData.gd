extends Node

## Autoload. Guarda el progreso del jugador (niveles desbloqueados y
## estrellas recolectadas) y lo lee/escribe en el archivo de guardado.
##
## Carpeta de guardado:
##   - Juego exportado: <carpeta del .exe>/saves/save.json
##     (si esa carpeta no se puede escribir, se usa user://saves/)
##   - Desde el editor: user://saves/save.json
##     (en Windows: %APPDATA%/Godot/app_userdata/Run Rabbit/saves)

const SAVE_DIR_NAME := "saves"
const SAVE_FILE_NAME := "save.json"
const SAVE_VERSION := 1

## Cantidad total de niveles del juego (para el modo debug y la selección).
const TOTAL_LEVELS := 5

## Id del fragmento de cada nivel (nombre del nodo de la estrella dentro de
## la escena del nivel, ver LevelBase._star_id). Lo usa el atajo CTRL + C.
const FRAGMENT_IDS := {
	1: "Star1",
	2: "Star",
	3: "Star",
	4: "Star",
	5: "Star",
}

## Modo de juego elegido: false = un jugador, true = dos jugadores.
var two_players: bool = false

# Permite activar o desactivar los screamers.
var screamers_enabled: bool = true

# Contadores de muertes independientes
var deaths_single: int = 0
var deaths_multi: int = 0

enum InputMode { KEYBOARD, GAMEPAD }
var input_mode: int = InputMode.KEYBOARD


func uses_gamepad() -> bool:
	return input_mode == InputMode.GAMEPAD


## Último nivel desbloqueado (el nivel 1 siempre está disponible).
var unlocked_level: int = 1

## Niveles completados (ids).
var completed_levels: Array[int] = []

## Estrellas recolectadas por nivel: level_id (int) -> Array[String] con
## el id de cada estrella (su ruta dentro de la escena del nivel).
var collected_stars: Dictionary = {}

## Modo debug (CTRL + C en la selección de niveles). Solo dura la sesión,
## no se guarda en el archivo.
var debug_unlock_all: bool = false

## Checkpoint activo (solo dura la sesión, no se guarda en el archivo).
## Cuando el jugador muere con un checkpoint tomado, el nivel se recarga
## por completo (todas las trampas vuelven a su estado inicial) y el jugador
## aparece en esta posición. checkpoint_level = 0 significa "sin checkpoint".
var checkpoint_level: int = 0
var checkpoint_position: Vector2 = Vector2.ZERO
## Estrellas tomadas antes de llegar al checkpoint (aún no guardadas).
var checkpoint_stars: Array[String] = []

## Para mostrar la pregunta "¿Desea cargar una partida guardada?" solo una
## vez al abrir el juego.
var load_prompt_shown: bool = false

var save_dir: String = ""
var save_path: String = ""
var last_error: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_save_folder()


func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton and event.pressed):
		return
	if OS.is_debug_build():
		print("[Control] dispositivo=%d (%s) boton=%d conocido=%s" % [
			event.device, Input.get_joy_name(event.device), event.button_index,
			Input.is_joy_known(event.device)])

	var accept: bool = event.button_index == JOY_BUTTON_A
	if not accept and not Input.is_joy_known(event.device):
		accept = event.button_index in [JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
	if not accept:
		return

	var focused := get_viewport().gui_get_focus_owner()
	if focused is BaseButton and focused.is_visible_in_tree() and not focused.disabled:
		get_viewport().set_input_as_handled()
		focused.pressed.emit()


# ---------------------------------------------------------------------------
# Carpeta / archivo de guardado
# ---------------------------------------------------------------------------

func _candidate_dirs() -> Array[String]:
	var candidates: Array[String] = []
	if not OS.has_feature("editor"):
		candidates.append(OS.get_executable_path().get_base_dir().path_join(SAVE_DIR_NAME))
	candidates.append("user://" + SAVE_DIR_NAME)
	return candidates


func _dir_usable(dir: String) -> bool:
	# Solo se crea si no existe: nunca se sobrescribe la carpeta.
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	return DirAccess.dir_exists_absolute(dir) and _is_writable(dir)


func _setup_save_folder(skip: String = "") -> void:
	var usable: Array[String] = []
	for dir in _candidate_dirs():
		if dir != skip and _dir_usable(dir):
			usable.append(dir)

	save_dir = ""
	for dir in usable:
		if FileAccess.file_exists(dir.path_join(SAVE_FILE_NAME)):
			save_dir = dir
			break
	if save_dir == "" and not usable.is_empty():
		save_dir = usable[0]

	if save_dir == "":
		save_path = ""
		push_error("[GameData] No hay ninguna carpeta donde guardar la partida.")
		return

	save_path = save_dir.path_join(SAVE_FILE_NAME)

	# Si todavía no hay archivo de guardado se crea uno vacío
	# (si ya existe NO se toca).
	if not FileAccess.file_exists(save_path):
		_write_to(save_path, JSON.stringify(_empty_data(), "\t"))

	print("[GameData] Archivo de guardado: ", ProjectSettings.globalize_path(save_path))


func _is_writable(dir: String) -> bool:
	var test_path := dir.path_join(".write_test")
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(test_path)
	return true


func has_save_file() -> bool:
	return save_path != "" and FileAccess.file_exists(save_path)


func _empty_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"unlocked_level": 1,
		"completed_levels": [],
		"stars": {},
		"deaths_single": 0,
		"deaths_multi": 0,
	}


func _to_data() -> Dictionary:
	var stars := {}
	for level_id in collected_stars.keys():
		stars[str(level_id)] = collected_stars[level_id].duplicate()
	return {
		"version": SAVE_VERSION,
		"unlocked_level": unlocked_level,
		"completed_levels": completed_levels.duplicate(),
		"stars": stars,
		"deaths_single": deaths_single,
		"deaths_multi": deaths_multi,
	}


func _write_to(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = error_string(FileAccess.get_open_error())
		return false
	f.store_string(text)
	f.flush()
	f.close()

	if DirAccess.rename_absolute(tmp, path) == OK:
		return true

	DirAccess.remove_absolute(tmp)
	f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		last_error = error_string(FileAccess.get_open_error())
		return false
	f.store_string(text)
	f.close()
	return true


func _write_file(data: Dictionary) -> bool:
	var text := JSON.stringify(data, "\t")
	last_error = ""

	if save_path != "" and _write_to(save_path, text):
		return true

	push_warning("No se pudo escribir el guardado (%s). Reintentando en otra carpeta." % last_error)
	var failed_dir := save_dir
	_setup_save_folder(failed_dir)
	if save_path != "" and _write_to(save_path, text):
		return true

	push_error("No se pudo escribir el guardado: %s" % last_error)
	return false


## Guarda el progreso actual (en memoria) en el archivo save.
func save_game() -> bool:
	return _write_file(_to_data())


func autosave() -> void:
	if debug_unlock_all:
		return
	save_game()


## Lee el archivo save y carga el progreso. Devuelve false si no existe o
## está dañado (en ese caso se empieza con progreso vacío).
func load_game() -> bool:
	reset_progress()
	if not has_save_file():
		_write_file(_empty_data())
		return false

	var text := FileAccess.get_file_as_string(save_path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Archivo de guardado inválido, se ignora.")
		return false

	unlocked_level = clampi(int(data.get("unlocked_level", 1)), 1, TOTAL_LEVELS)
	for id in data.get("completed_levels", []):
		completed_levels.append(int(id))
	var stars = data.get("stars", {})
	if typeof(stars) == TYPE_DICTIONARY:
		for key in stars.keys():
			var list: Array[String] = []
			for star_id in stars[key]:
				list.append(str(star_id))
			collected_stars[int(key)] = list
	deaths_single = maxi(int(data.get("deaths_single", 0)), 0)
	deaths_multi = maxi(int(data.get("deaths_multi", 0)), 0)
	return true


## "No, deseo borrar la partida anterior": borra el save y crea uno vacío.
func delete_save_and_start_new() -> void:
	if has_save_file():
		DirAccess.remove_absolute(save_path)
	reset_progress()
	_write_file(_empty_data())


func reset_progress() -> void:
	unlocked_level = 1
	completed_levels.clear()
	collected_stars.clear()
	deaths_single = 0
	deaths_multi = 0

# ---------------------------------------------------------------------------
# Progreso de niveles
# ---------------------------------------------------------------------------

func is_level_unlocked(level_id: int) -> bool:
	return debug_unlock_all or level_id <= unlocked_level


func is_level_completed(level_id: int) -> bool:
	return level_id in completed_levels


## Llamar al terminar un nivel: lo marca como completado y desbloquea el
## siguiente.
func complete_level(level_id: int) -> void:
	if not level_id in completed_levels:
		completed_levels.append(level_id)
	unlocked_level = clampi(maxi(unlocked_level, level_id + 1), 1, TOTAL_LEVELS)


# ---------------------------------------------------------------------------
# Estrellas
# ---------------------------------------------------------------------------

func is_star_collected(level_id: int, star_id: String) -> bool:
	return star_id in collected_stars.get(level_id, [])


func add_collected_stars(level_id: int, star_ids: Array) -> void:
	if star_ids.is_empty():
		return
	var list: Array[String] = []
	list.assign(collected_stars.get(level_id, []))
	for star_id in star_ids:
		if not star_id in list:
			list.append(str(star_id))
	collected_stars[level_id] = list


## Estrellas recolectadas en un nivel.
func get_level_stars(level_id: int) -> int:
	return collected_stars.get(level_id, []).size()


## Total de estrellas recolectadas en todo el juego.
func get_total_stars() -> int:
	var total := 0
	for level_id in collected_stars.keys():
		total += collected_stars[level_id].size()
	return total


## true si ya se recolectó el fragmento de cada uno de los niveles (1..5).
## Decide si el final del juego es el Good Ending o el Bad Ending.
func has_all_fragments() -> bool:
	for level_id in range(1, TOTAL_LEVELS + 1):
		if get_level_stars(level_id) <= 0:
			return false
	return true


## Atajos de la selección de niveles (solo esta sesión; no escriben el save
## hasta que el jugador use "Guardar" en la pausa).
## CTRL + C: desbloquea todos los niveles y entrega los 5 fragmentos.
func debug_unlock_all_with_fragments() -> void:
	debug_unlock_all = true
	collected_stars.clear()
	for level_id in FRAGMENT_IDS.keys():
		var list: Array[String] = [FRAGMENT_IDS[level_id]]
		collected_stars[level_id] = list


## CTRL + B: desbloquea todos los niveles y elimina todos los fragmentos.
func debug_unlock_all_without_fragments() -> void:
	debug_unlock_all = true
	collected_stars.clear()


# ---------------------------------------------------------------------------
# Checkpoints
# ---------------------------------------------------------------------------

func set_checkpoint(level_id: int, pos: Vector2, stars: Array) -> void:
	checkpoint_level = level_id
	checkpoint_position = pos
	checkpoint_stars.assign(stars)


func has_checkpoint(level_id: int) -> bool:
	return checkpoint_level == level_id


func clear_checkpoint() -> void:
	checkpoint_level = 0
	checkpoint_position = Vector2.ZERO
	checkpoint_stars.clear()
