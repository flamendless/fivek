#+build !js
package game

import "core:fmt"
import "core:os"
import "core:strconv"
import "../config"

when config.IS_AUTOTEST {

when config.AUTOTEST_SKIP_EPILOGUE {
	AUTOTEST_POPULATION :: 8
} else {
	AUTOTEST_POPULATION :: 48
}
AUTOTEST_SEED :: 12345
FRAMES_PER_PERSON :: 15_000
AUTOTEST_EPILOGUE_FRAME_BUDGET :: 900_000

run_autotest :: proc() -> int {
	defs := get_defs()
	defs.target_population = AUTOTEST_POPULATION

	g := init(defs)

	seed: u64 = AUTOTEST_SEED
	if len(os.args) > 1 {
		if v, ok := strconv.parse_u64(os.args[1]); ok {
			seed = v
		}
	}
	g.seed.value = seed
	g.seed.len = write_seed_text(g.seed.value, &g.seed.text)
	g.autotest.autoplay = true
	max_frames := AUTOTEST_POPULATION * FRAMES_PER_PERSON
	when !config.AUTOTEST_SKIP_EPILOGUE {
		max_frames += AUTOTEST_EPILOGUE_FRAME_BUDGET
	}
	g.autotest.autoplay_max_frames = max_frames
	g.autotest.autobot_target = -1
	g.persist.save_path = "save_autotest.bin"

	init_window(g)

	start_run(g, false)

	ok := loop_until_credits(g)
	served := served_count(g)
	total := person_count(g)
	frames := run_frame(g)
	seed_out := g.seed.value
	done := g.autotest.autoplay_done
	failed := g.autotest.autoplay_failed

	pass := ok && done && served >= total
	if pass {
		fmt.printf("PASS seed=%d served=%d/%d frames=%d\n", seed_out, served, total, frames)
	} else {
		fmt.printf(
			"FAIL seed=%d served=%d/%d frames=%d timeout=%v mode=%v epilogue_sub=%v\n",
			seed_out,
			served,
			total,
			frames,
			failed,
			g.mode,
			g.epilogue.sub,
		)
	}
	close(g)
	close_window()

	if pass {
		return 0
	}
	return 1
}

}
