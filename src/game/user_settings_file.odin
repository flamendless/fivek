#+build !js
package game

import "core:log"
import "core:os"

SETTINGS_FILENAME :: "settings_fivek.json"

read_user_settings_blob_file :: proc() -> (data: []u8, ok: bool) {
	buf, err := os.read_entire_file_from_path(SETTINGS_FILENAME, context.allocator)
	if err != nil {
		return nil, false
	}
	return buf, true
}

write_user_settings_blob_file :: proc(payload: []u8) -> bool {
	err := os.write_entire_file(SETTINGS_FILENAME, payload)
	if err != nil {
		log.warnf("settings: write failed: %v", err)
		return false
	}
	return true
}