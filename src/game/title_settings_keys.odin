package game

import rl "vendor:raylib"
import "../assets"
import ui_assets "../ui"
import "../theme"

KEY_ROW_COUNT :: REMAP_SLOT_COUNT

settings_key_row_y :: proc(g: ^Game, row: int) -> f32 {
	base := settings_content_top(g)
	row_step := settings_keys_row_step(g)
	return base + f32(row) * row_step
}

@(private = "file")
settings_keys_row_step :: proc(g: ^Game) -> f32 {
	font := ui_font(g, 14)
	gap := f32(ui_px(g, 8))
	return f32(font) + gap + f32(ui_px(g, 4))
}

settings_key_chip_bounds :: proc(g: ^Game, key_y: f32, key_label: cstring) -> rl.Rectangle {
	font := ui_font(g, 14)
	pad_x := f32(ui_px(g, 10))
	pad_y := f32(ui_px(g, 4))
	kw := f32(rl.MeasureText(key_label, font))
	kh := f32(font)
	cx := g.view.game_size.x * 0.5 + f32(ui_px(g, 80))
	return {cx - (kw + pad_x * 2) * 0.5, key_y, kw + pad_x * 2, kh + pad_y * 2}
}

settings_key_row_hit :: proc(g: ^Game, row: int, mouse: rl.Vector2) -> bool {
	y := settings_key_row_y(g, row)
	slot := Remap_Slot(row + 1)
	key := settings_key_for_slot(&g.user_settings, slot)^
	chip := settings_key_chip_bounds(g, y, keyboard_key_display(key))
	pad := f32(ui_px(g, 6))
	expand := rl.Rectangle{chip.x - pad, chip.y - pad, chip.width + pad * 2, chip.height + pad * 2}
	return rl.CheckCollisionPointRec(mouse, expand)
}

update_title_settings_keys :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) -> bool {
	g.title.hovered_key_row = -1
	if g.title.key_remap_waiting != .None {
		return true
	}
	for row in 0 ..< KEY_ROW_COUNT {
		if settings_key_row_hit(g, row, mouse) {
			g.title.hovered_key_row = row
			if clicked {
				g.title.key_remap_waiting = Remap_Slot(row + 1)
				settings_flash_notice(g, "Press a key (Esc to cancel)")
				return true
			}
		}
	}
	reset_y := settings_key_row_y(g, KEY_ROW_COUNT) + settings_keys_row_step(g)
	reset_bounds := title_menu_button_bounds(
		g,
		"Reset to defaults",
		reset_y,
		f32(title_font_size(g, 18)),
		title_char_spacing(g, 1),
	)
	if rl.CheckCollisionPointRec(mouse, reset_bounds) {
		g.title.hovered_save_action = 100
		if clicked {
			reset_user_settings_keys(g)
			return true
		}
	}
	return false
}

update_key_remap_listen :: proc(g: ^Game) -> bool {
	if g.title.key_remap_waiting == .None {
		return false
	}
	key := rl.GetKeyPressed()
	for key != .KEY_NULL {
		if key == .ESCAPE {
			g.title.key_remap_waiting = .None
			settings_flash_notice(g, "Remap cancelled")
			return true
		}
		assign_remap_key(g, g.title.key_remap_waiting, key)
		g.title.key_remap_waiting = .None
		return true
	}
	return true
}

draw_title_settings_keys :: proc(g: ^Game) {
	font := ui_font(g, 14)
	for row in 0 ..< KEY_ROW_COUNT {
		slot := Remap_Slot(row + 1)
		y := settings_key_row_y(g, row)
		label := remap_slot_label(slot)
		lw := f32(rl.MeasureText(label, font))
		lx := g.view.game_size.x * 0.5 - f32(ui_px(g, 120))
		rl.DrawText(label, i32(lx), i32(y), font, rl.WHITE)
		key := settings_key_for_slot(&g.user_settings, slot)^
		chip_label := keyboard_key_display(key)
		chip := settings_key_chip_bounds(g, y, chip_label)
		btn: assets.Cozy_Button = .Normal
		if g.title.key_remap_waiting == slot {
			btn = .Pressed
		} else if g.title.hovered_key_row == row {
			btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
		}
		ui_assets.draw_wood_button(btn, chip)
		tw := rl.MeasureText(chip_label, font)
		tx := i32(chip.x + (chip.width - f32(tw)) * 0.5)
		ty := i32(chip.y + (chip.height - f32(font)) * 0.5)
		rl.DrawText(chip_label, tx, ty, font, theme.TEXT_INK)
		_ = lw
	}
	if g.title.key_remap_waiting != .None {
		prompt_y := settings_key_row_y(g, KEY_ROW_COUNT)
		title_draw_centered(
			g,
			"Listening for input...",
			prompt_y,
			title_font_size(g, 18),
			title_char_spacing(g, 1),
			rl.YELLOW,
		)
	}
	reset_y := settings_key_row_y(g, KEY_ROW_COUNT) + settings_keys_row_step(g) * 1.25
	reset_bounds := title_menu_button_bounds(
		g,
		"Reset to defaults",
		reset_y,
		f32(title_font_size(g, 18)),
		title_char_spacing(g, 1),
	)
	btn: assets.Cozy_Button = .Normal
	if g.title.hovered_save_action == 100 {
		btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
	}
	ui_assets.draw_wood_button(btn, reset_bounds)
	title_draw_centered(
		g,
		"Reset to defaults",
		reset_y,
		title_font_size(g, 18),
		title_char_spacing(g, 1),
		theme.TEXT_INK,
	)
}