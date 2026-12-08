package assets

import "core:math"
import rl "vendor:raylib"

// ma9ici4n "Pixel Art Bird 16x16" sheet (128×48): fly row 1 cols 0–7; idle row 0 cols 6–7; eat row 2 cols 5–7.
BIRD_CELL :: 16.0
BIRD_ANIM_FPS :: 10.0
BIRD_FLY_FRAMES :: 8
BIRD_IDLE_FRAMES :: 2
BIRD_EAT_FRAMES :: 3

BIRD_FLY_ROW :: 1
BIRD_IDLE_ROW :: 0
BIRD_IDLE_COL :: 6
BIRD_EAT_ROW :: 2
BIRD_EAT_COL :: 5

bird_texture :: proc() -> rl.Texture2D {
	return peek_texture(BIRD_SHEET_PATH)
}

bird_ready :: proc() -> bool {
	return bird_texture().id != 0
}

bird_sheet_src :: proc(col, row: int) -> rl.Rectangle {
	return {
		f32(col) * BIRD_CELL,
		f32(row) * BIRD_CELL,
		BIRD_CELL,
		BIRD_CELL,
	}
}

bird_fly_frame_index :: proc(anim_t: f32) -> int {
	return int(anim_t * BIRD_ANIM_FPS) % BIRD_FLY_FRAMES
}

bird_idle_frame_index :: proc(anim_t: f32) -> int {
	return int(anim_t * BIRD_ANIM_FPS) % BIRD_IDLE_FRAMES
}

bird_eat_frame_index :: proc(anim_t: f32) -> int {
	return int(anim_t * BIRD_ANIM_FPS) % BIRD_EAT_FRAMES
}

bird_fly_src :: proc(frame: int) -> rl.Rectangle {
	col := math.clamp(frame, 0, BIRD_FLY_FRAMES - 1)
	return bird_sheet_src(col, BIRD_FLY_ROW)
}

bird_idle_src :: proc(frame: int) -> rl.Rectangle {
	col := BIRD_IDLE_COL + math.clamp(frame, 0, BIRD_IDLE_FRAMES - 1)
	return bird_sheet_src(col, BIRD_IDLE_ROW)
}

bird_eat_src :: proc(frame: int) -> rl.Rectangle {
	col := BIRD_EAT_COL + math.clamp(frame, 0, BIRD_EAT_FRAMES - 1)
	return bird_sheet_src(col, BIRD_EAT_ROW)
}

draw_bird :: proc(center: rl.Vector2, src: rl.Rectangle, draw_size: f32, flip_x: bool) {
	tex := bird_texture()
	if tex.id == 0 {
		return
	}
	half := draw_size * 0.5
	dest := rl.Rectangle{center.x - half, center.y - half, draw_size, draw_size}
	if flip_x {
		dest.width = -dest.width
	}
	origin := rl.Vector2{half, half}
	rl.DrawTexturePro(tex, src, dest, origin, 0, rl.WHITE)
}