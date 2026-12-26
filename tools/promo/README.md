# Promo: thumbnails and trailer (2026-12-25)

Result: `assets/promo/` (six thumbnails 1920x1080, trailer 29.9 s). The version from 2026-12-22 is in `assets/promo/old_2026-12-22/`.

- `film/` temporary rig for Studio (classic yellow/blue/green character, cameras). Goes in only for filming, never save the place with it. During filming the player has `SaveOff` and `LeaderboardService` has the attribute `TestStore`; take both out afterwards.
- `StudioDeviceSimulatorService:SetDeviceAsync("hd_1080")` makes recordings 3840x2144; set it back to `"default"`.
- `swift/` small video tools (no ffmpeg here), compile with `swiftc`. Scripts run with Blender's Python (OpenImageIO + numpy).
- `cut2.py` cut-outs into `cut/`; `t1`-`t6.py` thumbnails; `icon.py a..g` square icons (g is the one in use); `cuts.py` cut list -> frames; `render.py [frames]` titles, effects, logo; `mix.py` music and game sound; then `enc out 897 mix.wav trailer.mp4 18`.
- Not kept here: the raw recordings (1 GB), background plates (`fr/`) and `song.npy` (music "Colossal Force", Roblox audio 1841319274). Paths in the scripts are relative to the folder they ran in.
