package person

import "core:fmt"
import rl "vendor:raylib"
import "../assets"
import "../food"
import "../ui"

STAT_KIND_COUNT :: 7
STAT_BUBBLE_ICON_INDEX :: 0

Stat_Kind :: enum {
	Total_Served,
	Fish_Given,
	Bread_Given,
	Fed_Kids,
	Fed_Young,
	Fed_Adults,
	Distance_Walked,
}

Run_Stats :: struct {
	total_served: u32,
	fish_given:   u32,
	bread_given:  u32,
	fed_kids:     u32,
	fed_young:    u32,
	fed_adults:   u32,
	distance_walked: u32,
}

Apostle_Req :: struct {
	kind:   Stat_Kind,
	amount: u32,
}

Apostle_Requirements :: struct {
	reqs:  [STAT_KIND_COUNT]Apostle_Req,
	count: u8,
}

stat_value :: proc(stats: Run_Stats, kind: Stat_Kind) -> u32 {
	switch kind {
	case .Total_Served:
		return stats.total_served
	case .Fish_Given:
		return stats.fish_given
	case .Bread_Given:
		return stats.bread_given
	case .Fed_Kids:
		return stats.fed_kids
	case .Fed_Young:
		return stats.fed_young
	case .Fed_Adults:
		return stats.fed_adults
	case .Distance_Walked:
		return stats.distance_walked
	}
	return 0
}

stat_set :: proc(stats: ^Run_Stats, kind: Stat_Kind, v: u32) {
	switch kind {
	case .Total_Served:
		stats.total_served = v
	case .Fish_Given:
		stats.fish_given = v
	case .Bread_Given:
		stats.bread_given = v
	case .Fed_Kids:
		stats.fed_kids = v
	case .Fed_Young:
		stats.fed_young = v
	case .Fed_Adults:
		stats.fed_adults = v
	case .Distance_Walked:
		stats.distance_walked = v
	}
}

stat_add :: proc(stats: ^Run_Stats, kind: Stat_Kind, delta: u32) {
	v := stat_value(stats^, kind)
	stat_set(stats, kind, v + delta)
}

run_stats_available :: proc(run: Run_Stats, pledged: Run_Stats) -> Run_Stats {
	out: Run_Stats
	for k in Stat_Kind {
		a := stat_value(run, k)
		p := stat_value(pledged, k)
		if a > p {
			stat_set(&out, k, a - p)
		}
	}
	return out
}

requirements_met :: proc(available: Run_Stats, reqs: Apostle_Requirements) -> bool {
	for i in 0 ..< int(reqs.count) {
		r := reqs.reqs[i]
		if stat_value(available, r.kind) < r.amount {
			return false
		}
	}
	return true
}

pledge_requirements :: proc(pledged: ^Run_Stats, reqs: Apostle_Requirements) {
	for i in 0 ..< int(reqs.count) {
		r := reqs.reqs[i]
		stat_add(pledged, r.kind, r.amount)
	}
}

Crowd_Stat_Limits :: struct {
	crowd:  u32,
	fed_kids:   u32,
	fed_young:  u32,
	fed_adults: u32,
}

crowd_stat_limits :: proc(p: ^People) -> Crowd_Stat_Limits {
	lim := Crowd_Stat_Limits{crowd = u32(p.crowd_count)}
	for i in 0 ..< p.crowd_count {
		switch p.rows[i].traits.age {
		case .Kid:
			lim.fed_kids += 1
		case .Young:
			lim.fed_young += 1
		case .Adult:
			lim.fed_adults += 1
		}
	}
	return lim
}

stat_ceiling :: proc(lim: Crowd_Stat_Limits, kind: Stat_Kind) -> (u32, bool) {
	switch kind {
	case .Total_Served, .Fish_Given, .Bread_Given:
		return lim.crowd, true
	case .Fed_Kids:
		return lim.fed_kids, true
	case .Fed_Young:
		return lim.fed_young, true
	case .Fed_Adults:
		return lim.fed_adults, true
	case .Distance_Walked:
		return 0, false
	}
	return 0, false
}

