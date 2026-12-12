# Glimmerjack • After Dark

Open project/project.godot in Godot 4.7.2 and press F5. Allow the first import to finish. The standalone showcase plays for 77 seconds and repeats. Its 640 × 360 viewport uses integer scaling and nearest filtering. No external build steps are required to play it.

| Key | Time | Preview |
| --- | --- | --- |
| 1 | 0s | The Piper takes a wager. Hare and Harper trigger on a winning hand. |
| 2 | 7s | The Changeling demonstrates shadow smoke, shattering glass and gilt sparks. |
| 3 | 13s | Illustrated spell and patron tips open on hover. |
| 4 | 20s | Fireflies, petals, a distant flock and a shooting star pass behind Sorrel. |
| 5 | 28s | A seal breaks and the pack fans out. Click a revealed card to inspect it. |
| 6 | 35s | Ten dealer exits lead to Aurelith. |
| 7 | 55s | The Gilded and Shadow Queen each enter and depart with a change of music. |
| 8 | 64s | Bankruptcy |
| 9 | 70s | Victory |

Use Left and Right to change chapters, R to restart one, Space to pause and M to mute. Click either result screen to return to the wager. F or Escape opens the earlier title and art demo. Relaunch to return to the reel.

Press T for the interactive table. Use the arrows to change dealer or Space to replay the bet. Hover over the three right-hand spells or four lower patron portraits. Click a portrait to send its magic to the first player card. Ambient events occur about once every 23 seconds. T returns to the reel. Table mode pauses the timed soundtrack. The inherited bottom buttons are scenery in this mode.

## Handoff for Claude

This is an independent effects demo. Its hands, bonuses, tip text, pack contents, dealer order and run records illustrate the art. For the live game, use the existing rules, draw events and run history. Import the selected resources into the matching paths. Keep the game's project settings and main scene. HANDOFF.md and SHOE.md cover the earlier frame and dealing assets.

New work lives in project/flourish and project/art/arcade/flourish. The demo script extends showcase/first_deal.gd and uses the existing dealer, card, patron and title layers. The reusable card effect below works independently of the reel. Include dynamically loaded PNGs when exporting.

### Destroy any card

Copy flourish/card_break.gd and art/arcade/flourish/deck into the matching res:// paths. On destruction, hide the old face and spawn at its center in the local coordinates of your FX layer. Leave the gameplay calculation in the existing handler.

```gdscript
const CardBreak = preload("res://flourish/card_break.gd")
# Example for the eight of Winter
func on_break(fx_layer: Node2D, card_center: Vector2) -> void:
    CardBreak.spawn(fx_layer, card_center, 3, 8, "glass")
```

Season is 0 Spring, 1 Summer, 2 Autumn, 3 Winter. Ranks are 1 through 13 from Ace through King. Use smoke, glass or gilt. Each of the 156 sheets contains 48 frames of 112 × 112 in eight columns, read across then down at 30 fps. The native 30 × 42 face starts at (41, 35) within the cell. Give particles room to travel outside the card. Each spawned effect frees itself after 1.6 seconds. The three loose sheets outside deck are the reel examples.

### Timing and layers

- In flourish/reel.gd, activate takes a zero-based portrait index, seconds since trigger, target center, color and bonus string. Run it for each real proc and pass the actual affected card. Use the three spell and four patron regions in _unhandled_input for tooltip timing. Replace INFO with live rules text.
- winnings illustrates a 12-gold wager in two fives and two singles. On a win the stake returns separately from the six-gold profit. Bind flights to transaction events. Count each transfer once. Player draws alone change the front shoe counter.
- Call ambient_clock with uninterrupted table time behind the dealer and felt. farewell takes the cast index and elapsed seconds over two seconds. Swap the backdrop at 1.4 seconds and supply the actual next opponent in place of the sequential demo order. The paired 16 × 16 frames of motes.png use six columns in CAST order followed by leaves, birds and shards.
- open_pack splits the wax at 1.1 seconds. Drive the fan and rare shine from the rolled rewards. encounter uses form 10 or 11. The music cue aurelith.ogg spans both arrivals with Shadow at 4.5 seconds. woodland.ogg is the complete timed mix. The ten WAV files in flourish/audio are isolated cues for live events. Avoid layering them on the full mix.
- results takes elapsed seconds and a win flag. Feed run_win and run_loss from the finished run. Replace the two example patron names with the display name and art for the patron that contributed the most gold. Decide ties in the game logic.

## Optional source and checks

The source folder contains the new pixel and music generators. From a working copy of this folder run bash source/build.sh with Node.js, ImageMagick 7 and FFmpeg with libvorbis to regenerate the new art and audio. It writes over the generated files. The earlier dealer and interface artwork is supplied ready to use.

The tests folder contains the Godot checks. After import run godot --headless --path project --script ../tests/deck_test.gd from this directory, substituting test_reel.gd or verify_counts.gd for the other checks.
