# The Weaver • Glimmerjack

Four jointed spider arms frame the Weaver’s silhouette. Fine strands of silk stretch between them. During her weaving spell, she draws the threads between her fingertips and forms a ruby.

## Preview

Open project.godot in Godot 4 and run the project. Press 9 to see the spell, Space to change layouts and Enter to replay the last reaction. The deck is visible in the table layout.

## Use in Echo Landing

Copy the lowercase weaver folder to res://weaver/. The scenes use a top-left origin and nearest-neighbor filtering. Keep coordinates and scales on whole pixels.

| Scene | Frame | Sheet | Top-left in 466 × 319 preview |
|---|---|---|---|
| table.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| resting.tscn | 192 × 128 | 3072 × 1152 | (137, 21) |
| portrait.tscn | 128 × 128 | 2048 × 1152 | (169, 21) |

Draw the 466 × 195 table at (0, 124), then the dealer, then the deck. In the table scene her hands flank the deck. In the resting scene her hands sit closer together on the felt. Use that version with the deck moved or hidden.

The extra 32 pixels on each side of the seated frames accommodate the silk and spider arms. The dialogue portrait uses a 64 × 64 face crop enlarged by 2×. The ear tips turn slightly inward to fit the crop. Her brow jewels light up during the spell so the animation reads even in close-up.

Call `$Weaver.react(&"weaving")` for the spell. Idle and talking loop. Call `$Weaver.react(&"idle")` when dialogue ends. The other seven clips return to idle automatically.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Glance, blink and glints on the silk |
| 2 | 1 | happy | 12 | Closed-eye smile and a bounce |
| 3 | 2 | sad | 13 | Lowered gaze and drooping arms |
| 4 | 3 | angry | 16 | Palms turn up in protest |
| 5 | 4 | laughing | 16 | She covers her mouth as she laughs |
| 6 | 5 | fidget | 16 | Finger taps and sideways glances |
| 7 | 6 | talking | 14 | Speech shapes and nods |
| 8 | 7 | victory | 16 | Fist pumps and lifted spider arms |
| 9 | 8 | weaving | 16 | Silk stretches between her hands and a ruby appears |

## Artwork

Each layout has 133 timed frames. Read the nine rows from the left, skipping unused cells at the end of each 16-cell row. The SpriteFrames resources and timing.json record the duration of each frame. Holds and returning poses repeat artwork.

The PNG sheets use 17 visible colors from the original Gloaming palette and transparent backgrounds. Stack the ten animated layers in numerical order from silk through thread. Left and right refer to the viewer. The seated and portraits folders contain key poses. The 58 × 58 power tile uses the face crop at (204, 26) in the full preview. The filenames dealer_spider.png and portrait_spider.png preserve the original spider identifier.
