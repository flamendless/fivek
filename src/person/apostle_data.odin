package person

import rl "vendor:raylib"

REJECT_SPEECH_LINE_PETER: cstring = "I will only follow the Master"
REJECT_SPEECH_LINE_JUDAS: cstring = "Thy ledger falls short, friend."
REJECT_SPEECH_LINE_THOMAS: cstring = "I cannot follow what I cannot see."

REJECT_SPEECH_COUNT :: 17
REJECT_SPEECH_LINES: [REJECT_SPEECH_COUNT]cstring = {
	"Return when thy works speak louder.",
	"I follow not the unprepared.",
	"The harvest is not yet in thy hands.",
	"Thou hast far to walk ere we join.",
	"Not yet—not by bread alone.",
	"Prove thy ministry, then ask again.",
	"My yes waits on thy deeds.",
	"Go forth and serve, then return.",
	"We are not ready to walk together.",
	"First the many, then the twelve.",
	"Thou seekest too soon.",
	"Let thy flock be fed ere thou lead.",
	"The road is long; thou art not far enough.",
	"Ask again when heaven is pleased.",
	"Thy spirit is willing; thy tally is not.",
	"I will not sail on an empty net.",
	"Come back bearing more than hope.",
}

Apostle_Def :: struct {
	name:          cstring,
	color:         rl.Color,
	epilogue_line: cstring,
}

APOSTLE_DEFS: [APOSTLE_COUNT]Apostle_Def = {
	{"Peter", {220, 60, 60, 255}, "A faithful one indeed, like me."},
	{"Andrew", {230, 120, 50, 255}, "You gathered them well."},
	{"James", {230, 190, 40, 255}, "The fire in you burns bright."},
	{"John", {180, 210, 50, 255}, "Beloved, you kept the flock."},
	{"Philip", {80, 180, 70, 255}, "You saw the need and met it."},
	{"Bartholomew", {50, 170, 150, 255}, "Steady hands, faithful heart."},
	{"Thomas", {60, 190, 220, 255}, "I have seen — and it is good."},
	{"Matthew", {70, 110, 220, 255}, "Your path was true."},
	{"Jude", {90, 80, 200, 255}, "Hope carried the many home."},
	{"Thaddaeus", {150, 80, 200, 255}, "Patience crowned this day."},
	{"Simon", {200, 70, 180, 255}, "Zeal without pride. Well done."},
	{"Judas", {140, 30, 40, 255}, "...A heavy purse, but a fuller crowd."},
}

Req_Tier :: enum {
	Low,
	High,
	Judas,
}

Apostle_Rng :: struct {
	state: u64,
}

apostle_rng_init :: proc(seed: u64) -> Apostle_Rng {
	return {state = seed != 0 ? seed : 1}
}

apostle_rng_u32 :: proc(r: ^Apostle_Rng) -> u32 {
	r.state = r.state * 6364136223846793005 + 1
	return u32(r.state >> 32)
}

roll_u32_inclusive :: proc(r: ^Apostle_Rng, lo, hi: u32) -> u32 {
	if hi <= lo {
		return lo
	}
	span := hi - lo + 1
	return lo + apostle_rng_u32(r) % span
}

roll_stat_amount :: proc(r: ^Apostle_Rng, kind: Stat_Kind, tier: Req_Tier) -> u32 {
	switch kind {
	case .Total_Served:
		switch tier {
		case .Low:
			return roll_u32_inclusive(r, 20, 50)
		case .High:
			return roll_u32_inclusive(r, 100, 250)
		case .Judas:
			return roll_u32_inclusive(r, 1800, 3500)
		}
	case .Fish_Given, .Bread_Given:
		switch tier {
		case .Low:
			return roll_u32_inclusive(r, 15, 60)
		case .High:
			return roll_u32_inclusive(r, 80, 200)
		case .Judas:
			return roll_u32_inclusive(r, 500, 1000)
		}
	case .Fed_Kids:
		switch tier {
		case .Low:
			return roll_u32_inclusive(r, 40, 120)
		case .High:
			return roll_u32_inclusive(r, 150, 350)
		case .Judas:
			return roll_u32_inclusive(r, 700, 1200)
		}
	case .Fed_Young:
		switch tier {
		case .Low:
			return roll_u32_inclusive(r, 30, 100)
		case .High:
			return roll_u32_inclusive(r, 120, 280)
		case .Judas:
			return roll_u32_inclusive(r, 500, 900)
		}
	case .Fed_Adults:
		switch tier {
		case .Low:
			return roll_u32_inclusive(r, 50, 150)
		case .High:
			return roll_u32_inclusive(r, 200, 450)
		case .Judas:
			return roll_u32_inclusive(r, 800, 1500)
		}
	case .Distance_Walked:
		switch tier {
		case .Low:
			return roll_u32_inclusive(r, 3000, 8000)
		case .High:
			return roll_u32_inclusive(r, 10000, 25000)
		case .Judas:
			return roll_u32_inclusive(r, 40000, 80000)
		}
	}
	return 0
}

