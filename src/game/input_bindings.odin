package game

import "../input"
import rl "vendor:raylib"

game_key_down :: proc(g: ^Game, key: rl.KeyboardKey) -> bool {
	return input.key_down(key)
}

game_key_pressed :: proc(g: ^Game, key: rl.KeyboardKey) -> bool {
	return input.key_pressed(key)
}

game_serve_fish_pressed :: proc(g: ^Game, fish_was_down: bool, fish_down: bool) -> bool {
	key := g.user_settings.key_fish
	if g.user_settings.gamepad_enabled &&
	   rl.IsGamepadButtonPressed(0, .LEFT_FACE_UP) {
		return true
	}
	return game_key_pressed(g, key) || (fish_down && !fish_was_down)
}

game_serve_bread_pressed :: proc(g: ^Game, bread_was_down: bool, bread_down: bool) -> bool {
	key := g.user_settings.key_bread
	if g.user_settings.gamepad_enabled &&
	   rl.IsGamepadButtonPressed(0, .LEFT_FACE_DOWN) {
		return true
	}
	return game_key_pressed(g, key) || (bread_down && !bread_was_down)
}

game_interact_pressed :: proc(g: ^Game, e_was_down: bool, e_down: bool) -> bool {
	key := g.user_settings.key_interact
	if g.user_settings.gamepad_enabled &&
	   (rl.IsGamepadButtonPressed(0, .RIGHT_FACE_DOWN) ||
		   rl.IsGamepadButtonPressed(0, .RIGHT_FACE_LEFT)) {
		return true
	}
	return game_key_pressed(g, key) || (e_down && !e_was_down)
}