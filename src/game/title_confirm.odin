package game

import rl "vendor:raylib"
import "../theme"

draw_title_new_game_confirm :: proc(g: ^Game) {
	rl.DrawRectangle(0, 0, i32(g.view.game_size.x), i32(g.view.game_size.y), theme.OVERLAY_SCRIM_180)
	font := ui_font(g, 18)
	line1: cstring = "Replace your saved run?"
	line2: cstring = "Click New Game again or press Enter. Esc cancels."
	draw_save_confirm_line(g, line1, font, f32(ui_px(g, 120)))
	draw_save_confirm_line(g, line2, ui_font(g, 14), f32(ui_px(g, 148)))
}

draw_save_confirm_line :: proc(g: ^Game, text: cstring, font: i32, y: f32) {
	w := rl.MeasureText(text, font)
	x := (i32(g.view.game_size.x) - w) / 2
	rl.DrawText(text, x, i32(y), font, rl.WHITE)
}

draw_save_notice_banner :: proc(g: ^Game) {
	font := ui_font(g, 12)
	w := rl.MeasureText(g.save_notice, font)
	pad := ui_px(g, 8)
	x := (i32(g.view.game_size.x) - w) / 2
	y := i32(g.view.game_size.y) - font - pad - ui_px(g, 40)
	rl.DrawRectangle(x - pad, y - pad/2, w + pad * 2, font + pad, rl.Color{80, 20, 20, 220})
	rl.DrawText(g.save_notice, x, y, font, rl.ORANGE)
}