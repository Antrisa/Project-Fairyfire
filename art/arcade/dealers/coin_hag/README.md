# The Coin Hag • Glimmerjack

The Hag is a young fairy with strawberry-blonde curls, freckles, green eyes and a patched olive hood. The cream wings repeat the stitched repairs on her cape. The lower wings follow the upper pair with a short delay.

## Preview

Open project.godot with Godot 4 and run the project. Press 9 for the coin flip. Space cycles through the table, resting and portrait layouts. Enter replays the selected clip.

## Use in Echo Landing

Copy the lowercase coin_hag folder to res://coin_hag/. Each scene has a top-left origin. Keep nearest-neighbor filtering, whole-pixel positions and integer scaling.

| Scene | Cell | Sheet | Top-left position in the 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1152 | (169, 21) |

Draw the 466 × 195 table at (0, 124), then the dealer, then the deck. Use resting.tscn when the deck is hidden or moved. The hands sit closer together on the felt in this version.

The extra 32 pixels on each side keep the full wings visible. For dialogue, the portrait uses a 64 × 64 face crop enlarged exactly 2×. Her gaze follows the coin outside the portrait crop. Use a seated scene to see the full toss and catch.

Call `$CoinHag.react(&"coin_flip")` to toss the coin. Idle and talking loop. End dialogue with `$CoinHag.react(&"idle")`. All seven one-shot clips return to idle.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Glance, blink and glints across the wings |
| 2 | 1 | happy | 12 | Closed-eye smile and a bounce |
| 3 | 2 | sad | 13 | Lowered gaze and drooping wings |
| 4 | 3 | angry | 16 | Open palms turn up in protest |
| 5 | 4 | laughing | 16 | Hand covers her mouth as she laughs |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and a nod |
| 8 | 7 | victory | 16 | Fist pumps and raised wings |
| 9 | 8 | coin_flip | 16 | A thumb flick sends a gold coin spinning up and back into her palm |

## Artwork

Each layout includes 133 timed frames. Read the nine rows from the left, skipping the unused cells at the end of each 16-cell row. SpriteFrames resources and timing.json include the frame durations. Some poses repeat for holds and returns.

The transparent sheets use up to 31 visible colors from the original Gloaming palette. Stack the ten animated layers in numerical order from hindwings to coin. Left and right refer to the viewer. The seated and portraits folders contain key poses. The 58 × 58 power tile uses the face crop at (204, 26) in the full preview.
