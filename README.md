# Tessera

Provisional name. A grid RPG maker made with Godot 4.7 that runs on desktop and mobile. Game projects
created with it are regular Godot projects.

- Game makers: `docs/user/`
- Tessera developers: `docs/dev/ARCHITECTURE.md`

## After cloning

1. Install Godot 4.7 and make sure `godot` is on your `PATH`.
2. Import once so Godot rebuilds its cache: `godot --headless --path . --import`.
3. Optional, for WebRTC multiplayer: `tools/build/fetch_webrtc_native.sh` downloads the official
   webrtc-native extension (checksum verified) into `addons/webrtc_native/`, which git ignores.
   Pass a game project folder as the first argument to install it there instead.

Nothing else is needed: the Godot cache (`.godot/`), exports and downloaded extensions are not in git
and are rebuilt or fetched on demand.

## Tests

`tests/run.sh test_name` runs one test, `tests/run_all.sh` runs every test. Runs are serialized with a
lock and capped in memory and time, so several runs started at once wait for each other.
