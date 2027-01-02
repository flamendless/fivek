package assets

import "core:c"
import "core:log"
import rl "vendor:raylib"

load_texture_raw :: proc(path: cstring) -> rl.Texture2D {
	log.infof("loading texture %s", path)
	tex := rl.LoadTexture(path)
	if tex.id == 0 {
		log.warnf("failed to load texture %s", path)
	}
	return tex
}

apply_texture_opts :: proc(tex: rl.Texture2D, opts: Texture_Opts) {
	if tex.id == 0 {
		return
	}
	rl.SetTextureFilter(tex, opts.filter)
	rl.SetTextureWrap(tex, opts.wrap)
}

// ASCII + common punctuation for UI; avoids invalid atlas rects from empty glyph slots.
TITLE_FONT_CODEPOINTS :: [95]rune {
	32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
	48, 49, 50, 51, 52, 53, 54, 55, 56, 57,
	58, 59, 60, 61, 62, 63, 64,
	65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90,
	91, 92, 93, 94, 95, 96,
	97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122,
	123, 124, 125, 126,
}

load_font_raw :: proc(path: cstring) -> rl.Font {
	log.infof("loading font %s", path)
	codepoints := TITLE_FONT_CODEPOINTS
	font := rl.LoadFontEx(path, 32, raw_data(codepoints[:]), c.int(len(codepoints)))
	if font.texture.id == 0 {
		log.warnf("failed to load font %s", path)
	} else {
		rl.SetTextureFilter(font.texture, .POINT)
	}
	return font
}