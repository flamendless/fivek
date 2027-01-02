package game

import "core:strings"

perform_save_export :: proc(g: ^Game) {
	b64, ok := export_save_base64(g)
	if !ok {
		settings_flash_notice(g, "No save found to export")
		return
	}
	when ODIN_OS == .JS {
		if save_export_deliver_web(g, b64) {
			return
		}
		settings_flash_notice(g, "Export failed")
		return
	}
	when ODIN_OS != .JS {
		if export_save_to_native_file(g) {
			settings_flash_notice(g, "Wrote fivek_save_export.b64")
		} else {
			settings_flash_notice(g, "Export failed")
		}
	}
}

perform_save_import_from_buffer :: proc(g: ^Game) {
	if g.title.import_buf_len <= 0 {
		settings_flash_notice(g, "Paste or upload save text first")
		return
	}
	text := string(g.title.import_buf[:g.title.import_buf_len])
	if import_save_base64(g, text) {
		g.title.save_import_open = false
		g.title.import_buf_len = 0
		settings_flash_notice(g, "Save imported — use Continue on title")
	} else {
		settings_flash_notice(g, "Import failed — check the save text")
	}
}

perform_save_import_native_file :: proc(g: ^Game) {
	when ODIN_OS == .JS {
		settings_flash_notice(g, "Use Import from file in browser")
		return
	}
	when ODIN_OS != .JS {
		if import_save_from_native_file(g) {
			settings_flash_notice(g, "Imported fivek_import.b64")
		} else {
			settings_flash_notice(g, "Missing or invalid fivek_import.b64")
		}
	}
}

append_import_char :: proc(g: ^Game, ch: u8) {
	if g.title.import_buf_len >= len(g.title.import_buf) {
		return
	}
	g.title.import_buf[g.title.import_buf_len] = ch
	g.title.import_buf_len += 1
}

receive_import_text :: proc(g: ^Game, text: string) {
	trimmed := strings.trim_space(text)
	if len(trimmed) == 0 {
		return
	}
	n := min(len(trimmed), len(g.title.import_buf))
	copy(g.title.import_buf[:n], trimmed[:n])
	g.title.import_buf_len = n
	g.title.save_import_open = true
}