clamp_apostle_requirements :: proc(reqs: ^Apostle_Requirements, lim: Crowd_Stat_Limits) {
	for i in 0 ..< int(reqs.count) {
		ceiling, bounded := stat_ceiling(lim, reqs.reqs[i].kind)
		if !bounded {
			continue
		}
		if reqs.reqs[i].amount > ceiling {
			reqs.reqs[i].amount = ceiling
		}
	}
}

stat_kind_short :: proc(kind: Stat_Kind) -> cstring {
	switch kind {
	case .Total_Served:
		return "Served"
	case .Fish_Given:
		return "Fish"
	case .Bread_Given:
		return "Bread"
	case .Fed_Kids:
		return "Kids"
	case .Fed_Young:
		return "Youth"
	case .Fed_Adults:
		return "Adults"
	case .Distance_Walked:
		return "Dist"
	}
	return "?"
}

stat_req_met :: proc(available: u32, required: u32) -> bool {
	return available >= required
}

format_stat_amount :: proc(kind: Stat_Kind, value: u32) -> cstring {
	if kind == .Distance_Walked && value >= 1000 {
		return fmt.ctprintf("%.1fk", f32(value) / 1000.0)
	}
	return fmt.ctprintf("%d", value)
}

stat_req_numbers :: proc(kind: Stat_Kind, available: u32, required: u32) -> cstring {
	return fmt.ctprintf(
		"%s/%s",
		format_stat_amount(kind, available),
		format_stat_amount(kind, required),
	)
}

stat_kind_uses_icon :: proc(kind: Stat_Kind) -> bool {
	if !assets.gameplay_ready() {
		return false
	}
	switch kind {
	case .Fish_Given, .Bread_Given, .Total_Served, .Distance_Walked,
	     .Fed_Kids, .Fed_Young, .Fed_Adults:
		return true
	}
	return false
}

stat_head_texture :: proc(kind: Stat_Kind) -> assets.UI_Texture {
	#partial switch kind {
	case .Fed_Kids:
		return .Head_Kid
	case .Fed_Young:
		return .Head_Young
	case .Fed_Adults:
		return .Head_Adult
	}
	return .People
}

stat_symbol_width :: proc(kind: Stat_Kind, font: i32) -> f32 {
	if stat_kind_uses_icon(kind) {
		return assets.ui_layout().icon_draw_size
	}
	return f32(rl.MeasureText(stat_kind_short(kind), font))
}

draw_stat_symbol :: proc(
	kind: Stat_Kind,
	left_x: f32,
	row_top: f32,
	row_h: f32,
	font: i32,
	text_color: rl.Color,
) {
	symbol_col := assets.ui_layout().icon_draw_size
	cy := row_top + row_h * 0.5
	if stat_kind_uses_icon(kind) {
		cx := left_x + symbol_col * 0.5
		fish := assets.fish_grid()
		bread := assets.bread_grid()
		switch kind {
		case .Fish_Given:
			food.draw_icon(
				assets.atlas(.Fish),
				STAT_BUBBLE_ICON_INDEX,
				fish.cell,
				fish.cols,
				{cx, cy},
			)
		case .Bread_Given:
			food.draw_icon(
				assets.atlas(.Bread),
				STAT_BUBBLE_ICON_INDEX,
				bread.cell,
				bread.cols,
				{cx, cy},
			)
		case .Total_Served:
			ui.draw_texture_icon(ui.texture(.People), {cx, cy})
		case .Distance_Walked:
			ui.draw_texture_icon(ui.texture(.Sandals), {cx, cy})
		case .Fed_Kids, .Fed_Young, .Fed_Adults:
			ui.draw_texture_icon(ui.texture(stat_head_texture(kind)), {cx, cy})
		}
		return
	}
	label := stat_kind_short(kind)
	ty := i32(row_top + row_h) - font
	rl.DrawText(label, i32(left_x), ty, font, text_color)
}
