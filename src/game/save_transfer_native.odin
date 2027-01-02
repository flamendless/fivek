#+build !js
package game

read_web_save_raw :: proc() -> ([]u8, bool) {
	return nil, false
}

write_web_save_raw :: proc(data: []u8) -> bool {
	_ = data
	return false
}