#+build js
package game

import rl "vendor:raylib"

foreign import "env"

@(default_calling_convention="c")
foreign env {
	web_audio_unlock :: proc() ---
}

@(private = "file")
web_audio_initialized: bool

unlock_web_audio_if_needed :: proc() {
	if !(rl.IsMouseButtonPressed(.LEFT) ||
	     rl.IsKeyPressed(.SPACE) ||
	     rl.IsKeyPressed(.ENTER)) {
		return
	}
	web_audio_unlock()
	if !web_audio_initialized {
		audio_init()
		web_audio_initialized = true
	}
}