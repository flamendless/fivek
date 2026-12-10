package game

import "core:math"
import "core:math/rand"
import rl "vendor:raylib"
import "../assets"
import "../food"
import "../input"
import "../person"
import "../player"
import "../theme"
import w "../world"

Dove_Station_State :: enum {
	Idle,
	Crumb,
	Approaching,
	Ready,
}

Dove_Station :: struct {
	chunk_index:  int,
	state:        Dove_Station_State,
	crumb_pos:    rl.Vector2,
	throw_from:   rl.Vector2,
	crumb_icon:   u8,
	crumb_active: bool,
	dove_pos:     rl.Vector2,
	approach_t:   f32,
	dove_anim_t:  f32,
	eat_timer:    f32,
	facing_left:  bool,
}

Game_Dove :: struct {
	stations:           []Dove_Station,
	station_chunks:     []int,
	fly_ui_open:        bool,
	fly_hover_chunk:    int,
	fly_select_chunk:   int,
	flying:             bool,
	fly_t:              f32,
	fly_duration:       f32,
	fly_from_x:         f32,
	fly_dest_chunk:     int,
	ready_station_idx:  int,
	ride_anim_t:        f32,
}

DOVE_APPROACH_SPEED :: 120.0
DOVE_CRUMB_DELAY :: 0.15
DOVE_EAT_DIST :: 6.0
DOVE_BREAD_TOSS_MIN :: 40.0
DOVE_BREAD_TOSS_MAX :: 88.0
DOVE_BREAD_TOSS_ARC :: 12.0
DOVE_PERCH_OFFSET_X :: 20.0
FLY_SPEED :: 280.0
FLY_MIN_DURATION :: 0.6
FLY_MAX_DURATION :: 3.5
FLY_LIFT_MAX :: 52.0
DOVE_CRUMB_ICON_SZ :: f32(16)
DOVE_CENTER_ABOVE_GROUND :: 8.0
DOVE_RIDE_ABOVE_PLAYER :: 14.0

dove_free :: proc(g: ^Game) {
	if g == nil {
		return
	}
	delete(g.dove.stations)
	delete(g.dove.station_chunks)
	g.dove = {}
}

dove_init_run :: proc(g: ^Game, seed: u64) {
	dove_free(g)
	delete(g.run.visited_chunks)
	g.run.visited_chunks = nil
	if g.scene.level == nil {
		return
	}
	cc := g.scene.level.chunk_count
	g.dove.station_chunks = w.build_dove_station_chunks(seed, cc)
	n := len(g.dove.station_chunks)
	if n > 0 {
		g.dove.stations = make([]Dove_Station, n)
		for i in 0 ..< n {
			g.dove.stations[i].chunk_index = g.dove.station_chunks[i]
		}
	}
	blen := visited_chunk_byte_len(cc)
	if blen > 0 {
		g.run.visited_chunks = make([]u8, blen)
	}
	g.dove.ready_station_idx = -1
	mark_player_chunk_visited(g)
}

dove_station_index_for_chunk :: proc(g: ^Game, chunk_idx: int) -> int {
	for st, i in g.dove.stations {
		if st.chunk_index == chunk_idx {
			return i
		}
	}
	return -1
}

dove_player_at_station :: proc(g: ^Game) -> bool {
	if g.scene.level == nil {
		return false
	}
	return w.is_dove_station_chunk(g.seed.value, g.scene.level.chunk_count, player_chunk(g))
}

dove_any_busy :: proc(g: ^Game) -> bool {
	for st in g.dove.stations {
		if st.state != .Idle {
			return true
		}
	}
	return g.dove.flying || g.dove.fly_ui_open
}

dove_local_station_busy :: proc(g: ^Game) -> bool {
	if g.dove.flying || g.dove.fly_ui_open {
		return true
	}
	si := dove_station_index_for_chunk(g, player_chunk(g))
	if si < 0 {
		return false
	}
	return g.dove.stations[si].state != .Idle
}

try_toss_breadcrumb :: proc(g: ^Game) -> bool {
	if g.mode != .Playing || g.run.paused || dove_local_station_busy(g) {
		return false
	}
	if !dove_player_at_station(g) || g.scene.ground == nil || g.scene.player == nil {
		return false
	}
	si := dove_station_index_for_chunk(g, player_chunk(g))
	if si < 0 {
		return false
	}
	st := &g.dove.stations[si]
	if st.state != .Idle {
		return false
	}
	person.stat_add(&g.run.run_stats, .Bread_Given, 1)
	pl := g.scene.player
	bread := assets.bread_grid()
	icon_sz := DOVE_CRUMB_ICON_SZ
	icon_half := icon_sz * 0.5
	st.crumb_icon = u8(rand.int_max(bread.icon_count))
	pcx := pl.pos.x + pl.size.x * 0.5
	st.throw_from = {pcx, pl.pos.y + pl.size.y * 0.35}
	toss_dist :=
		DOVE_BREAD_TOSS_MIN + rand.float32() * (DOVE_BREAD_TOSS_MAX - DOVE_BREAD_TOSS_MIN)
	land_x := math.clamp(pcx + pl.facing * toss_dist, icon_half, g.view.world_width - icon_half)
	land_y := g.scene.ground.top_y - icon_half
	st.crumb_pos = {land_x, land_y}
	st.crumb_active = true
	st.state = .Crumb
	st.approach_t = 0
	g.dove.ready_station_idx = -1
	return true
}

