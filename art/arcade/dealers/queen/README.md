# Queen Aurelith • Glimmerjack final boss • v2

Aurelith has three gilded health bars. Each empty bar breaks another part of the disguise. The Shadow Queen stays on screen after the last break. Echo Landing controls her subsequent gameplay and defeat.

| Bars left | Appearance | Clip on entry | Frames | Time |
|---|---|---|---|---|
| 3 | Gilded Queen | gilded_idle | 14 | 3.51 s loop |
| 2 | Gold seams cross the mask | crack | 15 | 1.49 s |
| 1 | Pieces fall from one cheek and the opposite eye | chip | 22 | 2.00 s |
| 0 | The mask shatters and shadow spreads through the wings | unmask | 60 | 5.42 s |

## Preview the fight

Open project.godot in Godot 4 and run the project. Press B to break one bar. Press 9 to play the three breaks in sequence from the beginning. R restores the Gilded Queen. Space switches between the deck, resting and portrait layouts. Enter repeats your last reaction. The bars, deck and dimming forest belong to the preview. All game sprites have transparent backgrounds.

| Key | Reaction | Key | Reaction |
|---|---|---|---|
| 1 | idle | 5 | laughing |
| 2 | happy | 6 | fidget |
| 3 | sad | 7 | talking |
| 4 | angry | 8 | victory |

## Use in Echo Landing

Copy the lowercase aurelith folder to res://aurelith/. Instantiate one scene with the default Aurelith node name. Use nearest-neighbor filtering and integer positioning. Draw the table at (0, 124), the dealer above it and the deck last.

| Scene | Frame | Top-left in a 466 × 319 view | Use |
|---|---|---|---|
| table.tscn | 192 × 128 | (137, 21) | Hands on either side of the deck |
| resting.tscn | 192 × 128 | (137, 21) | Hands together when the deck is hidden |
| portrait.tscn | 128 × 128 | (169, 21) | Face crop at 2× integer scale |

Call `$Aurelith.lose_bar()` once per emptied health bar, or pass the remaining count to `$Aurelith.set_bars(remaining)`. The controller queues skipped breaks. It ignores reactions during a break. Each completed break emits `phase_changed(bars_left)`. Listen for `transformation_finished` to start Shadow Queen gameplay. Call `$Aurelith.set_bars(1, false)` to restore the fractured form without playing earlier breaks. Call `$Aurelith.reset_boss()` for a new encounter.

Use `$Aurelith.react(&"talking")` during dialogue and `$Aurelith.react(&"idle")` when dialogue ends. All other reactions return to the current form's idle animation. The four prefixes are gilded, cracked, fractured and shadow.

## Art files

Each layout has 565 timed frames across 35 clips. The main atlases have 16 columns and 39 rows. Read each clip from the row in timing.json, moving left to right and continuing onto the next row after 16 cells. Ignore empty trailing cells. The SpriteFrames resources include timing.

The transitions folder contains separate sheets for all three breaks in each layout. These use their own timing.json. The unmask sheets have 10 columns and 6 rows. The seated and portraits folders contain stills. The 58 × 58 tiles are available for each stage.

To edit the seated art, stack the 14 layers in numerical order. The exposed skin, cracks and falling shards are separate. Each atlas uses 32 visible colors from the Gloaming palette and binary transparency. The GIFs are enlarged previews.
