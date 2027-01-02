#+build js
package game

import "core:c"
import "core:strings"

foreign import "env"

@(default_calling_convention="c")
foreign env {
	web_download_text_file :: proc(filename: cstring, body: cstring) ---
	web_clipboard_write_text :: proc(text: cstring) -> int ---
	web_trigger_save_file_import :: proc() ---
}

save_export_deliver_web :: proc(g: ^Game, b64: string) -> bool {
	if len(b64) == 0 {
		return false
	}
	cstr, err := strings.clone_to_cstring(b64, context.temp_allocator)
	if err != nil {
		return false
	}
	web_download_text_file("fivek_save_export.b64", cstr)
	web_clipboard_write_text(cstr)
	settings_flash_notice(g, "Save exported (download + clipboard)")
	return true
}