package person

import "core:sort"
import "../assets"
import "../character"
import "../food"
import "../wardrobe"
import ui_assets "../ui"
import rl "vendor:raylib"

FOOD_BUBBLE_ABOVE :: 8.0

food_bubble_visible :: proc(p: ^People, i: int) -> bool {
	if i < 0 || i >= len(p.rows) {
		return false
	}
	row := p.rows[i]
	if row.identity.role != .Crowd || (!row.food.has_fish && !row.food.has_bread) {
		return false
	}
	if row.food.has_fish && row.food.has_bread {
		return false
	}
	switch row.motion.phase {
	case .Gone, .In_Lineup, .Following:
		return false
	case .Active, .Run_Lineup, .Run_Home:
		return true
	}
	return false
}

draw_food_bubble :: proc(p: ^People, i: int) {
	if !assets.gameplay_ready() {
		return
	}
	row := p.rows[i]
	pcx := row.transform.pos_x + row.transform.size_w * 0.5
	icon_d := assets.food_icon_draw_size()
	fish := assets.fish_grid()
	bread := assets.bread_grid()
	icon_r := icon_d * 0.5
	gap: f32 = 4
	inner_w: f32 = icon_d
	if row.food.has_fish && row.food.has_bread {
		inner_w = icon_d + gap + icon_d
	}
	bubble_w := ui_assets.parchment_width_for_inner(inner_w, 0)
	bubble_h := ui_assets.parchment_height_for_inner(icon_d, 0)
	bx := pcx - bubble_w * 0.5
	by := row.transform.pos_y - bubble_h - FOOD_BUBBLE_ABOVE
	dest := rl.Rectangle{bx, by, bubble_w, bubble_h}
	ui_assets.draw_parchment_dialog(dest)
	content := ui_assets.parchment_content(dest, 0)
	cy := content.y + content.height * 0.5

	if row.food.has_fish && row.food.has_bread {
		fish_x := content.x + icon_r
		bread_x := content.x + content.width - icon_r
		food.draw_icon(
			assets.atlas(.Fish),
			int(row.food.fish_icon),
			fish.cell,
			fish.cols,
			{fish_x, cy},
		)
		food.draw_icon(
			assets.atlas(.Bread),
			int(row.food.bread_icon),
			bread.cell,
			bread.cols,
			{bread_x, cy},
		)
	} else if row.food.has_fish {
		food.draw_icon(
			assets.atlas(.Fish),
			int(row.food.fish_icon),
			fish.cell,
			fish.cols,
			{content.x + content.width * 0.5, cy},
		)
	} else {
		food.draw_icon(
			assets.atlas(.Bread),
			int(row.food.bread_icon),
			bread.cell,
			bread.cols,
			{content.x + content.width * 0.5, cy},
		)
	}
}

draw_food_bubbles :: proc(p: ^People, view: rl.Rectangle) {
	for i in 0 ..< len(p.rows) {
		if p.rows[i].motion.phase == .Gone {
			continue
		}
		if !food_bubble_visible(p, i) {
			continue
		}
		pr := person_rect_at(p, i)
		if !rl.CheckCollisionRecs(pr, view) {
			continue
		}
		draw_food_bubble(p, i)
	}
}

Draw_Visible_Entry :: struct {
	person_i:   int,
	feet_y:     f32,
	pos_x:      f32,
	line_depth: int,
}

draw_visible_entry_less :: proc(a, b: Draw_Visible_Entry) -> int {
	if a.feet_y < b.feet_y {
		return -1
	}
	if a.feet_y > b.feet_y {
		return 1
	}
	if a.line_depth > b.line_depth {
		return -1
	}
	if a.line_depth < b.line_depth {
		return 1
	}
	if a.pos_x < b.pos_x {
		return -1
	}
	if a.pos_x > b.pos_x {
		return 1
	}
	if a.person_i < b.person_i {
		return -1
	}
	if a.person_i > b.person_i {
		return 1
	}
	return 0
}

