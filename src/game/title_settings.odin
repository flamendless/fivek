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

settings_tab_label :: proc(tab: int) -> cstring {
	switch tab {
	case 0:
		return "General"
	case 1:
		return "Keys"
	case 2:
		return "Save"
	}
	return "General"
}

settings_content_top :: proc(g: ^Game) -> f32 {
	_, tabs_y := settings_header_layout(g)
	return tabs_y + f32(ui_px(g, 44))
}

@(private = "file")
settings_header_layout :: proc(g: ^Game) -> (title_y: f32, tabs_y: f32) {
	title_y = f32(ui_px(g, 36))
	tabs_y = title_y + f32(ui_px(g, 40))
	return title_y, tabs_y
}

settings_tab_bounds :: proc(g: ^Game, tab: int) -> rl.Rectangle {
	_, tabs_y := settings_header_layout(g)
	size := f32(title_font_size(g, 18))
	spacing := title_char_spacing(g, 1)
	w_total: f32
	for i in 0 ..< 3 {
		m := title_measure(g, settings_tab_label(i), size, spacing)
		w_total += m.x + f32(ui_px(g, 20))
	}
	x := (g.view.game_size.x - w_total) * 0.5
	for i in 0 ..< tab {
		m := title_measure(g, settings_tab_label(i), size, spacing)
		x += m.x + f32(ui_px(g, 20))
	}
	label := settings_tab_label(tab)
	return title_menu_button_bounds(g, label, tabs_y, size, spacing)
}

title_settings_row_y :: proc(g: ^Game, row: int) -> f32 {
	base := settings_content_top(g)
	font := ui_font(g, 14)
	row_gap := f32(ui_px(g, 10))
	row_step := max(ui_checkbox_size(g), f32(font)) + row_gap
	return base + f32(row) * row_step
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

title_settings_credits_bounds :: proc(g: ^Game) -> rl.Rectangle {
	y := title_settings_row_y(g, SETTINGS_ROW_COUNT) + f32(ui_px(g, 8))
	return title_menu_button_bounds(
		g,
		SETTINGS_CREDITS_LABEL,
		y,
		f32(title_font_size(g, 20)),
		title_char_spacing(g, 1),
	)
}

update_title_settings_general :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) -> bool {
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

update_title_settings_tabs :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) -> bool {
	g.title.hovered_settings_tab = -1
	for tab in 0 ..< 3 {
		bounds := settings_tab_bounds(g, tab)
		if rl.CheckCollisionPointRec(mouse, bounds) {
			g.title.hovered_settings_tab = tab
			if clicked {
				g.title.settings_tab = Settings_Tab(tab)
				g.title.key_remap_waiting = .None
				return true
			}
		}
	}
	return false
}

update_title_settings :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) -> bool {
	if update_title_settings_tabs(g, mouse, clicked) {
		return true
	}
	switch g.title.settings_tab {
	case .General:
		return update_title_settings_general(g, mouse, clicked)
	case .Keys:
		return update_title_settings_keys(g, mouse, clicked)
	case .Save:
		return update_title_settings_save(g, mouse, clicked)
	}
	return false
}

draw_settings_tabs :: proc(g: ^Game) {
	font := ui_font(g, NAV_BUTTON_FONT_DESIGN)
	for tab in 0 ..< 3 {
		bounds := settings_tab_bounds(g, tab)
		btn: assets.Cozy_Button = .Normal
		if int(g.title.settings_tab) == tab {
			btn = .Pressed
		} else if g.title.hovered_settings_tab == tab {
			btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
		}
		ui_assets.draw_wood_button(btn, bounds)
		label := settings_tab_label(tab)
		tw := rl.MeasureText(label, font)
		tx := i32(bounds.x + (bounds.width - f32(tw)) * 0.5)
		ty := i32(bounds.y + (bounds.height - f32(font)) * 0.5)
		rl.DrawText(label, tx, ty, font, theme.TEXT_INK)
	}
}

draw_settings_notice :: proc(g: ^Game) {
	if g.title.settings_notice == "" {
		return
	}
	font := ui_font(g, 14)
	y := g.view.game_size.y - f32(ui_px(g, 48))
	title_draw_centered(
		g,
		g.title.settings_notice,
		y,
		f32(font),
		title_char_spacing(g, 1),
		rl.YELLOW,
	)
}

draw_title_settings_overlay :: proc(g: ^Game) {
	rl.DrawRectangle(0, 0, i32(g.view.game_size.x), i32(g.view.game_size.y), theme.OVERLAY_SCRIM_180)
	title_y, _ := settings_header_layout(g)
	title_draw_centered(
		g,
		"Settings",
		title_y,
		title_font_size(g, 24),
		title_char_spacing(g, 1),
		rl.WHITE,
	)
	draw_settings_tabs(g)
	if g.title.save_import_open {
		draw_save_import_overlay(g)
	} else {
		switch g.title.settings_tab {
		case .General:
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
				btn_bounds.y + btn_bounds.height*0.25,
				title_font_size(g, 20),
				title_char_spacing(g, 1),
				theme.TEXT_INK,
			)
		case .Keys:
			draw_title_settings_keys(g)
		case .Save:
			draw_title_settings_save(g)
		}
	}
	draw_settings_notice(g)
	draw_nav_button(g, "Back")
}