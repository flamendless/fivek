#+build !js
package game

import "core:encoding/base64"
import "core:fmt"
import "core:os"

export_save_to_native_file :: proc(g: ^Game) -> bool {
	b64, ok := export_save_base64(g)
	if !ok {
		return false
	}
	err := os.write_entire_file(SAVE_EXPORT_FILENAME, transmute([]u8)b64)
	return err == nil
}

import_save_from_native_file :: proc(g: ^Game) -> bool {
	if !os.exists(SAVE_IMPORT_FILENAME) {
		return false
	}
	text, err := os.read_entire_file_from_path(SAVE_IMPORT_FILENAME, context.allocator)
	if err != nil {
		return false
	}
	defer delete(text)
	return import_save_base64(g, string(text))
}

read_save_bytes_from_path :: proc(path: string) -> ([]u8, bool) {
	data, err := os.read_entire_file_from_path(path, context.allocator)
	if err != nil {
		return nil, false
	}
	return data, true
}

write_save_backup_native :: proc(path: string) {
	if !os.exists(path) {
		return
	}
	if prev, err := os.read_entire_file_from_path(path, context.temp_allocator); err == nil {
		_ = os.write_entire_file(fmt.tprintf("%s.bak", path), prev)
	}
}

write_save_bytes_to_path :: proc(path: string, data: []u8) -> os.Error {
	return os.write_entire_file(path, data)
}