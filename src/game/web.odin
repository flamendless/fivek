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
				web.game.mode = .Web_Goodbye
				return
			case .Web_Goodbye:
				web.should_quit = true
				return
			case:
				web.should_quit = true
				return
			}
		}
		web.should_quit = true
	} else {
		rl.CloseWindow()
	}
}

web_start :: proc() {
	web.page_visible = true
	web.should_quit = false
	when config.IS_DEBUG {
		log.info("initializing game")
	}
	web.game = init(get_defs())

	when config.IS_DEBUG {
		log.info("initializing window")
	}
	init_window(web.game)

	when config.IS_DEBUG {
		log.info("loading boot assets")
	}
	assets.load_boot()

	when config.IS_DEBUG {
		log.info("loading title assets")
	}
	load_title_assets(web.game)

	when config.IS_DEBUG {
		log.info("loading gameplay assets")
	}
	assets.load_gameplay()

	when config.IS_DEBUG {
		apply_launch_state(web.game)
	}

	rl.SetTargetFPS(0)
}

web_update :: proc() -> bool {
	update(web.game)
	rl.PollInputEvents()
	draw(web.game)
	web.game.frame += 1
	free_all(context.temp_allocator)
	return !web.should_quit
}

web_end :: proc() {
	when config.IS_DEBUG {
		log.info("closing game")
	}
	if web.game != nil {
		close(web.game)
		web.game = nil
	}
	when config.IS_DEBUG {
		log.info("closing window")
	}
	close_window()
}
