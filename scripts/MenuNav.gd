extends RefCounted

## Ayudas para navegar los menús con teclado / control (flechas, D-pad, stick).
## Se usa con: const MENU_NAV := preload("res://scripts/MenuNav.gd")
##
## Por defecto Godot busca el vecino "más cercano" en pantalla, lo que se vuelve
## impredecible cuando los botones están repartidos libremente sobre un fondo
## (selección de niveles) o cuando hay botones ocultos detrás de un panel.


## Lista vertical: abajo desde el último vuelve al primero y arriba desde el
## primero va al último.
static func wrap_vertical(buttons: Array) -> void:
	var list: Array = _focusable(buttons)
	if list.size() < 2:
		return
	var first: Control = list[0]
	var last: Control = list[list.size() - 1]
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)


## Selección de niveles: los niveles habilitados forman una fila (izquierda /
## derecha, dando la vuelta) y arriba / abajo salta entre la fila y "Volver".
## Se puede llamar de nuevo si cambian los niveles desbloqueados.
static func link_level_select(stages: Array, back: Control) -> void:
	var row: Array = _focusable(stages)
	for i in row.size():
		var b: Control = row[i]
		if row.size() > 1:
			var prev: Control = row[(i - 1 + row.size()) % row.size()]
			var next: Control = row[(i + 1) % row.size()]
			b.focus_neighbor_left = b.get_path_to(prev)
			b.focus_neighbor_right = b.get_path_to(next)
		else:
			# Un solo nivel: no hay a dónde moverse (un vecino no puede ser él mismo).
			b.focus_neighbor_left = NodePath()
			b.focus_neighbor_right = NodePath()
		if back != null:
			b.focus_neighbor_top = b.get_path_to(back)
			b.focus_neighbor_bottom = b.get_path_to(back)
		# "Volver" regresa al último nivel que tenía el foco.
		if not b.has_meta("nav_connected"):
			b.set_meta("nav_connected", true)
			b.focus_entered.connect(_remember_stage.bind(b, back))

	if back != null and not row.is_empty():
		_set_back_target(back, row[0])


static func _remember_stage(stage: Control, back: Control) -> void:
	if back != null:
		_set_back_target(back, stage)


static func _set_back_target(back: Control, target: Control) -> void:
	var path: NodePath = back.get_path_to(target)
	back.focus_neighbor_top = path
	back.focus_neighbor_bottom = path
	back.focus_neighbor_left = path
	back.focus_neighbor_right = path


static func _focusable(controls: Array) -> Array:
	var out: Array = []
	for c in controls:
		if c is Control and c.focus_mode != Control.FOCUS_NONE \
				and not (c is BaseButton and c.disabled):
			out.append(c)
	return out
