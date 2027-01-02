# itch.io browser package

Build:

```bash
export PATH="$PATH:/path/to/emsdk/upstream/bin"
source /path/to/emsdk/emsdk_env.sh
./run.sh wasm
```

Upload **`dist/fivek-itch-web.zip`** (or zip the contents of `web/` so `index.html` is at the zip root). Relative paths only; embed size **960×540** with fullscreen allowed (see `web/index_shell.html` + `web/fivek_storage.js`).