pick_distinct_kinds :: proc(r: ^Apostle_Rng, n: int) -> [STAT_KIND_COUNT]Stat_Kind {
	all := [STAT_KIND_COUNT]Stat_Kind {
		.Total_Served,
		.Fish_Given,
		.Bread_Given,
		.Fed_Kids,
		.Fed_Young,
		.Fed_Adults,
		.Distance_Walked,
	}
	for i in 0 ..< STAT_KIND_COUNT {
		j := i + int(apostle_rng_u32(r) % u32(STAT_KIND_COUNT - i))
		all[i], all[j] = all[j], all[i]
	}
	out: [STAT_KIND_COUNT]Stat_Kind
	for i in 0 ..< n {
		out[i] = all[i]
	}
	return out
}

roll_apostle_requirements :: proc(seed: u64, slot: int) -> Apostle_Requirements {
	mix := u64(slot + 1) * 0x9E3779B97F4A7C15
	rng := apostle_rng_init(seed ~ mix)
	out: Apostle_Requirements

	if slot == PETER_APOSTLE_IDX {
		out.reqs[0] = Apostle_Req{kind = .Fish_Given, amount = 6}
		out.reqs[1] = Apostle_Req{kind = .Bread_Given, amount = 6}
		out.count = 2
		return out
	}

	if slot == JUDAS_APOSTLE_IDX {
		kinds := pick_distinct_kinds(&rng, STAT_KIND_COUNT)
		for i in 0 ..< STAT_KIND_COUNT {
			out.reqs[i] = Apostle_Req {
				kind = kinds[i],
				amount = roll_stat_amount(&rng, kinds[i], .Judas),
			}
		}
		out.count = u8(STAT_KIND_COUNT)
		return out
	}

	n := apostle_rng_u32(&rng) % 3 == 0 ? 2 : 1
	kinds := pick_distinct_kinds(&rng, n)
	for i in 0 ..< n {
		amount := apostle_progression_amount(&rng, slot, kinds[i])
		out.reqs[i] = Apostle_Req{kind = kinds[i], amount = amount}
	}
	out.count = u8(n)
	return out
}

apostle_progression_span :: proc(slot: int) -> (lo, hi: u32) {
	idx := max(1, slot)
	lo = u32(14 + (idx - 1) * 6)
	hi = lo + u32(10 + idx * 2)
	if idx == 1 {
		lo, hi = 15, 25
	}
	return lo, hi
}

apostle_progression_amount :: proc(r: ^Apostle_Rng, slot: int, kind: Stat_Kind) -> u32 {
	base_lo, base_hi := apostle_progression_span(slot)
	switch kind {
	case .Total_Served, .Fed_Adults:
		return roll_u32_inclusive(r, base_lo, base_hi)
	case .Fish_Given, .Bread_Given:
		lo := max(u32(6), base_lo / 3)
		hi := max(lo + 4, base_hi / 2)
		return roll_u32_inclusive(r, lo, hi)
	case .Fed_Kids:
		lo := base_lo + base_lo / 2
		hi := base_hi + base_hi / 2
		return roll_u32_inclusive(r, lo, hi)
	case .Fed_Young:
		lo := base_lo + base_lo / 3
		hi := base_hi + base_hi / 3
		return roll_u32_inclusive(r, lo, hi)
	case .Distance_Walked:
		lo := u32(1800 + slot * 700)
		hi := u32(3200 + slot * 1100)
		return roll_u32_inclusive(r, lo, hi)
	}
	return base_lo
}

apostle_reject_speech_text :: proc(p: ^People, apostle_idx: int) -> cstring {
	switch apostle_idx {
	case PETER_APOSTLE_IDX:
		return REJECT_SPEECH_LINE_PETER
	case THOMAS_APOSTLE_IDX:
		return REJECT_SPEECH_LINE_THOMAS
	case JUDAS_APOSTLE_IDX:
		return REJECT_SPEECH_LINE_JUDAS
	}
	idx := p.apostle_reject_speech[apostle_idx]
	if idx < REJECT_SPEECH_COUNT {
		return REJECT_SPEECH_LINES[idx]
	}
	return ""
}

epilogue_apostle_speech_text :: proc(apostle_idx: int) -> cstring {
	if apostle_idx >= 0 && apostle_idx < APOSTLE_COUNT {
		return APOSTLE_DEFS[apostle_idx].epilogue_line
	}
	return ""
}

roll_apostle_reject_speech :: proc(seed: u64, slot: int) -> u8 {
	switch slot {
	case PETER_APOSTLE_IDX, THOMAS_APOSTLE_IDX, JUDAS_APOSTLE_IDX:
		return 0
	}
	mix := u64(slot + 73) * 0xBF58476D1CE4E5B9
	rng := apostle_rng_init(seed ~ mix)
	return u8(apostle_rng_u32(&rng) % u32(REJECT_SPEECH_COUNT))
}

apostle_bit_bytes :: proc() -> int {
	return 2
}

apostle_bit_get :: proc(bits: []u8, idx: int) -> bool {
	if idx < 0 || idx >= APOSTLE_COUNT || len(bits) < apostle_bit_bytes() {
		return false
	}
	return (bits[idx / 8] >> u8(idx % 8)) & 1 != 0
}

apostle_bit_set :: proc(bits: []u8, idx: int) {
	if idx < 0 || idx >= APOSTLE_COUNT || len(bits) < apostle_bit_bytes() {
		return
	}
	bits[idx / 8] |= 1 << u8(idx % 8)
}
