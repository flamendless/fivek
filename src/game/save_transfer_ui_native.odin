#+build !js
package game

save_export_deliver_web :: proc(g: ^Game, b64: string) -> bool {
	_ = g
	_ = b64
	return false
}