package game

import "core:fmt"
import "../person"
import rl "vendor:raylib"
import "../input"
import "../theme"
import ui_assets "../ui"
import w "../world"

DOVE_MAP_CELL_PAD_DESIGN :: 2
DOVE_MAP_PANEL_PAD_DESIGN :: 16
DOVE_MAP_MIN_CELL_DESIGN :: 28

@(private = "file")
dove_map_layout :: proc(g: ^Game) -> (panel, grid: rl.Rectangle, cols: int, cell_w, cell_h: f32) {
	if g.scene.level == nil {
		return
	}
	cc := g.scene.level.chunk_count
	pad := f32(ui_px(g, DOVE_MAP_PANEL_PAD_DESIGN))
	gap := f32(ui_px(g, DOVE_MAP_CELL_PAD_DESIGN))
	min_cell := f32(ui_px(g, DOVE_MAP_MIN_CELL_DESIGN))
	chrome_h := f32(ui_px(g, 52))
	margin := pad * 2
	max_grid_w := g.view.game_size.x - margin
	max_grid_h := g.view.game_size.y - margin - chrome_h - pad
	if max_grid_h < min_cell {
		max_grid_h = min_cell
	}
	max_cols := int((max_grid_w + gap) / (min_cell + gap))
	if max_cols < 1 {
		max_cols = 1
	}
	cols = min(cc, max_cols)
	if cols < 1 {
		cols = 1
	}
	rows := (cc + cols - 1) / cols
	cell_w = (max_grid_w - f32(cols - 1) * gap) / f32(cols)
	cell_h_lim := (max_grid_h - f32(rows - 1) * gap) / f32(rows)
	cell_w = min(cell_w, cell_h_lim)
	if cell_w < 4 {
		cell_w = 4
	}
	cell_h = cell_w
	grid_w := f32(cols)*cell_w + f32(cols - 1) * gap
	grid_h := f32(rows)*cell_h + f32(rows - 1) * gap
	panel_w := grid_w + pad * 2
	panel_h := grid_h + pad * 2 + chrome_h
	panel_x := (g.view.game_size.x - panel_w) * 0.5
	panel_y := (g.view.game_size.y - panel_h) * 0.5
	if panel_y < margin * 0.5 {
		panel_y = margin * 0.5
	}
	if panel_y + panel_h > g.view.game_size.y - margin * 0.5 {
		panel_y = g.view.game_size.y - margin*0.5 - panel_h
	}
	panel = {panel_x, panel_y, panel_w, panel_h}
	content := ui_assets.wood_panel_content(panel, 0)
	grid = {
		content.x + (content.width - grid_w) * 0.5,
		content.y + f32(ui_px(g, 22)),
		grid_w,
		grid_h,
	}
	return
}

@(private = "file")
dove_map_cell_bounds :: proc(
	grid: rl.Rectangle,
	cols: int,
	cell_w, cell_h, gap: f32,
	idx: int,
) -> rl.Rectangle {
	col := idx % cols
	row := idx / cols
	step_x := cell_w + gap
	step_y := cell_h + gap
	return {
		grid.x + f32(col) * step_x,
		grid.y + f32(row) * step_y,
		cell_w,
		cell_h,
	}
}

@(private = "file")
dove_map_chunk_at :: proc(
	grid: rl.Rectangle,
	cols: int,
	cell_w, cell_h, gap: f32,
	chunk_count: int,
	mouse: rl.Vector2,
) -> int {
	if chunk_count <= 0 || cell_w <= 0 || cols <= 0 {
		return -1
	}
	for c in 0 ..< chunk_count {
		cell := dove_map_cell_bounds(grid, cols, cell_w, cell_h, gap, c)
		if rl.CheckCollisionPointRec(mouse, cell) {
			return c
		}
	}
	return -1
}

@(private = "file")
dove_map_move_selection :: proc(g: ^Game, from, dc, dr, cols: int) -> int {
	if g.scene.level == nil || cols <= 0 {
		return from
	}
	cc := g.scene.level.chunk_count
	if cc <= 0 || from < 0 || from >= cc {
		return from
	}
	col := from % cols
	row := from / cols
	col += dc
	row += dr
	if col < 0 || col >= cols || row < 0 {
		return from
	}
	new_idx := row * cols + col
	if new_idx < 0 || new_idx >= cc {
		return from
	}
	return new_idx
}

