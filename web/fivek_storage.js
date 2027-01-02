// Reconstructed from the previously published fivek-browser-debug-win64.zip
// (Google Drive, modified 2026-12-07 23:04 PHT). The repo's run.sh expects
// web/fivek_storage.js but .gitignore ("web/*") excludes it, so it is not committed.
addToLibrary({
  fivek_achievements_storage_get: function(buf, max_len) {
		var s = localStorage.getItem("fivek:achievements");
		if (!s) {
			return 0;
		}
		stringToUTF8(s, buf, max_len);
		return lengthBytesUTF8(s);
	},

  fivek_achievements_storage_get_len: function() {
		var s = localStorage.getItem("fivek:achievements");
		if (!s) {
			return 0;
		}
		return lengthBytesUTF8(s);
	},

  fivek_achievements_storage_set: function(ptr) {
		localStorage.setItem("fivek:achievements", UTF8ToString(ptr));
	},

  fivek_career_storage_get: function(buf, max_len) {
		var s = localStorage.getItem("fivek:career_stats");
		if (!s) {
			return 0;
		}
		stringToUTF8(s, buf, max_len);
		return lengthBytesUTF8(s);
	},

  fivek_career_storage_get_len: function() {
		var s = localStorage.getItem("fivek:career_stats");
		if (!s) {
			return 0;
		}
		return lengthBytesUTF8(s);
	},

  fivek_career_storage_set: function(ptr) {
		localStorage.setItem("fivek:career_stats", UTF8ToString(ptr));
	},

  fivek_intro_prefs_storage_get: function(buf, max_len) {
		var s = localStorage.getItem("fivek:intro_prefs");
		if (!s) {
			return 0;
		}
		stringToUTF8(s, buf, max_len);
		return lengthBytesUTF8(s);
	},

  fivek_intro_prefs_storage_get_len: function() {
		var s = localStorage.getItem("fivek:intro_prefs");
		if (!s) {
			return 0;
		}
		return lengthBytesUTF8(s);
	},

  fivek_intro_prefs_storage_set: function(ptr) {
		localStorage.setItem("fivek:intro_prefs", UTF8ToString(ptr));
	},

  fivek_open_url: function(ptr) {
		window.open(UTF8ToString(ptr), "_blank", "noopener,noreferrer");
	},

  fivek_web_storage_get: function(buf, max_len) {
		var s = localStorage.getItem("fivek:save_fivek.bin");
		if (!s) {
			return 0;
		}
		stringToUTF8(s, buf, max_len);
		return lengthBytesUTF8(s);
	},

  fivek_web_storage_get_len: function() {
		var s = localStorage.getItem("fivek:save_fivek.bin");
		if (!s) {
			return 0;
		}
		return lengthBytesUTF8(s);
	},

  fivek_web_storage_remove: function() {
		localStorage.removeItem("fivek:save_fivek.bin");
	},

  $fivek_local_storage_set: function(key, ptr) {
		try {
			localStorage.setItem(key, UTF8ToString(ptr));
			return 1;
		} catch (e) {
			window.__fivekStorageError = String(e);
			return 0;
		}
	},
  fivek_web_storage_set: function(ptr) {
		var primary = "fivek:save_fivek.bin";
		var backup = "fivek:save_fivek.bin.bak";
		var payload = UTF8ToString(ptr);
		try {
			var prev = localStorage.getItem(primary);
			if (prev) {
				localStorage.setItem(backup, prev);
			}
		} catch (e) {}
		fivek_local_storage_set(primary, ptr);
	},
  fivek_settings_storage_get: function(buf, max_len) {
		var s = localStorage.getItem("fivek:settings_v1");
		if (!s) {
			return 0;
		}
		stringToUTF8(s, buf, max_len);
		return lengthBytesUTF8(s);
	},
  fivek_settings_storage_get_len: function() {
		var s = localStorage.getItem("fivek:settings_v1");
		if (!s) {
			return 0;
		}
		return lengthBytesUTF8(s);
	},
  fivek_settings_storage_set: function(ptr) {
		return fivek_local_storage_set("fivek:settings_v1", ptr) ? 1 : 0;
	},
  web_storage_error_len: function() {
		var e = window.__fivekStorageError || "";
		return lengthBytesUTF8(e);
	},
  web_storage_error_get: function(buf, max_len) {
		var e = window.__fivekStorageError || "";
		if (!e) {
			return 0;
		}
		stringToUTF8(e, buf, max_len);
		return lengthBytesUTF8(e);
	},
  web_audio_unlock: function() {
		if (window.__fivekAudioUnlocked) {
			return;
		}
		window.__fivekAudioUnlocked = true;
		try {
			var ctx = window.AudioContext || window.webkitAudioContext;
			if (ctx) {
				var ac = new ctx();
				ac.resume();
			}
		} catch (e) {}
	},

  web_set_system_cursor_visible: function(visible) {
		var canvas = Module.canvas;
		if (!canvas) return;
		canvas.style.cursor = visible ? "default" : "none";
	},

  $fivek_request_canvas_fullscreen: function(enable) {
		var canvas = Module.canvas;
		if (!canvas) {
			return;
		}
		if (enable) {
			var req =
				canvas.requestFullscreen ||
				canvas.webkitRequestFullscreen ||
				canvas.mozRequestFullScreen;
			if (req) {
				var p = req.call(canvas);
				if (p && typeof p.catch === "function") {
					p.catch(function() {
						window.__fivekFullscreen = false;
						fivek_apply_fullscreen_layout(false);
					});
				}
			} else {
				window.__fivekFullscreen = false;
				fivek_apply_fullscreen_layout(false);
			}
		} else {
			var exitFn =
				document.exitFullscreen ||
				document.webkitExitFullscreen ||
				document.mozCancelFullScreen;
			if (exitFn && document.fullscreenElement) {
				exitFn.call(document);
			}
		}
	},
  $fivek_ensure_fullscreen_change_hook: function() {
		if (window.__fivekFullscreenChangeHooked) {
			return;
		}
		window.__fivekFullscreenChangeHooked = true;
		var sync = function() {
			var fs = !!document.fullscreenElement;
			window.__fivekFullscreen = fs;
			fivek_apply_fullscreen_layout(fs);
		};
		document.addEventListener("fullscreenchange", sync);
		document.addEventListener("webkitfullscreenchange", sync);
	},
  web_viewport_is_fullscreen: function() {
		return window.__fivekFullscreen ? 1 : 0;
	},

  $fivek_viewport_client_size: function() {
		var w = window.innerWidth | 0;
		var h = window.innerHeight | 0;
		if (window.visualViewport) {
			w = window.visualViewport.width | 0;
			h = window.visualViewport.height | 0;
		}
		return { w: Math.max(1, w), h: Math.max(1, h) };
	},
  $fivek_sync_fullscreen_canvas: function() {
		if (!window.__fivekFullscreen) {
			return;
		}
		var canvas = Module.canvas;
		if (!canvas) {
			return;
		}
		var s = fivek_viewport_client_size();
		if (canvas.width !== s.w) {
			canvas.width = s.w;
		}
		if (canvas.height !== s.h) {
			canvas.height = s.h;
		}
	},
  $fivek_ensure_viewport_resize_hook: function() {
		if (window.__fivekViewportResizeHooked) {
			return;
		}
		window.__fivekViewportResizeHooked = true;
		var on_resize = function () {
			if (!window.__fivekFullscreen) {
				return;
			}
			fivek_sync_fullscreen_canvas();
		};
		window.addEventListener("resize", on_resize);
		if (window.visualViewport) {
			window.visualViewport.addEventListener("resize", on_resize);
		}
	},

  $fivek_apply_fullscreen_layout: function(enabled) {
		window.__fivekFullscreen = !!enabled;
		var canvas = Module.canvas;
		if (!canvas) {
			return;
		}
		var html = document.documentElement;
		var body = document.body;
		if (enabled) {
			fivek_ensure_viewport_resize_hook();
			html.style.overflow = "hidden";
			html.style.width = "100%";
			html.style.height = "100%";
			body.style.overflow = "hidden";
			body.style.margin = "0";
			body.style.padding = "0";
			body.style.width = "100%";
			body.style.height = "100%";
			body.style.display = "block";
			body.style.minHeight = "";
			body.style.alignItems = "";
			body.style.justifyContent = "";
			canvas.style.position = "fixed";
			canvas.style.left = "0";
			canvas.style.top = "0";
			canvas.style.width = "100%";
			canvas.style.height = "100%";
			canvas.style.maxWidth = "none";
			canvas.style.maxHeight = "none";
			fivek_sync_fullscreen_canvas();
		} else {
			html.style.width = "";
			html.style.height = "";
			body.style.display = "flex";
			body.style.alignItems = "center";
			body.style.justifyContent = "center";
			body.style.minHeight = "100vh";
			canvas.style.position = "";
			canvas.style.left = "";
			canvas.style.top = "";
			canvas.width = 960;
			canvas.height = 540;
			canvas.style.width = canvas.width + "px";
			canvas.style.height = canvas.height + "px";
			canvas.style.maxWidth = "";
			canvas.style.maxHeight = "";
		}
		window.dispatchEvent(new Event("resize"));
	},
  web_viewport_set_fullscreen: function(enabled) {
		fivek_ensure_fullscreen_change_hook();
		fivek_apply_fullscreen_layout(!!enabled);
		fivek_request_canvas_fullscreen(!!enabled);
	},

  web_download_text_file: function(filename_ptr, body_ptr) {
		var name = UTF8ToString(filename_ptr) || "fivek_export.b64";
		var body = UTF8ToString(body_ptr) || "";
		var blob = new Blob([body], { type: "text/plain;charset=utf-8" });
		var url = URL.createObjectURL(blob);
		var a = document.createElement("a");
		a.href = url;
		a.download = name;
		document.body.appendChild(a);
		a.click();
		a.remove();
		setTimeout(function () {
			URL.revokeObjectURL(url);
		}, 2000);
	},
  web_clipboard_write_text: function(text_ptr) {
		var text = UTF8ToString(text_ptr);
		if (!text) {
			return 0;
		}
		if (navigator.clipboard && navigator.clipboard.writeText) {
			navigator.clipboard.writeText(text).catch(function () {});
			return 1;
		}
		return 0;
	},
  web_trigger_save_file_import: function() {
		var el = document.getElementById("fivek-save-import");
		if (el) {
			el.value = "";
			el.click();
		}
	},
  fivek_import_save_text: function(jsText) {
		if (!jsText || !Module._fivek_receive_import_text) {
			return;
		}
		var len = lengthBytesUTF8(jsText) + 1;
		var ptr = _malloc(len);
		stringToUTF8(jsText, ptr, len);
		Module._fivek_receive_import_text(ptr);
		_free(ptr);
	},
  web_viewport_size: function(out_w, out_h) {
		if (window.__fivekFullscreen) {
			var s = fivek_viewport_client_size();
			HEAP32[out_w >> 2] = s.w;
			HEAP32[out_h >> 2] = s.h;
			return;
		}
		var canvas = Module.canvas;
		if (canvas) {
			HEAP32[out_w >> 2] = canvas.width;
			HEAP32[out_h >> 2] = canvas.height;
		} else {
			var s = fivek_viewport_client_size();
			HEAP32[out_w >> 2] = s.w;
			HEAP32[out_h >> 2] = s.h;
		}
	},
});
