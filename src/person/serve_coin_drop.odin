package person

import "core:fmt"
import "core:math/rand"
import "../assets"
import "../config"
import "../currency"

COIN_DROP_CHANCE :: 40

spawn_run_home_coin :: proc(p: ^People, person_i: int) {
	if person_i < 0 || person_i >= len(p.rows) {
		return
	}
	row := &p.rows[person_i]
	cx := row.transform.pos_x + row.transform.size_w * 0.5
	coin := assets.coin_layout()
	feet_y := row.transform.pos_y + row.transform.size_h
	cy := feet_y - coin.icon_draw_size * 0.5
	icon := u8(rand.int_max(coin.icon_count))
	when config.IS_DEBUG {
		fmt.printf(
			"[coin] person index=%d run_home drop icon=%d at (%.1f, %.1f)\n",
			person_i,
			icon,
			cx,
			cy,
		)
	}
	currency.spawn_drop(p.coin_drops, {cx, cy}, icon)
}

roll_run_home_coin_drop :: proc(p: ^People, person_i: int) {
	if person_i < 0 || person_i >= len(p.rows) {
		return
	}
	drops_ok := p.coin_drops != nil
	judas := judas_in_party(p)
	if drops_ok && judas {
		roll := rand.int_max(100)
		pending := roll < COIN_DROP_CHANCE
		when config.IS_DEBUG {
			fmt.printf(
				"[coin] person index=%d run_home spawn_roll=%d (need < %d) pending_drop=%v judas=%v\n",
				person_i,
				roll,
				COIN_DROP_CHANCE,
				pending,
				judas,
			)
		}
		if pending {
			spawn_run_home_coin(p, person_i)
		}
	} else {
		when config.IS_DEBUG {
			fmt.printf(
				"[coin] person index=%d run_home no roll judas=%v drops_buf=%v\n",
				person_i,
				judas,
				drops_ok,
			)
		}
	}
}