# The Glamourer • Glimmerjack

Her split mask and single gold horn carry over from the reference. One rose diamond on each upper wing echoes the tiara. The upper wings sweep down as she sighs and lift for victory.

## Run the preview

Open project.godot in Godot 4 and run the project. Press Space to switch between table, resting and portrait views. Use 1–8 for the reactions below and Enter to replay. The deck and table are separate from the character.

## Add her to Echo Landing

Copy the glamourer folder into res://glamourer/ alongside the other dealers. Leave the preview project separate.

- Place table.tscn at (169, 21) above the 466 × 195 table at (0, 124) in a 466 × 319 scene. Draw the deck on top. The origin is the top-left corner of the 128 × 128 cell.
- Use resting.tscn with the deck moved or hidden. Her hands rest closer together.
- Use portrait.tscn for dialogue. The close-up enlarges a 64 × 64 crop at (32, 2) by exactly 2×. The two seated versions show the full wings.
- The scenes use nearest-neighbor filtering. Keep placement and scaling on whole pixels. Disable any older overlays for hands, faces or breathing on this dealer.

All three scenes expose the same react method. For example, call `$Glamourer.react(&"laughing")`. The six one-shot reactions return to idle. Call `$Glamourer.react(&"idle")` to end the talking loop.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Breath, wing movement, tiara glint and blink |
| 2 | 1 | happy | 12 | Smirk, grin and a wink behind the ivory half |
| 3 | 2 | sad | 13 | Averted gaze, lowered chin and sigh |
| 4 | 3 | angry | 16 | Hands turn palm up in protest |
| 5 | 4 | laughing | 16 | Elbow lifts as she covers her mouth |
| 6 | 5 | fidget | 16 | Alternating fingers and glances |
| 7 | 6 | talking | 14 | Speech mouth shapes and a nod |
| 8 | 7 | victory | 16 | Fist pumps, spreading wings and diamond glints |

## Art files

Each transparent atlas is 2048 × 1024 with 16 columns and 8 rows. Read each row from the left and skip its empty tail. The Godot SpriteFrames resources and timing.json contain durations for all 117 timed frames per layout. Holds and returning poses repeat artwork.

In layers, the two animated sets stack from 1 through 7. Wings, hair, gown, head, mask and expression, screen-left arm and screen-right arm share the same grid. Hand examples are in hand_poses. Stills are in seated and portraits. The 58 × 58 power tile uses the scene crop at (204, 26).

The default art uses 23 colors from the supplied Glimmerjack palette. The optional_magenta folder uses five extra colors for a deeper berry and plum finish closer to the reference. To switch, replace the three atlas PNGs in res://glamourer/ with the corresponding files from optional_magenta/glamourer/. The animation resources and timings are identical. Keep the original PNGs if you want to switch back.
