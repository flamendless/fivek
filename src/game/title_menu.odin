package game

import rl "vendor:raylib"
import "../config"
import "../social"

update_title :: proc(g: ^Game) {
	if g.title.settings_open {
		dt := rl.GetFrameTime()
		tick_settings_notice(g, dt)
		tick_settings_scroll(g)
		if update_key_remap_listen(g) {
			return
		}
		mouse := ui_mouse_game_pos(g)
		clicked := rl.IsMouseButtonPressed(.LEFT)
		update_nav_button_hover(g, "Back", mouse)
		if g.title.save_import_open {
			update_save_import_overlay(g, mouse, clicked)
			return
		}
		if g.title.key_remap_waiting == .None &&
		   (nav_back_pressed() || nav_button_clicked(g, "Back", mouse, clicked)) {
			g.title.settings_open = false
			g.title.confirm_new_game = false
			g.title.settings_tab = .General
			return
		}
		if update_title_settings(g, mouse, clicked) {
			return
		}
		return
	}

	if g.title.confirm_new_game {
		if nav_back_pressed() {
			g.title.confirm_new_game = false
			return
		}
		mouse := ui_mouse_game_pos(g)
		clicked := rl.IsMouseButtonPressed(.LEFT)
		menu_size, menu_spacing := title_menu_metrics(g)
		for slot in 0 ..< title_menu_slot_count(g) {
			item := title_menu_slot_item(g, slot)
			if item != .New_Game {
				continue
			}
			bounds := title_menu_slot_bounds(g, slot, menu_size, menu_spacing)
			g.title.hovered_menu = slot
			if rl.CheckCollisionPointRec(mouse, bounds) && (clicked || rl.IsKeyPressed(.ENTER)) {
				title_menu_action(g, .New_Game)
			}
			break
		}
		return
	}

	unlock_web_audio_if_needed()
	mouse := ui_mouse_game_pos(g)
	clicked := rl.IsMouseButtonPressed(.LEFT)
	g.title.hovered_menu = -1
	hovered, opened := social.update(mouse, clicked, g.view.game_size, g.view.ui_scale)
	g.title.hovered_social = hovered
	if opened {
		return
	}

	menu_size, menu_spacing := title_menu_metrics(g)
	tick_title_menu_scroll(g, menu_size, menu_spacing)

	for slot in 0 ..< title_menu_slot_count(g) {
		bounds := title_menu_slot_bounds(g, slot, menu_size, menu_spacing)
		if rl.CheckCollisionPointRec(mouse, bounds) {
			g.title.hovered_menu = slot
			if clicked {
				title_menu_action(g, title_menu_slot_item(g, slot))
				return
			}
		}
	}

	if rl.IsKeyPressed(.ENTER) {
		title_run_primary(g)
	}
}

title_menu_action :: proc(g: ^Game, item: Title_Menu) {
	switch item {
	case .Primary:
		title_run_primary(g)
	case .New_Game:
		if title_has_save(g) && !g.title.confirm_new_game {
			g.title.confirm_new_game = true
			return
		}
		g.title.confirm_new_game = false
		title_run_new_game(g)
	case .Tutorial:
		enter_tutorial(g, false)
	case .Stats:
		enter_stats(g)
	case .Achievements:
		enter_achievements(g)
	case .Settings:
		g.title.settings_open = true
		g.title.settings_scroll = 0
	case .Credits:
		enter_credits(g, false)
	case .Exit:
		request_app_shutdown()
	}
}

title_menu_label :: proc(item: Title_Menu, g: ^Game) -> cstring {
	switch item {
	case .Primary:
		return title_primary_label(g)
	case .New_Game:
		return "New Game"
	case .Tutorial:
		return "Tutorial"
	case .Stats:
		return "Stats"
	case .Achievements:
		return "Achievements"
	case .Settings:
		return "Settings"
	case .Credits:
		return "Credits"
	case .Exit:
		when config.CAPTURE_MODE {
			return "Thanks for playing"
		}
		return "Exit"
	}
	return ""
}


