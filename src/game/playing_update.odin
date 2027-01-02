package game

import rl "vendor:raylib"
import "../achievements"
import "../config"
import "../currency"
import "../input"
import "../person"
import "../player"

update_playing :: proc(g: ^Game) {
	if game_key_pressed(g, g.user_settings.key_pause) && !g.dove.fly_ui_open && !g.dove.flying {
		was_paused := g.run.paused
		g.run.paused = !g.run.paused
		if !was_paused && g.run.paused {
			persist_run(g)
		}
	}

	dt := rl.GetFrameTime()
	when config.IS_AUTOTEST {
		if g.autotest.autoplay {
			if dt <= 0 || dt > 0.25 {
				dt = 1.0 / 60.0
			}
			dt *= AUTOPLAY_SIM_SPEED
		}
	}

	if g.dove.flying || g.dove.fly_ui_open {
		g.run.play_time += dt
		dove_update(g, dt)
		return
	}

	if g.run.paused {
		mouse := ui_mouse_game_pos(g)
		clicked := rl.IsMouseButtonPressed(.LEFT)
		title_bounds := pause_nav_button_bounds(g, "Title")
		g.ui.nav_hovered = rl.CheckCollisionPointRec(mouse, title_bounds)
		if nav_back_pressed() || (clicked && g.ui.nav_hovered) {
			end_run_to_title(g)
			return
		}
		return
	}

	person.tick_apostle_reject_speech(g.scene.people, g.scene.player.pos, g.scene.player.size)

	when config.IS_AUTOTEST {
		if g.autotest.autoplay {
			autobot_tick(g)
		}
	}
	if !web_page_hidden() {
		g.run.play_time += dt
	}

	bonuses := person.party_bonuses(g.scene.people)
	mods := person.party_player_modifiers(bonuses)
	if g.display.dev_speed > 1 {
		mods.sprint_mult = g.display.dev_speed
	}
	moved: f32 = 0
	if !dove_blocks_player_control(g) {
		moved = player.update(g.scene.player, g.scene.ground, g.view.world_width, mods, dt)
	}
	if moved > 0 {
		person.stat_add(&g.run.run_stats, .Distance_Walked, u32(moved))
	}

	pos := g.scene.player.pos
	size := g.scene.player.size
	if currency.collect_touching(&g.run.dropped_coins, pos, size, &g.run.coins) {
		achievements.try_unlock(&g.ach_state, &g.achievement_pending, .MothDothCorrupt)
	}

	update_camera(g)
	view := camera_view_rect(g)
	party_before := g.scene.people.party.count
	person.update_people(g.scene.people, view, g.frame, dt)
	when config.IS_DEBUG {
		g.scene.people.debug.apostle_perk_log = playing_debug_visible(g)
	}
	interact_radius := g.defs.interact_radius + bonuses.interact_radius_add
	perk_ctx := person.Apostle_Perk_Ctx {
		world = g.scene.level,
		player_pos = g.scene.player.pos,
		player_size = g.scene.player.size,
		player_facing = g.scene.player.facing,
		interact_radius = interact_radius,
		run_stats = &g.run.run_stats,
		coins = &g.run.coins,
	}
	person.update_apostle_follow(g.scene.people, perk_ctx, dt)
	currency.tick_drops(&g.run.dropped_coins, dt)
	if g.scene.people.party.count > party_before {
		person.sync_apostle_bits(g.scene.people, g.run.apostle_bits)
		bonuses = person.party_bonuses(g.scene.people)
		mods = person.party_player_modifiers(bonuses)
		interact_radius = g.defs.interact_radius + bonuses.interact_radius_add
	}

	input.bind_movement_keys(g.user_settings.key_left, g.user_settings.key_right)
	unlock_web_audio_if_needed()
	fish_down := game_key_down(g, g.user_settings.key_fish)
	bread_down := game_key_down(g, g.user_settings.key_bread)
	e_down := game_key_down(g, g.user_settings.key_interact)
	if input.key_pressed(.T) {
		if !try_toss_breadcrumb(g) {
			try_open_dove_fly_map(g)
		}
	}
	g.input.interact_index = person.nearest_interact_index(
		g.scene.people,
		g.scene.player.pos,
		g.scene.player.size,
		interact_radius,
	)
	g.input.apostle_interact_index = person.nearest_apostle_interact_index(
		g.scene.people,
		g.scene.player.pos,
		g.scene.player.size,
		interact_radius,
	)

	hold_both :=
		g.user_settings.serve_hold_both && (fish_down || bread_down || game_key_down(g, .SPACE))
	if hold_both {
		if fish_down || game_key_down(g, .SPACE) {
			person.try_give_item(
				g.scene.people,
				g.scene.player.pos,
				g.scene.player.size,
				interact_radius,
				.Fish,
				&g.run.run_stats,
			)
		}
		if bread_down || game_key_down(g, .SPACE) {
			person.try_give_item(
				g.scene.people,
				g.scene.player.pos,
				g.scene.player.size,
				interact_radius,
				.Bread,
				&g.run.run_stats,
			)
		}
	} else {
		if game_serve_fish_pressed(g, g.input.fish_was_down, fish_down) {
			if person.try_give_item(
				g.scene.people,
				g.scene.player.pos,
				g.scene.player.size,
				interact_radius,
				.Fish,
				&g.run.run_stats,
			) >= 0 {
				audio_play_serve(g)
			}
		}
		if game_serve_bread_pressed(g, g.input.bread_was_down, bread_down) {
			if person.try_give_item(
				g.scene.people,
				g.scene.player.pos,
				g.scene.player.size,
				interact_radius,
				.Bread,
				&g.run.run_stats,
			) >= 0 {
				audio_play_serve(g)
			}
		}
	}
	g.input.fish_was_down = fish_down
	g.input.bread_was_down = bread_down
	pickup_pressed :=
		game_interact_pressed(g, g.input.e_was_down, e_down) ||
		input.key_pressed(.SPACE) ||
		input.key_pressed(.ENTER)
	if pickup_pressed {
		if currency.try_pickup(&g.run.dropped_coins, pos, size, interact_radius, &g.run.coins) {
			audio_play_coin(g)
			achievements.try_unlock(&g.ach_state, &g.achievement_pending, .MothDothCorrupt)
		} else if e_down && !g.input.e_was_down && try_open_dove_fly_map(g) {
			g.input.e_was_down = e_down
			dove_update_stations(g, dt)
			maybe_persist_on_chunk_change(g)
			return
		}
		if e_down && !g.input.e_was_down {
			available := person.run_stats_available(g.run.run_stats, g.run.stats_pledged)
			person.try_interact_apostle(g.scene.people, pos, size, interact_radius, available, &g.run.stats_pledged)
		}
	}
	g.input.e_was_down = e_down

	when config.IS_DEBUG {
		if input.key_pressed(.M) {
			person.debug_serve_next(g.scene.people)
		}
		if input.key_pressed(.K) {
			person.debug_recruit_nearest_apostle(
				g.scene.people,
				g.scene.player.pos,
				g.scene.player.size,
				interact_radius,
			)
		}
		if playing_debug_visible(g) {
			person.apostle_debug_tick_input(g.scene.people)
		}
	}

	before := person.count_served(g.scene.people)
	person.sync_served_bits(g.scene.people, g.run.served_bits)
	after := person.count_served(g.scene.people)
	if after > before {
		persist_run(g)
	}
	dove_update_stations(g, dt)
	maybe_persist_on_chunk_change(g)
	if after >= g.run.person_count && g.run.person_count > 0 {
		postgame_ready :=
			person.sim_settled(g.scene.people) ||
			(config.IS_AUTOTEST && g.autotest.autoplay)
		if postgame_ready {
			begin_post_game(g)
		}
	}
}
