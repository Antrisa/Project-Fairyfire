# Sorrel • Glimmerjack

## Preview

Import the included project.godot as a separate project in Godot 4 and press F5. Use keys 1 through 8 to play the clips below. Space switches between the deck, folded hands and portrait. Enter replays the current selection.

## Use in Echo Landing

Copy only the sorrel folder to res://sorrel/ in your project. The preview project, stage, deck and help text are separate from the dealer artwork.

- Use table.tscn for the center deck. Put the node at (169, 21) in the 466 × 319 scene. The node uses its top-left corner as the origin. Draw it above the table and below the deck. The table rail starts at y = 124.
- Use folded.tscn at the same coordinates with the deck hidden or moved. This is the pose from the supplied Sorrel image.
- Use portrait.tscn in dialogue. It shows a 64 × 64 head-and-shoulders crop at exact 2× scale. The full seated drawing is native 128 × 128. The game’s 58 × 58 face crop at (204, 26) is also included as portraits/power_tile.png.
- All three scenes use nearest-neighbor filtering. Keep the scale and position on whole pixels. Disable any old dealer overlay animations that also draw hands, eyes or wings.

Call react on the instantiated node. Reactions start at the first frame. Talking loops until another call changes it. Use idle when the line ends.

```gdscript
$Sorrel.react(&"talking")
$Sorrel.react(&"idle")
$Sorrel.react(&"laughing")
```

## Sprite sheets

Each PNG in sorrel is a 2048 × 1024 sheet of 128 × 128 cells, with 16 columns and 8 rows. The first column starts at x = 0. Skip unused transparent cells at the end of each row. The SpriteFrames resources and timing.json specify the per-frame durations. There are 117 timed frames per layout, including repeated holds and return poses.

| Key | Row | Clip | Frames | Motion |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Breathing, wings, jewel glint and blink |
| 2 | 1 | happy | 12 | Smile and closed-eye grin |
| 3 | 2 | sad | 13 | Lowered head, averted eyes and sigh |
| 4 | 3 | angry | 16 | Both palms rise, brows lower and mouth opens |
| 5 | 4 | laughing | 16 | Hand covers the mouth as her shoulders bounce |
| 6 | 5 | fidget | 16 | Side glances, wrist shifts and alternating fingers |
| 7 | 6 | talking | 14 | Speech mouth shapes, nod and blink |
| 8 | 7 | victory | 16 | Two fist pumps and a grin |

## Editable artwork

The layers/table_animated and layers/folded_animated folders use the same layout and timing as the combined sheets. Stack sheets 1 through 6 in order, with sheet 1 at the back. Left and right refer to the screen. The hand_poses folder contains isolated sleeve and hand examples. The numbered sheets include both hands in every pose.

The seated and portraits folders contain stills. The two 466 × 319 transparent scene layers are already aligned for direct placement. Each seated atlas uses 27 opaque colors from palette.hex plus transparency. The GIF and stage are previews only.

Tested with Godot 4.7.2 in a separate project. The Echo Landing repository was not changed.
