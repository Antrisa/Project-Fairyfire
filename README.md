# Glimmerjack: Fae Casino

A roguelike blackjack game in a fae casino, built in Godot 4.7.2. It started as a mini-game in Echo Landing
(Antrisa/Project-Deneb, branch art24) and is being made into a standalone release for Steam and Google Play.

## Layout

- `main.tscn`, `scripts/main.gd`: the root. Window, buses, sounds, the save file and settings.
- `scripts/host.gd`: the table the game draws on (Echo Landing's arcade cabinet, fae look only).
- `scripts/arcade_cards.gd`: the game itself, kept as close to Project-Deneb art24 as possible.
- `scripts/music_player.gd`: plays the song the game asks for, with fades and the title's loop point.
- `scripts/menus.gd`: the standalone's own screens (see Menus).
- `scripts/fonts.gd`: bitmap font metrics. `scripts/glimmer_dealer_timing.gd`: dealer animation timing.
- `art/arcade/`, `opening/`, `audio/`: art, the opening scene, sounds and music.
- `tools/dev/`: the art, sound and music generators, and `glimmer_shot.gd` for headless screenshots.

## Files it writes

- `user://glimmerjack.cfg`: progress (best run, wins, decks, tips seen, the market snapshot), with a `.bak` copy.
- `user://settings.cfg`: volumes, music on or off, fullscreen.

## Keys

F11 or Alt+Enter: fullscreen or a window. M: music off and on. Esc: the pause menu in a run, or close a menu.

## Menus

`scripts/menus.gd` draws the main menu under the title (Continue, New run, Grimoire, Settings, Credits, Quit),
Settings, the pause menu, the yes/no box and the credits, over the table and the opening. A run left earlier waits
in `main.saved_run` while the title is up; Continue hands it back to the game.
