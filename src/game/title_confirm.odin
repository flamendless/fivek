package game

import "core:strings"
import rl "vendor:raylib"
import "../assets"
import "../theme"
import ui_assets "../ui"

TITLE_CONFIRM_WRAP_MAX_LINES :: 4

@(private = "file")
title_confirm_wrap_line :: proc(
	g: ^Game,
	text: cstring,
	font: i32,
	max_w: f32,
	lines: ^[TITLE_CONFIRM_WRAP_MAX_LINES]cstring,
	line_count: ^int,
) {
	words := strings.split(string(text), " ")
	defer delete(words)
	buf: [256]u8
	n := 0
	for word in words {
		trial: [256]u8
		tn := n
		if tn > 0 && tn < len(trial) {
			trial[tn] = ' '
			tn += 1
		}
		if tn + len(word) >= len(trial) {
			break
		}
		copy(trial[tn:], word)
		tn += len(word)
		trial[tn] = 0
		tw := f32(rl.MeasureText(cstring(raw_data(trial[:])), font))
		if tw > max_w && n > 0 {
			if line_count^ < TITLE_CONFIRM_WRAP_MAX_LINES {
				lines[line_count^] = strings.clone_to_cstring(string(buf[:n]))
				line_count^ += 1
			}
			buf = {}
			n = 0
			copy(buf[:], word)
			n = len(word)
		} else {
			copy(buf[:], trial[:tn])
			n = tn
		}
	}
	if n > 0 && line_count^ < TITLE_CONFIRM_WRAP_MAX_LINES {
		lines[line_count^] = strings.clone_to_cstring(string(buf[:n]))
		line_count^ += 1
	}
}

title_confirm_layout_sizes :: proc(
	g: ^Game,
	font1, font2: i32,
	wrap_count: int,
	menu_size, menu_spacing: f32,
) -> (
	panel_h: f32,
	stack_h: f32,
	btn_h: f32,
) {
	pad_y := f32(ui_px(g, 18))
	line_gap := f32(ui_px(g, 8))
	section_gap := f32(ui_px(g, 16))
	text_block_h := f32(font1) + line_gap + f32(wrap_count) * f32(font2) + f32(max(0, wrap_count - 1)) * line_gap
	inner_h := text_block_h + pad_y * 2
	panel_h = f32(ui_assets.wood_panel_height_for_inner(inner_h, 0))
	ng_label := title_menu_label(.New_Game, g)
	btn_h = title_menu_button_bounds_at(g, ng_label, 0, menu_size, menu_spacing, 0).height
	stack_h = panel_h + section_gap + btn_h
	return panel_h, stack_h, btn_h
}

title_confirm_new_game_bounds :: proc(g: ^Game) -> rl.Rectangle {
	if !g.title.confirm_new_game {
		return {}
	}
	font1 := ui_font(g, 18)
	font2 := ui_font(g, 14)
	side := f32(ui_px(g, 40))
	pad_x := f32(ui_px(g, 24))
	max_w := g.view.game_size.x - side*2 - pad_x*2
	wrapped: [TITLE_CONFIRM_WRAP_MAX_LINES]cstring
	wrap_count := 0
	line2: cstring = "Click New Game again or press Enter. Esc cancels."
	title_confirm_wrap_line(g, line2, font2, max_w, &wrapped, &wrap_count)
	defer for i in 0 ..< wrap_count {
		delete(wrapped[i])
	}
	menu_size, menu_spacing := title_menu_metrics(g)
	panel_h, stack_h, _ := title_confirm_layout_sizes(g, font1, font2, wrap_count, menu_size, menu_spacing)
	stack_y := (g.view.game_size.y - stack_h) * 0.5
	btn_y := stack_y + panel_h + f32(ui_px(g, 16))
	ng_label := title_menu_label(.New_Game, g)
	return title_menu_button_bounds_at(g, ng_label, btn_y + menu_size * 0.35, menu_size, menu_spacing, 0)
}

title_menu_slot_item_index :: proc(g: ^Game, want: Title_Menu) -> int {
	for slot in 0 ..< title_menu_slot_count(g) {
		if title_menu_slot_item(g, slot) == want {
			return slot
		}
	}
	return 0
}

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
	line_gap := f32(ui_px(g, 8))
	section_gap := f32(ui_px(g, 16))
	pad_x := f32(ui_px(g, 24))
	pad_y := f32(ui_px(g, 18))
	side := f32(ui_px(g, 40))
	max_w := g.view.game_size.x - side * 2 - pad_x * 2

	wrapped: [TITLE_CONFIRM_WRAP_MAX_LINES]cstring
	wrap_count := 0
	title_confirm_wrap_line(g, line2, font2, max_w, &wrapped, &wrap_count)
	defer for i in 0 ..< wrap_count {
		delete(wrapped[i])
	}

	inner_w := f32(rl.MeasureText(line1, font1))
	for i in 0 ..< wrap_count {
		inner_w = max(inner_w, f32(rl.MeasureText(wrapped[i], font2)))
	}
	inner_w += pad_x * 2
	text_block_h := f32(font1) + line_gap + f32(wrap_count) * f32(font2) + f32(max(0, wrap_count - 1)) * line_gap

	menu_size, menu_spacing := title_menu_metrics(g)
	ng_label := title_menu_label(.New_Game, g)
	btn_h := title_menu_button_bounds_at(g, ng_label, 0, menu_size, menu_spacing, 0).height
	inner_h := text_block_h + pad_y * 2
	panel_w := ui_assets.wood_panel_width_for_inner(inner_w, 0)
	panel_h := ui_assets.wood_panel_height_for_inner(inner_h, 0)
	stack_h := f32(panel_h) + section_gap + btn_h
	stack_y := (g.view.game_size.y - stack_h) * 0.5
	panel_x := (g.view.game_size.x - f32(panel_w)) * 0.5
	panel_dest := rl.Rectangle{panel_x, stack_y, f32(panel_w), f32(panel_h)}
	btn: assets.Cozy_Button = .Normal
	ui_assets.draw_wood_button(btn, panel_dest)
	content := ui_assets.wood_panel_content(panel_dest, 0)
	y := content.y + pad_y
	title_draw_centered(g, line1, y, f32(font1), title_char_spacing(g, 1), theme.TEXT_INK)
	y += f32(font1) + line_gap
	for i in 0 ..< wrap_count {
		title_draw_centered(g, wrapped[i], y, f32(font2), title_char_spacing(g, 1), theme.TEXT_INK)
		y += f32(font2) + line_gap
	}

	btn_y := stack_y + f32(panel_h) + section_gap
	btn_bounds := title_menu_button_bounds_at(g, ng_label, btn_y + menu_size * 0.35, menu_size, menu_spacing, 0)
	btn2: assets.Cozy_Button = .Normal
	slot := title_menu_slot_item_index(g, .New_Game)
	if g.title.hovered_menu == slot {
		btn2 = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
	}
	ui_assets.draw_wood_button(btn2, btn_bounds)
	text_y := btn_y + btn_bounds.height * 0.35
	title_draw_centered(g, ng_label, text_y, menu_size, menu_spacing, theme.TEXT_INK)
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