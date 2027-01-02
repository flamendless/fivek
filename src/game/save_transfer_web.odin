#+build js
package game

import "core:c"
import "core:encoding/base64"
import "core:strings"

read_web_save_raw :: proc() -> ([]u8, bool) {
	n := fivek_web_storage_get_len()
	if n <= 0 {
		return nil, false
	}
	text_buf := make([]u8, n + 1)
	defer delete(text_buf)
	got := fivek_web_storage_get(raw_data(text_buf), len(text_buf))
	if got <= 0 {
		return nil, false
	}
	b64 := string(text_buf[:got])
	data, dec_err := base64.decode(b64, allocator = context.allocator)
	if dec_err != nil {
		return nil, false
	}
	return data, true
}

write_web_save_raw :: proc(data: []u8) -> bool {
	b64, err := base64.encode(data)
	if err != nil {
		return false
	}
	cstr, cstr_err := strings.clone_to_cstring(b64, context.temp_allocator)
	if cstr_err != nil {
		return false
	}
	fivek_web_storage_set(cstr)
	return true
}