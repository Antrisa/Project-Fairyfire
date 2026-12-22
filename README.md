# Glimmerjack: Fae Casino

A roguelike blackjack game in a fae casino, built in Godot 4.7.2. It started as a mini-game in Echo Landing
(Antrisa/Project-Deneb, branch art24) and is being made into a standalone release for Steam and Google Play.

## Mobile test v19

Win an Oath with one deck and every unlocked deck can play the next Oath.
For example, beat Oath 2 with the Fair Deck, select Oath 3 and switch to the
Seelie Deck. Oath 3 stays selected. The deck picker shows the shared limit.

Existing saves use the highest win across decks. Each deck keeps its own
victory mark and best Oath in the Grimoire. Switching to Classic and back
no longer changes the Wild Hunt Deck’s record.

## Mobile test v18

On your first Classic run, Sorrel walks you through a real deal. She highlights
the bets, totals, actions, spells and Patron seats. The tips follow your cards,
including pairs and an opening 21. You can skip the lesson at any point.

Sorrel’s **Open Hand** reveals both of her cards on the first deal of her
table in Classic and the Hunt. If insurance is offered, she waits until you
decide. Her next deal has a hidden card as usual.

Hold a dealer badge to read its power. Tap a spell to inspect it, then tap Confirm or tap the spell again to cast.

## Mobile test v17

Jacks, Queens and Kings now show their rank within the portrait. A Shadow turns the
Fool, Witch or Goblin upright. Look for the violet edge and the minus sign. Flip
changes which end faces up without changing the card’s rank or season.

The WIN counter now adds up the entire deal after a split. Four hands that each
win 6 gold show +24. A lost hand subtracts its cost and a push adds zero.
Gold payouts and Patron bonuses are unchanged.

## Mobile test v16

Tap **Switch** to preview the trade, then confirm or tap it again to cast.
The highlighted cards show which ones will trade places. A question mark keeps hidden
values secret. Jacks, Queens and Kings have larger ranks at both corners.

The square Charm slots wrap to a second row. Use the arrow to page through a full bar.
Bowerbird adds one regular slot. The Fetch’s shadow copies have violet edges and use
no slots. A plus sign marks an empty slot. While you have The Fetch, each Charm costs
two gold to use.

## Mobile test v15

Android 0.14.0 gives Patron artwork more room. Tap a Patron to see its name and effect.
The Charm slots are larger, and **View deck** sits beside the card count under the shoe.
Tap the bin for help. Drag an item onto it to discard it without getting gold.

Hit, End turn, Double and Split have equal gaps. Sliding off a button cancels the tap.
The Menu button and the Wild Hunt warning now have separate space on the route.

## Mobile test v14

The Moonlit Market protects the next minimum bet, including a borrowed Piper and Shadow tolls.
Buying, paying for a reroll or using a charm with a Fetch cannot spend that reserve. Selling
can unlock an offer again. A free reroll stays free. A pre-v14 Classic save stranded at a
zero-gold bet can play one partial Low.

Long Hand now requires at least five cards within your bust limit. The Grimoire returns you
to its entry screen. Card value choices stay above dialogue, revealing a pack is separate
from skipping it, and unlocks leave the Run Record visible.

## Mobile test v13

Android 0.12.0 removes the five-deal Free Play cutoff after both campaigns. You can continue an older Free Play hand at its existing stakes. The riders still pursue you during the Hunt. The bet buttons show the complete option name and price on separate lines.

## Mobile test v12

Android 0.11.0 adds the Wild Hunt to the eight-table route. The riders start 24 deals behind after the first miniboss. They advance once per settled deal on tables 4, 5 and 7, including a push or a split. Clearing tables 4, 5 and 6 earns four deals apiece. The horn sounds at six. Emptying the last purse on the final deal still counts. New checkpoints store the lead. An older Hunt that has already cleared table 3 starts with the full lead.

To test **False Trail**, choose the free Charm pack after table 3 and keep the horseshoe. At one to six deals left, select it before the bet or during your turn. Confirm or tap it again to push the riders back one route tile (eight deals). It takes a charm slot, works once, cannot be copied and leaves the bar when the chase ends.

At Hunt tables without a moving chase, a net win drains one extra Low bet on deal 10, two on deal 11 and so on. The gate closes after deal 36. A net win at a chase table still drains one extra Low from deal 10 onward. Classic and Free Play retain their own deal rules.

Market prices grow by 15% of base per visit after the first, rounded up. Rerolls keep their previous formula. The usual Patron resale value is half the current purchase price rounded down. The Wyrm and Leprechaun retain their special rules. Dear Market halves eligible prices before resale.

Run `res://tools/dev/hunt_route_check.gd` headless for the new pacing, reward and price cases. Run `res://tools/dev/hunt_touch_check.gd` with a rendering driver, fixed 60 fps and `-- --mobile-preview` to exercise both confirmation gestures in all four languages.

## Mobile test v11

Android 0.10.1 extends the dimming behind Sorrel’s first lesson and Hunt story to the edges of the phone. The menu and story use the same display bounds. The dialogue, text and Next button stay in the safe area. The mobile layout test checks rendered pixels on both sides of a camera cutout.

The Android build uses the phone language at first launch. Choose English, Español, 简体中文 or 한국어 in **Settings → Language** at the title or while paused. The selection is stored in settings.cfg independently of the run. Previous checkpoints, card IDs and hand payouts carry over from v9.

Menu shading fills the entire display while touch targets stay inside the safe area. The Lucky card tooltip now describes its existing odds.

Translations are in scripts/locale_data.gd, ordered Spanish, Simplified Chinese, Korean. Keep format parameters in order. GlimmerjackSC and GlimmerjackKR are renamed subsets of Noto Sans SC and KR (weight 550). Keep both OFL files in the export. When adding text, run the locale test and update the font subsets if it reports missing characters.

