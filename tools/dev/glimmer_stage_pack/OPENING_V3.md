# Glimmerjack · Fae Casino

Open project.godot in Godot 4 and run the main scene. The 640 × 360 viewport scales in whole pixels. The default window is 1280 × 720. The native still is in preview/title_native.png.

## Controls

Click, Space or Enter skips to the finished title at 20.75 seconds. Press again to replay the standalone demo. R restarts from any point. Escape closes the demo.

## Timing

| Seconds | Action |
| --- | --- |
| 0–3.47 | Gold and lilac diamonds expand as four Ogham inscriptions appear |
| 3.47–7.51 | The opening widens over the forest and hill |
| 8.45–13.43 | The gate parts and the four outer cards enter |
| 13.43–18.03 | The double-ended Jack turns and the cards settle into a fan |
| 18.03–20.75 | The gold frame, lettering, wings and prompt appear |
| 20.75 onward | The wings glint and the Jack turns over every 4.5 seconds |

The included Ogg is a conversion of the supplied video's soundtrack. After the score ends at 40 seconds the scene continues animating in silence.

## Using this in Echo Landing

Keep your existing project.godot. Merge opening/ and art/arcade/ into the project root, reviewing any filename conflicts first. This scene uses its own title card and five-cell fan strip. It does not need a replacement gameplay deck. Include the dynamically loaded textures in your export. The simplest export setting is all resources.

Instantiate res://opening/opening.tscn in a 640 × 360 viewport, at the top left. Connect play_requested to the game start action and leave_requested to your arcade return handler before showing the scene. Remove the scene when leaving. Without connections, the demo replays on play and closes on Escape. Disable show_header or show_prompt if the game already draws those elements. Disable autoplay to start manually with restart().

## Art

- art/arcade/title/ contains the layered PNGs. The word and wings share a 280 × 47 canvas at (180, 202). Use logo.png for a combined sprite.
- gold_frame.png is the transparent settled diamond with its woven knot. Place its upper left at (176, 20), behind the fan. The scene draws this outline dynamically in deal() so it can open around the cards. For the live frame, adjust w and h there. The moving glint is separate.
- art/arcade/title_card.png is the complete two-way Jack. The two 48 × 36 portraits are in title_parts/.
- returns/ holds the seven static handoff images. The logo, hill and tree layers use a magenta transparency key. Use the transparent art/ versions for Godot.
- gloaming_palette.hex lists the base art colours. Lighting and fades are applied in the scene.

## Version 3 · Landscape and lettering

The scenery stays at its final position and scale from the first glimpse through the gate. The hill has a single continuous outline with the heather below the ridge. Light shafts, drifting mist, lanterns, cards and shooting stars still move.

Once the title settles, a two-pixel bounce travels from G to K every 2.7 seconds. Each letter lifts for 0.55 seconds, starting 0.16 seconds after its neighbour. The wings, subtitle and frame hold their positions. Set Letter Bounce Px on the scene root to adjust the height from 0 to 4. Zero keeps the initial reveal and disables the repeating bounce.

## Moving light and shooting stars

The title loop runs from 21.0 seconds up to, but excluding, 48.0 seconds. It repeats every 27 seconds. The Godot scene wraps only the visual clock. The supplied score plays through once. The separate loop video is silent so a game can keep its own music playing.

Two sets of moving diagonal light bands cross the sky. Thin light streaks travel over the valley at a different speed. The three shooting stars start 2.08, 8.13 and 15.28 seconds into the loop. The stars stay outside the card fan. The preview PNG captures the second star.

- The scene root exposes Shaft Strength (default 1.0) and Shooting Stars (on). Set Shaft Strength to 0 for the unlit sky without the moving bands or horizontal mist.
- The beam texture is art/arcade/title/beam.png. The star trails and starbursts are drawn directly at native resolution in opening/opening.gd. To adjust each path, edit the three crossing calls in meteors(). Each takes the scene time, start offset within the loop, start point, travel vector, colour and flight time in seconds.

## Upgrading

From version 2, replace opening/opening.gd and art/arcade/title/hill.png. From version 1, also replace art/arcade/title/beam.png. If using the magenta-key handoff, take the new returns/title_hill.png. The Godot scene uses the transparent version in art/.
