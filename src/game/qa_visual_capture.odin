#+build !js
package game

import "core:fmt"
import "core:os"
import rl "vendor:raylib"
import "../config"

when config.QA_VISUAL {

QA_DIR :: "docs/qa/native"

qa_visual_shot_taken: bool

@(private = "file")
qa_visual_mode_tag :: proc(g: ^Game) -> cstring {
	#partial switch g.mode {
	case .Title:
		if g.title.settings_open {
			return "settings"
		}
		return "title"
	case .Disclaimer:
		return "disclaimer"
	case .Tutorial:
		return "tutorial"
	}
	return "unknown"
}

tick_qa_visual_capture :: proc(g: ^Game) {
	if g.title.settings_open && g.frame >= 60 {
		g.title.settings_scroll = settings_max_scroll(g)
	}
	if qa_visual_shot_taken || g.frame < 150 {
		return
	}
	#partial switch g.mode {
	case .Title, .Disclaimer, .Tutorial:
	case:
		return
	}
	os.make_directory(QA_DIR)
	scale := g.user_settings.text_scale
	tag := qa_visual_mode_tag(g)
	path := fmt.ctprintf("%s/%s_scale_%.2f.png", QA_DIR, tag, scale)
	rl.TakeScreenshot(path)
	qa_visual_shot_taken = true
	request_app_shutdown()
}

}