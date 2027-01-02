package game

import "core:strings"
import rl "vendor:raylib"
import "../theme"

DISCLAIMER_CONTINUE_DELAY: f32 = 4.0
DISCLAIMER_SKIP_DELAY: f32 = 1.0

DISCLAIMER_LINES: [7]cstring = {
	"Inspired by a biblical story,",
	"faithfully adapted with care.",
	"Gameplay may add imagined scenes and details",
	"to bring the account to life.",
	"The core story remains honored.",
	"We mean no offense or misinformation",
	"toward Scripture.",
}

DISCLAIMER_MAX_RENDER_LINES :: 16

Game_Disclaimer :: struct {
	elapsed: f32,
}

enter_disclaimer :: proc(g: ^Game) {
	g.mode = .Disclaimer
	g.disclaimer.elapsed = 0
}

disclaimer_prompt_delay :: proc(g: ^Game) -> f32 {
	if g.prefs.intro_seen {
		return DISCLAIMER_SKIP_DELAY
	}
	return DISCLAIMER_CONTINUE_DELAY
}

disclaimer_finish :: proc(g: ^Game) {
	if !g.prefs.intro_seen {
		g.prefs.intro_seen = true
		save_intro_seen()
	}
	g.mode = .Title
}

update_disclaimer :: proc(g: ^Game) {
	unlock_web_audio_if_needed()
	dt := rl.GetFrameTime()
	g.disclaimer.elapsed += dt

	if g.disclaimer.elapsed >= disclaimer_prompt_delay(g) && intro_skip_pressed() {
		disclaimer_finish(g)
	}
}

@(private = "file")
disclaimer_append_words :: proc(
	chunk: ^[256]u8,
	n: ^int,
	word: string,
	add_space: bool,
) {
	if add_space && n^ < len(chunk^) - 1 {
		chunk[n^] = ' '
		n^ += 1
	}
	if n^ + len(word) >= len(chunk^) {
		return
	}
	copy(chunk[n^:], word)
	n^ += len(word)
}

@(private = "file")
disclaimer_wrap_into :: proc(
	g: ^Game,
	text: cstring,
	font_size, spacing, max_w: f32,
	lines: ^[DISCLAIMER_MAX_RENDER_LINES]cstring,
	line_count: ^int,
	owned: ^[DISCLAIMER_MAX_RENDER_LINES]bool,
) {
	font := title_ui_font(g)
	words := strings.split(string(text), " ")
	defer delete(words)
	if len(words) == 0 {
		return
	}
	push_line :: proc(
		buf: []u8,
		n: int,
		lines: ^[DISCLAIMER_MAX_RENDER_LINES]cstring,
		line_count: ^int,
		owned: ^[DISCLAIMER_MAX_RENDER_LINES]bool,
	) {
		if n <= 0 || line_count^ >= DISCLAIMER_MAX_RENDER_LINES {
			return
		}
		lines[line_count^] = strings.clone_to_cstring(string(buf[:n]))
		owned[line_count^] = true
		line_count^ += 1
	}

	chunk: [256]u8
	n := 0
	for word in words {
		trial: [256]u8
		tn := n
		disclaimer_append_words(&trial, &tn, word, tn > 0)
		trial[tn] = 0
		tw := rl.MeasureTextEx(font, cstring(raw_data(trial[:])), font_size, spacing).x
		if tw > max_w && n > 0 {
			chunk[n] = 0
			push_line(chunk[:], n, lines, line_count, owned)
			n = 0
			disclaimer_append_words(&chunk, &n, word, false)
		} else {
			disclaimer_append_words(&chunk, &n, word, n > 0)
		}
	}
	if n > 0 {
		push_line(chunk[:], n, lines, line_count, owned)
	}
}

draw_disclaimer_line_centered :: proc(
	g: ^Game,
	text: cstring,
	y: f32,
	font_size, spacing: f32,
) {
	font := title_ui_font(g)
	w := rl.MeasureTextEx(font, text, font_size, spacing).x
	x := (g.view.game_size.x - w) * 0.5
	title_draw_text_outlined(font, text, {x, y}, font_size, spacing, title_text_outline_px(g), rl.WHITE, rl.BLACK)
}

draw_disclaimer_continue_hint :: proc(g: ^Game) {
	draw_bottom_center_hint(g, "Space / Enter / E - Continue")
}

draw_disclaimer :: proc(g: ^Game) {
	char_spacing := f32(ui_px(g, 2))
	line_gap := f32(ui_px(g, 10))
	side := f32(ui_px(g, 36))
	outline := f32(title_text_outline_px(g))
	max_w := g.view.game_size.x - side*2 - outline*4
	hint_reserve := f32(ui_px(g, 48))
	avail_h := g.view.game_size.y - hint_reserve

	body_design := 16.0 / settings_text_scale(g)
	body := f32(ui_font(g, i32(max(10.0, body_design))))
	lines: [DISCLAIMER_MAX_RENDER_LINES]cstring
	owned: [DISCLAIMER_MAX_RENDER_LINES]bool
	line_count := 0
	for _ in 0 ..< 12 {
		line_count = 0
		for i in 0 ..< DISCLAIMER_MAX_RENDER_LINES {
			if owned[i] {
				delete(lines[i])
				owned[i] = false
			}
		}
		for src in DISCLAIMER_LINES {
			disclaimer_wrap_into(g, src, body, char_spacing, max_w, &lines, &line_count, &owned)
		}
		if line_count == 0 {
			return
		}
		block_h := f32(line_count) * body + f32(line_count - 1) * line_gap
		fits_w := true
		for i in 0 ..< line_count {
			lw := rl.MeasureTextEx(title_ui_font(g), lines[i], body, char_spacing).x
			if lw+outline*2 > max_w {
				fits_w = false
				break
			}
		}
		if block_h <= avail_h && fits_w {
			break
		}
		body = max(f32(ui_font(g, 11)), body * 0.9)
	}
	defer for i in 0 ..< DISCLAIMER_MAX_RENDER_LINES {
		if owned[i] {
			delete(lines[i])
		}
	}
	if line_count == 0 {
		return
	}

	block_h := f32(line_count) * body + f32(line_count - 1) * line_gap
	y := (g.view.game_size.y - block_h) * 0.5

	rl.BeginMode2D(g.cameras.ui_camera)
	draw_title_pattern_bg(g)
	for i in 0 ..< line_count {
		draw_disclaimer_line_centered(g, lines[i], y, body, char_spacing)
		y += body + line_gap
	}
	if g.disclaimer.elapsed >= disclaimer_prompt_delay(g) {
		if g.prefs.intro_seen {
			draw_skip_hint(g)
		} else {
			draw_disclaimer_continue_hint(g)
		}
	}
	rl.EndMode2D()
}