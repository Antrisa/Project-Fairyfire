# The Changeling • Glimmerjack

The Changeling wears a silver-trimmed coat and diamond earrings. Her white-haired half has a sapphire eye and pale lilac wings. Her black-haired half has a ruby eye and amethyst wings. During Shift, she lifts two crystals as the colors trade sides. She winks and changes back.

## Preview

Open project.godot in Godot 4 and run the project. Press 9 for Shift. Space cycles through the table, resting and portrait layouts. Enter replays the selected clip.

## Add her to Echo Landing

Copy the lowercase changeling folder to res://changeling/. Each scene uses a top-left origin. Keep nearest-neighbor filtering and use whole pixels for coordinates and scaling.

| Scene | Cell | Sheet | Top-left in the 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1152 | (169, 21) |

Draw the 466 × 195 table at (0, 124), then the dealer and finally the deck. When the deck is hidden or moved, use resting.tscn to bring her hands closer together on the felt.

The seated frames give the wings and floating shards 32 extra pixels on either side. The dialogue portrait uses a 64 × 64 face crop enlarged by exactly 2×. The ear tips turn slightly inward and the outer wing and spell effects are hidden in this layout.

Call `$Changeling.react(&"shift")` to trigger the transformation. Idle and talking loop. Call `$Changeling.react(&"idle")` to end dialogue. All seven one-shot clips return to idle.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Glance, blink and glints on the wings |
| 2 | 1 | happy | 12 | Closed-eye smile and a bounce |
| 3 | 2 | sad | 13 | Averted gaze and drooping wings |
| 4 | 3 | angry | 16 | Open palms turn up in protest |
| 5 | 4 | laughing | 16 | Hand covers her mouth as she laughs |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and a nod |
| 8 | 7 | victory | 16 | Fist pumps and lifted wings |
| 9 | 8 | shift | 16 | Light and dark switch sides, hold, then return |

## Artwork

Each layout contains 133 timed frames. Read each of the nine rows from the left, skipping the unused cells at the end of each 16-cell row. Animation durations are in the SpriteFrames resources and timing.json. Holds and returning poses repeat artwork.

Stack the ten animated layers in numerical order, from hindwings to spell. Left and right refer to the viewer. The seated and portraits folders include stills for each clip. The Shift stills show her reversed form. The 58 × 58 power tile uses the face crop at (204, 26) in the full preview.

The main sheets use up to 31 visible colors. The muted blue #8A9CC0 comes from the original Changeling game scene. The optional strict_palette folder uses only colors from the supplied Gloaming palette and gives her a lighter blue complexion. Replace the three PNGs inside res://changeling/ with the matching files from strict_palette/changeling/ to use that version. Timing and positions stay the same.
