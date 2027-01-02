package game

import rl "vendor:raylib"

@(private = "file")
title_menu_resolved_gap: f32

title_menu_gap :: proc(g: ^Game) -> f32 {
	if title_menu_resolved_gap > 0 {
		return title_menu_resolved_gap
	}
	return f32(ui_px(g, 8))
}

title_menu_column_layout :: proc(g: ^Game) -> (cols, rows: int) {
	n := title_menu_slot_count(g)
	if n >= 8 || (n >= 7 && settings_text_scale(g) >= 1.3) {
		cols = 2
		rows = (n + 1) / 2
		return cols, rows
	}
	return 1, n
}

title_menu_slot_grid :: proc(g: ^Game, slot: int) -> (col, row: int) {
	cols, rows := title_menu_column_layout(g)
	if cols == 1 {
		return 0, slot
	}
	return slot / rows, slot % rows
}

title_menu_column_center_x :: proc(g: ^Game, col: int) -> f32 {
	cols, _ := title_menu_column_layout(g)
	if cols == 1 {
		return g.view.game_size.x * 0.5
	}
	margin := f32(ui_px(g, 20))
	span := g.view.game_size.x - margin * 2
	col_w := span * 0.5
	return margin + col_w * (f32(col) + 0.5)
}

title_menu_row_height :: proc(g: ^Game, row: int, menu_size, menu_spacing: f32) -> f32 {
	cols, rows := title_menu_column_layout(g)
	row_h: f32
	for slot in 0 ..< title_menu_slot_count(g) {
		c, r := title_menu_slot_grid(g, slot)
		if r != row || (cols == 2 && c > 1) {
			continue
		}
		item := title_menu_slot_item(g, slot)
		label := title_menu_label(item, g)
		h := title_menu_button_bounds_at(g, label, 0, menu_size, menu_spacing, 0).height
		row_h = max(row_h, h)
	}
	return row_h
}

title_menu_available_height :: proc(g: ^Game) -> (headline_bottom, available: f32) {
	top := f32(ui_px(g, 28))
	if settings_text_scale(g) >= 1.45 {
		top = f32(ui_px(g, 14))
	} else if settings_text_scale(g) >= 1.25 {
		top = f32(ui_px(g, 20))
	}
	headline_bottom = title_advance_headline_y(g, top)
	bottom_reserve := f32(ui_px(g, 54))
	if settings_text_scale(g) >= 1.4 {
		bottom_reserve = f32(ui_px(g, 58))
	}
	available = g.view.game_size.y - headline_bottom - bottom_reserve
	if available < f32(ui_px(g, 72)) {
		available = f32(ui_px(g, 72))
	}
	return headline_bottom, available
}

title_menu_block_height :: proc(g: ^Game, menu_size, menu_spacing, gap: f32) -> f32 {
	_, rows := title_menu_column_layout(g)
	if rows <= 0 {
		return 0
	}
	total: f32
	for row in 0 ..< rows {
		total += title_menu_row_height(g, row, menu_size, menu_spacing)
		if row < rows - 1 {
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
	if title_menu_slot_count(g) >= 8 && scale >= 1.35 {
		menu_design = min(menu_design, 15.0)
	}
	gap_steps := [6]i32{8, 7, 6, 5, 4, 3}
	for step in gap_steps {
		title_menu_resolved_gap = f32(ui_px(g, f32(step)))
		size = title_font_size(g, menu_design)
		for _ in 0 ..< 24 {
			if title_menu_block_height(g, size, spacing, title_menu_resolved_gap) <= available {
				return size
			}
			size = max(f32(ui_font(g, 9)), size * 0.83)
		}
	}
	return size
}

title_menu_block_start_y :: proc(g: ^Game, menu_size, menu_spacing: f32) -> f32 {
	headline_bottom, available := title_menu_available_height(g)
	gap := title_menu_gap(g)
	block_h := title_menu_block_height(g, menu_size, menu_spacing, gap)
	pad_top := f32(ui_px(g, 12))
	start := headline_bottom + pad_top
	if block_h < available {
		start += (available - block_h) * 0.5
	}
	return start
}

title_menu_button_bounds_at :: proc(
	g: ^Game,
	text: cstring,
	y: f32,
	size, spacing: f32,
	cx: f32,
) -> rl.Rectangle {
	text_bounds := title_text_bounds(g, text, y, size, spacing)
	pad_scale := f32(1)
	if settings_text_scale(g) >= 1.25 {
		pad_scale = 0.55
	}
	if settings_text_scale(g) >= 1.45 {
		pad_scale = 0.4
	}
	pad := f32(ui_px(g, 6)) * pad_scale
	min_w := f32(ui_px(g, 28))
	min_h := f32(ui_px(g, 14)) * pad_scale
	if min_h < f32(ui_px(g, 10)) {
		min_h = f32(ui_px(g, 10))
	}
	w := max(text_bounds.width, min_w)
	h := max(text_bounds.height, min_h)
	cx_use := cx > 0 ? cx : g.view.game_size.x * 0.5
	cy := text_bounds.y + text_bounds.height * 0.5
	return {cx_use - w * 0.5, cy - h * 0.5, w, h}
}

title_menu_slot_text_y :: proc(g: ^Game, slot: int, menu_size, menu_spacing: f32) -> f32 {
	_, row := title_menu_slot_grid(g, slot)
	y := title_menu_block_start_y(g, menu_size, menu_spacing)
	gap := title_menu_gap(g)
	for r in 0 ..< row {
		y += title_menu_row_height(g, r, menu_size, menu_spacing) + gap
	}
	item := title_menu_slot_item(g, slot)
	label := title_menu_label(item, g)
	row_h := title_menu_row_height(g, row, menu_size, menu_spacing)
	text_m := title_measure(g, label, menu_size, menu_spacing)
	return y + (row_h - text_m.y) * 0.5
}

title_menu_slot_bounds :: proc(g: ^Game, slot: int, menu_size, menu_spacing: f32) -> rl.Rectangle {
	col, _ := title_menu_slot_grid(g, slot)
	cx := title_menu_column_center_x(g, col)
	item := title_menu_slot_item(g, slot)
	label := title_menu_label(item, g)
	y := title_menu_slot_text_y(g, slot, menu_size, menu_spacing)
	return title_menu_button_bounds_at(g, label, y, menu_size, menu_spacing, cx)
}

title_menu_metrics :: proc(g: ^Game) -> (menu_size, menu_spacing: f32) {
	g.title.menu_scroll = 0
	menu_size = title_menu_resolve_font_size(g, 20.0)
	menu_spacing = title_char_spacing(g, 1)
	return menu_size, menu_spacing
}

title_headline_art_rect :: proc(g: ^Game) -> rl.Rectangle {
	top := f32(ui_px(g, 28))
	if settings_text_scale(g) >= 1.45 {
		top = f32(ui_px(g, 14))
	} else if settings_text_scale(g) >= 1.25 {
		top = f32(ui_px(g, 20))
	}
	bottom := title_advance_headline_y(g, top) + f32(ui_px(g, 6))
	return {0, top - f32(ui_px(g, 4)), g.view.game_size.x, bottom - top + f32(ui_px(g, 8))}
}