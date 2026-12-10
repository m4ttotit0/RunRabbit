extends RefCounted


const STICK_DEADZONE := 0.5
const JUMP_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]

var player_id: int = 1
var _jump_was_down: bool = false


func _init(id: int = 1) -> void:
	player_id = id


func pad_device() -> int:
	var pads := Input.get_connected_joypads()
	var index := player_id - 1
	if index >= 0 and index < pads.size():
		return pads[index]
	return -1


func uses_pad() -> bool:
	return GameData.uses_gamepad() and pad_device() != -1


func direction() -> float:
	var device := pad_device()
	if GameData.uses_gamepad() and device != -1:
		var dpad := float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) \
				- float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT))
		if dpad != 0.0:
			return dpad
		var stick := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		if absf(stick) >= STICK_DEADZONE:
			return signf(stick)
		return 0.0

	var left := "p2_left" if player_id == 2 else "left"
	var right := "p2_right" if player_id == 2 else "right"
	return float(Input.is_action_pressed(right)) - float(Input.is_action_pressed(left))


func jump_just_pressed() -> bool:
	var device := pad_device()
	if GameData.uses_gamepad() and device != -1:
		var down := false
		for button in JUMP_BUTTONS:
			if Input.is_joy_button_pressed(device, button):
				down = true
		var just := down and not _jump_was_down
		_jump_was_down = down
		return just

	_jump_was_down = false
	var jump := "p2_jump" if player_id == 2 else "jump"
	return Input.is_action_just_pressed(jump)
