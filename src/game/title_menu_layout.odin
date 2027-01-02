package game

import rl "vendor:raylib"

@(private = "file")
title_menu_resolved_gap: f32

title_menu_gap :: proc(g: ^Game) -> f32 {
	if title_menu_resolved_gap > 0 {
		return title_menu_resolved_gap
	}
	return f32(ui_px(g, 6))
}

title_menu_available_height :: proc(g: ^Game) -> (headline_bottom, available: f32) {
	top := f32(ui_px(g, 32))
	if settings_text_scale(g) >= 1.45 {
		top = f32(ui_px(g, 18))
	} else if settings_text_scale(g) >= 1.25 {
		top = f32(ui_px(g, 24))
	}
	headline_bottom = title_advance_headline_y(g, top)
	bottom_reserve := f32(ui_px(g, 56))
	if settings_text_scale(g) >= 1.4 {
		bottom_reserve = f32(ui_px(g, 62))
	}
	available = g.view.game_size.y - headline_bottom - bottom_reserve
	if available < f32(ui_px(g, 80)) {
		available = f32(ui_px(g, 80))
	}
	return headline_bottom, available
}

title_menu_block_height :: proc(g: ^Game, menu_size, menu_spacing, gap: f32) -> f32 {
	n := title_menu_slot_count(g)
	if n <= 0 {
		return 0
	}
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
	_, available := title_menu_available_height(g)
	scale := settings_text_scale(g)
	menu_design := design / scale
	gap_steps := [6]i32{6, 5, 4, 3, 2, 1}
	for step in gap_steps {
		title_menu_resolved_gap = f32(ui_px(g, f32(step)))
		size = title_font_size(g, menu_design)
		for _ in 0 ..< 20 {
			if title_menu_block_height(g, size, spacing, title_menu_resolved_gap) <= available {
				return size
			}
			size = max(f32(ui_font(g, 10)), size * 0.84)
		}
	}
	return size
}

title_menu_block_start_y :: proc(g: ^Game, menu_size, menu_spacing: f32) -> f32 {
	headline_bottom, available := title_menu_available_height(g)
	gap := title_menu_gap(g)
	block_h := title_menu_block_height(g, menu_size, menu_spacing, gap)
	pad_top := f32(ui_px(g, 10))
	start := headline_bottom + pad_top
	if block_h < available {
		start += (available - block_h) * 0.5
	}
	return start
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
	g.title.menu_scroll = 0
	menu_size = title_menu_resolve_font_size(g, 20.0)
	menu_spacing = title_char_spacing(g, 1)
	return menu_size, menu_spacing
}