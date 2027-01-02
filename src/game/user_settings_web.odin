#+build js
package game

import "core:c"
import "core:encoding/base64"
import "core:strings"
import "core:log"

foreign import "env"

@(default_calling_convention="c")
foreign env {
	fivek_settings_storage_get_len :: proc() -> int ---
	fivek_settings_storage_get :: proc(buf: [^]u8, max_len: int) -> int ---
	fivek_settings_storage_set :: proc(data: cstring) -> c.int ---
}

read_user_settings_blob_web :: proc() -> (data: []u8, ok: bool) {
	n := fivek_settings_storage_get_len()
	if n <= 0 {
		return nil, false
	}
	text_buf := make([]u8, n + 1)
	defer delete(text_buf)
	got := fivek_settings_storage_get(raw_data(text_buf), len(text_buf))
	if got <= 0 {
		return nil, false
	}
	b64 := string(text_buf[:got])
	raw, dec_err := base64.decode(b64, allocator = context.allocator)
	if dec_err != nil {
		return nil, false
	}
	return raw, true
}

write_user_settings_blob_web :: proc(payload: []u8) -> bool {
	b64, enc_err := base64.encode(payload)
	if enc_err != nil {
		return false
	}
	cstr, cstr_err := strings.clone_to_cstring(b64, context.temp_allocator)
	if cstr_err != nil {
		return false
	}
	if fivek_settings_storage_set(cstr) != 1 {
		log.warn("settings: localStorage set failed")
		return false
	}
	return true
}