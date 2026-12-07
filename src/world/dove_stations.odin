package world

DOVE_STATION_STRIDE :: 4
DOVE_STATION_BASE :: 4

dove_station_parity_offset :: proc(seed: u64) -> int {
	return int(seed % 2)
}

is_dove_station_chunk :: proc(seed: u64, chunk_count, chunk_idx: int) -> bool {
	if chunk_count <= 0 || chunk_idx < 0 || chunk_idx >= chunk_count {
		return false
	}
	if chunk_idx < DOVE_STATION_BASE {
		return false
	}
	off := dove_station_parity_offset(seed)
	first := DOVE_STATION_BASE + off
	if chunk_idx < first {
		return false
	}
	return (chunk_idx - first) % DOVE_STATION_STRIDE == 0
}

dove_station_count :: proc(seed: u64, chunk_count: int) -> int {
	if chunk_count <= DOVE_STATION_BASE {
		return 0
	}
	off := dove_station_parity_offset(seed)
	first := DOVE_STATION_BASE + off
	if first >= chunk_count {
		return 0
	}
	return (chunk_count - 1 - first) / DOVE_STATION_STRIDE + 1
}

build_dove_station_chunks :: proc(
	seed: u64,
	chunk_count: int,
	allocator := context.allocator,
) -> []int {
	n := dove_station_count(seed, chunk_count)
	if n <= 0 {
		return nil
	}
	out := make([]int, n, allocator)
	off := dove_station_parity_offset(seed)
	first := DOVE_STATION_BASE + off
	for i in 0 ..< n {
		out[i] = first + i * DOVE_STATION_STRIDE
	}
	return out
}