## Free Play and run records

Free Play has no deal limit. Empty each purse to move on. Your run ends if you can't cover Low. The record counts dealers defeated. The Market shows the next Low and purse before you spend. The Piper doubles the posted stakes once. Double and Split remain your choice.

The first base stake scales with the final boss's purse. Each subsequent dealer multiplies the previous base by 8, 14, 20 and so on up to 50. The ramp eases near the eighth dealer and continues at 50 times the base after that. The Market limits the quote to the gold you bring in. Buying, selling and reloading leave the price of Low alone. Keep enough gold for the next bet. The number of Low bets in the target tapers from 32 to 12 as the stakes grow. Each purse starts at least 25% above the last in gold value.

Very deep runs can outgrow ordinary chips. After the eighth clear, when the next increase could exceed a trillion chips per base bet, the Market exchanges a million chips for one larger chip, rounding up. The sidebar marks the denomination for every amount, including the Market, bets and the dealer's purse. For example, GOLD x1M means a chip is worth one million gold. The denomination stays fixed through the dealer and survives saves.

From the second Free Play table, crowned dealers draw to match your strongest live hand. Stall and Hush can help. Watch the total beside her cards. The second number shows her current bust limit. Each Moth Flame in her hand raises it by one. The house deck gains seven more Flames per table up to 38. More of her borrowed tricks follow a fixed order as you progress.

Losses refill the purse up to its starting size. Free Play Thorns restore an extra Low per face card on a paid loss. On deal 10 and later, a net win drains extra gold once per deal, even on a split. The extra starts at one Low or 1/64 of the starting purse, whichever is larger, then doubles on deal 11, triples on deal 12 and so on. It leaves your payout intact.

On victory or defeat, **See more** opens the numbered list in play order. The loss screen shows who beat you, how the run ended and a line from the dealer. Classic tables survived with gold still in the purse count as clears for the Hunt Horn. Only emptied purses count as defeats. Older saves can show entries marked **Cleared** if the outcome was not recorded.

## Rewards and the Moonlit Market

Patrons, spells and charms use equal-size cards. The illustration reacts once when focused. The separate detail panel shows the effect and any live bonus. Use **More** for long descriptions. The Harper shows its accumulated multiplier. The Hunt Horn shows the multiplier from cleared tables and any Echo Bell copying it. Moon Hare previews the next win.

Tap a card to preview it. Use the confirmation button or tap the same card again.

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

While a pack is open, tap one of your seated patrons or a spell in the sidebar. Choose **Sell** to collect the displayed price, or select the same item again to cancel. Dragging to the bin discards it for free. Your options and remaining picks stay in the pack.

## Android builds

The **Android Play** preset exports a release App Bundle for `com.zauberfest.glimmerjack` with target SDK 36. This build uses version code 19 and version name 0.18.0. Install the matching Godot Android build template and configure the SDK before exporting. Sign the unsigned bundle locally with the upload key. Keep the key and its password outside the project. Increase the version code before the next Play upload.

The **Android** preset is for sideloaded debug tests. Its package is `com.zauberfest.glimmerjack.debug`. A Play install has a separate save from the older Mobile Test v7 app. Leave that app installed to keep an old run.

## Checks

Use Godot 4.7.2 for the checks below. Run the touch checks with a rendering driver and a fresh test profile.

```sh
godot --headless --import
godot --audio-driver Dummy --fixed-fps 60 --script res://tools/dev/boss_intro_check.gd
godot --headless --audio-driver Dummy --script res://tools/dev/balance_check.gd
godot --headless --audio-driver Dummy --script res://tools/dev/mobile_locale_check.gd -- --mobile-preview
godot --audio-driver Dummy --fixed-fps 60 --script res://tools/dev/mobile_controls.gd
godot --audio-driver Dummy --fixed-fps 60 --script res://tools/dev/mobile_layout_check.gd -- --mobile-preview
godot --audio-driver Dummy --fixed-fps 60 --script res://tools/dev/turn_touch_check.gd -- --mobile-preview
godot --audio-driver Dummy --fixed-fps 60 --script res://tools/dev/sidebar_touch_check.gd -- --mobile-preview
godot --headless --audio-driver Dummy --script res://tools/dev/patron_motion_check.gd
```

## Layout

- `main.tscn`, `scripts/main.gd`: the root. Window, buses, sounds, the save file and settings.
- `scripts/host.gd`: the table the game draws on (Echo Landing's arcade cabinet, fae look only).
- `scripts/arcade_cards.gd`: the game itself, kept as close to Project-Deneb art24 as possible.
- `scripts/music_player.gd`: plays the song the game asks for, with fades and the title's loop point.
- `scripts/menus.gd`: the standalone's own screens (see Menus).
- `scripts/fonts.gd`: bitmap font metrics. `scripts/glimmer_dealer_timing.gd`: dealer animation timing.
- `art/arcade/`, `opening/`, `audio/`: art, the opening scene, sounds and music.
- `tools/dev/`: the art, sound and music generators, and `glimmer_shot.gd` for headless screenshots.

## Files it writes

- `user://glimmerjack.cfg`: progress (best run, wins, decks, tips seen, the market snapshot), with a `.bak` copy.
- `user://settings.cfg`: volumes, music on or off, fullscreen.

## Keys

F11 or Alt+Enter: fullscreen or a window. M: music off and on. Esc: the pause menu in a run, or close a menu.

## Menus

`scripts/menus.gd` draws the main menu under the title (Continue, New run, Grimoire, Settings, Credits, Quit),
Settings, the pause menu, the yes/no box and the credits, over the table and the opening. A run left earlier waits
in `main.saved_run` while the title is up; Continue hands it back to the game.
