# Round 7 web console (post-deferred audio init)

Captured on load before first user gesture (`docs/qa/web/console_on_load.txt`).

## Reduced in Round 7

- **AudioContext was not allowed** — removed `new AudioContext()` from `web_audio_unlock` in `fivek_storage.js`; native/web game `audio_init()` now runs only after the first click/key on web (`web_audio.odin` + no audio in `web_start`).

## Remaining warnings (~39) and why

| Source | Count | Reason |
|--------|-------|--------|
| `IMAGE: ImageFromImage(), rectangle provided not valid` | ~34 | Raylib font atlas / glyph bake for Sholom and UI atlases; some codepoints or grid cells produce empty sub-rects. Harmless placeholders; fixing needs per-glyph atlas audit or a different font load path. |
| `GL: NPOT textures extension not found` | 1 | WASM/WebGL2 software renderer / browser limits; raylib logs limited NPOT support. |
| `GetMonitorCount/GetMonitorPosition/SetWindowPosition not implemented` | 4 | Expected on canvas/WASM — desktop window APIs are stubs. |

## WebGL performance notes

Four **GPU stall** style warnings can still appear when the first large textures upload; they are browser/devtools heuristics, not separate game logs.