package person

import "core:fmt"
import "core:math"
import rl "vendor:raylib"
import "../assets"
import ui_assets "../ui"
import "../theme"

apostle_req_row_width :: proc(kind: Stat_Kind, avail: u32, req: u32, font: i32) -> f32 {
	symbol_w := stat_symbol_width(kind, font)
	kind_label := stat_kind_short(kind)
	label_w := f32(rl.MeasureText(kind_label, font))
	nums := stat_req_numbers(kind, avail, req)
	num_w := f32(rl.MeasureText(nums, font))
	return symbol_w + 10 + label_w + REQ_NUM_GAP + num_w
}

measure_apostle_requirement_bubble :: proc(
	p: ^People,
	apostle_idx: int,
	available: Run_Stats,
	font: i32,
) -> (bubble_w, bubble_h: f32) {
	line_gap: f32 = 1
	title_h := f32(font)
	req_row_h := math.max(title_h, assets.ui_layout().icon_draw_size)
	def := APOSTLE_DEFS[apostle_idx]
	reqs := p.apostle_requirements[apostle_idx]
	bonus_kind := apostle_bonus_kind(apostle_idx)
	bonus_line: cstring = ""
	if bonus_kind != .None {
		bonus_line = fmt.ctprintf("Bonus: %s", apostle_bonus_label(bonus_kind))
	}
	title := fmt.ctprintf("%s:", def.name)
	tw := f32(rl.MeasureText(title, font))
	if bonus_line != "" {
		bw := f32(rl.MeasureText(bonus_line, font))
		if bw > tw {
			tw = bw
		}
	}
	n := int(reqs.count)
	for j in 0 ..< n {
		r := reqs.reqs[j]
		avail := stat_value(available, r.kind)
		rw := apostle_req_row_width(r.kind, avail, r.amount, font)
		if rw > tw {
			tw = rw
		}
	}
	inner_h := title_h + line_gap + f32(n) * req_row_h
	if n > 0 {
		inner_h += f32(n - 1) * line_gap
	}
	if bonus_line != "" {
		inner_h += line_gap + title_h
	}
	bubble_w = ui_assets.parchment_width_for_inner(tw, 0)
	bubble_h = ui_assets.parchment_height_for_inner(inner_h, 0)
	return bubble_w, bubble_h
}

draw_apostle_requirement_bubble :: proc(
	p: ^People,
	apostle_idx: int,
	available: Run_Stats,
	cx: f32,
	anchor_y: f32,
	font: i32,
) {
	line_gap: f32 = 1
	title_h := f32(font)
	req_row_h := math.max(title_h, assets.ui_layout().icon_draw_size)
	def := APOSTLE_DEFS[apostle_idx]
	reqs := p.apostle_requirements[apostle_idx]
	bonus_kind := apostle_bonus_kind(apostle_idx)
	bonus_line: cstring = ""
	if bonus_kind != .None {
		bonus_line = fmt.ctprintf("Bonus: %s", apostle_bonus_label(bonus_kind))
	}
	bubble_w, bubble_h := measure_apostle_requirement_bubble(p, apostle_idx, available, font)
	draw_speech_bubble(cx, anchor_y, bubble_w, bubble_h)
	dest := rl.Rectangle{cx - bubble_w * 0.5, anchor_y - bubble_h, bubble_w, bubble_h}
	content := ui_assets.parchment_content(dest, 0)
	content_x := content.x
	ty := content.y
	name_w := rl.MeasureText(def.name, font)
	rl.DrawText(def.name, i32(content_x), i32(ty), font, def.color)
	rl.DrawText(":", i32(content_x + f32(name_w)), i32(ty), font, theme.TEXT_INK)
	ty += title_h + line_gap
	if bonus_line != "" {
		rl.DrawText(bonus_line, i32(content_x), i32(ty), font, theme.REQ_MET)
		ty += title_h + line_gap
	}
	n := int(reqs.count)
	for j in 0 ..< n {
		r := reqs.reqs[j]
		avail := stat_value(available, r.kind)
		symbol_w := stat_symbol_width(r.kind, font)
		draw_stat_symbol(r.kind, content_x, ty, req_row_h, font, theme.TEXT_INK)
		kind_label := stat_kind_short(r.kind)
		label_w := f32(rl.MeasureText(kind_label, font))
		kind_w := stat_symbol_width(r.kind, font)
		label_x := content_x + kind_w + 8
		rl.DrawText(kind_label, i32(label_x), i32(ty + req_row_h) - font, font, theme.TEXT_INK)
		nums := stat_req_numbers(r.kind, avail, r.amount)
		num_col := stat_req_met(avail, r.amount) ? theme.REQ_MET : theme.REQ_SHORT
		num_ty := i32(ty + req_row_h) - font
		num_x := label_x + label_w + REQ_NUM_GAP
		rl.DrawText(nums, i32(num_x), num_ty, font, num_col)
		ty += req_row_h + line_gap
	}
}

