package game

import "core:log"
import "../assets"
import "../config"
import rl "vendor:raylib"

Web_Runtime :: struct {
	game:         ^Game,
	should_quit:  bool,
	page_visible: bool,
}

@(private = "file")
web: Web_Runtime

web_on_page_visible :: proc(visible: bool) {
	web.page_visible = visible
}

web_page_hidden :: proc() -> bool {
	when ODIN_OS == .JS {
		return !web.page_visible
	}
	return false
}

tick_web_page_visibility :: proc(g: ^Game) {
	when ODIN_OS == .JS {
		if web_page_hidden() && (g.mode == .Playing || g.mode == .Post_Game) {
			g.run.paused = true
		}
	}
}

request_app_shutdown :: proc() {
	when ODIN_OS == .JS {
		if web.game != nil {
			switch web.game.mode {
			case .Title, .Splash, .Disclaimer:
				web.game.mode = .Goodbye
				return
			case .Goodbye:
				web.should_quit = true
				return
			case .Stats, .Achievements, .Credits, .Tutorial, .Playing, .Post_Game:
				web.should_quit = true
				return
			}
		}
		web.should_quit = true
	} else {
		app_should_quit = true
	}
}

web_start :: proc() {
	web.page_visible = true
	web.should_quit = false
	log.info("initializing game")
	web.game = init(get_defs())

	log.info("initializing window")
	init_window(web.game)

	log.info("loading boot assets")
	assets.load_boot()
	audio_init()

	log.info("loading title assets")
	load_title_assets(web.game)

	log.info("loading gameplay assets")
	assets.load_gameplay()

	when config.IS_DEBUG {
		apply_launch_state(web.game)
	}

	rl.SetTargetFPS(0)
}

web_update :: proc() -> bool {
	rl.PollInputEvents()
	update(web.game)
	draw(web.game)
	web.game.frame += 1
	free_all(context.temp_allocator)
	return !web.should_quit
}

web_receive_import_text :: proc(text: cstring) {
	if web.game == nil || text == nil {
		return
	}
	receive_import_text(web.game, string(text))
}

web_end :: proc() {
	log.info("closing game")
	if web.game != nil {
		close(web.game)
		web.game = nil
	}
	log.info("closing window")
	close_window()
}
