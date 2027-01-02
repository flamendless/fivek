package game

import rl "vendor:raylib"
import "../assets"
import "../theme"
import ui_assets "../ui"

draw_title_new_game_confirm :: proc(g: ^Game) {
	rl.DrawRectangle(
		0,
		0,
		i32(g.view.game_size.x),
		i32(g.view.game_size.y),
		rl.Color{0, 0, 0, 235},
	)

	line1: cstring = "Replace your saved run?"
	line2: cstring = "Click New Game again or press Enter. Esc cancels."
	font1 := ui_font(g, 18)
	font2 := ui_font(g, 14)
	gap := f32(ui_px(g, 10))
	block_h := f32(font1) + gap + f32(font2)
	pad_x := f32(ui_px(g, 28))
	pad_y := f32(ui_px(g, 20))
	inner_w := max(
		f32(rl.MeasureText(line1, font1)),
		f32(rl.MeasureText(line2, font2)),
	) + pad_x * 2
	inner_h := block_h + pad_y * 2
	panel_w := ui_assets.wood_panel_width_for_inner(inner_w, 0)
	panel_h := ui_assets.wood_panel_height_for_inner(inner_h, 0)
	panel_x := (g.view.game_size.x - f32(panel_w)) * 0.5
	panel_y := (g.view.game_size.y - f32(panel_h)) * 0.5
	panel_dest := rl.Rectangle{panel_x, panel_y, f32(panel_w), f32(panel_h)}
	btn: assets.Cozy_Button = .Normal
	ui_assets.draw_wood_button(btn, panel_dest)
	content := ui_assets.wood_panel_content(panel_dest, 0)
	y := content.y + pad_y
	title_draw_centered(g, line1, y, f32(font1), title_char_spacing(g, 1), theme.TEXT_INK)
	y += f32(font1) + gap
	title_draw_centered(g, line2, y, f32(font2), title_char_spacing(g, 1), theme.TEXT_INK)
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