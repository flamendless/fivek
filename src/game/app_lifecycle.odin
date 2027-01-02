package game

import "../config"
import rl "vendor:raylib"

app_should_quit: bool

app_quit_requested :: proc() -> bool {
	return app_should_quit
}

reset_app_lifecycle :: proc() {
	app_should_quit = false
}