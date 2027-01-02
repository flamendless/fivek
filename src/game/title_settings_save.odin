package game

import "core:fmt"
import rl "vendor:raylib"
import "../assets"
import ui_assets "../ui"
import "../theme"

SAVE_ACTION_EXPORT :: 0
SAVE_ACTION_IMPORT_FILE :: 1
SAVE_ACTION_IMPORT_TEXT :: 2

settings_save_action_y :: proc(g: ^Game, action: int) -> f32 {
	base := settings_content_top(g)
	step := f32(ui_px(g, 36))
	return base + f32(action) * step
}

settings_save_action_bounds :: proc(g: ^Game, action: int) -> rl.Rectangle {
	labels := [3]cstring{"Export save", "Import from file", "Import from text"}
	y := settings_save_action_y(g, action)
	return title_menu_button_bounds(
		g,
		labels[action],
		y,
		f32(title_font_size(g, 18)),
		title_char_spacing(g, 1),
	)
}

save_action_label :: proc(action: int) -> cstring {
	switch action {
	case SAVE_ACTION_EXPORT:
		return "Export save"
	case SAVE_ACTION_IMPORT_FILE:
		return "Import from file"
	case SAVE_ACTION_IMPORT_TEXT:
		return "Import from text"
	}
	return ""
}

trigger_save_import_file :: proc(g: ^Game) {
	when ODIN_OS == .JS {
		web_trigger_save_file_import()
		settings_flash_notice(g, "Choose a save text file")
	} else {
		perform_save_import_native_file(g)
	}
}

update_title_settings_save :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) -> bool {
	g.title.hovered_save_action = -1
	for action in 0 ..< 3 {
		bounds := settings_save_action_bounds(g, action)
		if rl.CheckCollisionPointRec(mouse, bounds) {
			g.title.hovered_save_action = action
			if clicked {
				switch action {
				case SAVE_ACTION_EXPORT:
					perform_save_export(g)
				case SAVE_ACTION_IMPORT_FILE:
					trigger_save_import_file(g)
				case SAVE_ACTION_IMPORT_TEXT:
					g.title.save_import_open = true
					g.title.import_buf_len = 0
					settings_flash_notice(g, "Paste save text, then Apply")
				}
				return true
			}
		}
	}
	hint_y := settings_save_action_y(g, 3) + f32(ui_px(g, 8))
	when ODIN_OS != .JS {
		_ = hint_y
	}
	return false
}

update_save_import_overlay :: proc(g: ^Game, mouse: rl.Vector2, clicked: bool) {
	if rl.IsKeyPressed(.ESCAPE) || nav_back_pressed() {
		g.title.save_import_open = false
		g.title.import_buf_len = 0
		return
	}
	for ch := rl.GetCharPressed(); ch != 0; ch = rl.GetCharPressed() {
		if ch >= 32 && ch < 127 {
			append_import_char(g, u8(ch))
		}
	}
	if rl.IsKeyPressed(.BACKSPACE) && g.title.import_buf_len > 0 {
		g.title.import_buf_len -= 1
	}
	if rl.IsKeyPressed(.ENTER) && (rl.IsKeyDown(.LEFT_CONTROL) || rl.IsKeyDown(.RIGHT_CONTROL)) {
		perform_save_import_from_buffer(g)
	}
	apply_y := g.view.game_size.y * 0.5 + f32(ui_px(g, 60))
	apply_bounds := title_menu_button_bounds(
		g,
		"Apply import",
		apply_y,
		f32(title_font_size(g, 18)),
		title_char_spacing(g, 1),
	)
	cancel_y := apply_y + f32(ui_px(g, 36))
	cancel_bounds := title_menu_button_bounds(
		g,
		"Cancel",
		cancel_y,
		f32(title_font_size(g, 18)),
		title_char_spacing(g, 1),
	)
	g.title.hovered_save_action = -1
	if rl.CheckCollisionPointRec(mouse, apply_bounds) {
		g.title.hovered_save_action = 200
		if clicked {
			perform_save_import_from_buffer(g)
		}
	}
	if rl.CheckCollisionPointRec(mouse, cancel_bounds) {
		g.title.hovered_save_action = 201
		if clicked {
			g.title.save_import_open = false
			g.title.import_buf_len = 0
		}
	}
}

