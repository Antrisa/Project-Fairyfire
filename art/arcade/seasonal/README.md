# Glimmerjack • Seasonal patrons

This pack contains four Fae spirits in motion. Each faces right in its source art. Their travel across the felt, direction changes and emitted particles are separate from their poses.

## Try the table preview

Open the enclosed project.godot as a standalone project in Godot 4 and press F5. It cycles through four three-second demonstrations at 466×319. Keys 1–4 select and loop one season. A toggles automatic cycling, R replays, Space pauses, Left and Right step by 40 ms, and T toggles particle trails.

| Spirit | Action | Strip | Frames per second |
| --- | --- | --- | --- |
| Spring Hare | Bounds to the player’s hand and jumps over it | hare.png | 18 |
| Summer Bee | Circles the hand and exits above it | bee.png | 25 |
| Autumn Fox | Takes the ace by its upper edge and runs away | fox.png | 24 |
| Winter Owl | Swoops to the dealer’s queen with talons extended | owl.png | 16 |

The sample hands, table positions and event timing illustrate the artwork. The preview simulates the card movement without changing a game state.

## Use the existing handoff

The returns folder contains critter_hare.png, critter_bee.png, critter_fox.png and critter_owl.png. These square, 48×48 poses have a solid #FF00FF background for the Batch K importer. Each pose is a single still. The existing game supplies travel, horizontal flips and seasonal particles. The importer itself was unavailable for testing.

## Use the full animations in Godot

Copy art/arcade/seasonal into the same path in your project. Instance spirit.tscn where you currently draw the seasonal patron. Its origin is the centre of a 48×48 cell. Set species to 0 for the hare, 1 for the bee, 2 for the fox or 3 for the owl. Move the instance along the existing game path and use flip_h for leftward travel. The scene advances frames automatically. For manual timing, turn off autoplay and call set_pose(index, left).

The fox and owl expose a contact point in the sprite’s local coordinates. For example, while carrying a 30×42 card anchored at its top left in the same parent, use the following for the right-facing fox.

    card.position = spirit.position + spirit.contact() - Vector2(3, 0)

The three-pixel inset accounts for the card’s cut corner. Use the owl’s contact() for the talon tip. The trail_origin() offset follows each animal. The optional trails.png has eight 5×5 tiles, two per season in the same order. The demo shows one way to emit them. Use only one trail emitter if the game already adds these effects.

Each unpadded 576×48 strip contains twelve transparent frames, numbered 0 through 11 from left to right. The frames directory also holds 48 standalone PNGs. The four transparent stills end in _pose.png. motions.json stores the frame rates, still indices and per-frame attachment points measured from the top left of the right-facing cell. Keep nearest filtering, lossless import and mipmaps off.

## Checks

All 48 frame files were compared pixel-for-pixel with their strips and checked against the supplied Gloaming palette. A standalone Godot 4.7.2 test sampled 300 moments over the four events, checked that all frames played, verified the fox’s grip throughout the carry, and checked the owl’s contact with the dealer card.
