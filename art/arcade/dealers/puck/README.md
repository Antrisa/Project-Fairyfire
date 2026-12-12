# Puck • Glimmerjack

Puck has a warm smile, a two-point cap and four harlequin wings. The bells on her cap swing at different times. The lower wings taper to plain points.

## Run the preview

Open project.godot in Godot 4 and run the project. Press Space to switch between table, resting and portrait views. Use 1–8 for the reactions below and Enter to replay. The deck and table are separate from Puck.

## Add her to Echo Landing

Copy the puck folder into res://puck/ alongside the other dealers. Leave the preview project separate. Each scene uses a top-left origin.

| Scene | Frame | Atlas | Position on the 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1024 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1024 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1024 | (169, 21) |

The seated frames add 32 pixels on each side of the original 128-pixel cell. Shift the top-left anchor 32 pixels left to keep Puck’s face centered on the dealer position. Leave room for her full wings in any parent container.

- Draw table.tscn over the 466 × 195 table at (0, 124). Draw the deck last.
- Use resting.tscn with the deck moved or hidden. Her hands rest closer together.
- Use portrait.tscn for dialogue. The close-up uses a tighter cap design to fit both bells inside the portrait.
- Keep placement and scaling on whole pixels. Use nearest-neighbor filtering.

Call `$Puck.react(&"laughing")` to start a reaction. The six one-shot reactions return to idle. Call `$Puck.react(&"idle")` to end the talking loop.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Relaxed smile, blink and a glint along the wings |
| 2 | 1 | happy | 12 | Wink and uneven wing flutter |
| 3 | 2 | sad | 13 | Averted gaze and drooping wings |
| 4 | 3 | angry | 16 | Palms turn up in protest |
| 5 | 4 | laughing | 16 | Elbow bends and hand covers her mouth |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and a nod |
| 8 | 7 | victory | 16 | Fist pumps, lifted wings and bouncing cap bells |

## Art files

The transparent sheets have 16 columns and 8 rows. Read each row from the left and skip its empty tail. The SpriteFrames resources and timing.json give durations for all 117 timed frames per layout. Holds and returning poses repeat artwork.

Stack the animated layers from 1 through 8. Wings, hair, tunic, head, cap, expression, screen-left arm and screen-right arm share a grid. Individual hand examples are in hand_poses. Stills are in seated and portraits. The 58 × 58 power tile uses the scene crop at (204, 26). The transparent dealer artwork uses the supplied Glimmerjack palette.
