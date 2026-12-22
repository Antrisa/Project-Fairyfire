# Glimmerjack: Fae Casino

A roguelike blackjack game in a fae casino, built in Godot 4.7.2. It started as a mini-game in Echo Landing
(Antrisa/Project-Deneb, branch art24) and is being made into a standalone release for Steam and Google Play.

## PC and Steam Deck v19

Win an Oath with one deck and every unlocked deck can play the next Oath.
For example, beat Oath 2 with the Fair Deck, select Oath 3 and switch to the
Seelie Deck. Oath 3 stays selected. The deck picker shows the shared limit.

Existing saves use the highest win across decks. Each deck keeps its own
victory mark and best Oath in the Grimoire. Switching to Classic and back
no longer changes the Wild Hunt Deck’s record.

## PC and Steam Deck v18

On your first Classic run, Sorrel walks you through a real deal. She highlights
the bets, totals, actions, spells and Patron seats. The tips follow your cards,
including pairs and an opening 21. You can skip the lesson at any point.

Sorrel’s **Open Hand** reveals both of her cards on the first deal of her
table in Classic and the Hunt. If insurance is offered, she waits until you
decide. Her next deal has a hidden card as usual.

Hover over a dealer badge or focus it with the D-pad to read its power. During the lesson use Enter, Space or Right to advance. Left goes back. Esc or B skips the lesson.

## PC and Steam Deck v17

Jacks, Queens and Kings now show their rank within the portrait. A Shadow turns the
Fool, Witch or Goblin upright. Look for the violet edge and the minus sign. Flip
changes which end faces up without changing the card’s rank or season.

The WIN counter now adds up the entire deal after a split. Four hands that each
win 6 gold show +24. A lost hand subtracts its cost and a push adds zero.
Gold payouts and Patron bonuses are unchanged.

## Card readability on PC and Steam Deck

Hover over **Switch** or focus it with a gamepad to preview the trade before casting.
The highlighted cards show which ones will trade places. A question mark keeps hidden
values secret. Jacks, Queens and Kings have larger ranks at both corners.

The square Charm slots wrap to a second row. Use the arrow to page through a full bar.
Bowerbird adds one regular slot. The Fetch’s shadow copies have violet edges and use
no slots. A plus sign marks an empty slot. While you have The Fetch, each Charm costs
two gold to use.

## Experimental PC build v14

The Moonlit Market protects the next minimum bet, including a borrowed Piper and Shadow tolls.
Buying, paying for a reroll or using a charm with a Fetch cannot spend that reserve. Selling
can unlock an offer again. A free reroll stays free. A pre-v14 Classic save stranded at a
zero-gold bet can play one partial Low.

Long Hand now requires at least five cards within your bust limit. The Grimoire returns you
to its entry screen. Card value choices stay above dialogue, revealing a pack is separate
from skipping it, and unlocks leave the Run Record visible.

## Experimental PC build v13

Windows and Steam Deck share the new Free Play rules with the mobile beta. The desktop campaign, market prices, controls and save locations are unchanged.

## Outrunning the Wild Hunt

Win the first mini-boss fight for a 24-deal lead. Each deal at tables 4, 5 and 7 costs one, including ties. Splitting still costs just one deal. Clear a table for four more, including the boss at table 6. The riders wait at bosses and in the Market. Clear 7 to escape them. Emptying a purse on the last deal counts as a clear. Unchased Hunt tables have a separate 36-deal gate.

Choose the first mini-boss's Charm pack for a chance to take False Trail. When the horn sounds at six deals or fewer, play it from your charm bar to push the riders back one tile, worth eight deals. It works once per Hunt and expires after table 7.

## Free Play and run records

Free Play has no deal limit. Empty each purse to move on. Your run ends if you can't cover Low. The record counts dealers defeated. The Market shows the next Low and purse before you spend. The Piper doubles the posted stakes once. Double and Split remain your choice.

The first base stake scales with the final boss's purse. Each subsequent dealer multiplies the previous base by 8, 14, 20 and so on up to 50. The ramp eases near the eighth dealer and continues at 50 times the base after that. The Market limits the quote to the gold you bring in. Buying, selling and reloading leave the price of Low alone. Keep enough gold for the next bet. The number of Low bets in the target tapers from 32 to 12 as the stakes grow. Each purse starts at least 25% above the last in gold value.

