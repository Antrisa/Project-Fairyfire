# Winter King • Glimmerjack

Winter King is her title. She wears a silver ice crown and twin white braids with a short fur-trimmed cape, fitted waist, ice-blue eyes and a sapphire choker. Revision 3 raises the nose, shortens the reach of the forearms and adds separate hand and elbow movements. Frame positions in the atlas and playback timing are unchanged.

## Try the preview

Open project.godot in Godot 4 and run the project. Press Space to cycle between table, resting and portrait views. Use 1–8 for the reactions below and Enter to replay. The preview uses the Glimmerjack winter hall and supplied root table.

## Add her to Echo Landing

Copy the winter_king folder into res://winter_king/ alongside the sorrel folder. Leave the preview project separate.

- Place table.tscn at (169, 21) above the 466 × 195 table at (0, 124) in a 466 × 319 scene. Draw the deck on top. The origin is the top-left corner of the 128 × 128 cell.
- Use resting.tscn with the deck moved or hidden. Her hands rest closer together as in the reference.
- Use portrait.tscn for dialogue. This close-up enlarges a 64 × 64 crop at (32, 12) by exactly 2×. The outer antlers extend beyond the portrait. The two seated versions show the full antlers.
- The scenes set nearest-neighbor filtering. Keep placement and scaling on whole pixels. Disable any older overlays for hands, faces or breathing on this dealer.

All three scenes expose the same react method. For example, call `$Winter_King.react(&"laughing")`. The six one-shot reactions return to idle. Call `$Winter_King.react(&"idle")` to end the talking loop.

| Key | Sheet row | Clip | Frames | Action |
|---|---|---|---|---|
| 1 | 0 | idle | 14 | Blink, breath and crown glint |
| 2 | 1 | happy | 12 | A restrained smile opens into a grin |
| 3 | 2 | sad | 13 | Averted gaze, lowered chin and sigh |
| 4 | 3 | angry | 16 | Open palms raised in protest |
| 5 | 4 | laughing | 16 | Elbow lifts as she covers her mouth |
| 6 | 5 | fidget | 16 | Alternating fingers and glances |
| 7 | 6 | talking | 14 | Speech mouth shapes and a nod |
| 8 | 7 | victory | 16 | Raised fists and glints on the antlers |

## Art files

Each transparent atlas is 2048 × 1024 with 16 columns and 8 rows. Read each row from the left and skip its empty tail. The Godot SpriteFrames resources and timing.json contain durations for all 117 timed frames per layout. Holds and returning poses repeat artwork.

In layers, the two animated sets stack from 1 through 7. Back hair, coat, antlers, head, braids, screen-left arm and screen-right arm all share the same grid. The individual hand examples are in hand_poses. Stills are in seated and portraits. The 58 × 58 power tile uses the scene crop at (204, 26).

The transparent sprite assets use the supplied Glimmerjack palette. Background and tabletop artwork appear only in the preview. Tested separately in Godot 4.7.2.
