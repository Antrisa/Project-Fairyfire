# Glimmerjack: Fae Casino

A roguelike blackjack game in a fae casino, built in Godot 4.7.2. It started as a mini-game in Echo Landing
(Antrisa/Project-Deneb, branch art24) and is being made into a standalone release for Steam and Google Play.

## Experimental PC build

This branch brings the [mobile v4 gameplay](https://github.com/Antrisa/Project-Fairyfire/commit/6ba1d13c57a2bff16b233c28a1b0aafaedaf1267) to the desktop table.
It keeps the original PC layout, mouse input and keyboard shortcuts. Use the mobile branch for the phone UI.

- Hover over a market offer to see its rules, the gold you would have left and an estimate of how many low bets that covers. Borrowed powers can change the next bet.
- In the Hunt, taking Fairy Gold after a win from deal 10 onward also drains up to one low bet from the dealer.
- Your first ordinary win against a final boss drains up to half their full purse. You still get the full payout. A winning double or 21 bypasses the guard. Each Queen form starts with a guard.
- Win the final table with fewer than three losing main deals to earn a crown. A split counts once by net result. Both Queen forms count together. See Grimoire > Stats.
- Signika renders at the window's display scale. The logo, illustrations and frames retain the original pixel art. The [font licence](art/fonts/Signika-OFL.txt) ships inside the game pack.

### Build and test

Use Godot 4.7.2 and its matching export templates. From the project root, run the following commands. The export folders must exist before exporting.

```sh
godot --headless --import
godot --headless --audio-driver Dummy --script res://tools/dev/balance_check.gd
godot --headless --audio-driver Dummy --script res://tools/dev/desktop_check.gd
godot --headless --export-release "Windows Desktop" build/windows/Glimmerjack.exe
godot --headless --export-release "Web" build/web/index.html
```

Windows x64 uses a standalone unsigned executable with an embedded pack. The Web export is single-threaded. Serve the contents of `build/web/` over HTTP or zip them with `index.html` at the archive root for itch.io.

## Layout

- `main.tscn`, `scripts/main.gd`: the root. Window, buses, sounds, the save file and settings.
- `scripts/host.gd`: the table the game draws on (Echo Landing's arcade cabinet, fae look only).
- `scripts/arcade_cards.gd`: the game itself, kept as close to Project-Deneb art24 as possible.
- `scripts/music_player.gd`: plays the song the game asks for, with fades and the title's loop point.
- `scripts/menus.gd`: the standalone's own screens (see Menus).
- `scripts/fonts.gd` handles font metrics and drawing. `scripts/glimmer_dealer_timing.gd`: dealer animation timing.
- `art/arcade/`, `opening/`, `audio/`: art, the opening scene, sounds and music.
- `tools/dev/`: the art, sound and music generators, and `glimmer_shot.gd` for headless screenshots.

## Files it writes

- `user://glimmerjack.cfg`: progress (best run, wins, decks, tips seen, the market snapshot), with a `.bak` copy.
- `user://settings.cfg`: volumes, music on or off, fullscreen.

## Keys

Click a button once to act. Use H to hit, S to end your turn, D to double and P to split. Use 1–3 to bet and 1–5 for spells during your turn. Esc pauses or closes a menu. F11 or Alt+Enter toggles fullscreen. M toggles music.

## Menus

`scripts/menus.gd` draws the main menu under the title (Continue, New run, Grimoire, Settings, Credits, Quit),
Settings, the pause menu, the yes/no box and the credits, over the table and the opening. A run left earlier waits
in `main.saved_run` while the title is up; Continue hands it back to the game.