dove_crumb_draw_pos :: proc(st: ^Dove_Station) -> rl.Vector2 {
	if st.state != .Crumb {
		return st.crumb_pos
	}
	t := math.clamp(st.approach_t / DOVE_CRUMB_DELAY, 0, 1)
	pos := rl.Vector2 {
		math.lerp(st.throw_from.x, st.crumb_pos.x, t),
		math.lerp(st.throw_from.y, st.crumb_pos.y, t),
	}
	pos.y -= math.sin(t * math.PI) * DOVE_BREAD_TOSS_ARC
	return pos
}

dove_spawn_y :: proc(g: ^Game, chunk_idx: int) -> f32 {
	if g.scene.ground == nil {
		return 0
	}
	return g.scene.ground.top_y - 80
}

dove_ground_center_y :: proc(g: ^Game) -> f32 {
	if g.scene.ground == nil {
		return 0
	}
	return g.scene.ground.top_y - DOVE_CENTER_ABOVE_GROUND
}

dove_perch_y :: proc(g: ^Game) -> f32 {
	return dove_ground_center_y(g)
}

dove_eat_center :: proc(g: ^Game, crumb_x: f32) -> rl.Vector2 {
	return {crumb_x, dove_ground_center_y(g)}
}

dove_update_stations :: proc(g: ^Game, dt: f32) {
	if g.scene.level == nil || g.scene.player == nil {
		return
	}
	for i in 0 ..< len(g.dove.stations) {
		st := &g.dove.stations[i]
		switch st.state {
		case .Idle:
		case .Crumb:
			st.approach_t += dt
			if st.approach_t >= DOVE_CRUMB_DELAY {
				cx := w.chunk_center_x(g.scene.level, st.chunk_index)
				st.dove_pos = {cx, dove_spawn_y(g, st.chunk_index)}
				st.facing_left = st.crumb_pos.x < st.dove_pos.x
				st.state = .Approaching
			}
		case .Approaching:
			target := dove_eat_center(g, st.crumb_pos.x)
			dx := target.x - st.dove_pos.x
			dy := target.y - st.dove_pos.y
			dist := math.sqrt(dx * dx + dy * dy)
			if st.eat_timer > 0 {
				st.eat_timer -= dt
				if st.eat_timer <= 0 {
					st.crumb_active = false
					pc := g.scene.player.pos.x + g.scene.player.size.x * 0.5
					st.dove_pos = {
						pc + DOVE_PERCH_OFFSET_X,
						dove_perch_y(g),
					}
					st.state = .Ready
					g.dove.ready_station_idx = i
				}
			} else if dist <= DOVE_EAT_DIST {
				st.dove_pos = target
				st.eat_timer = f32(assets.BIRD_EAT_FRAMES) / assets.BIRD_ANIM_FPS
			} else {
				step := DOVE_APPROACH_SPEED * dt
				if step >= dist {
					st.dove_pos = target
				} else {
					st.dove_pos.x += dx / dist * step
					st.dove_pos.y += dy / dist * step
					st.facing_left = dx < 0
				}
			}
		case .Ready:
		}
		st.dove_anim_t += dt
	}
	if g.dove.flying {
		g.dove.ride_anim_t += dt
	}
}

dove_ready_in_interact_range :: proc(g: ^Game) -> bool {
	if g.scene.player == nil || g.dove.ready_station_idx < 0 {
		return false
	}
	si := dove_station_index_for_chunk(g, player_chunk(g))
	if si < 0 || si != g.dove.ready_station_idx {
		return false
	}
	st := &g.dove.stations[si]
	if st.state != .Ready {
		return false
	}
	pl := g.scene.player
	player_rect := rl.Rectangle{pl.pos.x, pl.pos.y, pl.size.x, pl.size.y}
	half := f32(DOVE_DRAW_SIZE * 0.5)
	dove_rect := rl.Rectangle{
		st.dove_pos.x - half,
		st.dove_pos.y - half,
		DOVE_DRAW_SIZE,
		DOVE_DRAW_SIZE,
	}
	if rl.CheckCollisionRecs(player_rect, dove_rect) {
		return true
	}
	pc := pl.pos.x + pl.size.x * 0.5
	pcy := pl.pos.y + pl.size.y * 0.5
	dx := st.dove_pos.x - pc
	dy := st.dove_pos.y - pcy
	return math.sqrt(dx * dx + dy * dy) < g.defs.interact_radius
}

