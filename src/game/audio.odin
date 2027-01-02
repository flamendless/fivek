package game

import "core:log"
import rl "vendor:raylib"

Audio_State :: struct {
	ready:      bool,
	music:      rl.Music,
	sfx_serve:  rl.Sound,
	sfx_coin:   rl.Sound,
	sfx_recruit: rl.Sound,
}

@(private = "file")
audio: Audio_State

audio_init :: proc() {
	if !rl.IsAudioDeviceReady() {
		rl.InitAudioDevice()
	}
	if !rl.IsAudioDeviceReady() {
		return
	}
	audio.sfx_serve = rl.LoadSound("assets/audio/serve.wav")
	audio.sfx_coin = rl.LoadSound("assets/audio/coin.wav")
	audio.sfx_recruit = rl.LoadSound("assets/audio/recruit.wav")
	audio.music = rl.LoadMusicStream("assets/audio/music.ogg")
	if audio.music.frameCount > 0 {
		rl.PlayMusicStream(audio.music)
	}
	audio.ready = audio.sfx_serve.frameCount > 0 || audio.music.frameCount > 0
	if !audio.ready {
		log.warn("audio: no assets loaded (game is silent)")
	}
}

audio_shutdown :: proc() {
	if audio.sfx_serve.frameCount > 0 {
		rl.UnloadSound(audio.sfx_serve)
	}
	if audio.sfx_coin.frameCount > 0 {
		rl.UnloadSound(audio.sfx_coin)
	}
	if audio.sfx_recruit.frameCount > 0 {
		rl.UnloadSound(audio.sfx_recruit)
	}
	if audio.music.frameCount > 0 {
		rl.UnloadMusicStream(audio.music)
	}
	if rl.IsAudioDeviceReady() {
		rl.CloseAudioDevice()
	}
	audio = {}
}

audio_effective_sfx_volume :: proc(g: ^Game) -> f32 {
	if g.user_settings.mute {
		return 0
	}
	return g.user_settings.sfx_volume
}

audio_effective_music_volume :: proc(g: ^Game) -> f32 {
	if g.user_settings.mute {
		return 0
	}
	return g.user_settings.music_volume
}

audio_update :: proc(g: ^Game, dt: f32) {
	if !audio.ready {
		return
	}
	if audio.music.frameCount > 0 {
		rl.UpdateMusicStream(audio.music)
		rl.SetMusicVolume(audio.music, audio_effective_music_volume(g))
	}
}

audio_play_serve :: proc(g: ^Game) {
	if audio.ready && audio.sfx_serve.frameCount > 0 {
		rl.SetSoundVolume(audio.sfx_serve, audio_effective_sfx_volume(g))
		rl.PlaySound(audio.sfx_serve)
	}
}

audio_play_coin :: proc(g: ^Game) {
	if audio.ready && audio.sfx_coin.frameCount > 0 {
		rl.SetSoundVolume(audio.sfx_coin, audio_effective_sfx_volume(g))
		rl.PlaySound(audio.sfx_coin)
	}
}

audio_play_recruit :: proc(g: ^Game) {
	if audio.ready && audio.sfx_recruit.frameCount > 0 {
		rl.SetSoundVolume(audio.sfx_recruit, audio_effective_sfx_volume(g))
		rl.PlaySound(audio.sfx_recruit)
	}
}