Very deep runs can outgrow ordinary chips. After the eighth clear, when the next increase could exceed a trillion chips per base bet, the Market exchanges a million chips for one larger chip, rounding up. The sidebar marks the denomination for every amount, including the Market, bets and the dealer's purse. For example, GOLD x1M means a chip is worth one million gold. The denomination stays fixed through the dealer and survives saves.

From the second Free Play table, crowned dealers draw to match your strongest live hand. Stall and Hush can help. Watch the total beside her cards. The second number shows her current bust limit. Each Moth Flame in her hand raises it by one. The house deck gains seven more Flames per table up to 38. More of her borrowed tricks follow a fixed order as you progress.

Losses refill the purse up to its starting size. Free Play Thorns restore an extra Low per face card on a paid loss. On deal 10 and later, a net win drains extra gold once per deal, even on a split. The extra starts at one Low or 1/64 of the starting purse, whichever is larger, then doubles on deal 11, triples on deal 12 and so on. It leaves your payout intact.

On victory or defeat, **See more** opens the numbered list in play order. The loss screen shows who beat you, how the run ended and a line from the dealer. Classic tables survived with gold still in the purse count as clears for the Hunt Horn. Only emptied purses count as defeats. Older saves can show entries marked **Cleared** if the outcome was not recorded.

## Rewards and the Moonlit Market

Patrons, spells and charms use equal-size cards. The illustration reacts once when focused. The separate detail panel shows the effect and any live bonus. Use **More** for long descriptions. The Harper shows its accumulated multiplier. The Hunt Horn shows the multiplier from cleared tables and any Echo Bell copying it. Moon Hare previews the next win.

Hover to compare offers. Click a card to pin it, then use the action button. You can also drag an offer to the matching inventory bar. On a gamepad, move the focus to inspect a card and press **A** to take it.

**Winning hands pay gold. Empty a dealer’s purse for one prize.** In Classic, lasting five games with gold still in the dealer’s purse opens the Moonlit Market without a free choice. In the Hunt you must clear every table. Aurelith’s two forms count as one dealer.

- A regular clear offers one pick from the available spells, charms and gold. You can skip it.
- A Classic sweep before game five or a Hunt miniboss gives a pack as the prize, plus the existing gold bounty. Hedgehog still works on packs.
- From deal 10 at a Hunt table, a net win on the main deal also drains one Low bet from the dealer. It adds no player gold, triggers at most once across a split and respects the first-win guard. Side bets do not count.
- Moon Hare now blinks, flicks its ears and leaps over the table when a streak multiplies a win. The first win starts the streak, then the next pays ×1.5, then ×2. A push holds it and a loss clears it. Spring Hare and Moon Hare can both trigger.

New runs have **four spell slots**. Crowded Table removes one, leaving three on every deck. Puck’s Bones keeps Flip, Peek and Redraw. Dark spells do not use a slot. Continuing a run preserves its saved capacity.

Aurelith sets her standard opening purse to one fifth of your gold on arrival, with a minimum of 330 and a maximum of 660 before deck and patron effects. Her Shadow form keeps the same bonus above the usual rising stakes. The first winning deal can take at most half of each form’s full purse. This includes Double, 21, −21 and both hands of a split. You still get the full payout.

All ten boss entrances use [Cinzel](art/fonts/Cinzel-OFL.txt), the original pixel art and time-based effects. Place a bet to fade out the title early.

Sorrel explains Pursuit at the first Hunt table. With a 10-gold minimum and no modifiers, the three bets work as follows.

| Hunt bet | Risk | Win | Dealer loses on a win | Dealer gains on a loss |
| --- | ---: | ---: | ---: | --- |
| Low | 10 | 10 | 10 | 10 up to the starting purse |
| High | 30 | 30 | 30 | 30 up to the starting purse |
| Pursuit | 30 | 20 | 50 | All 30, even with a full purse |

Bosses always keep your losses. Pursuit trades one minimum bet of profit for two extra minimum bets of damage after multipliers, once per winning hand. A push transfers nothing. Protections and the first boss guard still apply. Classic and Free Play keep their original bets.

While a pack is open, click one of your seated patrons or a spell in the sidebar. Choose **Sell** to collect the displayed price, or select the same item again to cancel. Dragging to the bin discards it for free. Your options and remaining picks stay in the pack.

Press **1** for Low, **2** for High or **3** for Pursuit in the Hunt.

