package game

import "core:encoding/base64"
import "core:log"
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
		return read_save_bytes_from_path(path)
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
		write_save_backup_native(path)
		path_err := write_save_bytes_to_path(path, data)
		if path_err != nil {
			log.warnf("import: write failed %v", path_err)
			return false
		}
	}
	log.info("import: save applied")
	return true
}