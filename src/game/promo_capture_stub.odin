package game

import "../config"

when !config.CAPTURE_MODE || ODIN_OS == .JS {

tick_promo_capture :: proc(g: ^Game) -> bool {
	_ = g
	return false
}

}