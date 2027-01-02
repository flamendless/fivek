package input

import rl "vendor:raylib"

Movement_Bindings :: struct {
	left:  rl.KeyboardKey,
	right: rl.KeyboardKey,
}

movement_bindings: Movement_Bindings = {.A, .D}

bind_movement_keys :: proc(left, right: rl.KeyboardKey) {
	movement_bindings.left = left
	movement_bindings.right = right
}

movement_axis :: proc() -> f32 {
	left :=
		key_down(movement_bindings.left) ||
		key_down(.LEFT)
	right :=
		key_down(movement_bindings.right) ||
		key_down(.RIGHT)
	if rl.IsGamepadButtonDown(0, .LEFT_FACE_LEFT) {
		left = true
	}
	if rl.IsGamepadButtonDown(0, .LEFT_FACE_RIGHT) {
		right = true
	}
	if left == right {
		return 0
	}
	if left {
		return -1
	}
	return 1
}