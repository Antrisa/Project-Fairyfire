# The Red Thorn Queen • Glimmerjack

The queen wears a black briar crown above her dark red hair. Her four wings curl like rose petals. In Bloom, roses open in her palms, along her wings and across her crown.

## Preview

Open project.godot in Godot 4 and run the project. Press 9 for Bloom. Space cycles through the table, resting and portrait layouts. Enter replays the selected clip.

## Add her to Echo Landing

Copy the lowercase thorn_queen folder to res://thorn_queen/. Each scene uses a top-left origin. Keep nearest-neighbor filtering and use whole pixels for coordinates and scaling.

| Scene | Cell | Sheet | Top-left in the 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1152 | (169, 21) |

Draw the 466 × 195 table at (0, 124), then the dealer and finally the deck. When the deck is hidden or moved, use resting.tscn to bring her hands closer together on the felt.

The seated frames allow 32 pixels on either side for her wings. The dialogue portrait uses a 64 × 64 face crop enlarged by exactly 2×. Her ear tips turn slightly inward to fit. The roses on her crown open during Bloom.

Call `$ThornQueen.react(&"bloom")` to play her signature move. Idle and talking loop. Call `$ThornQueen.react(&"idle")` to end dialogue. All seven one-shot clips return to idle.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Glance, blink and gentle wing movement |
| 2 | 1 | happy | 12 | Closed-eye smile and a bounce |
| 3 | 2 | sad | 13 | Averted gaze and drooping wings |
| 4 | 3 | angry | 16 | Open palms turn up in protest |
| 5 | 4 | laughing | 16 | Hand covers her mouth as she laughs |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and a nod |
| 8 | 7 | victory | 16 | Fist pumps and lifted wings |
| 9 | 8 | bloom | 16 | Roses open as her hands rise, then petals fall |

## Artwork

Each layout contains 133 timed frames. Read each of the nine rows from the left, skipping the unused cells at the end of each 16-cell row. Animation durations are in the SpriteFrames resources and timing.json. Holds and returning poses repeat artwork.

Stack the eleven animated layers in numerical order, from hindwings to bloom. Left and right refer to the viewer. The seated and portraits folders include stills for each clip. The portraits folder also contains a 58 × 58 power tile.

The seated sheets use 27 visible colors and the portrait sheet uses 25. All colors come from the included Gloaming palette. Alpha is either fully opaque or fully transparent.