try_open_dove_fly_map :: proc(g: ^Game) -> bool {
	if !dove_ready_in_interact_range(g) {
		return false
	}
	g.dove.fly_ui_open = true
	g.dove.fly_hover_chunk = -1
	g.dove.fly_select_chunk = first_fly_dest_chunk(g)
	return true
}

first_fly_dest_chunk :: proc(g: ^Game) -> int {
	if g.scene.level == nil {
		return -1
	}
	for c in 0 ..< g.scene.level.chunk_count {
		if can_fly_to_chunk(g, c) {
			return c
		}
	}
	return -1
}

dove_reset_ready_station :: proc(g: ^Game) {
	if g.dove.ready_station_idx >= 0 && g.dove.ready_station_idx < len(g.dove.stations) {
		st := &g.dove.stations[g.dove.ready_station_idx]
		st.state = .Idle
		st.crumb_active = false
		st.eat_timer = 0
	}
	g.dove.ready_station_idx = -1
}

begin_fly_to_chunk :: proc(g: ^Game, dest: int) -> bool {
	if !can_fly_to_chunk(g, dest) || g.scene.level == nil || g.scene.player == nil {
		return false
	}
	g.dove.fly_ui_open = false
	dest_x := w.chunk_center_x(g.scene.level, dest) - g.scene.player.size.x * 0.5
	from_x := g.scene.player.pos.x
	dist := math.abs(dest_x - from_x)
	dur := dist / FLY_SPEED
	dur = math.clamp(dur, FLY_MIN_DURATION, FLY_MAX_DURATION)
	g.dove.flying = true
	g.dove.fly_t = 0
	g.dove.fly_duration = dur
	g.dove.fly_from_x = from_x
	g.dove.fly_dest_chunk = dest
	dove_reset_ready_station(g)
	return true
}

fly_ease :: proc(t: f32) -> f32 {
	x := math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
}

dove_update_flying :: proc(g: ^Game, dt: f32) {
	if !g.dove.flying || g.scene.level == nil || g.scene.player == nil {
		return
	}
	g.dove.fly_t += dt
	raw := g.dove.fly_t / g.dove.fly_duration
	if raw >= 1 {
		g.dove.flying = false
		dest_x := w.chunk_center_x(g.scene.level, g.dove.fly_dest_chunk) - g.scene.player.size.x * 0.5
		g.scene.player.pos.x = math.clamp(dest_x, 0, g.view.world_width - g.scene.player.size.x)
		if g.scene.ground != nil {
			g.scene.player.pos.y = g.scene.ground.top_y - g.scene.player.size.y
		}
		player.sync_bounds(g.scene.player)
		mark_player_chunk_visited(g)
		sync_persist_chunk(g)
		persist_run(g)
		return
	}
	t := fly_ease(raw)
	dest_x := w.chunk_center_x(g.scene.level, g.dove.fly_dest_chunk) - g.scene.player.size.x * 0.5
	g.scene.player.pos.x = math.lerp(g.dove.fly_from_x, dest_x, t)
	if g.scene.ground != nil {
		base_y := g.scene.ground.top_y - g.scene.player.size.y
		lift := math.sin(raw * math.PI) * FLY_LIFT_MAX
		g.scene.player.pos.y = base_y - lift
	}
	player.sync_bounds(g.scene.player)
}

dove_blocks_player_control :: proc(g: ^Game) -> bool {
	return g.dove.fly_ui_open || g.dove.flying
}

DOVE_STATION_MARKER_LABEL: cstring = "dove"
DOVE_STATION_MARKER_W :: 34.0
DOVE_STATION_MARKER_H :: 14.0
DOVE_STATION_MARKER_PAD :: 2.0

dove_station_marker_rect :: proc(g: ^Game, chunk_idx: int) -> rl.Rectangle {
	cx := w.chunk_center_x(g.scene.level, chunk_idx)
	gy := g.scene.ground.top_y
	return {
		cx - DOVE_STATION_MARKER_W * 0.5,
		gy - DOVE_STATION_MARKER_H,
		DOVE_STATION_MARKER_W,
		DOVE_STATION_MARKER_H,
	}
}

dove_station_marker_bounds :: proc(g: ^Game, chunk_idx: int) -> rl.Rectangle {
	return dove_station_marker_rect(g, chunk_idx)
}

