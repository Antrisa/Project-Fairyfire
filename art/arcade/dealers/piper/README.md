# The Piper v2 • Glimmerjack

The Piper plays seven gold panpipes. The notes around her shoulders fan out like wings during her solo. Her hand on the viewer’s left keeps a continuous grip on the long pipes. Her free hand gestures, covers her mouth, or rejoins the instrument.

## Preview

Open project.godot in Godot 4 and run the project. Press 9 to play the solo. Space switches between the table, resting and portrait views. Enter replays the last clip. The performance is silent.

## Add her to Echo Landing

Copy the piper folder into res://piper/ alongside the other dealers. Keep the preview project separate. Each scene uses a top-left origin and nearest-neighbor filtering. Place and scale on whole pixels.

| Scene | Frame | Atlas | Position in the 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1152 | (169, 21) |

The seated frames add 32 pixels on each side of the original 128-pixel cell. Shift the top-left anchor 32 pixels left so her face stays centered. Leave room for the notes on both sides.

- Draw table.tscn over the 466 × 195 table at (0, 124). She holds the pipes above the deck. Draw the deck last.
- Use resting.tscn with the deck hidden or moved. She rests her free hand on the felt.
- Use portrait.tscn for dialogue. The 64 × 64 face crop is enlarged by exactly 2×.

Call `$Piper.react(&"playing")` to start the solo. Idle and talking loop. Call `$Piper.react(&"idle")` to end dialogue. The other seven clips return to idle automatically.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Closed-eye smile, glance and feather sway |
| 2 | 1 | happy | 12 | A little bounce and a grin |
| 3 | 2 | sad | 13 | Averted gaze and a sigh |
| 4 | 3 | angry | 16 | One palm turns up in protest |
| 5 | 4 | laughing | 16 | Hand covers her mouth as she laughs |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and a nod |
| 8 | 7 | victory | 16 | One raised fist and bright notes |
| 9 | 8 | playing | 16 | Lifts the pipes, moves across the tubes and lowers them |

## Artwork

Read each of the nine rows from the left and skip unused cells at the end. Each row has space for 16 frames. The SpriteFrames resources and timing.json give durations for all 133 timed frames per layout. Holds and returning poses repeat artwork.

Stack the animated layers in numerical order. Notes, hair, coat, head, cap, face, panpipes and both arms share the same grid. Left and right refer to the viewer. The seated and portraits folders contain key poses. The 58 × 58 power tile uses the face crop at (204, 26) in the full preview.

The main sheets use 22 visible colors, including the two teals #145E62 and #1F8A8A from the Piper scene. The strict_palette folder contains alternative sheets and stills drawn entirely from the original Gloaming palette. Replace the three PNG files inside res://piper/ with the matching files from strict_palette/piper/ to use the green version. Timing, layers and positions are identical.
