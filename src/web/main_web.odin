package web

import "base:runtime"
import "core:log"
import "core:mem"
import "../config"
import "../game"

main :: proc() {}

@(private = "file")
web_context: runtime.Context

@export
main_start :: proc "c" () {
	context = runtime.default_context()
	context.allocator = emscripten_allocator()
	runtime.init_global_temporary_allocator(1 * mem.Megabyte)
	lowest := log.Level.Info
	when !config.IS_DEBUG {
		lowest = .Warning
	}
	context.logger = create_emscripten_logger(lowest = lowest)
	web_context = context
	game.web_start()
}

@export
main_update :: proc "c" () -> bool {
	context = web_context
	return game.web_update()
}

@export
main_end :: proc "c" () {
	context = web_context
	game.web_end()
}

@export
web_on_page_visible :: proc "c" (visible: bool) {
	context = web_context
	game.web_on_page_visible(visible)
}

@export
fivek_receive_import_text :: proc "c" (text: cstring) {
	context = web_context
	game.web_receive_import_text(text)
}
