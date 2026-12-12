# Glimmerjack • High Roller | art24 integration

This optional patch targets Antrisa/Project-Deneb, branch art24, scripts/arcade_cards.gd, Git blob 297a4a6d3e1c711bd25144fbc38ff18003a1db87. It does not include the full game or modify saves. The card rules, shuffling, payouts and bet sizes stay under the host script's control.

## Install

1. Unzip this directory outside the game. From your local Project-Deneb root, run the check below with the path to the extracted patch. If it fails, review changes to the script before applying.
2. Copy the included art/arcade/felt_fx folder to the same path under your game root. The three PNGs and felt.gd belong together. Use nearest filtering, lossless textures and no mipmaps.
3. Run the apply command, then open the project in Godot so the new textures import. Include the four new files when committing your local changes.

    git apply --check /path/to/high_roller.patch
    git apply /path/to/high_roller.patch

To reverse the script change on an otherwise unchanged checkout, use git apply -R with the same patch path.

## In the game

- A 68 × 44 shoe faces the hand. Both card paths originate behind the left lip. The live number comes from the player's pile. Only player draws reduce that number. The host cut warning stays red below 12. The existing shuffle, player deck customizations and dealer deck stay intact. Hover for the full breakdown of special kinds.
- The house rack is decorative. The player's two-row display represents the animated gold total, retaining a roll of smaller chips to avoid a bare table when changing up. The illustration stops growing at 9,999,999. The game balance and numerical readout remain uncapped by this effect. Flying chips represent movement and are not individually debited.
- The ten chips in chips.png use 15 × 11 cells from left to right. Values are 1, 5, 25, 100, 500, 2,500, 10,000, 50,000, 250,000 and 1,000,000.
- Fire follows the running payout beside the result stamp. A normal payout stays plain. At 2×, 4× and 8× the low bet, the fire grows brighter. An extended tally of 3, 5 or 8 scoring steps or an amount of 1,000, 10,000 or 1,000,000 also raises the minimum tier. Adjust heat() in felt.gd. The 24-row crown_fire.png uses 116 × 56 cells at 16 fps. Column zero is an optional low flame.
- The companion demo has a separate interface and scripted payout samples. Applying this patch keeps the existing arcade layout. The title and dealer art are separate from this patch.

## Verification

The patch was applied to a local copy of the specified script. Godot 4.7.2 headless checks exercised the patched draw calls and deal logic with a test host, including the player and house piles, red warning, card launch, a seven-digit tally and 40,000 balance samples. The full Echo Landing build was not run.