- Shop cards show the gold remaining after a purchase and warn if it would leave you below the next Low.
- The Hunt’s final bosses still guard the first winning hand. A winning double, 21 or −21 breaks that guard.
- Win the final table with fewer than three losing main deals to earn a crown. A split counts once by net result. Both Queen forms count together. See Grimoire > Stats.
- Signika renders at the window's display scale. The logo, illustrations and frames retain the original pixel art. The [font licence](art/fonts/Signika-OFL.txt) ships inside the game pack.

## Steam Deck and gamepads

The PC build includes gamepad controls and an x86-64 Linux export. The table keeps its 16:9 layout. On a 1280×800 screen it occupies 1280×720 with 40 pixels at the top and bottom. The same controls work in the Windows build. No external launcher is required.

| Control | Action |
| --- | --- |
| D-pad or left stick | Move the highlight. Pause on an entry to read its rules. |
| A | Select, act or advance a conversation. |
| B | Go back, cancel a target or sale, or open the pause menu at the table. |
| X | Manage a highlighted Patron, spell or charm. Change seat order or confirm a discard. |
| Y or View | Open and close the control guide. |
| LB / RB | Cycle through every available target, including high or overlapping ones. |
| LT / RT | Return to the main actions or jump to the inventory. |
| Menu | Pause or resume. |

To sell in the market or an open pack, select a Patron or spell with **A**. The highlight moves to the sale price. Press **A** again to sell or **B** to cancel. For a charm, select the charm and then the target card. To examine the Grimoire, move from the tabs onto the tiles. Mouse or keyboard input restores desktop hints.

For a local Deck test, extract the Linux archive in Desktop Mode, add the executable as a non-Steam game and use the standard **Gamepad** layout. Keep compatibility forcing off for this native Linux build. See [the Steam setup and hardware checklist](tools/dev/STEAM.md). Valve determines Steam Deck compatibility after review.

### Build and test

Use Godot 4.7.2 and its matching export templates. From the project root, run the following commands. The export folders must exist before exporting.

```sh
godot --headless --import
godot --audio-driver Dummy --fixed-fps 60 --script res://tools/dev/boss_intro_check.gd
godot --headless --audio-driver Dummy --script res://tools/dev/balance_check.gd
godot --headless --audio-driver Dummy --script res://tools/dev/desktop_check.gd
godot --audio-driver Dummy --fixed-fps 60 --resolution 1280x800 --script res://tools/dev/controller_check.gd
godot --headless --export-release "Linux" build/linux/Glimmerjack.x86_64
godot --headless --export-release "Windows Desktop" build/windows/Glimmerjack.exe
```

Linux and Windows x64 each use a single executable with an embedded pack. The Windows build is unsigned.

## Layout

- `main.tscn`, `scripts/main.gd`: the root. Window, buses, sounds, the save file and settings.
- `scripts/host.gd`: the table the game draws on (Echo Landing's arcade cabinet, fae look only).
- `scripts/arcade_cards.gd`: the game itself, kept as close to Project-Deneb art24 as possible.
- `scripts/music_player.gd`: plays the song the game asks for, with fades and the title's loop point.
- `scripts/menus.gd`: the standalone's own screens (see Menus).
- `scripts/fonts.gd` handles font metrics and drawing. `scripts/glimmer_dealer_timing.gd`: dealer animation timing.
- `art/arcade/`, `opening/`, `audio/`: art, the opening scene, sounds and music.
- `tools/dev/`: the art, sound and music generators, and `glimmer_shot.gd` for headless screenshots.

## Files it writes

- `user://glimmerjack.cfg`: progress (best run, wins, decks, tips seen, the market snapshot), with a `.bak` copy.
- `user://settings.cfg`: volumes, music on or off, fullscreen.

## Keyboard and mouse

Click a button once to act. Use H to hit, S to end your turn, D to double and P to split. Use 1–3 to bet and 1–4 for spells during your turn. The fifth key still works for a bonus dark spell or an older five-slot run. Esc pauses or closes a menu. F11 or Alt+Enter toggles fullscreen. M toggles music.

## Menus

`scripts/menus.gd` draws the main menu under the title (Continue, New run, Grimoire, Settings, Credits, Quit),
Settings, the pause menu, the yes/no box and the credits, over the table and the opening. A run left earlier waits
in `main.saved_run` while the title is up; Continue hands it back to the game.
