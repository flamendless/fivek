package game

import rl "vendor:raylib"

// Raylib's GetKeyName is unavailable on wasm; use a fixed QWERTY table everywhere
// so labels match and the web console stays quiet.
@(private = "file")
KEY_LETTER_NAMES: [26]cstring = {
	"A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
	"N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z",
}

@(private = "file")
KEY_DIGIT_NAMES: [10]cstring = {
	"0", "1", "2", "3", "4", "5", "6", "7", "8", "9",
}

keyboard_key_display :: proc(key: rl.KeyboardKey) -> cstring {
	k := int(key)
	if key >= .A && key <= .Z {
		return KEY_LETTER_NAMES[k - int(rl.KeyboardKey.A)]
	}
	if key >= .ZERO && key <= .NINE {
		return KEY_DIGIT_NAMES[k - int(rl.KeyboardKey.ZERO)]
	}
	#partial switch key {
	case .SPACE:
		return "Space"
	case .ENTER:
		return "Enter"
	case .ESCAPE:
		return "Esc"
	case .TAB:
		return "Tab"
	case .BACKSPACE:
		return "Backspace"
	case .DELETE:
		return "Del"
	case .INSERT:
		return "Ins"
	case .LEFT_SHIFT, .RIGHT_SHIFT:
		return "Shift"
	case .LEFT_CONTROL, .RIGHT_CONTROL:
		return "Ctrl"
	case .LEFT_ALT, .RIGHT_ALT:
		return "Alt"
	case .LEFT_SUPER, .RIGHT_SUPER:
		return "Meta"
	case .LEFT:
		return "Left"
	case .RIGHT:
		return "Right"
	case .UP:
		return "Up"
	case .DOWN:
		return "Down"
	case .PAGE_UP:
		return "PgUp"
	case .PAGE_DOWN:
		return "PgDn"
	case .HOME:
		return "Home"
	case .END:
		return "End"
	case .CAPS_LOCK:
		return "Caps"
	case .PAUSE:
		return "Pause"
	case .MINUS:
		return "-"
	case .EQUAL:
		return "="
	case .GRAVE:
		return "`"
	case .LEFT_BRACKET:
		return "["
	case .RIGHT_BRACKET:
		return "]"
	case .BACKSLASH:
		return "\\"
	case .SEMICOLON:
		return ";"
	case .APOSTROPHE:
		return "'"
	case .COMMA:
		return ","
	case .PERIOD:
		return "."
	case .SLASH:
		return "/"
	case .F1:
		return "F1"
	case .F2:
		return "F2"
	case .F3:
		return "F3"
	case .F4:
		return "F4"
	case .F5:
		return "F5"
	case .F6:
		return "F6"
	case .F7:
		return "F7"
	case .F8:
		return "F8"
	case .F9:
		return "F9"
	case .F10:
		return "F10"
	case .F11:
		return "F11"
	case .F12:
		return "F12"
	case .KP_0:
		return "Num0"
	case .KP_1:
		return "Num1"
	case .KP_2:
		return "Num2"
	case .KP_3:
		return "Num3"
	case .KP_4:
		return "Num4"
	case .KP_5:
		return "Num5"
	case .KP_6:
		return "Num6"
	case .KP_7:
		return "Num7"
	case .KP_8:
		return "Num8"
	case .KP_9:
		return "Num9"
	case .KP_ADD:
		return "Num+"
	case .KP_SUBTRACT:
		return "Num-"
	case .KP_MULTIPLY:
		return "Num*"
	case .KP_DIVIDE:
		return "Num/"
	case .KP_ENTER:
		return "NumEnter"
	case .KP_DECIMAL:
		return "Num."
	}
	return "?"
}