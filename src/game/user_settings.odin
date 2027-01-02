package game

import "core:log"
import "core:mem"
import rl "vendor:raylib"

SETTINGS_MAGIC :: [4]u8 {'5', 'K', 'S', '1'}
SETTINGS_BLOB_LEN :: 64

User_Settings :: struct {
	music_volume:    f32,
	sfx_volume:      f32,
	mute:            bool,
	text_scale:      f32,
	reduced_motion:  bool,
	serve_hold_both: bool,
	gamepad_enabled: bool,
	key_fish:        rl.KeyboardKey,
	key_bread:       rl.KeyboardKey,
	key_interact:    rl.KeyboardKey,
	key_left:        rl.KeyboardKey,
	key_right:       rl.KeyboardKey,
	key_pause:       rl.KeyboardKey,
}

user_settings_defaults :: proc() -> User_Settings {
	return User_Settings{
		music_volume = 0.7,
		sfx_volume = 0.85,
		mute = false,
		text_scale = 1.0,
		reduced_motion = false,
		serve_hold_both = false,
		gamepad_enabled = true,
		key_fish = .F,
		key_bread = .B,
		key_interact = .E,
		key_left = .A,
		key_right = .D,
		key_pause = .P,
	}
}

clamp_settings :: proc(s: ^User_Settings) {
	s.music_volume = clamp(s.music_volume, 0, 1)
	s.sfx_volume = clamp(s.sfx_volume, 0, 1)
	if s.text_scale < 1.0 {
		s.text_scale = 1.0
	}
	if s.text_scale > 1.6 {
		s.text_scale = 1.6
	}
}

settings_text_scale :: proc(g: ^Game) -> f32 {
	return g.user_settings.text_scale
}

@(private = "file")
Settings_Blob :: struct #packed {
	magic:           [4]u8,
	music_volume:    f32,
	sfx_volume:      f32,
	mute:            bool,
	text_scale:      f32,
	reduced_motion:  bool,
	serve_hold_both: bool,
	gamepad_enabled: bool,
	key_fish:        rl.KeyboardKey,
	key_bread:       rl.KeyboardKey,
	key_interact:    rl.KeyboardKey,
	key_left:        rl.KeyboardKey,
	key_right:       rl.KeyboardKey,
	key_pause:       rl.KeyboardKey,
}

encode_user_settings :: proc(s: User_Settings, buf: ^[SETTINGS_BLOB_LEN]u8) {
	settings := s
	clamp_settings(&settings)
	buf^ = {}
	b := cast(^Settings_Blob)raw_data(buf)
	b^ = Settings_Blob{
		magic = SETTINGS_MAGIC,
		music_volume = settings.music_volume,
		sfx_volume = settings.sfx_volume,
		mute = settings.mute,
		text_scale = settings.text_scale,
		reduced_motion = settings.reduced_motion,
		serve_hold_both = settings.serve_hold_both,
		gamepad_enabled = settings.gamepad_enabled,
		key_fish = settings.key_fish,
		key_bread = settings.key_bread,
		key_interact = settings.key_interact,
		key_left = settings.key_left,
		key_right = settings.key_right,
		key_pause = settings.key_pause,
	}
}

decode_user_settings :: proc(buf: []u8) -> (User_Settings, bool) {
	if len(buf) < size_of(Settings_Blob) {
		return user_settings_defaults(), false
	}
	b := (cast(^Settings_Blob)raw_data(buf))^
	if b.magic != SETTINGS_MAGIC {
		return user_settings_defaults(), false
	}
	out := User_Settings{
		music_volume = b.music_volume,
		sfx_volume = b.sfx_volume,
		mute = b.mute,
		text_scale = b.text_scale,
		reduced_motion = b.reduced_motion,
		serve_hold_both = b.serve_hold_both,
		gamepad_enabled = b.gamepad_enabled,
		key_fish = b.key_fish,
		key_bread = b.key_bread,
		key_interact = b.key_interact,
		key_left = b.key_left,
		key_right = b.key_right,
		key_pause = b.key_pause,
	}
	clamp_settings(&out)
	return out, true
}

load_user_settings :: proc() -> User_Settings {
	raw, ok := read_user_settings_blob()
	if !ok {
		return user_settings_defaults()
	}
	defer delete(raw)
	out, dec_ok := decode_user_settings(raw)
	if !dec_ok {
		log.warn("settings: corrupt blob, using defaults")
		return user_settings_defaults()
	}
	return out
}

save_user_settings :: proc(s: User_Settings) -> bool {
	buf: [SETTINGS_BLOB_LEN]u8
	encode_user_settings(s, &buf)
	return write_user_settings_blob(buf[:size_of(Settings_Blob)])
}

read_user_settings_blob :: proc() -> (data: []u8, ok: bool) {
	when ODIN_OS == .JS {
		return read_user_settings_blob_web()
	} else {
		return read_user_settings_blob_file()
	}
}

write_user_settings_blob :: proc(data: []u8) -> bool {
	when ODIN_OS == .JS {
		return write_user_settings_blob_web(data)
	} else {
		return write_user_settings_blob_file(data)
	}
}