update_dove_fly_map :: proc(g: ^Game) {
	if !g.dove.fly_ui_open || g.scene.level == nil {
		return
	}
	panel, grid, cols, cell_w, cell_h := dove_map_layout(g)
	gap := f32(ui_px(g, DOVE_MAP_CELL_PAD_DESIGN))
	cc := g.scene.level.chunk_count
	mouse := ui_mouse_game_pos(g)
	g.dove.fly_hover_chunk = -1
	if rl.CheckCollisionPointRec(mouse, panel) {
		g.dove.fly_hover_chunk = dove_map_chunk_at(grid, cols, cell_w, cell_h, gap, cc, mouse)
	}
	if input.key_pressed(.ESCAPE) {
		g.dove.fly_ui_open = false
		return
	}
	sel := g.dove.fly_select_chunk
	if input.key_pressed(.LEFT) || input.key_pressed(.A) {
		sel = dove_map_move_selection(g, sel, -1, 0, cols)
	}
	if input.key_pressed(.RIGHT) || input.key_pressed(.D) {
		sel = dove_map_move_selection(g, sel, 1, 0, cols)
	}
	if input.key_pressed(.UP) || input.key_pressed(.W) {
		sel = dove_map_move_selection(g, sel, 0, -1, cols)
	}
	if input.key_pressed(.DOWN) || input.key_pressed(.S) {
		sel = dove_map_move_selection(g, sel, 0, 1, cols)
	}
	if g.dove.fly_hover_chunk >= 0 {
		sel = g.dove.fly_hover_chunk
	}
	if sel < 0 {
		sel = first_fly_dest_chunk(g)
		if sel < 0 && cc > 0 {
			sel = player_chunk(g)
		}
	} else if sel >= cc {
		sel = cc - 1
	}
	g.dove.fly_select_chunk = sel
	confirm := input.key_pressed(.ENTER) || input.key_pressed(.SPACE) || input.key_pressed(.E)
	if rl.IsMouseButtonPressed(.LEFT) {
		if g.dove.fly_hover_chunk >= 0 && can_fly_to_chunk(g, g.dove.fly_hover_chunk) {
			begin_fly_to_chunk(g, g.dove.fly_hover_chunk)
		}
	} else if confirm && g.dove.fly_select_chunk >= 0 && can_fly_to_chunk(g, g.dove.fly_select_chunk) {
		begin_fly_to_chunk(g, g.dove.fly_select_chunk)
	}
	_ = cell_h
}

draw_dove_fly_map :: proc(g: ^Game) {
	if !g.dove.fly_ui_open || g.scene.level == nil {
		return
	}
	cc := g.scene.level.chunk_count
	panel, grid, cols, cell_w, cell_h := dove_map_layout(g)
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
	num_font := ui_font(g, 12)
	for c in 0 ..< cc {
		cell := dove_map_cell_bounds(grid, cols, cell_w, cell_h, gap, c)
		visited := visited_chunk_test(g.run.visited_chunks, c)
		eligible := can_fly_to_chunk(g, c)
		selected := g.dove.fly_select_chunk == c
		fill: rl.Color
		if !visited {
			fill = rl.Color{18, 18, 22, 255}
		} else if c == cur {
			fill = rl.Color{100, 160, 220, 255}
		} else if eligible {
			fill = rl.Color{120, 180, 120, 255}
		} else {
			fill = rl.Color{90, 130, 90, 255}
		}
		if selected && eligible {
			fill = rl.Color{200, 220, 140, 255}
		}
		rl.DrawRectangleRec(cell, fill)
		border := theme.TEXT_INK
		border_w: f32 = 1
		if c == cur {
			border = rl.Color{70, 140, 220, 255}
			border_w = 2
		}
		if selected {
			border = rl.Color{240, 220, 100, 255}
			border_w = 2
		}
		rl.DrawRectangleLinesEx(cell, border_w, border)
		if visited {
			label := fmt.ctprintf("%d", c + 1)
			tw := rl.MeasureText(label, num_font)
			rl.DrawText(
				label,
				i32(cell.x + (cell.width - f32(tw)) * 0.5),
				i32(cell.y + (cell.height - f32(num_font)) * 0.5),
				num_font,
				theme.TEXT_INK,
			)
		}
		if visited && w.is_dove_station_chunk(g.seed.value, cc, c) {
			mark := rl.Rectangle{cell.x + cell.width * 0.5 - 2, cell.y + 2, 4, 4}
			rl.DrawRectangleRec(mark, rl.WHITE)
		}
	}
	hint: cstring = "WASD / arrows move — visited only — Esc cancel — Enter fly"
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
	if g.mode != .Playing || g.run.paused || g.dove.flying || g.dove.fly_ui_open {
		return
	}
	if dove_ready_in_interact_range(g) {
		font := ui_font(g, 10)
		msg: cstring = "T or E — fly with dove"
		w := rl.MeasureText(msg, font)
		rl.BeginMode2D(g.cameras.ui_camera)
		rl.DrawText(msg, (i32(g.view.game_size.x)-w)/2, i32(g.view.game_size.y)-font-ui_px(g, 40), font, rl.LIGHTGRAY)
		rl.EndMode2D()
		return
	}
	if dove_local_station_busy(g) || !dove_player_at_station(g) {
		return
	}
	si := dove_station_index_for_chunk(g, player_chunk(g))
	if si < 0 || g.dove.stations[si].state != .Idle {
		return
	}
	font := ui_font(g, 10)
	msg: cstring = "T — toss bread for dove"
	w := rl.MeasureText(msg, font)
	rl.BeginMode2D(g.cameras.ui_camera)
	rl.DrawText(msg, (i32(g.view.game_size.x)-w)/2, i32(g.view.game_size.y)-font-ui_px(g, 40), font, rl.LIGHTGRAY)
	rl.EndMode2D()
}