package game

import rl "vendor:raylib"
import "../theme"

update_web_goodbye :: proc(g: ^Game) {
	if rl.IsKeyPressed(.ENTER) ||
	   rl.IsKeyPressed(.ESCAPE) ||
	   rl.IsKeyPressed(.SPACE) ||
	   rl.IsMouseButtonPressed(.LEFT) {
		request_app_shutdown()
	}
}

draw_web_goodbye :: proc(g: ^Game) {
	rl.BeginMode2D(g.cameras.ui_camera)
	rl.DrawRectangle(0, 0, i32(g.view.game_size.x), i32(g.view.game_size.y), theme.OVERLAY_SCRIM_180)
	headline := title_font_size(g, 24)
	spacing := title_char_spacing(g, 1)
	y := f32(ui_px(g, 120))
	title_draw_centered_outlined(g, "Thanks for playing", y, headline, spacing, rl.WHITE, rl.BLACK)
	m := title_measure(g, "Thanks for playing", headline, spacing)
	y += m.y + f32(ui_px(g, 24))
	body := ui_font(g, 16)
	line1: cstring = "You can close this tab."
	line2: cstring = "Press Enter, Escape, or click to exit."
	draw_title_centered_body(g, line1, y, body)
	y += f32(body) + f32(ui_px(g, 8))
	draw_title_centered_body(g, line2, y, body)
	rl.EndMode2D()
}

draw_title_centered_body :: proc(g: ^Game, text: cstring, y: f32, font: i32) {
	w := rl.MeasureText(text, font)
	x := (i32(g.view.game_size.x) - w) / 2
	rl.DrawText(text, x, i32(y), font, rl.LIGHTGRAY)
}