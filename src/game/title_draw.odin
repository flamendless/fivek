package game

import "core:fmt"
import rl "vendor:raylib"
import "../assets"
import "../config"
import "../pattern_bg"
import ui_assets "../ui"
import "../social"
import "../theme"

draw_title_pattern_bg :: proc(g: ^Game) {
	if g.title.pattern != nil {
		bounds := rl.Rectangle{0, 0, g.view.game_size.x, g.view.game_size.y}
		pattern_bg.draw_grid(g.title.pattern, bounds, TITLE_PATTERN_CELLS_ACROSS)
	}
}

draw_title :: proc(g: ^Game) {
	headline_size := title_font_size(g, 28)
	headline_spacing := title_char_spacing(g, 1)
	menu_size := title_font_size(g, 20)
	menu_spacing := title_char_spacing(g, 1)
	menu_step := f32(ui_px(g, 28)) * settings_text_scale(g)

	rl.BeginMode2D(g.cameras.ui_camera)

	draw_title_pattern_bg(g)
	if !g.title.settings_open && !g.title.confirm_new_game {
		draw_menu_ambient_fx(g)
	}

	if g.title.settings_open {
		draw_title_settings_overlay(g)
		rl.EndMode2D()
		return
	}

	top := f32(ui_px(g, 32))
	headline_gap := f32(ui_px(g, 4))
	y := top
	title_draw_centered_outlined(g, TITLE_HEADLINE_SHOLOM, y, headline_size, headline_spacing, rl.WHITE, rl.BLACK)
	m := title_measure(g, TITLE_HEADLINE_SHOLOM, headline_size, headline_spacing)
	y += m.y + headline_gap
	title_draw_centered_default_outlined(
		g,
		TITLE_HEADLINE_SUFFIX,
		y,
		TITLE_HEADLINE_SUFFIX_FONT_DESIGN,
		rl.WHITE,
		rl.BLACK,
	)
	m = title_measure_default(g, TITLE_HEADLINE_SUFFIX, TITLE_HEADLINE_SUFFIX_FONT_DESIGN)
	y += m.y + headline_gap

	_, menu_y := title_menu_layout(g, menu_size, menu_spacing, menu_step)
	for slot in 0 ..< title_menu_slot_count(g) {
		item := title_menu_slot_item(g, slot)
		if g.title.confirm_new_game && item != .New_Game {
			menu_y += menu_step
			continue
		}
		label := title_menu_label(item, g)
		btn_bounds := title_menu_button_bounds(g, label, menu_y, menu_size, menu_spacing)
		btn: assets.Cozy_Button = .Normal
		if g.title.hovered_menu == slot {
			btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
		}
		ui_assets.draw_wood_button(btn, btn_bounds)
		title_draw_centered(g, label, menu_y, menu_size, menu_spacing, theme.TEXT_INK)
		menu_y += menu_step
		if g.title.confirm_new_game {
			break
		}
	}
	if !g.title.confirm_new_game && !config.CAPTURE_MODE {
		social.draw_row(assets.atlas(.Social), g.title.hovered_social, true, g.view.game_size, g.view.ui_scale)
	}
	if g.title.confirm_new_game {
		draw_title_new_game_confirm(g)
	}
	if g.save_notice != "" {
		draw_save_notice_banner(g)
	}

	when !config.IS_DEBUG && !config.CAPTURE_MODE {
		ver := fmt.ctprintf("build: v%s", g.defs.version)
		ver_m := title_measure_default(g, ver, TITLE_VERSION_FONT_DESIGN)
		ver_pad := f32(ui_px(g, 8))
		ver_x := g.view.game_size.x - ver_m.x - ver_pad
		ver_y := g.view.game_size.y - ver_m.y - ver_pad
		ver_font := rl.GetFontDefault()
		ver_size := f32(ui_font(g, TITLE_VERSION_FONT_DESIGN))
		ver_spacing := title_char_spacing(g, 1)
		rl.DrawTextEx(ver_font, ver, {ver_x, ver_y}, ver_size, ver_spacing, rl.RED)
	}

	rl.EndMode2D()
}
