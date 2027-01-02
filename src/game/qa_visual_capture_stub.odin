package game

import "../config"

when !config.QA_VISUAL || ODIN_OS == .JS {

tick_qa_visual_capture :: proc(g: ^Game) {
	_ = g
}

}