package game

import rl "vendor:raylib"
import "../assets"
import ui_assets "../ui"
import "../theme"

SETTINGS_FULLSCREEN_LABEL :: "Fullscreen"
SETTINGS_CREDITS_LABEL :: "Credits"
SETTINGS_MUTE_LABEL :: "Mute audio"
SETTINGS_LARGE_TEXT_LABEL :: "Larger text"
SETTINGS_REDUCED_MOTION_LABEL :: "Reduced motion"
SETTINGS_HOLD_SERVE_LABEL :: "Hold Space: serve fish & bread"
SETTINGS_GAMEPAD_LABEL :: "Gamepad support"

SETTINGS_ROW_COUNT :: 6

title_settings_row_y :: proc(g: ^Game, row: int) -> f32 {
	_, start_y, _, _, row_step := title_settings_block(g)
	return start_y + f32(row) * row_step
}

@(private = "file")
title_settings_block :: proc(g: ^Game) -> (
	title_y: f32,
	rows_y: f32,
	credits_y: f32,
	menu_size: f32,
	row_step: f32,
) {
	settings_size := title_font_size(g, 24)
	settings_spacing := title_char_spacing(g, 1)
	menu_size = f32(title_font_size(g, 20))
	row_gap := f32(ui_px(g, 10))
	font := ui_font(g, 14)
	row_step = max(ui_checkbox_size(g), f32(font)) + row_gap
	check_rows_h := f32(SETTINGS_ROW_COUNT) * row_step
	credits_gap := f32(ui_px(g, 12))
	credits_h := title_measure(g, SETTINGS_CREDITS_LABEL, menu_size, title_char_spacing(g, 1)).y
	block_h :=
		title_measure(g, "Settings", settings_size, settings_spacing).y +
		row_gap +
		check_rows_h +
		credits_gap +
		credits_h
	sy := (g.view.game_size.y - block_h) * 0.5
	title_y = sy
	rows_y = sy + title_measure(g, "Settings", settings_size, settings_spacing).y + row_gap
	credits_y = rows_y + check_rows_h + credits_gap
	return title_y, rows_y, credits_y, menu_size, row_step
}

title_settings_layout :: proc(g: ^Game) -> (fullscreen_y, credits_y: f32, menu_size, menu_spacing: f32) {
	_, rows_y, cred_y, ms, rs := title_settings_block(g)
	menu_spacing = title_char_spacing(g, 1)
	menu_size = ms
	fullscreen_y = rows_y
	credits_y = cred_y
	return fullscreen_y, credits_y, menu_size, menu_spacing
}

title_settings_credits_bounds :: proc(g: ^Game) -> rl.Rectangle {
	_, _, credits_y, menu_size, _ := title_settings_block(g)
	return title_menu_button_bounds(
		g,
		SETTINGS_CREDITS_LABEL,
		credits_y,
		menu_size,
		title_char_spacing(g, 1),
	)
}

toggle_settings_row :: proc(g: ^Game, row: int) {
	switch row {
	case 0:
		g.user_settings.mute = !g.user_settings.mute
	case 1:
		if g.user_settings.text_scale <= 1.0 {
			g.user_settings.text_scale = 1.25
		} else if g.user_settings.text_scale <= 1.25 {
			g.user_settings.text_scale = 1.5
		} else {
			g.user_settings.text_scale = 1.0
		}
	case 2:
		g.user_settings.reduced_motion = !g.user_settings.reduced_motion
	case 3:
		g.user_settings.serve_hold_both = !g.user_settings.serve_hold_both
	case 4:
		g.user_settings.gamepad_enabled = !g.user_settings.gamepad_enabled
	case 5:
		display_set_fullscreen(g, !g.display.fullscreen)
	}
	clamp_settings(&g.user_settings)
	save_user_settings(g.user_settings)
}

settings_row_checked :: proc(g: ^Game, row: int) -> bool {
	switch row {
	case 0:
		return g.user_settings.mute
	case 1:
		return g.user_settings.text_scale > 1.0
	case 2:
		return g.user_settings.reduced_motion
	case 3:
		return g.user_settings.serve_hold_both
	case 4:
		return g.user_settings.gamepad_enabled
	case 5:
		return g.display.fullscreen
	}
	return false
}

settings_row_label :: proc(row: int) -> cstring {
	switch row {
	case 0:
		return SETTINGS_MUTE_LABEL
	case 1:
		return SETTINGS_LARGE_TEXT_LABEL
	case 2:
		return SETTINGS_REDUCED_MOTION_LABEL
	case 3:
		return SETTINGS_HOLD_SERVE_LABEL
	case 4:
		return SETTINGS_GAMEPAD_LABEL
	case 5:
		return SETTINGS_FULLSCREEN_LABEL
	}
	return ""
}

update_title_settings :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) -> bool {
	g.title.hovered_settings = -1
	font := ui_font(g, 14)
	for row in 0 ..< SETTINGS_ROW_COUNT {
		y := title_settings_row_y(g, row)
		label := settings_row_label(row)
		r, box := ui_checkbox_row_bounds(g, label, y, font)
		if rl.CheckCollisionPointRec(mouse, box) || rl.CheckCollisionPointRec(mouse, r) {
			g.title.hovered_settings = row
			if clicked && ui_checkbox_row_hit(mouse, r, box) {
				toggle_settings_row(g, row)
				return true
			}
		}
	}
	bounds := title_settings_credits_bounds(g)
	if rl.CheckCollisionPointRec(mouse, bounds) {
		g.title.hovered_settings = 99
		if clicked {
			enter_credits(g, false)
			return true
		}
	}
	return false
}

draw_title_settings_overlay :: proc(g: ^Game) {
	rl.DrawRectangle(0, 0, i32(g.view.game_size.x), i32(g.view.game_size.y), theme.OVERLAY_SCRIM_180)
	settings_size := title_font_size(g, 24)
	settings_spacing := title_char_spacing(g, 1)
	title_y, _, credits_y, menu_size, _ := title_settings_block(g)
	title_draw_centered(g, "Settings", title_y, settings_size, settings_spacing, rl.WHITE)
	font := ui_font(g, 14)
	for row in 0 ..< SETTINGS_ROW_COUNT {
		y := title_settings_row_y(g, row)
		draw_checkbox_row_outlined_label(
			g,
			settings_row_label(row),
			y,
			font,
			settings_row_checked(g, row),
			g.title.hovered_settings == row,
		)
	}
	btn_bounds := title_settings_credits_bounds(g)
	btn: assets.Cozy_Button = .Normal
	if g.title.hovered_settings == 99 {
		btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
	}
	ui_assets.draw_wood_button(btn, btn_bounds)
	title_draw_centered(
		g,
		SETTINGS_CREDITS_LABEL,
		credits_y,
		menu_size,
		title_char_spacing(g, 1),
		theme.TEXT_INK,
	)
	draw_nav_button(g, "Back")
}