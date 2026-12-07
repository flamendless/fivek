package game

import "../person"
import rl "vendor:raylib"
import "../input"
import "../theme"
import ui_assets "../ui"
import w "../world"

DOVE_MAP_CELL_PAD_DESIGN :: 2
DOVE_MAP_PANEL_PAD_DESIGN :: 16

@(private = "file")
dove_map_layout :: proc(g: ^Game) -> (panel, strip: rl.Rectangle, cell_w, cell_h: f32) {
	if g.scene.level == nil {
		return
	}
	cc := g.scene.level.chunk_count
	pad := f32(ui_px(g, DOVE_MAP_PANEL_PAD_DESIGN))
	gap := f32(ui_px(g, DOVE_MAP_CELL_PAD_DESIGN))
	max_strip_w := g.view.game_size.x - pad * 2
	cell_w = min(28, (max_strip_w - f32(cc - 1) * gap) / f32(cc))
	cell_w = max(cell_w, 6)
	cell_h = cell_w * 0.75
	strip_w := f32(cc)*cell_w + f32(cc - 1) * gap
	strip_h := cell_h + f32(ui_px(g, 24))
	panel_w := strip_w + pad * 2
	panel_h := strip_h + pad * 2 + f32(ui_px(g, 36))
	panel = {
		(g.view.game_size.x - panel_w) * 0.5,
		(g.view.game_size.y - panel_h) * 0.5,
		panel_w,
		panel_h,
	}
	content := ui_assets.wood_panel_content(panel, 0)
	strip = {
		content.x + (content.width - strip_w) * 0.5,
		content.y + f32(ui_px(g, 8)),
		strip_w,
		strip_h,
	}
	return
}

@(private = "file")
dove_map_chunk_at :: proc(strip: rl.Rectangle, cell_w, gap: f32, chunk_count: int, mouse_x: f32) -> int {
	if chunk_count <= 0 || cell_w <= 0 {
		return -1
	}
	if mouse_x < strip.x {
		return -1
	}
	step := cell_w + gap
	local := mouse_x - strip.x
	idx := int(local / step)
	if idx < 0 || idx >= chunk_count {
		return -1
	}
	cell_x := strip.x + f32(idx) * step
	if mouse_x > cell_x + cell_w {
		return -1
	}
	return idx
}

dove_map_cell_bounds :: proc(strip: rl.Rectangle, cell_w, cell_h, gap: f32, idx: int) -> rl.Rectangle {
	return {
		strip.x + f32(idx) * (cell_w + gap),
		strip.y,
		cell_w,
		cell_h,
	}
}

update_dove_fly_map :: proc(g: ^Game) {
	if !g.dove.fly_ui_open || g.scene.level == nil {
		return
	}
	panel, strip, cell_w, cell_h := dove_map_layout(g)
	gap := f32(ui_px(g, DOVE_MAP_CELL_PAD_DESIGN))
	cc := g.scene.level.chunk_count
	mouse := ui_mouse_game_pos(g)
	g.dove.fly_hover_chunk = -1
	if rl.CheckCollisionPointRec(mouse, panel) {
		g.dove.fly_hover_chunk = dove_map_chunk_at(strip, cell_w, gap, cc, mouse.x)
	}
	if input.key_pressed(.ESCAPE) {
		g.dove.fly_ui_open = false
		return
	}
	cur := player_chunk(g)
	if input.key_pressed(.LEFT) || input.key_pressed(.A) {
		g.dove.fly_select_chunk = dove_map_prev_eligible(g, g.dove.fly_select_chunk, -1)
	}
	if input.key_pressed(.RIGHT) || input.key_pressed(.D) {
		g.dove.fly_select_chunk = dove_map_prev_eligible(g, g.dove.fly_select_chunk, 1)
	}
	if g.dove.fly_hover_chunk >= 0 && can_fly_to_chunk(g, g.dove.fly_hover_chunk) {
		g.dove.fly_select_chunk = g.dove.fly_hover_chunk
	}
	if g.dove.fly_select_chunk < 0 || !can_fly_to_chunk(g, g.dove.fly_select_chunk) {
		g.dove.fly_select_chunk = first_fly_dest_chunk(g)
	}
	confirm := input.key_pressed(.ENTER) || input.key_pressed(.SPACE) || input.key_pressed(.E)
	if rl.IsMouseButtonPressed(.LEFT) {
		if g.dove.fly_hover_chunk >= 0 && can_fly_to_chunk(g, g.dove.fly_hover_chunk) {
			begin_fly_to_chunk(g, g.dove.fly_hover_chunk)
		}
	} else if confirm && g.dove.fly_select_chunk >= 0 && can_fly_to_chunk(g, g.dove.fly_select_chunk) {
		begin_fly_to_chunk(g, g.dove.fly_select_chunk)
	}
	_ = cur
	_ = cell_h
}

