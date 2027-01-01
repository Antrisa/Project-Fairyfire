# Glimmerjack achievements on Windows and Steam Deck

The base game has 20 client achievements. The API names in `scripts/achievement_catalog.gd` must stay stable across Steam builds. Only `GJ_TABLE_TURNS` is hidden. The Grimoire uses the same catalog and translations as the import files.

## Build

Use the Godot 4.7.2 desktop editor with its matching export templates. From the project root run the following commands in a fresh checkout.

```sh
python tools/steam/install_godotsteam.py
godot --headless --import
godot --headless --script res://tools/steam/test_achievements.gd
godot --headless --script res://tools/steam/test_sync.gd
godot --headless --audio-driver Dummy --resolution 1280x800 --script res://tools/dev/controller_check.gd
python -c "from pathlib import Path; [Path('build',p).mkdir(parents=True,exist_ok=True) for p in ('win','linux')]"
godot --headless --export-release "Windows Desktop" build/win/Glimmerjack.exe
godot --headless --export-release "Linux" build/linux/Glimmerjack.x86_64
python tools/steam/package_depots.py --windows build/win --linux build/linux --out build/depots
```

The installer checks the pinned [GodotSteam 4.24](https://godotengine.org/asset-library/asset/2445) GDExtension archive and stages only x86-64 Windows and Linux. For an offline build pass `--archive <path-to-the-same-zip>`. The native files stay outside Git. Each ZIP contains the game, matching GodotSteam extension, Steam API library and GodotSteam's MIT notice. The packager fails if either runtime library is missing or has changed. Ship all four files together. Keep these builds on the licensed Steam distribution channel.

App 6044270 uses depot 6044271 on Windows and 6044272 on Linux. A Steam library launch provides the app ID. There is no development AppID override in either ZIP. Standalone builds still track local achievements. Editor and headless runs never initialize the Steam client.

## Updating the catalog

```sh
godot --headless --script res://tools/steam/export_achievements.gd -- /absolute/path/to/steam-import
godot --headless --import
```

The exporter also rebuilds the in-game 64 px badges under `art/arcade/achievements`. Their art comes from Glimmerjack's existing tiles and Patron prints. The borders are drawn at game resolution and the Steam versions are scaled 4× with nearest-neighbor sampling. Review the generated art and translations before uploading.

In Steamworks, use Stats & Achievements → Achievements → Bulk Import/Export. Use English, Korean, Latin American Spanish and Simplified Chinese. Upload the definitions and translations with the 20 achieved PNGs. Steam generates grayscale versions for locked badges. Compare the two exported CSVs to the game catalog before publishing configuration changes. Scope any publication to the intended configuration. No changes to Steam Cloud paths are needed.

## Test and save behavior

- In the game, open Grimoire → Awards. Point at a badge or use the D-pad or shoulder buttons. The hidden badge conceals its art and rule until earned.
- A prior profile can prove a win, −21, Grey Heron, Classic and Hunt victories, both Free Play milestones, a 1,000-gold payout, three winning decks, and Oath 6. The other ten need an event during play.
- A cast belongs to its own hand. The tracker records completed casts only. Splitting starts new evidence per hand. The gold threshold uses the combined net payout after resolving every hand.
- Achievement records travel with the existing Godot save. Loading a legacy save imports its records once. The first connected player claims the local profile. Another Steam account uses its own achievement and deck records. Practice never grants credit.
- Steam callbacks run on the game thread. Matching saved and remote achievements are merged on startup. Failed or unacknowledged stores are retried. Reopening the game retries saved unlocks that Steam lacks. Resetting a local game does not revoke Steam achievements.
- For an account test, update through the Steam library, open Awards, play for a still-locked goal, exit normally and compare with the Steam Library. Use a dedicated test account for a clean start. Avoid clearing a player's Steam stats.
