# Moth Queen • Glimmerjack

The Moth Queen wears a cream ruff and a crescent diadem. Her forewings carry a gold moon and star on each side. The smaller hindwings follow a beat later as the wings open and settle.

## Run the preview

Open project.godot in Godot 4 and run the project. Press Space to switch between table, resting and portrait views. Use 1–8 for the reactions below and Enter to replay. The deck and table are separate from the Moth Queen.

## Add her to Echo Landing

Copy the moth_queen folder into res://moth_queen/ alongside the other dealers. Leave the preview project separate. Each scene uses a top-left origin.

| Scene | Frame | Atlas | Position on the 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1024 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1024 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1024 | (169, 21) |

The seated frames add 32 pixels on each side of the original 128-pixel cell. Shift the top-left anchor 32 pixels left to keep the Moth Queen’s face centered on the dealer position. Leave room for her full wings in any parent container.

- Draw table.tscn over the 466 × 195 table at (0, 124). Draw the deck last.
- Use resting.tscn with the deck moved or hidden. Her hands rest closer together.
- Use portrait.tscn for dialogue. The portrait includes the full antennae and enlarges a 64 × 64 crop by exactly 2×.
- Keep placement and scaling on whole pixels. Use nearest-neighbor filtering.

Call `$Moth_Queen.react(&"laughing")` to start a reaction. The six one-shot reactions return to idle. Call `$Moth_Queen.react(&"idle")` to end the talking loop.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Closed-eye smile, slow glance and a glint across the moons |
| 2 | 1 | happy | 12 | Broad smile and lifted forewings |
| 3 | 2 | sad | 13 | Averted gaze and drooping wings |
| 4 | 3 | angry | 16 | Palms turn up in protest |
| 5 | 4 | laughing | 16 | Elbow bends and hand covers her mouth |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and a nod |
| 8 | 7 | victory | 16 | Fist pumps, lifted wings and brightening stars |

## Art files

The transparent sheets have 16 columns and 8 rows. Read each row from the left and skip its empty tail. The SpriteFrames resources and timing.json give durations for all 117 timed frames per layout. Holds and returning poses repeat artwork.

Stack the animated layers from 1 through 8. Wings, hair, gown, head, antennae, expression, screen-left arm and screen-right arm share a grid. Individual hand examples are in hand_poses. Stills are in seated and portraits. The 58 × 58 power tile uses the scene crop at (204, 26). The transparent dealer artwork uses the supplied Glimmerjack palette.