collect_visible_people :: proc(p: ^People, view: rl.Rectangle) -> [dynamic]Draw_Visible_Entry {
	visible: [dynamic]Draw_Visible_Entry
	visible.allocator = context.temp_allocator
	for i in 0 ..< len(p.rows) {
		if p.rows[i].motion.phase == .Gone {
			continue
		}
		if !rl.CheckCollisionRecs(person_rect_at(p, i), view) {
			continue
		}
		t := p.rows[i].transform
		row := p.rows[i]
		depth: int
		switch row.motion.phase {
		case .Run_Lineup, .In_Lineup:
			depth = row.nav.line_row
		case .Active, .Run_Home, .Gone, .Following:
			depth = 0
		}
		append(
			&visible,
			Draw_Visible_Entry{
				person_i = i,
				feet_y = t.pos_y + t.size_h,
				pos_x = t.pos_x,
				line_depth = depth,
			},
		)
	}
	return visible
}

crowd_motion_kind :: proc(state: Person_State) -> wardrobe.Motion_Kind {
	switch state {
	case .Walking, .Running:
		return .Walk
	case .Idle, .Celebrating:
		return .Idle
	}
	return .Idle
}

draw_person_row :: proc(p: ^People, i: int) {
	row := p.rows[i]
	pr := person_rect_at(p, i)
	if row.identity.role == .Crowd && assets.crowd_ready() {
		motion := crowd_motion_kind(row.motion.state)
		idle_t := row.motion.idle_anim_t
		walk_t := row.motion.walk_anim_t
		if row.motion.phase == .Run_Lineup {
			motion = .Walk
			walk_t = 0
		}
		if p.epilogue_active && row.motion.phase == .In_Lineup && row.motion.state != .Celebrating {
			motion = .Walk
			walk_t = 0
		}
		character.draw_crowd(pr, row.traits.appearance, motion, row.transform.dir, idle_t, walk_t)
		if needs_food(p, i) {
			outline_col := rl.Color{80, 220, 120, 220}
			if row.behavior.sleep_remaining > 0 {
				outline_col = rl.Color{120, 180, 255, 200}
			} else if row.food.has_fish != row.food.has_bread {
				outline_col = rl.Color{255, 200, 80, 220}
			}
			pad: f32 = 2
			marker := rl.Rectangle{
				pr.x - pad,
				pr.y - pad,
				pr.width + pad * 2,
				pr.height + pad * 2,
			}
			rl.DrawRectangleLinesEx(marker, 1, outline_col)
		}
		return
	}
	if row.identity.role == .Apostle && assets.apostles_ready() {
		motion := crowd_motion_kind(row.motion.state)
		walk_t := row.motion.walk_anim_t
		if p.epilogue_active && row.motion.phase == .In_Lineup && row.motion.state != .Celebrating {
			motion = .Walk
			walk_t = 0
		}
		tint := rl.WHITE
		if row.traits.draw_alpha < 1 {
			tint.a = u8(f32(255) * row.traits.draw_alpha)
		}
		character.draw_apostle(
			pr,
			int(row.identity.apostle_idx),
			motion,
			row.transform.dir,
			walk_t,
			tint,
		)
		return
	}
	col := row.traits.color
	if row.identity.role == .Apostle && row.traits.draw_alpha < 1 {
		col.a = u8(f32(col.a) * row.traits.draw_alpha)
	}
	rl.DrawRectangleV({row.transform.pos_x, row.transform.pos_y}, {row.transform.size_w, row.transform.size_h}, col)
}

draw_people :: proc(p: ^People, view: rl.Rectangle) {
	visible := collect_visible_people(p, view)
	if len(visible) > 1 {
		sort.quick_sort_proc(visible[:], draw_visible_entry_less)
	}
	for e in visible {
		draw_person_row(p, e.person_i)
	}
}

draw_person_outline :: proc(p: ^People, i: int, color: rl.Color) {
	if p == nil || i < 0 || i >= len(p.rows) {
		return
	}
	draw_rect_outline(person_rect_at(p, i), color)
}
