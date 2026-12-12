# Glimmerjack • Dealer tables and backgrounds

Each of the twelve settings uses the 466 × 319 playfield. The production PNGs contain only Gloaming palette colors and binary alpha. Previews show the existing dealers and deck for scale. The cards, deck, gold, Grimoire, characters and interface remain independent game elements.

## Drop-in scene

Copy the contents of art/arcade into res://art/arcade in Godot 4. Instance gloaming_stage.tscn at (0, 0) below the dealer. Call `$GloamingStage.set_dealer("sorrel")` to select a setting. Set `$GloamingStage.ambience = false` to disable motion. Keep integer positions and nearest-neighbor filtering. The filenames are new and the original art importer does not process them.

| Dealer | ID | Setting |
|---|---|---|
| Sorrel | sorrel | Flowering oak pavilion and honey lanterns |
| Winter King | winter_king | Aurora, snowy pines and ice arches |
| Glamourer | glamourer | Velvet curtains and hanging jewels |
| Puck | puck | Twilight fairground with striped tents |
| Moth Queen | moth_queen | Moonlit mushrooms and amber moths |
| Piper | piper | Reed pool with hanging pipes |
| Weaver | spider | Silver webs and violet crystals |
| Coin Hag | coin_hag | Woodland cottages and enchanted gold |
| Changeling | changeling | Split silver and amethyst grove |
| Red Thorn Queen | thorn_queen | Briars, roses and iron gates |
| Queen Aurelith | queen | Gilded palace and butterfly standards |
| Shadow Queen | shadow_queen | Darkened palace with a cracked rail |

## Manual placement

All coordinates are top-left origins. Draw the following elements in order.

| File or object | Position | Size |
|---|---|---|
| gloaming_ID_background.png | 0, 0 | 466 × 319 |
| Optional gloaming_ID_ambient.png | 0, 0 | 466 × 144 per frame, 4 columns by 3 rows, 8 fps |
| gloaming_ID_table.png | 0, 124 | 466 × 195 |
| Dealer | 169, 21 for the first three dealers or 137, 21 for the others | 128 × 128 or 192 × 128 |
| Deck, props, cards and UI | Existing game coordinates | Unchanged |

The parts folder supplies the far and near scenery separately. Draw far first, then near at the same origin to reproduce the background. Choose the combined background or these two layers. Each table uses the same felt outline, deck clearance and betting line.

## Aurelith

Keep the queen setting through the first two breaks. While her unmask clip plays, pass the current zero-based animation frame to `$GloamingStage.set_unmask_frame($Aurelith.frame)`. The scene advances a wave over the palace and table from frame 20 to 35, then keeps the shadow_queen setting. Call set_dealer("queen") to reset. The 4 × 4 sheet gloaming_unmask.png has sixteen 466 × 319 frames without the dealer. Use the full frame in place of the normal background and table during the transition.