apostle_hit_index_at :: proc(p: ^People, at: rl.Vector2) -> int {
	for i := len(p.rows) - 1; i >= p.crowd_count; i -= 1 {
		row := p.rows[i]
		if row.identity.role != .Apostle || row.motion.phase == .Gone {
			continue
		}
		if rl.CheckCollisionPointRec(at, person_rect_at(p, i)) {
			return i
		}
	}
	return -1
}

draw_apostle_epilogue_speech_at :: proc(p: ^People, person_i: int, line: cstring) {
	if person_i < 0 || person_i >= len(p.rows) {
		return
	}
	row := p.rows[person_i]
	if row.identity.role != .Apostle || line == "" {
		return
	}
	cx := row.transform.pos_x + row.transform.size_w * 0.5
	anchor_y := row.transform.pos_y - 4
	apostle_idx := int(row.identity.apostle_idx)
	def := APOSTLE_DEFS[apostle_idx]
	draw_speech_bubble_named_wrap(cx, anchor_y, def.name, def.color, line)
}

draw_apostle_credits_speech_at :: proc(p: ^People, person_i: int, show_requirements: bool) {
	if person_i < p.crowd_count || person_i >= len(p.rows) {
		return
	}
	row := p.rows[person_i]
	if row.identity.role != .Apostle {
		return
	}
	cx := row.transform.pos_x + row.transform.size_w * 0.5
	anchor_y := row.transform.pos_y - 4
	apostle_idx := int(row.identity.apostle_idx)
	def := APOSTLE_DEFS[apostle_idx]
	if show_requirements {
		available: Run_Stats
		draw_apostle_requirement_bubble(p, apostle_idx, available, cx, anchor_y, CREDITS_SPEECH_FONT)
		return
	}
	if speech := apostle_reject_speech_text(p, apostle_idx); speech != "" {
		draw_speech_bubble_named_wrap(cx, anchor_y, def.name, def.color, speech)
	}
}

draw_apostle_credits_hover :: proc(p: ^People, person_i: int) {
	draw_apostle_credits_speech_at(p, person_i, false)
}

draw_apostle_overlays :: proc(
	p: ^People,
	view: rl.Rectangle,
	player_pos: rl.Vector2,
	player_size: rl.Vector2,
	available: Run_Stats,
) {
	player_rect := rl.Rectangle{player_pos.x, player_pos.y, player_size.x, player_size.y}
	font: i32 = APOSTLE_LABEL_FONT
	for i in p.crowd_count ..< len(p.rows) {
		row := p.rows[i]
		if row.identity.role != .Apostle || row.motion.phase == .Gone {
			continue
		}
		pr := person_rect_at(p, i)
		if !rl.CheckCollisionRecs(pr, view) {
			continue
		}
		if row.motion.phase == .Active &&
		   is_apostle_interactable(p, i) &&
		   rl.CheckCollisionRecs(player_rect, pr) {
			cx := row.transform.pos_x + row.transform.size_w * 0.5
			anchor_y := row.transform.pos_y - 4

			if row.behavior.reject_speech_show {
				text := apostle_reject_speech_text(p, int(row.identity.apostle_idx))
				if text != "" {
					draw_speech_bubble_text(cx, anchor_y, text, font)
				}
				continue
			}

			draw_apostle_requirement_bubble(
				p,
				int(row.identity.apostle_idx),
				available,
				cx,
				anchor_y,
				font,
			)
		}
	}
}
