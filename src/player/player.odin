package player

import "core:math"
import rl "vendor:raylib"
import "../assets"
import "../character"
import "../config"
import "../input"
import "../wardrobe"
import "../world"

PLAYER_W :: 12
PLAYER_H :: 24

SPRINT_MULT :: 1.5
STAMINA_MAX :: 3.0
STAMINA_REGEN :: 0.35
EXHAUST_FLASH_HZ :: 8.0

Player_Modifiers :: struct {
	speed_mult: f32,
	stamina_max: f32,
	stamina_regen: f32,
	ignore_stamina: bool,
	sprint_mult: f32,
}

Player :: struct {
	pos: rl.Vector2,
	size: rl.Vector2,
	speed: f32,
	bb: rl.Rectangle,
	stamina: f32,
	exhausted: bool,
	facing: f32,
	appearance: wardrobe.Appearance,
	walk_anim_t: f32,
	idle_anim_t: f32,
	moving: bool,
}

player_modifiers_default :: proc() -> Player_Modifiers {
	return {
		speed_mult = 1.0,
		stamina_max = STAMINA_MAX,
		stamina_regen = STAMINA_REGEN,
	}
}

init :: proc(pos: rl.Vector2, speed: f32, seed: u64 = 0) -> ^Player {
	p := new(Player)
	p.pos = pos
	p.size = {f32(PLAYER_W), f32(PLAYER_H)}
	p.speed = speed
	p.stamina = STAMINA_MAX
	p.exhausted = false
	p.facing = 1
	p.appearance = wardrobe.appearance_from_seed(seed)
	sync_bounds(p)
	return p
}

exhaust_flash_on :: proc() -> bool {
	return i32(rl.GetTime() * EXHAUST_FLASH_HZ) % 2 == 0
}

update :: proc(
	p: ^Player,
	ground: ^world.Ground,
	world_width: f32,
	mods: Player_Modifiers,
	dt: f32,
) -> f32 {
	if p.stamina > mods.stamina_max {
		p.stamina = mods.stamina_max
	}

	move_x: f32

	if input.key_down(.A) || input.key_down(.LEFT) {
		move_x -= 1
	}
	if input.key_down(.D) || input.key_down(.RIGHT) {
		move_x += 1
	}

	shift := input.key_down(.LEFT_SHIFT)

	sprint_bonus: f32 = SPRINT_MULT
	if mods.sprint_mult > 0 {
		sprint_bonus = mods.sprint_mult
	}

	speed_mult: f32 = 1.0
	when config.IS_AUTOTEST || config.IS_DEBUG {
		p.exhausted = false
		p.stamina = mods.stamina_max
		if shift && move_x != 0 {
			speed_mult = sprint_bonus
		}
	} else {
		if mods.ignore_stamina {
			p.exhausted = false
			if shift && move_x != 0 {
				speed_mult = sprint_bonus
			}
		} else {
			p.exhausted = shift && move_x != 0 && p.stamina <= 0
			sprinting := shift && move_x != 0 && p.stamina > 0
			if sprinting {
				speed_mult = sprint_bonus
				p.stamina -= dt
				if p.stamina < 0 {
					p.stamina = 0
				}
			} else {
				p.stamina += mods.stamina_regen * dt
				if p.stamina > mods.stamina_max {
					p.stamina = mods.stamina_max
				}
			}
		}
	}

	if move_x != 0 {
		p.facing = move_x
	}

	p.moving = move_x != 0
	if p.moving {
		p.walk_anim_t += dt
	} else {
		p.idle_anim_t += dt
	}

	prev_x := p.pos.x
	p.pos.x += move_x * p.speed * mods.speed_mult * speed_mult * dt
	p.pos.x = math.clamp(p.pos.x, 0, world_width - p.size.x)

	p.pos.y = ground.top_y - p.size.y
	sync_bounds(p)
	return math.abs(p.pos.x - prev_x)
}

sync_bounds :: proc(p: ^Player) {
	p.bb = {p.pos.x, p.pos.y, p.size.x, p.size.y}
}

bounds_rect :: proc(p: ^Player) -> rl.Rectangle {
	return {p.pos.x, p.pos.y, p.size.x, p.size.y}
}

draw_rect_outline :: proc(rect: rl.Rectangle, color: rl.Color) {
	rl.DrawRectangleLinesEx(rect, 1, color)
}

draw :: proc(p: ^Player) {
	rect := bounds_rect(p)
	if !assets.crowd_ready() {
		fill := rl.WHITE
		if p.exhausted && exhaust_flash_on() {
			fill = rl.RED
		}
		rl.DrawRectangleV(p.pos, p.size, fill)
		draw_rect_outline(rect, rl.RED)
		return
	}
	motion := wardrobe.Motion_Kind.Idle
	if p.moving {
		motion = .Walk
	}
	character.draw_crowd(
		rect,
		p.appearance,
		motion,
		p.facing,
		p.idle_anim_t,
		p.walk_anim_t,
	)
	if p.exhausted && exhaust_flash_on() {
		rl.DrawRectangleV(p.pos, p.size, {255, 0, 0, 96})
	}
}

when config.IS_DEBUG {
	debug_draw :: proc(p: ^Player) {
		draw_rect_outline(bounds_rect(p), rl.RED)
	}
}
