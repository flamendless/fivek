package game

visited_chunk_byte_len :: proc(chunk_count: int) -> int {
	if chunk_count <= 0 {
		return 0
	}
	return (chunk_count + 7) / 8
}

visited_chunk_set :: proc(bits: []u8, idx: int) {
	if idx < 0 || len(bits) == 0 {
		return
	}
	byte_i := idx / 8
	if byte_i >= len(bits) {
		return
	}
	bits[byte_i] |= u8(1) << u8(idx % 8)
}

visited_chunk_test :: proc(bits: []u8, idx: int) -> bool {
	if idx < 0 || len(bits) == 0 {
		return false
	}
	byte_i := idx / 8
	if byte_i >= len(bits) {
		return false
	}
	return (bits[byte_i] & u8(1 << u8(idx % 8))) != 0
}

mark_player_chunk_visited :: proc(g: ^Game) {
	if g == nil || g.scene.level == nil {
		return
	}
	chunk := player_chunk(g)
	visited_chunk_set(g.run.visited_chunks, chunk)
}

can_fly_to_chunk :: proc(g: ^Game, idx: int) -> bool {
	if g == nil || g.scene.level == nil {
		return false
	}
	if idx < 0 || idx >= g.scene.level.chunk_count {
		return false
	}
	if idx == player_chunk(g) {
		return false
	}
	return visited_chunk_test(g.run.visited_chunks, idx)
}