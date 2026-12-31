package main

import "core:log"
import "config"
import "game"
import "assets"

when config.IS_AUTOTEST {
	main :: proc() {
		game.exit_autotest(game.run_autotest())
	}
} else {
	main :: proc() {
		when ODIN_OS != .JS {
			context.logger = log.create_console_logger()
		}
		when config.IS_DEBUG {
			log.info("checking defs")
		}
		defs := game.get_defs()
		when config.IS_DEBUG {
			log.infof("%v", defs)
		}

		when config.IS_DEBUG {
			log.info("initializing game")
		}
		g := game.init(defs)
		defer {
			when config.IS_DEBUG {
				log.info("closing game")
			}
			game.close(g)
			when config.IS_DEBUG {
				log.info("closing window")
			}
			game.close_window()
		}
		when config.IS_DEBUG {
			log.infof("%v", g)
		}

		when config.IS_DEBUG {
			log.info("initializing window")
		}
		game.init_window(g)

		when config.IS_DEBUG {
			log.info("loading boot assets")
		}
		assets.load_boot()

		when config.IS_DEBUG {
			log.info("loading title assets")
		}
		game.load_title_assets(g)

		when config.IS_DEBUG {
			log.info("loading gameplay assets")
		}
		assets.load_gameplay()

		when config.IS_DEBUG {
			game.apply_launch_state(g)
		}
		game.loop(g)
	}
}
