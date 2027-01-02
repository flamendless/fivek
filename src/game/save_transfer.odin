package game

import "core:encoding/base64"
import "core:fmt"
import "core:log"
import "core:os"
import "core:strings"
SAVE_EXPORT_FILENAME :: "fivek_save_export.b64"
SAVE_IMPORT_FILENAME :: "fivek_import.b64"

build_save_blob_from_disk :: proc(path: string) -> ([]u8, bool) {
	if !save_exists(path) {
		return nil, false
	}
	when ODIN_OS == .JS {
		raw, ok := read_web_save_raw()
		return raw, ok
	} else {
		data, err := os.read_entire_file_from_path(path, context.allocator)
		if err != nil {
			return nil, false
		}
		return data, true
	}
}

export_save_base64 :: proc(g: ^Game) -> (b64: string, ok: bool) {
	when ODIN_OS == .JS {
		raw, got := read_web_save_raw()
		if !got || len(raw) == 0 {
			return "", false
		}
		defer delete(raw)
		if b, err := base64.encode(raw); err == nil {
			return b, true
		}
		return "", false
	} else {
		path := g.persist.save_path
		if path == "" {
			path = SAVE_FILENAME
		}
		data, got := build_save_blob_from_disk(path)
		if !got {
			return "", false
		}
		defer delete(data)
		if b, err := base64.encode(data); err == nil {
			return b, true
		}
		return "", false
	}
}

import_save_base64 :: proc(g: ^Game, b64_in: string) -> bool {
	b64 := strings.trim_space(b64_in)
	if len(b64) == 0 {
		return false
	}
	data, err := base64.decode(b64, allocator = context.allocator)
	if err != nil {
		log.warn("import: invalid base64")
		return false
	}
	defer delete(data)

	path := g.persist.save_path
	if path == "" {
		path = SAVE_FILENAME
	}

	header_size := size_of(Save_Header)
	if len(data) < header_size {
		return false
	}
	header := (cast(^Save_Header)raw_data(data))^
	if header.version != SAVE_VERSION {
		log.warnf("import: unsupported version %d", header.version)
		return false
	}

	when ODIN_OS == .JS {
		if !write_web_save_raw(data) {
			return false
		}
	} else {
		if os.exists(path) {
			if prev, err := os.read_entire_file_from_path(path, context.temp_allocator); err == nil {
				_ = os.write_entire_file(fmt.tprintf("%s.bak", path), prev)
			}
		}
		if err := os.write_entire_file(path, data); err != nil {
			log.warnf("import: write failed %v", err)
			return false
		}
	}
	log.info("import: save applied")
	return true
}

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