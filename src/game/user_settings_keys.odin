package game

import rl "vendor:raylib"

Remap_Slot :: enum {
	None,
	Fish,
	Bread,
	Interact,
	Left,
	Right,
	Pause,
}

REMAP_SLOT_COUNT :: int(Remap_Slot.Pause)

remap_slot_label :: proc(slot: Remap_Slot) -> cstring {
	switch slot {
	case .Fish:
		return "Give fish"
	case .Bread:
		return "Give bread"
	case .Interact:
		return "Interact (E)"
	case .Left:
		return "Walk left"
	case .Right:
		return "Walk right"
	case .Pause:
		return "Pause"
	case .None:
		return ""
	}
	return ""
}

settings_key_for_slot :: proc(s: ^User_Settings, slot: Remap_Slot) -> ^rl.KeyboardKey {
	switch slot {
	case .Fish:
		return &s.key_fish
	case .Bread:
		return &s.key_bread
	case .Interact:
		return &s.key_interact
	case .Left:
		return &s.key_left
	case .Right:
		return &s.key_right
	case .Pause:
		return &s.key_pause
	case .None:
		return nil
	}
	return nil
}

remap_slot_for_key :: proc(s: User_Settings, key: rl.KeyboardKey) -> Remap_Slot {
	settings := s
	for i in 1 ..= REMAP_SLOT_COUNT {
		slot := Remap_Slot(i)
		if settings_key_for_slot(&settings, slot)^ == key {
			return slot
		}
	}
	return .None
}

keyboard_key_display :: proc(key: rl.KeyboardKey) -> cstring {
	name := rl.GetKeyName(key)
	if name != "" {
		return name
	}
	#partial switch key {
	case .SPACE:
		return "Space"
	case .ENTER:
		return "Enter"
	case .ESCAPE:
		return "Esc"
	case .LEFT_SHIFT, .RIGHT_SHIFT:
		return "Shift"
	case .LEFT_CONTROL:
		return "Ctrl"
	case .LEFT_ALT:
		return "Alt"
	case .TAB:
		return "Tab"
	}
	return "?"
}

remap_key_is_reserved :: proc(key: rl.KeyboardKey) -> bool {
	return key == .ESCAPE || key == .KEY_NULL
}

assign_remap_key :: proc(g: ^Game, slot: Remap_Slot, key: rl.KeyboardKey) -> bool {
	if slot == .None || remap_key_is_reserved(key) {
		settings_flash_notice(g, "That key cannot be bound")
		return false
	}
	target := settings_key_for_slot(&g.user_settings, slot)
	if target == nil {
		return false
	}
	other := remap_slot_for_key(g.user_settings, key)
	if other != .None && other != slot {
		other_ptr := settings_key_for_slot(&g.user_settings, other)
		if other_ptr != nil {
			other_ptr^ = target^
		}
	}
	target^ = key
	clamp_settings(&g.user_settings)
	save_user_settings(g.user_settings)
	settings_flash_notice(g, "Key updated")
	return true
}

reset_user_settings_keys :: proc(g: ^Game) {
	defs := user_settings_defaults()
	g.user_settings.key_fish = defs.key_fish
	g.user_settings.key_bread = defs.key_bread
	g.user_settings.key_interact = defs.key_interact
	g.user_settings.key_left = defs.key_left
	g.user_settings.key_right = defs.key_right
	g.user_settings.key_pause = defs.key_pause
	save_user_settings(g.user_settings)
	settings_flash_notice(g, "Controls reset to defaults")
}

settings_flash_notice :: proc(g: ^Game, msg: cstring) {
	g.title.settings_notice = msg
	g.title.settings_notice_t = 2.5
}

tick_settings_notice :: proc(g: ^Game, dt: f32) {
	if g.title.settings_notice_t > 0 {
		g.title.settings_notice_t -= dt
		if g.title.settings_notice_t <= 0 {
			g.title.settings_notice_t = 0
			g.title.settings_notice = ""
		}
	}
}