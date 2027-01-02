package game

import "core:fmt"
import "core:os"
import rl "vendor:raylib"
import "../config"

when config.CAPTURE_MODE {

PROMO_DIR :: "docs/itch/screenshots"

@(private = "file")
promo_step: int

@(private = "file")
promo_wait: int

take_promo_shot :: proc(name: cstring) {
	os.make_directory(PROMO_DIR)
	path := fmt.ctprintf("%s/%s", PROMO_DIR, name)
	rl.TakeScreenshot(path)
}

tick_promo_capture :: proc(g: ^Game) -> bool {
	promo_wait += 1
	switch promo_step {
	case 0:
		if g.mode != .Title {
			g.mode = .Title
			g.title.settings_open = false
			promo_wait = 0
		}
		if promo_wait >= 90 {
			take_promo_shot("01-title.png")
			promo_step = 1
			promo_wait = 0
			enter_tutorial(g, false)
		}
	case 1:
		if g.mode == .Tutorial && promo_wait >= 150 {
			take_promo_shot("02-tutorial.png")
			promo_step = 2
			promo_wait = 0
			tutorial_free_scene(g)
			start_run(g, false)
		}
	case 2:
		if g.mode == .Playing && promo_wait >= 200 {
			take_promo_shot("03-playing.png")
			promo_step = 3
			promo_wait = 0
			g.mode = .Title
			g.title.settings_open = true
			g.title.settings_tab = .Keys
		}
	case 3:
		if g.mode == .Title && g.title.settings_open && promo_wait >= 90 {
			take_promo_shot("04-settings-keys.png")
			promo_step = 4
			promo_wait = 0
			g.title.settings_tab = .Save
		}
	case 4:
		if promo_wait >= 90 {
			take_promo_shot("05-settings-save.png")
			promo_step = 5
			request_app_shutdown()
			return true
		}
	}
	return false
}

} else {

tick_promo_capture :: proc(g: ^Game) -> bool {
	_ = g
	return false
}

}