@(private = "file")
dove_map_prev_eligible :: proc(g: ^Game, from: int, dir: int) -> int {
	if g.scene.level == nil {
		return -1
	}
	cc := g.scene.level.chunk_count
	if cc <= 0 {
		return -1
	}
	start := from
	if start < 0 {
		start = 0
	}
	if start >= cc {
		start = cc - 1
	}
	for _ in 0 ..< cc {
		start += dir
		if start < 0 {
			start = cc - 1
		}
		if start >= cc {
			start = 0
		}
		if can_fly_to_chunk(g, start) {
			return start
		}
	}
	return -1
}

draw_dove_fly_map :: proc(g: ^Game) {
	if !g.dove.fly_ui_open || g.scene.level == nil {
		return
	}
	cc := g.scene.level.chunk_count
	panel, strip, cell_w, cell_h := dove_map_layout(g)
	gap := f32(ui_px(g, DOVE_MAP_CELL_PAD_DESIGN))
	rl.BeginMode2D(g.cameras.ui_camera)
	rl.DrawRectangle(0, 0, i32(g.view.game_size.x), i32(g.view.game_size.y), theme.OVERLAY_SCRIM_160)
	ui_assets.draw_wood_panel(panel)
	title_font := ui_font(g, 14)
	heading: cstring = "Where to fly?"
	hw := rl.MeasureText(heading, title_font)
	rl.DrawText(
		heading,
		i32(panel.x + (panel.width - f32(hw)) * 0.5),
		i32(panel.y + f32(ui_px(g, 6))),
		title_font,
		theme.TEXT_INK,
	)
	cur := player_chunk(g)
	for c in 0 ..< cc {
		cell := dove_map_cell_bounds(strip, cell_w, cell_h, gap, c)
		visited := visited_chunk_test(g.run.visited_chunks, c)
		eligible := can_fly_to_chunk(g, c)
		fill := rl.Color{90, 90, 100, 255}
		if !visited {
			fill = rl.Color{55, 55, 60, 255}
		} else if c == cur {
			fill = rl.Color{100, 160, 220, 255}
		} else if eligible {
			fill = rl.Color{120, 180, 120, 255}
		} else {
			fill = rl.Color{80, 120, 80, 255}
		}
		if g.dove.fly_select_chunk == c && eligible {
			fill = rl.Color{200, 220, 140, 255}
		}
		rl.DrawRectangleRec(cell, fill)
		rl.DrawRectangleLinesEx(cell, 1, theme.TEXT_INK)
		if w.is_dove_station_chunk(g.seed.value, cc, c) {
			mark := rl.Rectangle{cell.x + cell.width * 0.5 - 2, cell.y + 2, 4, 4}
			rl.DrawRectangleRec(mark, rl.WHITE)
		}
		if c == cur {
			rl.DrawCircleV({cell.x + cell.width * 0.5, cell.y + cell.height * 0.5}, 3, rl.RED)
		}
	}
	hint: cstring = "Visited chunks only — Esc cancel — Enter fly"
	font := ui_font(g, 10)
	hw2 := rl.MeasureText(hint, font)
	rl.DrawText(
		hint,
		i32(panel.x + (panel.width - f32(hw2)) * 0.5),
		i32(panel.y + panel.height - f32(ui_px(g, 14))),
		font,
		theme.TEXT_INK,
	)
	rl.EndMode2D()
}

draw_dove_station_hint :: proc(g: ^Game) {
	if g.mode != .Playing || g.run.paused || dove_any_busy(g) {
		return
	}
	if !dove_player_at_station(g) {
		return
	}
	si := dove_station_index_for_chunk(g, player_chunk(g))
	if si < 0 || g.dove.stations[si].state != .Idle {
		return
	}
	avail := person.run_stats_available(g.run.run_stats, g.run.stats_pledged)
	if avail.bread_given == 0 {
		return
	}
	font := ui_font(g, 10)
	msg: cstring = "T — toss bread for dove"
	w := rl.MeasureText(msg, font)
	rl.BeginMode2D(g.cameras.ui_camera)
	rl.DrawText(msg, (i32(g.view.game_size.x)-w)/2, i32(g.view.game_size.y)-font-ui_px(g, 40), font, rl.LIGHTGRAY)
	rl.EndMode2D()
}