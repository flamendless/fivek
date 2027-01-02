package game

import "core:fmt"
import rl "vendor:raylib"
import "../assets"
import ui_assets "../ui"
import "../theme"

SETTINGS_FULLSCREEN_LABEL :: "Fullscreen"
SETTINGS_CREDITS_LABEL :: "Credits"
SETTINGS_MUTE_LABEL :: "Mute audio"
SETTINGS_LARGE_TEXT_LABEL :: "Larger text"
SETTINGS_REDUCED_MOTION_LABEL :: "Reduced motion"
SETTINGS_HOLD_SERVE_LABEL :: "Hold Space: serve fish and bread"
SETTINGS_HOLD_SERVE_SHORT :: "Hold Space: serve both"
SETTINGS_GAMEPAD_LABEL :: "Gamepad support"

SETTINGS_ROW_COUNT :: 6
SETTINGS_SLIDER_COUNT :: 2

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

settings_content_top_base :: proc(g: ^Game) -> f32 {
	_, tabs_y := settings_header_layout(g)
	return tabs_y + f32(ui_px(g, 44))
}

settings_content_top :: proc(g: ^Game) -> f32 {
	return settings_content_top_base(g) - g.title.settings_scroll
}

settings_tab_content_bottom :: proc(g: ^Game) -> f32 {
	saved_scroll := g.title.settings_scroll
	g.title.settings_scroll = 0
	defer g.title.settings_scroll = saved_scroll

	switch g.title.settings_tab {
	case .General:
		credits := title_settings_credits_bounds(g)
		return credits.y + credits.height
	case .Keys:
		row_step := settings_keys_row_step(g)
		reset_y := settings_key_row_y(g, KEY_ROW_COUNT) + settings_keys_row_step(g) * 1.25
		bounds := title_menu_button_bounds(
			g,
			"Reset to defaults",
			reset_y,
			f32(title_font_size(g, 18)),
			title_char_spacing(g, 1),
		)
		return bounds.y + bounds.height
	case .Save:
		return settings_save_action_y(g, 3) + f32(ui_px(g, 40))
	}
	return settings_content_top_base(g)
}

settings_max_scroll :: proc(g: ^Game) -> f32 {
	top := settings_content_top_base(g)
	bottom := settings_tab_content_bottom(g)
	nav_reserve := f32(ui_px(g, 56))
	viewport := g.view.game_size.y - top - nav_reserve
	return max(0, bottom-top-viewport)
}

tick_settings_scroll :: proc(g: ^Game) {
	wheel := rl.GetMouseWheelMove()
	if wheel == 0 {
		return
	}
	g.title.settings_scroll -= wheel * f32(ui_px(g, 24))
	g.title.settings_scroll = clamp(g.title.settings_scroll, 0, settings_max_scroll(g))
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
	tab_gap := f32(ui_px(g, 12))
	pad_x := f32(ui_px(g, 10))
	pad_y := f32(ui_px(g, 6))
	w_total: f32
	widths: [3]f32
	for i in 0 ..< 3 {
		m := title_measure(g, settings_tab_label(i), size, spacing)
		widths[i] = m.x + pad_x * 2
		w_total += widths[i]
		if i < 2 {
			w_total += tab_gap
		}
	}
	x := (g.view.game_size.x - w_total) * 0.5
	for i in 0 ..< tab {
		x += widths[i] + tab_gap
	}
	h := title_measure(g, settings_tab_label(tab), size, spacing).y + pad_y * 2
	return {x, tabs_y - pad_y * 0.25, widths[tab], h}
}