draw_save_import_overlay :: proc(g: ^Game) {
	rl.DrawRectangle(0, 0, i32(g.view.game_size.x), i32(g.view.game_size.y), theme.OVERLAY_SCRIM_180)
	title_draw_centered(
		g,
		"Import save text",
		f32(ui_px(g, 108)),
		title_font_size(g, 22),
		title_char_spacing(g, 1),
		rl.WHITE,
	)
	font := ui_font(g, 12)
	status: cstring = "Paste with Ctrl+V, Backspace edits, Ctrl+Enter applies"
	rl.DrawText(status, ui_px(g, 24), i32(g.view.game_size.y*0.5-f32(ui_px(g, 48))), font, rl.GRAY)
	len_line := fmt.ctprintf("%d characters loaded", g.title.import_buf_len)
	rl.DrawText(len_line, ui_px(g, 24), i32(g.view.game_size.y*0.5-f32(ui_px(g, 32))), font, rl.LIGHTGRAY)
	if g.title.import_buf_len > 0 {
		preview_w := g.view.game_size.x - f32(ui_px(g, 48))
		buf: [128]u8
		n := min(g.title.import_buf_len, len(buf) - 4)
		copy(buf[:], g.title.import_buf[:n])
		buf[n] = 0
		for n > 8 {
			line := cstring(raw_data(buf[:]))
			if f32(rl.MeasureText(line, font)) <= preview_w {
				break
			}
			buf[n - 1] = '.'
			buf[n - 2] = '.'
			buf[n - 3] = '.'
			n -= 1
		}
		rl.DrawText(cstring(raw_data(buf[:n])), ui_px(g, 24), i32(g.view.game_size.y*0.5), font, rl.WHITE)
	}
	apply_y := g.view.game_size.y * 0.5 + f32(ui_px(g, 60))
	overlay_labels := [2]cstring{"Apply import", "Cancel"}
	for i in 0 ..< 2 {
		pair := overlay_labels[i]
		y := apply_y + f32(i) * f32(ui_px(g, 36))
		bounds := title_menu_button_bounds(
			g,
			pair,
			y,
			f32(title_font_size(g, 18)),
			title_char_spacing(g, 1),
		)
		btn: assets.Cozy_Button = .Normal
		hover_id := 200 + i
		if g.title.hovered_save_action == hover_id {
			btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
		}
		ui_assets.draw_wood_button(btn, bounds)
		title_draw_centered(g, pair, y, title_font_size(g, 18), title_char_spacing(g, 1), theme.TEXT_INK)
	}
}

draw_title_settings_save :: proc(g: ^Game) {
	for action in 0 ..< 3 {
		y := settings_save_action_y(g, action)
		bounds := settings_save_action_bounds(g, action)
		btn: assets.Cozy_Button = .Normal
		if g.title.hovered_save_action == action {
			btn = rl.IsMouseButtonDown(.LEFT) ? .Pressed : .Hover
		}
		ui_assets.draw_wood_button(btn, bounds)
		title_draw_centered(
			g,
			save_action_label(action),
			y,
			title_font_size(g, 18),
			title_char_spacing(g, 1),
			theme.TEXT_INK,
		)
	}
	font := ui_font(g, 12)
	hint: cstring
	when ODIN_OS == .JS {
		hint = "Export downloads fivek_save_export.b64 and copies to clipboard"
	} else {
		hint = "Export writes save file; drop import text as fivek_import.b64"
	}
	hy := settings_save_action_y(g, 3)
	rl.DrawText(hint, ui_px(g, 20), i32(hy), font, rl.LIGHTGRAY)
}