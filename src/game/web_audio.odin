#+build js
package game

import rl "vendor:raylib"

foreign import "env"

@(default_calling_convention="c")
foreign env {
	web_audio_unlock :: proc() ---
}

unlock_web_audio_if_needed :: proc() {
	if rl.IsMouseButtonPressed(.LEFT) ||
	   rl.IsKeyPressed(.SPACE) ||
	   rl.IsKeyPressed(.ENTER) {
		web_audio_unlock()
	}
}