title_settings_row_y :: proc(g: ^Game, row: int) -> f32 {
	base := settings_content_top(g)
	font_design := 14.0 / settings_text_scale(g)
	font := ui_font(g, i32(max(11.0, font_design)))
	row_gap := f32(ui_px(g, max(6.0, 8.0 / settings_text_scale(g))))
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

settings_row_label :: proc(g: ^Game, row: int) -> cstring {
	switch row {
	case 0:
		return SETTINGS_MUTE_LABEL
	case 1:
		return SETTINGS_LARGE_TEXT_LABEL
	case 2:
		return SETTINGS_REDUCED_MOTION_LABEL
	case 3:
		if settings_text_scale(g) >= 1.4 {
			return SETTINGS_HOLD_SERVE_SHORT
		}
		return SETTINGS_HOLD_SERVE_LABEL
	case 4:
		return SETTINGS_GAMEPAD_LABEL
	case 5:
		return SETTINGS_FULLSCREEN_LABEL
	}
	return ""
}

settings_slider_row_y :: proc(g: ^Game, slider: int) -> f32 {
	base := title_settings_row_y(g, SETTINGS_ROW_COUNT - 1)
	font := ui_font(g, 14)
	row_gap := f32(ui_px(g, 10))
	row_step := max(ui_checkbox_size(g), f32(font)) + row_gap
	return base + row_step + f32(slider) * (f32(ui_px(g, 36)))
}

title_settings_credits_bounds :: proc(g: ^Game) -> rl.Rectangle {
	y := settings_slider_row_y(g, SETTINGS_SLIDER_COUNT - 1) + f32(ui_px(g, 52))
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
		label := settings_row_label(g, row)
		r, box := ui_checkbox_row_bounds(g, label, y, font)
		if rl.CheckCollisionPointRec(mouse, box) || rl.CheckCollisionPointRec(mouse, r) {
			g.title.hovered_settings = row
			if clicked && ui_checkbox_row_hit(mouse, r, box) {
				toggle_settings_row(g, row)
				return true
			}
		}
	}
	track_w := f32(ui_px(g, 200))
	for si in 0 ..< SETTINGS_SLIDER_COUNT {
		label: cstring = si == 0 ? "Music volume" : "SFX volume"
		y := settings_slider_row_y(g, si)
		_, track := ui_slider_track_bounds(g, label, y, font, track_w)
		if rl.CheckCollisionPointRec(mouse, track) {
			g.title.hovered_settings = 10 + si
			if rl.IsMouseButtonDown(.LEFT) {
				ratio := ui_slider_ratio_from_x(track, mouse.x)
				if si == 0 {
					g.user_settings.music_volume = ratio
				} else {
					g.user_settings.sfx_volume = ratio
				}
				clamp_settings(&g.user_settings)
				save_user_settings(g.user_settings)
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
	for tab := 2; tab >= 0; tab -= 1 {
		bounds := settings_tab_bounds(g, tab)
		if rl.CheckCollisionPointRec(mouse, bounds) {
			g.title.hovered_settings_tab = tab
			if clicked {
				g.title.settings_tab = Settings_Tab(tab)
				g.title.key_remap_waiting = .None
				return true
			}
			return false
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
	if g.title.settings_notice == "" || g.title.save_import_open {
		return
	}
	y := f32(ui_px(g, 8))
	title_draw_centered_default(g, g.title.settings_notice, y, 12, rl.YELLOW)
}

@(private = "file")
draw_settings_volume_slider :: proc(
	g: ^Game,
	label: cstring,
	y: f32,
	font: i32,
	track_w: f32,
	ratio: f32,
	hovered: bool,
) {
	val := fmt.ctprintf("%.0f%%", ratio * 100)
	label_y, track := ui_slider_track_bounds(g, label, y, font, track_w)
	col := rl.WHITE
	if hovered {
		col = {230, 230, 255, 255}
	}
	tw := rl.MeasureText(label, font)
	lx := i32((g.view.game_size.x - f32(tw)) * 0.5)
	rl.DrawText(label, lx, i32(label_y), font, col)
	vw := rl.MeasureText(val, font)
	rl.DrawText(val, lx + tw + ui_px(g, 6), i32(label_y), font, col)
	ui_assets.draw_stamina_bar(track, ratio, theme.REQ_MET)
	knob_r := max(track.height * 0.55, 3)
	kx := track.x + track.width * ratio
	ky := track.y + track.height * 0.5
	rl.DrawCircleV({kx, ky}, knob_r, rl.WHITE)
	rl.DrawCircleLinesV({kx, ky}, knob_r, theme.TEXT_INK)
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
		clip_top := settings_content_top_base(g)
		nav := nav_button_bounds(g, "Back")
		clip_bottom := nav.y - f32(ui_px(g, 4))
		clip_h := clip_bottom - clip_top
		if clip_h < f32(ui_px(g, 120)) {
			clip_h = g.view.game_size.y - clip_top - f32(ui_px(g, 56))
		}
		rl.BeginScissorMode(0, i32(clip_top), i32(g.view.game_size.x), i32(clip_h))
		switch g.title.settings_tab {
		case .General:
			font := ui_font(g, 14)
			for row in 0 ..< SETTINGS_ROW_COUNT {
				y := title_settings_row_y(g, row)
				draw_checkbox_row_outlined_label(
					g,
					settings_row_label(g, row),
					y,
					font,
					settings_row_checked(g, row),
					g.title.hovered_settings == row,
				)
			}
			track_w := f32(ui_px(g, 200))
			for si in 0 ..< SETTINGS_SLIDER_COUNT {
				label: cstring = si == 0 ? "Music volume" : "SFX volume"
				y := settings_slider_row_y(g, si)
				ratio := si == 0 ? g.user_settings.music_volume : g.user_settings.sfx_volume
				draw_settings_volume_slider(
					g,
					label,
					y,
					font,
					track_w,
					ratio,
					g.title.hovered_settings == 10 + si,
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
		rl.EndScissorMode()
	}
	if g.title.settings_tab != .Keys || g.title.key_remap_waiting == .None {
		draw_settings_notice(g)
	}
	draw_nav_button(g, "Back")
}