dove_station_marker_font_size :: proc(rect: rl.Rectangle) -> i32 {
	pad: f32 = DOVE_STATION_MARKER_PAD
	max_w := rect.width - pad * 2
	max_h := rect.height - pad
	font := i32(max_h)
	if font < 4 {
		font = 4
	}
	for font > 4 {
		tw := f32(rl.MeasureText(DOVE_STATION_MARKER_LABEL, font))
		if tw <= max_w && f32(font) <= max_h {
			break
		}
		font -= 1
	}
	return font
}

draw_dove_station_marker :: proc(g: ^Game, chunk_idx: int) {
	rect := dove_station_marker_rect(g, chunk_idx)
	rl.DrawRectangleRec(rect, rl.BROWN)
	font := dove_station_marker_font_size(rect)
	tw := rl.MeasureText(DOVE_STATION_MARKER_LABEL, font)
	tx := rect.x + (rect.width - f32(tw)) * 0.5
	ty := rect.y + (rect.height - f32(font)) * 0.5
	rl.DrawText(DOVE_STATION_MARKER_LABEL, i32(tx), i32(ty), font, rl.RAYWHITE)
}

draw_dove_station_markers :: proc(g: ^Game, view: rl.Rectangle) {
	if g.scene.level == nil || g.scene.ground == nil {
		return
	}
	for chunk_idx in g.dove.station_chunks {
		bounds := dove_station_marker_bounds(g, chunk_idx)
		if rl.CheckCollisionRecs(bounds, view) {
			draw_dove_station_marker(g, chunk_idx)
		}
	}
}

DOVE_DRAW_SIZE :: 18.0

draw_dove_sprite_at :: proc(pos: rl.Vector2, anim_t: f32, kind: u8, facing_left: bool) {
	if !assets.bird_ready() {
		return
	}
	src: rl.Rectangle
	origin := assets.BIRD_FLY_ORIGIN_NORM
	switch kind {
	case 0:
		frame := assets.bird_fly_frame_index(anim_t)
		src = assets.bird_fly_src(frame)
	case 1:
		frame := assets.bird_eat_frame_index(anim_t)
		src = assets.bird_eat_src(frame)
		origin = assets.BIRD_EAT_ORIGIN_NORM
	case:
		frame := assets.bird_idle_frame_index(anim_t)
		src = assets.bird_idle_src(frame)
		origin = assets.BIRD_IDLE_ORIGIN_NORM
	}
	assets.draw_bird(pos, src, DOVE_DRAW_SIZE, facing_left, origin)
}

draw_dove_station_sprite :: proc(st: ^Dove_Station) {
	kind: u8 = 2
	if st.state == .Approaching {
		kind = st.eat_timer > 0 ? 1 : 0
	}
	draw_dove_sprite_at(st.dove_pos, st.dove_anim_t, kind, st.facing_left)
}

draw_dove_world :: proc(g: ^Game, view: rl.Rectangle) {
	if g.scene.level == nil {
		return
	}
	for &st in g.dove.stations {
		if st.state == .Approaching || st.state == .Ready {
			dpos := st.dove_pos
			db := rl.Rectangle{dpos.x - 10, dpos.y - 10, 20, 20}
			if rl.CheckCollisionRecs(db, view) {
				draw_dove_station_sprite(&st)
			}
		}
	}
	if g.dove.flying && g.scene.player != nil {
		pc := rl.Vector2 {
			g.scene.player.pos.x + g.scene.player.size.x * 0.5,
			g.scene.player.pos.y - DOVE_RIDE_ABOVE_PLAYER,
		}
		if rl.CheckCollisionPointRec(pc, view) {
			dest_x := w.chunk_center_x(g.scene.level, g.dove.fly_dest_chunk)
			from_x := g.dove.fly_from_x + g.scene.player.size.x * 0.5
			facing_left := dest_x < from_x
			draw_dove_sprite_at(pc, g.dove.ride_anim_t, 0, facing_left)
		}
	}
	bread := assets.bread_grid()
	tex := assets.atlas(.Bread)
	icon_sz := DOVE_CRUMB_ICON_SZ
	for &st in g.dove.stations {
		if !st.crumb_active {
			continue
		}
		center := dove_crumb_draw_pos(&st)
		half := icon_sz * 0.5
		bounds := rl.Rectangle{center.x - half, center.y - half, icon_sz, icon_sz}
		if rl.CheckCollisionRecs(bounds, view) {
			food.draw_icon(tex, int(st.crumb_icon), bread.cell, bread.cols, center, icon_sz)
		}
	}
}

dove_update :: proc(g: ^Game, dt: f32) {
	if g.mode != .Playing || g.run.paused {
		return
	}
	if g.dove.flying {
		dove_update_flying(g, dt)
		update_camera(g)
		return
	}
	if g.dove.fly_ui_open {
		update_dove_fly_map(g)
		update_camera(g)
		return
	}
	dove_update_stations(g, dt)
}