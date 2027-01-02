package game

import rl "vendor:raylib"

@(private = "file")
title_menu_gap :: proc(g: ^Game) -> f32 {
	return f32(ui_px(g, 6))
}

title_menu_available_height :: proc(g: ^Game) -> (headline_bottom, available: f32) {
	top := f32(ui_px(g, 32))
	headline_bottom = title_advance_headline_y(g, top)
	bottom_reserve := f32(ui_px(g, 52))
	available = g.view.game_size.y - headline_bottom - bottom_reserve
	if available < f32(ui_px(g, 80)) {
		available = f32(ui_px(g, 80))
	}
	return headline_bottom, available
}

title_menu_block_height :: proc(g: ^Game, menu_size, menu_spacing: f32) -> f32 {
	n := title_menu_slot_count(g)
	if n <= 0 {
		return 0
	}
	gap := title_menu_gap(g)
	total: f32
	for slot in 0 ..< n {
		item := title_menu_slot_item(g, slot)
		label := title_menu_label(item, g)
		h := title_menu_button_bounds(g, label, 0, menu_size, menu_spacing).height
		total += h
		if slot < n - 1 {
			total += gap
		}
	}
	return total
}

title_menu_resolve_font_size :: proc(g: ^Game, design: f32) -> (size: f32) {
	spacing := title_char_spacing(g, 1)
	size = title_font_size(g, design)
	_, available := title_menu_available_height(g)
	for _ in 0 ..< 12 {
		if title_menu_block_height(g, size, spacing) <= available {
			break
		}
		size = max(f32(ui_font(g, 13)), size * 0.88)
	}
	return size
}

title_menu_block_start_y :: proc(g: ^Game, menu_size, menu_spacing: f32) -> f32 {
	headline_bottom, available := title_menu_available_height(g)
	block_h := title_menu_block_height(g, menu_size, menu_spacing)
	pad_top := f32(ui_px(g, 8))
	start := headline_bottom + pad_top
	if block_h < available {
		start += (available - block_h) * 0.5
	}
	start -= g.title.menu_scroll
	return start
}

title_menu_max_scroll :: proc(g: ^Game, menu_size, menu_spacing: f32) -> f32 {
	_, available := title_menu_available_height(g)
	block_h := title_menu_block_height(g, menu_size, menu_spacing)
	return max(0, block_h - available)
}

tick_title_menu_scroll :: proc(g: ^Game, menu_size, menu_spacing: f32) {
	if g.title.settings_open || g.title.confirm_new_game {
		return
	}
	wheel := rl.GetMouseWheelMove()
	if wheel == 0 {
		return
	}
	max_s := title_menu_max_scroll(g, menu_size, menu_spacing)
	g.title.menu_scroll -= wheel * f32(ui_px(g, 18))
	g.title.menu_scroll = clamp(g.title.menu_scroll, 0, max_s)
}

title_menu_slot_text_y :: proc(g: ^Game, slot: int, menu_size, menu_spacing: f32) -> f32 {
	y := title_menu_block_start_y(g, menu_size, menu_spacing)
	gap := title_menu_gap(g)
	for s in 0 ..< slot {
		item := title_menu_slot_item(g, s)
		label := title_menu_label(item, g)
		b := title_menu_button_bounds(g, label, y, menu_size, menu_spacing)
		y = b.y + b.height + gap
	}
	return y
}

title_menu_slot_bounds :: proc(g: ^Game, slot: int, menu_size, menu_spacing: f32) -> rl.Rectangle {
	item := title_menu_slot_item(g, slot)
	label := title_menu_label(item, g)
	y := title_menu_slot_text_y(g, slot, menu_size, menu_spacing)
	return title_menu_button_bounds(g, label, y, menu_size, menu_spacing)
}

title_menu_metrics :: proc(g: ^Game) -> (menu_size, menu_spacing: f32) {
	menu_size = title_menu_resolve_font_size(g, 20.0)
	menu_spacing = title_char_spacing(g, 1)
	return menu_size, menu_spacing
}