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
		budget := apostle_judas_effort_budget(&rng)
		shares := apostle_split_effort_budget(&rng, budget, STAT_KIND_COUNT)
		for i in 0 ..< STAT_KIND_COUNT {
			amount := apostle_amount_from_effort(kinds[i], shares[i])
			amount = apostle_judas_cap_amount(kinds[i], amount)
			out.reqs[i] = Apostle_Req{kind = kinds[i], amount = amount}
		}
		out.count = u8(STAT_KIND_COUNT)
		return out
	}

	n := apostle_rng_u32(&rng) % 3 == 0 ? 2 : 1
	kinds := pick_distinct_kinds(&rng, n)
	budget := apostle_roll_effort_budget(&rng, slot)
	shares := apostle_split_effort_budget(&rng, budget, n)
	for i in 0 ..< n {
		amount := apostle_amount_from_effort(kinds[i], shares[i])
		out.reqs[i] = Apostle_Req{kind = kinds[i], amount = amount}
	}
	out.count = u8(n)
	return out
}

apostle_stat_effort_per_unit :: proc(kind: Stat_Kind) -> f32 {
	switch kind {
	case .Fish_Given, .Bread_Given:
		return 1.35
	case .Fed_Kids:
		return 0.9
	case .Fed_Young:
		return 1.05
	case .Fed_Adults, .Total_Served:
		return 1.2
	case .Distance_Walked:
		return 1.0 / 2800.0
	}
	return 1
}

apostle_amount_from_effort :: proc(kind: Stat_Kind, effort: f32) -> u32 {
	if effort <= 0 {
		return 1
	}
	per := apostle_stat_effort_per_unit(kind)
	raw := effort / per
	amt := u32(raw + 0.5)
	switch kind {
	case .Fish_Given, .Bread_Given:
		return max(u32(6), amt)
	case .Distance_Walked:
		return max(u32(1200), amt)
	case .Fed_Kids, .Fed_Young, .Fed_Adults, .Total_Served:
		return max(u32(8), amt)
	}
	return max(u32(1), amt)
}

apostle_effort_budget_range :: proc(slot: int) -> (lo, hi: f32) {
	idx := f32(max(1, slot))
	lo = 20 + (idx - 1) * 12
	hi = lo + 10 + idx * 2
	return lo, hi
}

apostle_roll_effort_budget :: proc(r: ^Apostle_Rng, slot: int) -> f32 {
	lo, hi := apostle_effort_budget_range(slot)
	t := f32(apostle_rng_u32(r) % 1000) / 1000.0
	return lo + (hi - lo) * t
}

apostle_judas_effort_budget :: proc(r: ^Apostle_Rng) -> f32 {
	lo, hi := f32(95), f32(118)
	t := f32(apostle_rng_u32(r) % 1000) / 1000.0
	return lo + (hi - lo) * t
}

apostle_split_effort_budget :: proc(r: ^Apostle_Rng, total: f32, n: int) -> [STAT_KIND_COUNT]f32 {
	out: [STAT_KIND_COUNT]f32
	if n <= 0 {
		return out
	}
	if n == 1 {
		out[0] = total
		return out
	}
	remaining := total
	for i in 0 ..< n - 1 {
		frac := 0.22 + f32(apostle_rng_u32(r) % 280) / 1000.0
		part := remaining * frac
		out[i] = part
		remaining -= part
	}
	out[n - 1] = max(remaining, total * 0.12)
	return out
}

apostle_judas_cap_amount :: proc(kind: Stat_Kind, amount: u32) -> u32 {
	switch kind {
	case .Fed_Adults:
		return min(amount, 3200)
	case .Fed_Kids:
		return min(amount, 1900)
	case .Fed_Young:
		return min(amount, 2100)
	case .Fish_Given, .Bread_Given:
		return min(amount, 2000)
	case .Distance_Walked:
		return min(amount, 38000)
	case .Total_Served:
		return min(amount, 4800)
	}
	return amount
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
