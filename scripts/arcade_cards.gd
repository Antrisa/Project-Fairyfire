extends RefCounted
const Words := preload("res://scripts/words.gd")
# The Gloaming Table (9 Dec 2026), the right arcade cabinet in the community centre: blackjack as a roguelite in a
# Fae casino, with a look of its own. Zachary's idea ("a rouglite version of blackjack, you could unlock speels to
# change cards or give upgrades to the deck, make cards negative ... its own thing ... Fae casino ... a liek balatro
# joker system ... most of the cards should be pure upside but add some special Fae cards that have an up and a
# down ... somthing like the taro card packs"), and his rules of 9 Dec, second pass:
#   - "game = hand -- round = 5 games". A ROUND is one dealer: five games (hands) against her. "after the 5th or
#     you run them out of money the dealer is replaced with a stronger dealer": no bosses as such, a cast of Fae
#     dealers, each with a trick and a look to match it.
#   - "the skip is forced if you make the dealer run out of money, lets just make sure the reward is worth it":
#     empty her stack before the fifth game and you get gold for every game skipped and a free pack of your choice,
#     and the next dealer sits down at once.
#   - "only way to lose is run out of money".
#   - Choose Low, Bet and High in Classic, or Low, High and Pursuit in the Hunt. Doubling still works.
#   - Spells: four slots on a fresh run, three from Crowded Table onward. Dark spells use no slots.
#     Each spell is cast once a round. A red seal makes it twice; a glass seal any number of times, with a 1 in 4
#     chance each cast that it shatters. Seals come from charm packs. At capacity, swap one or keep the current set.
#   - Patrons are joker-sized cards on your rail with room for art; each spell has its own colour and motif.
# A hand pays out in gold. Emptying the dealer's purse earns one choice before the market.
# A Classic sweep or Hunt miniboss grants a pack as that choice, plus its gold bounty.
# Names, numbers and every text are Claude's placeholders. Everything is drawn in straight lines. The scenes are
# art/arcade/gloaming_<dealer>.png and patron art art/arcade/patrons/<id>.png (30 x 26) when they exist; without
# them the cards sit on the plain dark screen and patrons show an emblem.
const RANKS := ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const COURTS := ["Spring", "Summer", "Autumn", "Winter"]
const COURT_INK := ["#3f8a4a", "#c7742a", "#a4472f", "#3f6fa8"]
const MobileGrimoire := preload("res://scripts/mobile_grimoire.gd")
const DeckPicker := preload("res://scripts/deck_picker.gd")
const BossIntro := preload("res://scripts/boss_intro.gd")
const RunRecord := preload("res://scripts/run_record.gd")
var run_record := RunRecord.new()
const PatronMotion := preload("res://scripts/patron_motion.gd")
const MarketCards := preload("res://scripts/market_cards.gd")
var market := MarketCards.new()
const TableHud := preload("res://scripts/table_hud.gd")
const TableButtons := preload("res://art/arcade/controls/table_buttons.gd")
const FeltFX := preload("res://art/arcade/felt_fx/felt.gd")
const HandPayout := preload("res://art/arcade/felt_fx/payout.gd")
const UiFrames := preload("res://scripts/ui_frames.gd")
const CardReadout := preload("res://scripts/card_readout.gd")
const Effects := preload("res://scripts/card_effects.gd")
const Finishes := preload("res://scripts/card_finishes.gd")
const Burn := preload("res://scripts/ember_burn.gd")
const CharmBar := preload("res://scripts/charm_bar.gd")
const DealRoute := preload("res://art/arcade/felt_fx/deal_route.gd")
const SHOE_LEVELS := preload("res://art/arcade/felt_fx/shoe_levels.png")
const START_GOLD := 12
const START_SEATS := 5
const START_SPELLS := 4
const MOST_SEATS := 6
const GAMES := 5
const SELL_SPELL := 2
# id: [name, what it does, its colour]
const SPELLS := {
	"flip": ["Flip", "Turn your last card over: plus becomes minus, minus becomes plus.", "#b995e8"],
	"redraw": ["Redraw", "Put your last card back and draw another.", "#7fd6b4"],
	"peek": ["Peek", "See the next card in your deck.", "#8fd0ff"],
	"echo": ["Echo", "Take a copy of your last card.", "#e889b8"],
	"nudge": ["Nudge", "When the dealer stops, she takes one more card: a low one, Ace to 6.", "#f0a050"],
	"ward": ["Ward", "If you lose this game, it costs nothing.", "#f0cc60"],
	"trim": ["Trim", "Throw away your last card.", "#e0607a"],
	"tithe": ["Tithe", "If you win this game, 3 gold more.", "#d8aa3f"],
	"glimpse": ["Glimpse", "Turn the dealer's hidden card face up. With Firefly: see two cards, one is her next draw.", "#c0ffb8"],
	# 10 Dec, the second batch (Zachary: "a mix of all three"). Claude's picks.
	"swap": ["Switch", "Trade your last card for the dealer's face-up card.", "#5ad0d0"],
	"hush": ["Hush", "The dealer can take only one more card this game.", "#8a9cc0"],
	"goldleaf": ["Goldleaf", "This round, permanently gild face cards with no finish.", "#ffd75a"],
	# The full version's spells (12 Dec, the content plan; Claude's drafts)
	"hex": ["Hex", "The dealer's next card is a shadow: it counts minus its value.", "#9a6ad0"],
	# (Stall, "the dealer stops on 16", came out on Z's sheet, 12 Dec; its code stays, unreachable)
	"fortune": ["Fortune", "Your next card is an Ace or a face card, if one is left in your deck.", "#ffb347"],
	"wane": ["Wane", "Your last card drops two ranks for this hand. A face card becomes an 8.", "#a0b8e0"],
}
# id: [name, what it does, price, is it a bargain]
const Feast := preload("res://scripts/patron_feast.gd")
const PATRONS := {
	"lonelyking": ["The Lonely King", "Each empty Patron slot adds x1 to your win multiplier.", 8, false],
	"ratking": ["The Rat King", "Won wagers drain 1 Low bet from the dealer. After 3 wins drain 2, after 6 drain 3.", 6, false],
	"matchmaker": ["The Matchmaker", "An opening King and Queen count as a natural 21.", 6, false],
	"goldsmith": ["The Goldsmith", "Win a Double to gild the drawn card if it has no finish.", 6, false],
	"mimic": ["Hungry Mimic", "At the market, eat a compatible Patron on the right and its slot. Double its effect.", 6, true],
	"magpie": ["Magpie", "Each winning shadow adds a low bet. Banshee doubles this bonus.", 6, false],
	"hare": ["Spring Hare", "Each Spring card in a winning hand adds x0.5 to the win.", 6, false],
	"bee": ["Summer Bee", "Each Summer card in a winning hand adds x0.1 to all your wins for the rest of the run.", 6, false],
	"fox": ["Autumn Fox", "End your turn bust and the Fox snatches an Autumn card from your hand to save it. 1 in 4 he runs off after.", 6, false],
	"owl": ["Winter Owl", "Once a game, if the dealer would beat you holding a Winter card, the Owl snatches it and she draws again. 1 in 2 the Owl flies off after.", 6, false],
	# (Zachary, 11 Dec: "move autumn fox and winter owl and summer bee to a different new patron, and like spring hare
	# make them do something special with their card suit". Their old powers went to these three; names are Claude's.)
	"cat": ["Cat Sith", "50% chance to win a tie. 75% with one Echo Bell.", 7, false],
	"brownie": ["Brownie", "Your first lost game each round costs nothing.", 6, false],
	"harper": ["The Harper", "Every twenty-one on the deal adds x0.5 to all your wins for the rest of the run.", 6, false],
	"moth": ["Moth", "You bust one higher: over 22, not 21.", 8, false],
	"firefly": ["Firefly", "The dealer's hidden card is face up.", 8, false],
	"squirrel": ["Squirrel", "After each round, +1 gold for every 5 you hold (up to 100).", 6, false],
	"toad": ["Toad", "Five cards (not counting shadows) without busting: your hand counts as 20.", 6, false],
	"spider": ["Spider", "Every spell has one more cast each round.", 7, false],
	"wren": ["Wren", "Double with any hand size. You can still use Trim afterward.", 5, false],
	"mouse": ["Mouse", "Save 10% on losses, rounded up. Pay at least 1 gold.", 5, false],
	"dragonfly": ["Dragonfly", "Winning on exactly 21 pays x3.", 7, false],
	"thorn": ["Thorn Sprite", "Wins and bust costs x2. Each copy adds 1 to both multipliers.", 6, true],
	"wisp": ["Will-o'-Wisp", "Wins pay x2. Each copy adds 1 to the multiplier. Dealer cards stay hidden.", 7, true],
	"banshee": ["Banshee", "Doubles shadow penalties and Magpie bonuses.", 4, true],
	"kelpie": ["Kelpie", "Your limit rises by 2, normally to 23. She draws to match you, even past 17.", 8, true],
	"pixie": ["Pixie Thief", "+3 gold at the start of each round. Lost games cost 1 more.", 5, true],
	"redcap": ["Redcap", "Doubled wins pay triple. Doubling costs 10% more.", 5, true],
	"crow": ["Crow", "Once a round, a lost wager is given back.", 5, false],
	"hobgoblin": ["Hobgoblin", "Wagers pay double. Wagers cost double.", 5, true],
	# 9 Dec, with the dearer rerolls (Zachary: "a few easy patreons for free re rolls or cheaper re rolls"). Claude's names.
	"jay": ["Jay", "Your first reroll in each market is free.", 4, false],
	"weasel": ["Weasel", "Rerolls cost half.", 5, false],
	# 10 Dec, for the charm slots (Zachary: "two patreons, one that adds a charm slot, a bargin one that like balatro
	# creates a shadow copy of your right most charm every round, but also has a downside ... it costs money to use charms")
	"bowerbird": ["Bowerbird", "+1 charm slot.", 5, false],
	# (Zachary, 10 Dec: "take echo bell without the downside, remove moon hare for now. add hunt horn". The Moon Hare's
	# code, art and sound are kept for later: put its line back to bring it in.)
	# (The full version, 12 Dec: the Moon Hare is back.)
	"moonhare": ["Moon Hare", "Win twice in a row for x1.5. Each new win adds x0.5. A loss resets it.", 7, false],
	"echo": ["Echo Bell", "Copies a compatible patron to its right. Move it to change the target.", 8, false],
	# (Zachary, 10 Dec: "something like reflecting pool, rare card after beating the next dealer, sell or remove to
	# duplicate another patron", like Balatro's Invisible Joker)
	"pool": ["Reflecting Pool", "Rare. Once you've beaten the next dealer, sell it or bin it to copy one of your other patrons at random.", 6, false],
	"horn": ["Hunt Horn", "Wins pay 20% more per table cleared. Each Horn gives every dealer 50% more starting gold.", 6, true],
	# (Zachary, 11 Dec: "a safety patron, the banker or some fairy version ... adds 10% of game winnings to this
	# card's sell value, also increases its sell value every round end by 10%")
	"leprechaun": ["Leprechaun", "Banks 10% of every win in its pot, and the pot grows 10% at each round's end. Sell it to take the pot.", 6, false],
	"fetch": ["The Fetch", "Every round, creates a shadow copy of your rightmost charm (it takes no slot). Using any charm costs 2 gold.", 6, true],
	# The full version's patrons (12 Dec, the content plan). Names and numbers are Claude's drafts for Z to tune.
	"gancanagh": ["Gancanagh", "One Queen pays x2 on a win, two pay x3, and so on.", 6, false],
	"salamander": ["Salamander", "One 7 pays x2 on a win, two pay x3. Three pay x5.", 6, false],
	"heron": ["Grey Heron", "Win while standing on 16 or less and it pays x2.", 6, false],
	"cusith": ["Cu Sith", "After a lost game, your next win pays x2.", 6, false],
	"bogle": ["Bogle", "Bust by exactly one and it's a push.", 7, false],
	"ghillie": ["Ghillie Dhu", "Win with 4+ non-shadow cards for a low bet extra. Toad now needs 4.", 5, false],
	"knocker": ["Knocker", "Each gilded card in your deck pays 1 gold when you beat a dealer.", 5, false],
	"hedgehog": ["Hedgehog", "Keep one more from every pack.", 6, false],
	"clurichaun": ["Clurichaun", "Wins pay x2. Each copy adds 1 to the multiplier. Ties are losses.", 6, true],
	"wyrm": ["Wyrm", "Patrons in the market cost 2 less. Patrons sell for nothing, save the Leprechaun.", 5, true],
}
# The dealers. id: [name, their trick]. Sorrel shows her second card on the opening deal; the rest come in a random order.
const DEALERS := {
	"sorrel": ["Sorrel", "Open Hand. On her first deal, Sorrel shows both cards when your turn begins."],
	"thorn_queen": ["The Thorn Queen", "Each face card she draws raises the bet by the low bet."],
	"winter_king": ["The Winter King", "Three actions a game: wagers, hits, spells, doubles."],
	"glamourer": ["The Glamourer", "She deals two face-up cards and uses whichever suits her."],
	"puck": ["Puck", "Once a game, if he busts, he swaps his last card."],
	"moth_queen": ["The Moth Queen", "Her limit is 22. Each Flame she draws adds 1."],
	"piper": ["The Piper", "Every bet is doubled."],
	"spider": ["The Weaver", "One of your spells is tied up this round."],
	"coin_hag": ["The Hag", "Each game she takes one of your patrons and uses it against you."],
	"changeling": ["The Changeling", "After the deal, your first card is replaced with one from her deck."],
	# The full version's dealers and bosses (12 Dec; Z picked them, all of them women). Their faces are stand-ins until
	# Z's art packs arrive (STAND_IN, below).
	"brollachan": ["The Brollachan", "A shapeless shadow. Her face-up card stays dark until she plays."],
	"mirror_maid": ["The Mirror Maid", "Her deck is full of mirror cards: each counts as a copy of her last card, or 2."],
	# the Hunt's mini bosses (tables 3 and 6)
	"huntress": ["The Huntress", "Every third game is the Hunt: the bets are doubled. Her hound cards bite when she wins."],
	"spinner": ["Habetrot the Spinner", "Each game she spins away one of your patrons and one of your spells, for that game only. Some spells she can cast herself."],
	"bean_nighe": ["The Bean Nighe", "The washer at the ford. The first face card you draw each game is washed into a shadow."],
	"glaistig": ["The Glaistig", "Every hit past your second card raises the bet by the low bet."],
	# final bosses
	"cailleach": ["The Cailleach", "Your first card freezes: it comes back as your first card every game at her table."],
	"morrigan": ["The Morrigan", "The battle crow. Once a game, when you would beat her, she takes one more card."],
	"erl_queen": ["The Erl-Queen", "The lady of the Wild Hunt. She rides with four borrowed tricks, the Winter King's frost among them."],
	"moth_empress": ["The Moth Empress", "She burns brightest last. She plays with four borrowed tricks, the Moth Queen's flame among them."],
	# the final boss (the final table, below): not one of the run's ten
	"queen": ["Queen Aurelith", "She holds your name. Bankrupt her to win it back."],
	# Early rivals. Appended to preserve the order of the existing Grimoire entries.
	"selkie": ["The Selkie", "Your first Hit takes the tide card. Leave it and it's her next draw."],
	"lamplighter": ["The Lamplighter", "Her limit starts at 23. Each Hit puts out a lamp and lowers it by 1, down to 21."],
}
const RUN_LEN := 10             # dealers in a run before the Queen

# Oath access is shared by all decks in the profile. Each level also applies the earlier rules.
# Level: [name, the rule it adds]
const OATHS := [
	["Classic", "The mini game's rules: survive five games at each of ten dealers, then the Queen."],
	["The Hunt", "Bankrupt every dealer; losses refill her purse. Bosses at 3 and 6, final boss at 8."],
	["Deeper Purses", "Every dealer's purse is a quarter deeper."],
	# (Z's sheet, 12 Dec: Early Cut and Lean Start dropped; Dear Market and Crowded Table reworked)
	["Dear Market", "Patrons and spells are cheap rentals that break after two dealers."],
	["Crowded Table", "-1 charm slot, -1 spell slot, +2 patron seats."],
	["Bitter Losses", "Lost games cost a quarter more."],
	["The Boss's Due", "Every boss's purse is half again as deep."],
]

# The Hunt (Oath 1 and up; Z, 12 Dec: "all dealers have to be defeated instead of just surviving 5 games, and like
# every 3rd dealer is a boss ... the 8th or something is the final boss before free play"; the Queen is dead by then,
# so the Hunt ends on other final bosses). Eight tables, no game limit: bankrupt each dealer or run out trying.
# Bosses are the table's dealer Crowned, with a health bar and a bounty. Final bosses are pluggable: each names the
# dealer whose face and voice it wears until its own art arrives (then set it to its own id, once that's in DEALERS).
const HUNT_LEN := 8
const HUNT_BOSSES := [3, 6]
const HUNT_PURSE := {"": 9, "mid": 16, "final": 30}     # in low bets
const HUNT_BET_GROWTH := 1.1    # and each Hunt table's bets this much higher (on top of the usual one low bet per table)
const HUNT_GROWTH := 1.3        # each Hunt table's purse (not the final's) is this much deeper than the last
const MID_BOSSES := ["huntress", "spinner", "bean_nighe", "glaistig"]   # two of them a run: tables 3 and 6
# Faces for the new dealers until Z's art packs arrive: id -> the dealer whose art, voice and moves it borrows.
# Delete a line once that dealer's own art is in art/arcade (gloaming_<id>.png and friends).
const STAND_IN := {}
# Habetrot's spells (Z, 12 Dec: "a list of compatibility spells she can take; ones not compatible she just can't
# use, so it's like a freeze"). These she can cast on her own hand, once, when it helps her; any other spell she
# spins away is only frozen for the game.
const SPIN_CASTS := ["flip", "redraw", "trim", "wane", "echo"]
# The house decks (Z, 12 Dec: "every dealer should have some special cards and decks unique to them, with mini
# bosses having more special cards, and bosses even more and maybe unique special cards"). Each new shoe marks
# that many of her 52 cards. id (a dealer, or a final boss) -> {kind: how many}. Crowned dealers add 2 gilt.
const HOUSE_DECKS := {
	"selkie": {"gilt": 3},
	"lamplighter": {"gilt": 3},
	"thorn_queen": {"gilt": 2, "shade": 1}, "winter_king": {"gilt": 2, "frost": 1}, "glamourer": {"gilt": 2, "mirror": 1},
	"puck": {"gilt": 2, "shade": 1}, "moth_queen": {"gilt": 2, "flame": 1}, "piper": {"gilt": 3},
	"spider": {"gilt": 2, "spindle": 1}, "coin_hag": {"gilt": 3}, "changeling": {"gilt": 2, "shade": 1},
	"brollachan": {"shade": 4, "gilt": 1}, "mirror_maid": {"mirror": 4, "gilt": 1},
	"huntress": {"hound": 5, "horn": 2, "gilt": 2}, "spinner": {"spindle": 5, "shade": 2, "gilt": 2},
	"bean_nighe": {"shade": 4, "mirror": 2, "gilt": 3}, "glaistig": {"horn": 3, "hound": 3, "gilt": 3},
	"cailleach": {"frost": 6, "shade": 3, "gilt": 3, "hound": 2},
	"morrigan": {"hound": 5, "horn": 3, "shade": 4, "gilt": 4, "mirror": 2},
	"erlking": {"horn": 5, "hound": 4, "shade": 3, "gilt": 3},
	"moth_empress": {"flame": 5, "mirror": 3, "shade": 3, "gilt": 3},
}
# The house's special cards: kind -> [name, what it does (the hover tip), its colour]. Gilt is the ordinary gilded
# card (in her hand it costs you 2 more when she wins).
const HOUSE_KINDS := {
	"gilt": ["Gilded", "If she wins with it, you pay 2 gold more.", "#d8aa3f"],
	"shade": ["Shade", "Stays dark until the hand is over.", "#6a5a90"],
	"mirror": ["Mirror", "Counts as a copy of her last card, or 2, whichever is better for her.", "#c8e0f0"],
	"hound": ["Hound", "If she wins with it, you pay another low bet.", "#c0603a"],
	"horn": ["Horn", "When she draws it, the bet rises by the low bet.", "#e0a040"],
	"spindle": ["Spindle", "When she draws it, one of your spells loses a charge.", "#d890c0"],
	"frost": ["Frost", "Counts nothing if it would bust her.", "#a8e0ff"],
	"flame": ["Moth flame", "While she holds it, she can go one higher before she busts.", "#ff9a50"],
}
# id: [name, the dealer whose art, voice and lines she uses, what it does (shown on its tile), the tricks it borrows]
const FINAL_BOSSES := {
	"erlking": ["The Erl-Queen", "erl_queen", "The lady of the Wild Hunt. Stakes rise every game, and what you lose feeds her purse.", ["winter_king", "coin_hag", "piper", "spider"]],
	"moth_empress": ["The Moth Empress", "moth_empress", "She burns brightest last. Stakes rise every game, and what you lose feeds her purse.", ["moth_queen", "glamourer", "puck", "thorn_queen"]],
	# (Z's pick, 12 Dec) her own dealer entry, so her freeze is her trick; she wears the Hag's face for now
	"cailleach": ["The Cailleach", "cailleach", "The winter hag. Your first card freezes and comes back every game. Stakes rise every game, and what you lose feeds her purse.", ["moth_queen", "brollachan"]],
	# (Z, 12 Dec: "more powerful than the other bosses, so it's just unlucky if she's the one you have to fight ...
	# a physically bigger health bar") a half again deeper purse, three borrowed tricks and the biggest house deck
	"morrigan": ["The Morrigan", "morrigan", "The battle crow, the worst of them. Once a game, when you'd beat her, she takes one more card. A deeper purse, and stakes that rise every game.", ["piper", "glamourer", "brollachan"]],
}
const FINAL_PURSE := {"morrigan": 45}                   # final bosses whose purse isn't HUNT_PURSE's 30

# The final table (10 Dec; Zachary: "a final boss, a lot of money, and there are no rounds, you just have to bankrupt
# her to earn back your name"; "you had to fight your way up to her"; "very pretty and happy, but as you steal her
# gold the facade cracks, golden cracks appear in her face and bits fall off; her final form a dark shadow queen, very
# angry"; "a giant gold health bar that chips away as you steal her gold"). After the tenth dealer's market the
# Gilded Queen sits down with a purse of 30 low bets. There are no rounds: you play until she's bankrupt or you are.
# Whatever you lose goes back into her purse. Your name is a card in both decks (wild for whoever draws it; a win
# with it in your hand pays triple), the stakes rise by 1 every game, and your spells come back every 3 games.
# As her purse falls past each quarter her face cracks and she plays harder. Two phases (Zachary, 10 Dec: "the queen
# did not shed her skin ... maybe instead of a last section it's a second phase, cause it was pretty easy to defeat
# her ... more powers after she hits half health, then a second phase (shadow phase) where she gets more powerups
# every quarter"): empty the Gilded Queen's purse and she sheds her skin and sits back down as the Shadow Queen with
# a fresh purse; bankrupt that one and she dies. Each step she borrows another dealer's trick, and keeps them all.
const SHADOW_AT := 4            # queen_phase 0-3 the Gilded Queen (cracking at each quarter), 4-7 the Shadow Queen
const QUEEN_POWERS := ["", "She stands only on 18 or more.", "She busts only over 22, and plays with Glamour: two cards, and she picks.",
	"Puck's luck: once a game, if she busts, she swaps her last card.", "Losses cost double, and her hidden card stays dark.",
	"Hag's grasp: each game she takes one of your patrons.", "Thorns: each face card she draws raises the bet.",
	"The Piper's tune: every bet is doubled."]
const QUEEN_TAGS := ["", "STANDS ON 18", "BUSTS OVER 22, GLAMOUR", "PUCK'S LUCK", "DOUBLE LOSSES, DARK CARD", "HAG'S GRASP", "THORNS", "BETS DOUBLED"]
const QUEEN_TRICKS := {2: "glamourer", 3: "puck", 5: "coin_hag", 6: "thorn_queen", 7: "piper"}
const QUEEN_PURSE := 30
# What each dealer says (9 Dec, Zachary: "do ad dealer talk"): sitting down, when you win well, when you lose, and
# when you clean them out. The lines are Claude's placeholders.
# An easter egg (Zachary, 9 Dec: "if you somehow get -21 you get a reward or in the future steam rerlase an
# acheivement"): end your turn on exactly minus twenty-one and the hand wins outright, at three times the bet. How
# often it has happened is kept with the cabinet's best scores (best["minus21"]), ready for an achievement later.
const MINUS_21 := "Minus twenty-one! The table turns inside out."
# The dealers in three tiers (Zachary, 10 Dec: "make some of the later dealers more powerful and/or interesting").
# Dealers 2-4 come from the first tier, 5-7 the second, 8-10 the third, each tier in a random order. From dealer 6
# each one also borrows a trick from another dealer; the tenth is Crowned: two borrowed tricks and a deeper purse.
const DEALER_TIERS := [["thorn_queen", "piper", "moth_queen", "selkie", "lamplighter"], ["puck", "glamourer", "changeling", "brollachan"], ["winter_king", "spider", "coin_hag", "mirror_maid"]]
const TRICK_SHORT := {
	"thorn_queen": "Thorns (her face cards raise the bet)",
	"winter_king": "Frost (three actions a game)",
	"glamourer": "Glamour (two cards, she picks)",
	"puck": "Puck's luck (swaps a bust card)",
	"moth_queen": "Moth flame (limit 22, +1 per Flame)",
	"piper": "Piper's tune (bets doubled)",
	"spider": "Web (one spell tied up)",
	"coin_hag": "Hag's grasp (takes a patron)",
	"changeling": "Swap (your first card replaced)",
	"brollachan": "Shroud (her face-up card dark)",
	"mirror_maid": "Looking-glass (mirror cards)",
}
# The decks (Zachary, 10 Dec: "a few special cards in the generic deck so you don't have to buy them to experience
# them, then some other themed decks you unlock by beating the game"). Each win unlocks the next deck in the list.
# id: [name, what's in it, the colour of its back]
const DECKS := {
	"fair": ["Fair Deck", "The fifty-two, with four fae cards to try: a shadow 5, a gilded 9, a die card and an Even Steven.", "#ffffff"],
	"unseelie": ["Unseelie Deck", "Every 2 to 6 of Autumn and Winter is a shadow card. The Magpie sits with you from the start.", "#9a8fb8"],
	"seelie": ["Seelie Deck", "No 2s or 3s, and every court card is gilded. You start with 8 gold, not 12.", "#ffe08a"],
	"bones": ["Puck's Bones", "Every 2 to 6 of Spring and Summer is a die card. You know Redraw from the start.", "#9fe0b0"],
	"hunt": ["Wild Hunt Deck", "The four Aces are wild. Every dealer comes with half again as much gold.", "#ff9a8a"],
	# The full version's decks (12 Dec, the content plan; Claude's drafts), opened by further wins
	"hollow": ["Hollow Deck", "Forty cards: no 2s, 3s or 4s. One more charm slot.", "#8fd0c8"],
	"moon": ["Moon Deck", "No face cards, and eight Aces. The Moon Hare sits with you from the start.", "#c8d4f0"],
	"changeling": ["Changeling Deck", "Each time a new dealer sits down, four of your cards change rank.", "#b0e070"],
}
# Sorrel on the Hunt (Z, 12 Dec: no Queen and no "win your name" there; she's dead and your name is won).
const TALK_HUNT := {
	"sorrel": {"sit": ["Back for the Hunt? I'll go easy. The others won't.", "Every loss feeds the purse now. Mine too.",
			"Eight tables between you and the edge of the realm. I'm the first."],
		"lose": ["Oh, well played!", "You hunt like you were born to it."],
		"win": ["Into my purse it goes.", "The Hunt keeps what it takes."],
		"out": ["Cleaned out! Go on. The Hunt is waiting.", "That's me done. Win it all and maybe I'll come with you."]},
}
# Every other dealer's Hunt lines, mixed in with her usual ones (Z, 12 Dec: "a few extra lines for each about escaping").
const TALK_HUNT_EXTRA := {
	"selkie": {"sit": ["Hooves on the shingle. Choose quickly."], "out": ["Wade out. The water hides your tracks."]},
	"lamplighter": {"sit": ["They follow the lights. Best put them out."], "out": ["I'll light the wrong road. Run!"]},
	"thorn_queen": {"sit": ["Running for the edge of the realm? The thorns grow thickest there.", "No one leaves my garden. Not whole."],
		"out": ["Go, then. The briars will remember you."]},
	"winter_king": {"sit": ["Escape? Winter has no doors, little guest.", "The way out freezes over every night. I see to it."],
		"out": ["Thaw's come early. Run while it lasts."]},
	"glamourer": {"sit": ["The way out? Darling, it's just another illusion.", "Leave? And give up all this glamour?"],
		"out": ["Fine. Take the real door. Mine was prettier."]},
	"puck": {"sit": ["Escaping? Ha! I'll race you to the edge!", "There's a way out, you know. I hid it. Twice."],
		"out": ["Okay, okay! The exit's left. No, the other left!"]},
	"moth_queen": {"sit": ["Everyone flies for the light at the edge. Most burn first.", "You smell of moonlight and leaving."],
		"out": ["Fly on, then. I'll follow your glow."]},
	"piper": {"sit": ["Every escape needs a song. Let me pick it.", "Dance your way out, if you can keep the tune."],
		"out": ["Off you go. I'll play you to the edge."]},
	"spider": {"sit": ["Every road out runs through my web.", "Struggle all you like. Escapes tangle."],
		"out": ["You slipped my threads. Few do."]},
	"coin_hag": {"sit": ["Freedom costs, dearie. Let's see you pay.", "Escape's a debt like any other. I collect."],
		"out": ["Paid in full. Go, before I change my ledger."]},
	"changeling": {"sit": ["You want out? I've worn a hundred faces trying.", "Leaving the realm? Take me as someone else."],
		"out": ["Go on. I'll be whoever you left behind."]},
	"brollachan": {"sit": ["Shapeless things never leave. We just spread.", "The dark at the edge? That's me, waiting."],
		"out": ["Go. My shadow walks you to the border."]},
	"mirror_maid": {"sit": ["Run all you like. Your reflection stays here.", "The way out is behind the glass. Or is it?"],
		"out": ["Leave, then. I'll keep your face."]},
	"huntress": {"sit": ["You're the quarry now. Run for the edge.", "Nobody escapes the Hunt. I've made sure."],
		"out": ["A fine chase. Run on, I'll let you go. This once."]},
	"spinner": {"sit": ["Your thread runs to the edge of the realm. I could cut it.", "Every escape is just a longer thread."],
		"out": ["Your thread holds. Pull it all the way out."]},
	"bean_nighe": {"sit": ["I wash the shirts of those who try to leave.", "The river at the border runs red. Mind your step."],
		"out": ["Your shirt stays clean. Go, while it's dry."]},
	"glaistig": {"sit": ["The hills keep travellers. Ask the ones I kept.", "Leave the realm? The heather won't let you."],
		"out": ["Off you go, wanderer. The hills will miss you."]},
	"morrigan": {"sit": ["My crows have watched every road out. None end well.", "You want to escape? So did every warrior I took."],
		"out": ["The crows let you pass. Don't make them regret it."]},
	"erl_queen": {"sit": ["The Wild Hunt rides to the edge of the realm. You'll ride with it, or under it.", "No one outruns my hounds."],
		"out": ["The Hunt is yours. The way out lies open."]},
	"moth_empress": {"sit": ["The last light before the border is mine.", "Every moth thinks it will escape the flame."],
		"out": ["My flame is out. Fly through the gap."]},
	"cailleach": {"sit": ["The border freezes the moment you near it. I keep it so.", "Escape? Through my winter? Brave."],
		"out": ["Spring comes for you, then. The road is clear."]},
}
# What a dealer says when you last her five games without emptying her purse (Z, 12 Dec: "a unique line from all of
# them about outlasting them, or I've got other things to do, I'm sending another dealer").
const TALK_OUTLAST := {
	"selkie": ["Five hands. The tide has turned. I must go."],
	"lamplighter": ["Five hands already? The bridge is still dark!"],
	"sorrel": ["Five games and you're still standing? Go on, someone meaner is waiting for you."],
	"thorn_queen": ["Still breathing? Fine. My roses need tending. Someone else can bleed you."],
	"winter_king": ["You've lasted the cold. I have a kingdom to freeze. Another will deal."],
	"glamourer": ["You've outlasted the show, darling. I need a new gown. Next!"],
	"puck": ["Five games! I'm bored. I'm off to switch someone's boots. Next dealer!"],
	"moth_queen": ["The candle's burning low, and you're still here. I'm off to the lanterns."],
	"piper": ["The song's over and you're still dancing. I'll play somewhere else tonight."],
	"spider": ["You slipped through five games. I have other webs to mend. Off you go."],
	"coin_hag": ["Lasted, have you? Bah. I've coins to count. Someone else can rob you."],
	"changeling": ["Still you? I'm tired of this face. I'll send someone new."],
	"brollachan": ["You didn't fade. Strange. The dark has other places to be."],
	"mirror_maid": ["You held your own reflection five games. I'll find another face to wear."],
}
const TALK := {
	"selkie": {"welcome": ["First Hit takes the tide card. Leave it and I draw it next."], "sit": ["Go on. Take it before the tide does.", "One card between us. Who needs it more?"], "lose": ["A fine catch.", "You read the current."], "win": ["You left me just what I needed.", "The sea collects."], "out": ["All my gold, and you left me my skin."]},
	"lamplighter": {"welcome": ["My lamps let me go to 23. Each Hit puts one out."], "sit": ["Careful, darling. It's getting dark.", "Two lamps. Try to leave me one."], "lose": ["Who blew on that?", "Well, snuff me out!"], "win": ["Mind the step.", "A little gold for the oil."], "out": ["There goes a whole winter's oil."]},
	"sorrel": {"sit": ["First time at my table? Sit. I'll be gentle.", "Fairy gold spends like any other. For now."],
		# the Queen is dead, and the dealer from your first table comes back to keep you playing (Zachary, 10 Dec: "the
		# flirting should be the original dealer from the first round flirting with you, the queen is dead")
		"flirt_first": ["You won back your name! ...But can you win my heart?"],
		"flirt": ["Back again? I was hoping you'd stay.", "The Queen's gone, and the night's still young. Deal you in?",
			"Your name is yours. Shall we play for something sweeter?", "Leaving so soon? I was just starting to like you.",
			"The mad Queen is gone! I can't believe you actually beat her.", "Aurelith, broke and shattered. And by YOU. Sit with me a while?",
			"I dealt you your very first hand, you know. I always knew you'd go far.", "No more Queen. No more ledger. Just you, me, and a fresh deck.",
			"You climbed all that way, and you came back to my table? I'm flattered.", "I'd let you win, but you'd only win anyway.",
			"Free of her at last! The whole wood owes you. I'll start paying it back... one hand at a time.",
			"Leaving already? The fireflies only just came out.", "You've got your name back. Might I have it? Just to whisper it, now and then.",
			"Careful. Beat me too many times and I might start to like it.", "Stay. I'll even let you shuffle.",
			"Every fae in the wood is talking about you. I'm the only one you're sitting with.",
			"I wasn't nervous for you. My wings always shake like this.", "One more hand? For me?"],
		"lose": ["Oh, well played!", "You've done this before."], "win": ["The house thanks you.", "Better luck on the next."],
		"out": ["Cleaned out! I'll fetch someone meaner."]},
	"thorn_queen": {"sit": ["Every crown I turn will cost you.", "Mind the thorns, little guest."],
		"lose": ["A scratch. Nothing more.", "Enjoy it while it lasts."], "win": ["Roses want feeding.", "It stings, doesn't it?"],
		"out": ["You've stripped my garden bare."]},
	"winter_king": {"sit": ["Three moves. Spend them wisely.", "Cold hands, clear head.",
			# (Z, 12 Dec: the name's a pun; she should say something about it)
			"King? I am. Of winter. Nobody said a king had to be a man.", "Yes, King. Queen was taken, and look how she ended.",
			"Call me Queen and I'll freeze your tongue to the table."],
		"lose": ["Hm. A thaw.", "The ice gives, this once."], "win": ["Winter always collects.", "Too slow."],
		"out": ["My vaults are empty. Spring comes early."]},
	"glamourer": {"sit": ["Two faces, darling. Guess which is mine.", "Nothing here is what it seems."],
		"lose": ["You saw through me!", "How rude of the cards."], "win": ["I wore it better.", "Lovely, isn't she? My other card."],
		"out": ["Even my purse was an illusion, it seems."]},
	"puck": {"sit": ["A game! A game! I do love cheating.", "Lord, what fools these players be."],
		"lose": ["Ha! Do that again!", "Now who taught you that?"], "win": ["Oops. Was that your gold?", "Swapped it. Didn't see? Good."],
		"out": ["Empty pockets! Best joke of the night."]},
	"moth_queen": {"sit": ["I can lean a little closer to the flame.", "Twenty-two is quite safe, for me."],
		"lose": ["Singed.", "The light was yours tonight."], "win": ["You flew too near.", "Dust to dust."],
		"out": ["You've put out every lamp I had."]},
	"piper": {"sit": ["Double the tune, double the price.", "Everyone pays the Piper."],
		"lose": ["A sour note.", "You dance well."], "win": ["And that's the fee.", "Follow me a little further."],
		"out": ["The pipes are silent. You win the town."]},
	"spider": {"sit": ["One of your tricks is mine tonight.", "Hold still. It's only thread."],
		"lose": ["A strand snaps.", "You wriggle well."], "win": ["Caught.", "Don't struggle. It tightens."],
		"out": ["My web is all unpicked."]},
	"coin_hag": {"sit": ["Lend me a friend, dearie.", "What's yours is mine, a game at a time."],
		"lose": ["Keep it, then. For now.", "Bah."], "win": ["Into the purse it goes.", "I'll have that, and that."],
		"out": ["Robbed! Me! The cheek of it."]},
	# the full version's dealers (Claude's placeholder lines)
	"brollachan": {"sit": ["You can't see me. That's rather the point.", "I have no shape. I'll borrow yours."],
		"lose": ["The light found me.", "Hm. A gap in the dark."], "win": ["You never saw it coming.", "Darkness keeps what it takes."],
		"out": ["Nothing left of me but shadow."]},
	"mirror_maid": {"sit": ["Look closely. Which of us is dealing?", "Whatever I draw, I draw twice."],
		"lose": ["A crack in the glass.", "You've spoiled my reflection."], "win": ["You lost to yourself.", "Same again, darling."],
		"out": ["Shattered. Seven years for you, I'm afraid."]},
	"huntress": {"sit": ["Run, little quarry. It's more fun.", "Every third game the horn blows. Listen for it."],
		"lose": ["A clean miss.", "You're quicker than you look."], "win": ["The hounds have you.", "Caught by the heel."],
		"out": ["The hunt is over. You're the hunter now."]},
	"spinner": {"sit": ["Sit, sit. I'll just borrow a thread or two.", "Everything unravels. I simply help it along."],
		"lose": ["A dropped stitch.", "The thread snaps."], "win": ["Spun into my cloth.", "That trick of yours suits me."],
		"out": ["My wheel's run dry."]},
	"bean_nighe": {"sit": ["I'm only washing. Don't mind the colour of the water.", "Whose shirt is this? Oh. Yours."],
		"lose": ["The stain lifts.", "The river runs clear, for now."], "win": ["Washed away.", "Another one for the ford."],
		"out": ["My basket's empty. Go on across."]},
	"glaistig": {"sit": ["Every step costs, traveller. Every card too.", "Half goat, all trouble."],
		"lose": ["Sure-footed, aren't you?", "Hmph. You kept your feet."], "win": ["You climbed too high.", "Greedy hands, steep fall."],
		"out": ["Off my hill, then. Well earned."]},
	"morrigan": {"sit": ["I have watched you since the first table, little crow-food.", "Three of me, and all of us hungry."],
		"lose": ["A feather, nothing more.", "The battle isn't over."], "win": ["The crows eat well tonight.", "I foresaw this."],
		"out": ["You... you've won the field."]},
	"erl_queen": {"sit": ["The Hunt rides tonight, and you are the quarry.", "Listen. Hoofbeats, under the moon."],
		"lose": ["The quarry bites. How rare.", "Ride on. The night is long."], "win": ["Run all you like. The Hunt always ends.", "Caught."],
		"out": ["The Hunt... turns away. Go, before it turns back."]},
	"moth_empress": {"sit": ["Every light draws something in. Tonight it drew you.", "Come closer to the flame, little moth."],
		"lose": ["A singed wing. It will mend.", "You flicker brighter than I thought."], "win": ["Burned up, like all the rest.", "Too close to the lantern."],
		"out": ["The light... goes out. Fly free, then."]},
	"cailleach": {"sit": ["Winter is long, and I am older than it.", "Your first card is mine now. Keep it. Forever."],
		"lose": ["A thaw. It won't last.", "The ice cracks, a little."], "win": ["The cold takes everything in the end.", "Frozen fast."],
		"out": ["Spring. At last. Go on, then."]},
	"queen": {"sit": ["At last! The one who climbed all the way up. Sit, sit.", "I've kept your name safe, darling. Win it back.",
			"Such a long climb for such a little name.", "Shall we play for it? Everything else is so dull."],
		"lose": ["Oh, how lovely for you!", "Take it, take it. I have plenty.", "Clever thing!", "Oh, you ARE fun.",
			"Mm. Take it. I've a mountain more."],
		"win": ["Thank you, sweet thing.", "Don't frown. It's only gold.", "Back where it belongs.", "Lovely. Again?",
			"Your name looks so pretty in my book."],
		"crack1": ["Oh! A little scratch. It's nothing.", "Hm? Something on my face?", "That's... nothing. A trick of the light."],
		"crack2": ["Stop it. Stop that at once.", "You're spoiling my lovely face.", "My face. MY FACE.",
			"Do you know how long I wore this smile?"],
		"crack3": ["Fine. FINE. You want to play rough?", "Look what you've done to me.", "Hold still while I smile at you."],
		},
	"shadow_queen": {"sit": ["Enough smiling."],
		"crack3": ["ENOUGH. No more pretty faces.", "You want your name? COME AND TAKE IT.", "You wanted to see me? HERE I AM."],
		"rage5": ["Give me your little friends.", "Mine. Your patrons are MINE now."],
		"rage6": ["Every crown I draw cuts you.", "Bleed for it."],
		"rage7": ["Double or nothing, mortal. FOREVER.", "Let's see how brave you are now."],
		"lose": ["No. NO.", "You'll pay for every coin.", "Every coin you take, I take back twice.", "Insolent little mortal."],
		"win": ["Mine. All of it is MINE.", "Crawl back to your little life.", "Kneel.", "Your name will rot in my ledger."],
		"out": ["My gold... my name... take it, then. TAKE IT.", "No... I had it... I had your NAME..."],
		"die": ["No... no, no, NO!", "My face... my CROWN...", "I am the QUEEN... I am...", "You can't... not to ME..."]},
	"changeling": {"sit": ["Was that card always yours?", "I left you something in its place."],
		"lose": ["That wasn't the one I gave you.", "Clever. Too clever."], "win": ["It never was your card.", "Look closer next time."],
		"out": ["Nothing left to swap. Take it all."]},
}
const CHARMS := {
	"shadow": ["Shadow Ink", "Make a card a shadow: it counts minus its value."],
	"even": ["Even Steven", "A card counts as 2, 4 or 6: you pick when it's dealt."],
	"odd": ["Odd Todd", "A card counts as 3, 5 or 7: you pick when it's dealt."],
	"gilt": ["Gilding", "Gild a card: it pays 2 gold in a winning hand."],
	"mirror": ["Mirror Dew", "Add a copy of a card to your deck."],
	"banish": ["Banishing Salt", "Cut a card out of your deck."],
	"dye0": ["Spring Dye", "Turn a card to the Spring court."],
	"dye1": ["Summer Dye", "Turn a card to the Summer court."],
	"dye2": ["Autumn Dye", "Turn a card to the Autumn court."],
	"dye3": ["Winter Dye", "Turn a card to the Winter court."],
	"die": ["Die Dye", "Turn a card into a die card: when it's dealt it rolls two dice, and you pick one or both."],
	"seal_red": ["Rainbow Seal", "Cast a spell twice per round, or seal a card for x1.5 on a win. Stacks with any finish."],
	"seal_shadow": ["Shadow Seal", "Turn a spell or a patron dark: it takes up no slot. Each new dealer, every dark one takes 10% of your gold."],
	"seal_glass": ["Glass Seal", "Seal a spell: cast it as often as you like, but each cast has a 1 in 4 chance to shatter it."],
	"ace": ["Fairy Ring", "Turn a card into an Ace."],
	"royal": ["Royal Jelly", "Turn a card into a Queen."],
	# 10 Dec (Zachary picked these three of five): card effects like Balatro's Lucky and its kin
	"clover": ["Four-Leaf Clover", "Make a card lucky: in a winning hand, 1 in 8 for x2, or else 1 in 4 for +10 gold; in a losing one, 1 in 10 to make it a push."],
	"silver": ["Silver Thread", "Thread a card with silver: lose with it in your hand and half your bet comes back."],
	"bloom": ["Seed of Spring", "Plant a bloom: +1 gold in a winning hand, and it grows by 1 every time it does."],
	"seal_gold": ["Gold Seal", "Seal a spell: each cast pays the low bet for every card in your hand."],
	# The full version's charms (12 Dec, the content plan; Claude's drafts)
	"crystal": ["Crystal Dew", "x2 on a win. The card then has a 1 in 4 chance of shattering."],
	"ember": ["Ember", "x1.5 on a win. The third win destroys the card."],
	"seal_moon": ["Moonstone Seal", "Seal a spell: each cast has a 1 in 3 chance to cost nothing."],
	# (Z's sheet, 12 Dec)
	"drops": ["Rainbow Drops", "One of your patrons, at random, is sealed with rainbow: wins pay x1.5. Every other patron is destroyed."],
	"false_trail": ["False Trail", "At 6 deals or fewer, push the riders back one tile (+8 deals). Once per Hunt. Cannot be copied."],
}
const PACKS := {
	"charm": ["Charm pack", "Keep one of three charms: change a card in your deck, or seal a spell.", 4],
	"patron": ["Patron pack", "Keep one of three patrons.", 6],
	"spell": ["Spell pack", "Keep one of three spells.", 4],
	"mega_charm": ["Mega charm pack", "Keep two of five charms.", 8],
	"mega_patron": ["Mega patron pack", "Keep two of five patrons.", 10],
	"mega_spell": ["Mega spell pack", "Keep two of five spells.", 8],
}
const SEAL_NAMES := {"red": "RAINBOW SEAL", "glass": "GLASS SEAL", "gold": "GOLD SEAL", "moon": "MOONSTONE SEAL"}

# Side bets (Zachary, 9 Dec: "what do u think about side bets" ... "i like that idea"). You buy a WAGER at the market
# (two at most); from then on it's a button when you bet. One wager a game, at the price of the low bet; it pays that
# price times its number, from the air and not from the dealer's stack. Each leans on something your deck can change.
# id: [name, what has to happen, what it pays (times its cost), price at the market]
const WAGERS := {
	"pair": ["Pair Plus", "Your first two cards and her first card make a pair, a straight, three of a kind or a straight flush.", 2, 5],
	"court": ["Court Match", "Your first two cards share a court.", 3, 5],
	"shadow": ["Shadow Bet", "Your hand ends with a shadow card in it.", 4, 4],
	"bust": ["She Busts", "The dealer goes over. The more cards she busts with, the more it pays.", 1, 5],
	"royal": ["Two Crowns", "Your first two cards are both face cards.", 6, 5],
	"long": ["Long Hand", "Finish with 5 or more cards at or below your bust limit.", 5, 4],
	# The full version's wagers (12 Dec, the content plan; Claude's drafts)
	"seven": ["Lucky Seven", "Your first card is a 7.", 9, 4],
	"natural": ["Fae's Favour", "Your first two cards make twenty-one.", 12, 5],
	"even": ["Even Odds", "Push the whole deal. All split hands must push.", 8, 4],
	"trio": ["Three Courts", "Your first three cards share a court.", 12, 5],
}
const MAX_WAGERS := 2
# Tiered wagers, paid as a percent of your bet that game, like a casino's side bets (Z, 12 Dec: "a pair gets some
# money, a 3 of a kind gets more with your cards and the dealer's first card, a straight and a straight flush - she
# busts, with 3 cards it's a little, 4 more, 5 even more, make them percentages"). Every other wager pays its number
# x100 percent of your bet. Tuned so each pays back about 80% of its cost on the low bet, more on the higher bets.
const WAGER_TIERS := {
	"pair": [["Pair", 200], ["Straight", 800], ["Three of a kind", 1500], ["Straight flush", 4000]],
	"bust": [["3 cards", 150], ["4 cards", 350], ["5 or more", 800]],
}

var host
var rng := RandomNumberGenerator.new()
# Zachary's sheet edits, 9 Dec (the balance Sheet): the Kelpie's price is a dealer who plays freely; the Thorn Queen
# raises the bet; the Winter King allows three actions; the Glamourer keeps the better of two hidden cards; the Hag
# takes a patron each game and uses it; Die Dye; the Rainbow Seal (was Red); the Shadow Seal; mega packs.
var seats := START_SEATS        # patron seats (a dark patron doesn't take one)
var max_spells := START_SPELLS
var dark: Array = []            # what a Shadow Seal has turned dark: "spell/<id>" or "patron/<id>"
var actions := 3                # the Winter King: actions left this game
var hag_took := ""              # the patron the Hag or Spinner holds this game
var hag_seat := -1              # only one physical copy is held, even after a drag
var glam_extra: Array = []      # the Glamourer's other hidden card
var switch_pick := false        # Switch at the Glamourer's table: waiting for you to click which of her two cards to take
var switch_take := -1           # the one you clicked: 0 the card she's using, 1 her other one
var pack_left := 0              # how many more you may keep from the open pack
# 9 Dec, later (Zachary): you see both of the Glamourer's cards; a die card is your pick ("a little dice animation
# and you can click one or both then confrim"); wild cards were too strong, so Even Steven and Odd Todd replace them.
const DICE_ROLL := 0.7          # seconds the dice tumble
var dice_wait: Array = []       # the die card waiting for your pick (the game holds until you confirm)
# Cards that need a pick but came on the deal: they wait until every card is out, so you choose knowing your other
# card and the dealer's (Zachary, 9 Dec: "maybe we should wait for second card to decide what its worth").
var pick_later: Array = []
var dice_t := 0.0
var dice_sel: Array = [false, false]
var dice_landed := false
var wagers: Array = []          # the wager ids you own
var wager_on := ""              # the one picked for the next game (it stays picked)
var wager_paid := 0             # what this game's wager cost; 0 once it's settled
var dealer_bust := false
var last_how := ""              # resolved result of this deal, including all split hands
var crow_used := false
var scenes := {}                # dealer id -> Texture2D or null
var art := {}                   # patron id -> Texture2D or null
var art_big := {}               # patron id -> its 60 x 52 picture, for the tiles
var sheet_tried := false
var sheet: Texture2D            # art/arcade/cards.png: every card face (tools/dev/gloaming_card_art.py), or null
var samples := {}               # charm id -> the card(s) its tile shows
var tile_art := {}              # "spell_flip", "charm_gilt", "pack_charm", "wager_pair", "gold": art/arcade/tiles/<that>.png or null
var deck: Array = []            # your deck: {"id", "rank", "suit", "neg", "star", "gilt"}
var spells: Array = []          # the spell ids you know, in order
var seals := {}                 # spell id -> "red" or "glass"
var charges := {}               # spell id -> casts left this round
var tied := ""                  # the spell the Weaver has tied up this round
var patrons: Array = []
var gold := START_GOLD
var round_no := 1               # which dealer you're on
var game_no := 1                # 1 to 5
var rounds_done := 0
var dealer := "sorrel"
var dealer_stack := 0
var dealers_met: Array = []
var borrowed: Array = []        # tricks this dealer has borrowed from others (dealer 6 on)
var crowned := false            # the tenth dealer: two borrowed tricks, a deeper purse
var deck_id := "fair"           # the deck this run is played with (DECKS)
var oath := 0                   # the run's oath (OATHS)
var rented: Array = []          # Dear Market (oath 3): [kind, id, the round it was bought in] for what's bought there
var rent_note := ""
var prism := {}                 # Rainbow Drops: patron id -> how many drops it holds (each x1.5 on a win)
var oath_sel := 0               # the one picked on the deck screen
var boss := ""                  # the Hunt: "" a regular table, "mid" a boss, "final" the final boss
var frost_card := {}            # the Cailleach: your first card at her table, frozen; it comes back every game
var spun := ""                  # Habetrot: the spell she's spun away this game
var spun_used := false          # ...and whether she's cast it
var shades_open := false        # her shade cards turn up once the hand is over
var final_boss := "erlking"     # the Hunt's final boss this run (FINAL_BOSSES)
var queen_full := 0             # the Queen's purse when she sat down
var queen_phase := 0            # 0 the Gilded Queen ... 3 the Shadow Queen
var queen_games := 0            # games played against her
const CROWN_LIMIT := 3
const HUNT_PACE_GAME := 10
const HUNT_WINDOW := 36
const RIDE_WARN := 6
const TRAIL_DEALS := 8
const RIDE_REPRIEVE := 4
const RIDE_FELL := "The Wild Hunt rode you down."
const GATE_SHUT := "The gate closed after 36 deals."
const RIDE_START := 24
var trail_spent := false
var ride_left := -1
var ride_from := -1
var ride_time := -100.0
var ride_gain := 0
var ride_clock_last := -1
const MARKET_STEP := 15

var crown_losses := 0            # one mark per net loss on the main deal, across both Queen forms
var first_guard := false         # first win against a new final form, cleared even by a small win
var guard_blocked := false
var hunt_guard_used := false      # an ordinary guarded win cannot add a late Hunt drain
var queen_bonus := 0             # fixed when the player meets Aurelith
var queen_guard_left := -1       # remaining damage allowed during this deal only
var crack_at := -10.0           # clock when her face last cracked
var bar_ghost := 0.0            # the gold bar's white trail as it chips away
# The Queen's boss animations (Zachary, 10 Dec: "she should have a lot of animations as the final boss"): she fades
# in on a drift of petals, petals fall from her flower crown, she recoils and sheds coins as you take her gold, her
# mask shatters into the Shadow Queen, smoke curls off her and her eyes burn, and when she's broke she cracks apart
# and shatters. Then Sorrel, your first dealer, comes back to the empty chair.
const SHIFT_SWAP := 0.9         # seconds from the last crack until the Shadow Queen shows
const DIE_SHATTER := 1.9        # seconds into her death when she shatters
const DIE_SORREL := 3.2         # ... when Sorrel fades in
const DIE_TALK := 4.2           # ... when Sorrel speaks
const DIE_END := 10.0           # ... when the win screen comes up on its own
var enter_at := -10.0           # clock when the dealer began to fade in (the Queen; Sorrel after her)
var enter_len := 1.0
var shift_at := -10.0           # clock when the Gilded Queen began to turn
var shift_done := true
var die_at := -10.0
var die_steps := 0
var die_rays: Array = []        # the cracks that run all over her as she dies
var queen_gone := false
var dealer_left := false         # a beaten dealer fades away in her farewell and stays gone until the next sits down
var recoil_at := -10.0
var stack_seen := 0
var qfx: Array = []             # petals, smoke, shards and spilled coins
var flirt_line := ""
var deck_sel := "fair"          # the one picked on the deck screen
var phase := "bet"              # bet, deal, turn, dealer, result, reward, pick, pickspell, swap, sweep, pack, shop, over
var pile: Array = []
var house: Array = []
var mine: Array = []
var theirs: Array = []
var hidden := true
var stake := 0
var pursuit_unit := 0            # locked at the deal, including both hands of a split
var doubled := false
# Split (Zachary, 9 Dec, holding 7 and 7: "no split option?"): a pair becomes two hands, each for the bet. You play
# the first, end your turn, play the second, end your turn; then the dealer plays once against both.
# Splits (Zachary, 10 Dec: "splitting more than once, 3 max splits"): a pair can be split again, up to three times,
# so four hands at most. They're played left to right against the one dealer hand.
const MAX_SPLITS := 3
var split_wait: Array = []      # hands waiting their turn (each an array of cards)
var split_done: Array = []      # hands already played: {"cards", "stake", "doubled"}
var split_stake := 0            # the bet each split hand starts on
var warded := false
var nudged := false
var hushed := false             # Hush: she takes one more card at most this game
var hush_at := 0                # (how many cards she had when you hushed her)
var hexed := false              # Hex: her next card comes as a shadow
var stalled := false            # Stall: she stops on 16 this game
var fortuned := false           # Fortune: your next card is an Ace or a face card
var gold_round := false         # Goldleaf: face cards turn gold for the rest of the round
# Charm slots (Zachary, 10 Dec: "like balatro maybe we need a charm slot to save those kinda things for when we need
# them, so we can turn a card dark or into a dice in a pinch when it's in our hand"). A charm you win or pick goes into
# a free slot; click it in the market or between games to use it on your deck as before, or during your turn, then a
# card in your hand, to change that card on the spot (and for good). Seals work on a spell at any time.
const CHARM_SLOTS := 2
var rat_wins := 0
var rat_due := 0
var double_draw := -1
var royal_open := false
var mimic_meal := ""
var mimic_preview := ""
var mimic_at := -10.0
var lep_pot := 0                # the Leprechaun's pot: what it sells for
var owl_snatched := false       # the Winter Owl has snatched a card this game
var harp_stacks := 0            # the Harper: twenty-ones on the deal so far this run
var bee_stacks := 0             # Summer cards in winning hands, including copies
var moon_run := 0               # the Moon Hare: wins in a row
var cu_ready := false           # the Cu Sith: the last game was lost, so the next win pays double
var pool_at := -1               # the Reflecting Pool: the dealers beaten when it came to you
var held: Array = []
var charm_bar := CharmBar.new()
# The shoe (Zachary, 10 Dec: "in black jack they kinda make a big thing about stopping, doing a reshuffle and a cut";
# "I don't want card counting to be too OP ... if you are really smart you could actually count the cards"). Your deck
# is shuffled and cut when a dealer sits down, and what you play stays out until the next one (or until the cut card
# comes up: under CUT_AT cards left, she reshuffles before the deal). The table shows how many cards are left and
# how many special ones, never which.
const CUT_AT := 12
var shuffle_at := -10.0         # clock when she last shuffled and cut (the riffle on the table)
var deck_view := false          # your whole deck laid out (click DECK in the side panel)
var book_focus := ""           # current mobile Grimoire entry, never part of the run save
var book_origin := "decks"
var book_tab := 0               # the Grimoire's open page
var book_page := 0              # ... and which leaf of it, when a page holds more than three rows
# Free Play has no deal clock. Only changing dealers advances the stakes.
const FREE_OPENING_UNITS := 32
const FREE_UNIT_LIMIT := 1000000000000
const FREE_GROWTH := 50
const GOLD_BUNDLE := 1000000
var gold_power := 0  # Late Free Play gold is counted in larger chips. One unit is 10^gold_power.
const FREE_PURSE_LIMIT := 4000000000000000
const FREE_TRICKS := ["puck", "moth_queen", "coin_hag", "spider", "glamourer", "winter_king"]
var fp_unit := 0                 # before the Piper, saved for this entire table
var fp_entry := 0                # gold on entering the Market, before any purchases
var fp_depth := 0               # free play: how many dealers past the Queen
# Packs and rewards as a spectacle (Zachary, 10 Dec: "opening packs from rewards or store should be a spectacle like
# balatro with sounds to match"): the pack shakes, glows and bursts; the cards fly out and turn over one by one.
const PACK_BURST := 1.1          # the seal breaks (Z's After Dark pack, 12 Dec: the pack rises, then the wax splits)
var pack_skip_after := -10.0
var pack_at := -10.0
var pack_burst := true
var offer_at := -10.0            # {"id": charm id, "dark": a shadow copy from the Fetch, which takes no slot}
var armed := -1                 # the slot whose charm is waiting for you to pick a card in your hand
var peeked := false
var tithed := false
var glimpsed := false
# Glimpse with Firefly (Z, 12 Dec: Firefly already shows her hidden card, so Glimpse shows "2 choices for the third
# card"): two cards in random order, one of them her next draw. Shown until she draws it or the hand ends.
var foresight: Array = []
var foresight_id := -1
var owl_used := false
var puck_used := false
var washed := false             # the Bean Nighe has washed this game's face card
var morr_used := false          # the Morrigan has taken her one more card this game
var won_last := false
var message := ""
var queue: Array = []           # [seconds, action]
var offers: Array = []
var pick_kind := ""
var finish_slot := -1  # Spend a held finish only when its target is confirmed.
var pick_cards: Array = []
var swap_new := ""              # the spell waiting to replace one of your five
var resume_to := "advance"      # where a reward, charm or pack leads when it's done: "advance", "shop" or "enter_shop"
var next_dealer := ""
var market_tricks: Array = []
# What a hand's checkpoint keeps besides MARKET_FIELDS: the table as the bet is offered.
const HAND_FIELDS := ["boss", "queen_games", "frost_card", "pile", "house", "owl_used", "crow_used", "gold_round",
	"bar_ghost", "stack_seen", "deck_id"]
var hand_save := {}             # the run at the start of this hand (continue run)
const MARKET_FIELDS := [
	"deck", "deck_id", "_uid", "spells", "seals", "charges", "dark", "patrons", "seats", "max_spells",
	"wagers", "wager_on", "held", "gold", "dealer", "round_no", "rounds_done", "dealers_met",
	"beaten", "borrowed", "crowned", "game_no", "house_broken", "fp_depth", "queen_phase",
	"queen_full", "dealer_stack", "hag_took", "tied", "pool_at", "lep_pot", "bee_stacks",
	"harp_stacks", "moon_run", "games_won", "games_played", "peak_gold", "best_win",
	"shop_items", "rerolls", "next_dealer"
]
var shop_items: Array = []
var rerolls := 0                # rerolls bought in this market
# Beating every dealer once wins the run (Zachary, 9 Dec: "a win screen when you deafeat all dealers then goes into
# free play until you lose"). Free play carries straight on: the dealers come round again, at higher stakes.
var house_broken := false
var sell_what := ""             # seat/<n> or spell/<id>, selected in the market or an open pack
var sweep_gold := 0
var pack_kind := ""
var pack_choices: Array = []
var new_best := false
var unlock_note := 0            # cards opened this run, for the run record
var win_run := 0                # hands won in a row (for the Clurichaun's challenge)
var loss_run := 0               # hands lost in a row (for the Cu Sith's)
var lost_here := 0              # games lost to this dealer (for Ember's)
var tip := ""
var clock := 0.0
const CrowTiming = preload("res://scripts/morrigan_crows.gd")
var _uid := 0
# Effects (9 Dec, Zachary: "some more art and effects for blackjack"). Nothing here changes a rule: cards slide out
# of the shoe, her hidden card turns over, coins fly from her stack to your gold on a win, the gold counts up or
# down, a spell throws sparks in its colour, and a loss flashes the felt red. All squares and diamonds: no circles.
const SLIDE := 0.2              # seconds a card takes from the shoe
const TURN_OVER := 0.26         # seconds her hidden card takes to turn
var fx: Array = []              # {"kind": spark / coin / word, ...}
var born := {}                  # card id -> clock when it was dealt
var flip_at := -10.0            # clock when her hidden card was turned up
var flash := 0.0
var flash_col := Color.WHITE
var cast_id := ""               # the spell just cast: its motif blooms over the table
var cast_t := 0.0
var gold_shown := float(START_GOLD)
var stack_shown := 0.0
# The dealer moves (9 Dec, Zachary: "the dealer should be more animated as well as card eeffects and busting winning
# etc"). The scene comes in layers (tools/dev/gloaming_table_art.py): the hall, the wings, the figure, the table.
# The figure breathes, dips a little as each card is dealt, blinks, smiles when you lose and frowns when you win;
# the wings beat slowly. Your cards hop on a win, shake on a bust and sink on a loss, and a word stamps the result.
var layers := {}                # dealer id -> {"back", "wings", "dealer", "table", "blink", "happy", "sad"} (or {} if not all there)
var mood := ""                  # happy or sad, while mood_t runs
var pose := ""                  # laugh, cover or shrug, while pose_t runs: the arms and face swapped (10 Dec)
var pose_t := 0.0
var pose_len := 1.0
var pose_face := ""
var habit_t := 6.0              # seconds to the dealer's next idle habit
var sheet_clip := "idle"        # the clip an animated dealer (a pack sheet, art/arcade/dealers/<id>/) is playing
var sheet_at := 0.0             # when it started (clock)
var sheets := {}                # dealer id -> table.png sheet, or null
var sheet_frame := 0            # which frame of its clip the sheet is on
var unmask_tex: Texture2D = null
var boss_intro := BossIntro.new()
var boss_hide_at := INF              # fade early when the player starts dealing
var stages := {}                # setting id -> {"bg", "amb", "table"} (Z's table and background pack, 11 Dec), or {}
var twitch_t := 0.0
var mood_t := 0.0
var dip_t := 0.0                # the figure leans in as a card leaves their hand
var hand_fx := ""               # win, lose, bust or push: how your cards react
var hand_fx_at := -10.0
var stamp := ""                 # the word stamped under your hand
var stamp_col := Color.WHITE
var house_bust_at := -10.0
# The run so far, for the end screen (Zachary: "an end screen when you lose of how many rounds you passed").
var games_won := 0
var games_played := 0
var peak_gold := START_GOLD
var best_win := 0
var beaten: Array = []          # emptied purses in play order, plus labelled pre-v9 clears
var legacy_clears := 0
var said := ""                  # what the dealer is saying, in a bubble by their head
var sounds_due: Array = []      # [seconds, sound, pitch, db]: sounds strung out over time (voices, patron chimes)
var tick_gap := 0.0             # the gold counter's ticks: time to the next one allowed
var tick_climb := 0             # ... and how many in this climb (each a little higher)
var tick_last := START_GOLD
# The payout, counted out like Balatro's score (10 Dec; Zachary: "like how balatro adds up the points and it kinda makes
# a spectacle ... play some sound for every money scored and kinda be different with how many cards they play or how
# much money scored ... get higher and higher with higher points scored"). Gold changes at once; the counter holds at
# gold_hold while each card, the bet, each multiplier and each bonus is called out in turn, then climbs.
var tally: Array = []           # steps still to come: {wait, do, ...}
var tally_t := 0.0              # time to the next step
var tally_n := 0                # steps sounded so far (each a note higher)
var tally_net := 0              # settled split hands when building the payout queue
var tally_sum := 0              # the running figure in the box by the stamp
# The payout badge counts up to tally_sum (Z, 12 Dec: "should go up, not just show all gold at once", so the fire
# lights and changes colour as it climbs)
var pay_from := 0.0
var pay_to := 0
var wager_won_hand := 0         # what this hand's wager paid, added to the win badge's count
var pay_at := -10.0
var tally_bump := -10.0         # when that figure last changed (it swells)
var tally_done_at := -10.0
var holding := false            # the counter waits at gold_hold while a tally runs
var gold_hold := START_GOLD
var climb_rate := 0.0           # gold a second while the counter climbs (or drains) after a tally
var climb_from := 0.0
var climb_amt := 1.0
var climb_span := 0.6           # how far the ticks rise over the climb (more for bigger wins)
var card_turn: Dictionary = {}  # card id -> when a charm turned it over in your hand
var card_pop: Dictionary = {}   # card id -> when it was called out
var seat_pop: Dictionary = {}   # patron id -> when it was called out
var seat_pop_i: Dictionary = {} # seat -> when it was called out (an Echo Bell playing its copy)
var heart_t := 0.0              # the dealer's turn: time to the next heartbeat
var title_open := 0.0           # the title screen: seconds since it opened (a stand-in clock if there's no music)
var title_skip := false         # clicked before the title landed: show it now
# Z's opening (12 Dec, Glimmerjack_Opening_v3): its own scene, res://opening/opening.tscn, with its own score, played
# unchanged over the cabinet while the title is up. The drawn title below is only the fallback if it's missing.
const Waymarks = preload("res://scripts/waymarks.gd")
var waymarks := Waymarks.new()
const RivalTables := preload("res://scripts/rival_tables.gd")
var rivals := RivalTables.new()
var first_hand := preload("res://scripts/first_hand.gd").new()
var first_badge := Rect2()
var purse_label := Rect2()
var open_hand := false
var preview_boot := false
var opening: Node = null
var opening_seen := false        # (then the table theme, not the title's build again, on the deck screen and dealer 1)
var title_cards: Array = []
var title_card: Texture2D = null  # reversible Fae and Fool, reserved for the title
var title_art: Dictionary = {}  # painted title layers from the ChatGPT handoff (art/arcade/title/), null where not back yet
var said_t := 0.0
# Insurance (9 Dec, Zachary: "add insurence"): when the dealer shows an ace you may put up half your bet before
# anything else happens. If their hidden card makes twenty-one it pays double (and you get it back); if not, it's lost.
var insured := 0
var held_note := ""             # the wager's line, kept while you decide
var felt_at := Rect2(2, 2, 460, 300)       # where the table and the side panel were last drawn
var side_at := Rect2(470, 0, 150, 300)


func _init(h) -> void:
	host = h
	rng.randomize()
	var saved = host.best.get("glimmerjack_market")
	if saved is Dictionary and MARKET_FIELDS.all(func(field): return saved.has(field)):
		saved = saved.duplicate(true)
		for field in MARKET_FIELDS:
			set(field, saved[field])
		oath = mini(int(saved.get("oath", 0)), OATHS.size() - 1)
		trail_spent = bool(saved.get("trail_spent",false))
		# Existing saves have no pursuit counter. Never charge for deals played before this update.
		var lead := RIDE_START if _hunt_table() and rounds_done >= 3 else -1
		ride_left = int(saved.get("ride_left", lead))
		ride_from = ride_left
		rented = Array(saved.get("rented", []))
		spells = spells.filter(func(id): return SPELLS.has(id))     # (a spell taken out since the save)
		prism = Dictionary(saved.get("prism", {}))
		cu_ready = bool(saved.get("cu_ready", false))
		rat_wins = maxi(0, int(saved.get("rat_wins", 0)))
		var meal := str(saved.get("mimic_meal", ""))
		mimic_meal = meal if patrons.has("mimic") and Feast.MEALS.has(meal) else ""
		final_boss = str(saved.get("final_boss", "erlking"))
		if not FINAL_BOSSES.has(final_boss):
			final_boss = FINAL_BOSSES.keys()[0]
		# v7/v8 markets and hand saves do not carry this field. Finish their current bet on the old unit.
		# Earlier Classic saves include outlasted tables. Preserve those names
		# without guessing their outcome. Hunt required an empty purse.
		var unknown := beaten.size() if oath < 1 or fp_depth > 0 else 0
		legacy_clears = clampi(int(saved.get("legacy_clears", unknown)), 0, beaten.size())
		gold_power = maxi(0, int(saved.get("gold_power", 0))) if house_broken else 0
		fp_unit = clampi(int(saved.get("fp_unit", 0)), 0, FREE_UNIT_LIMIT)
		fp_entry = maxi(0, int(saved.get("fp_entry", gold))) if house_broken and str(saved.get("at", "shop")) == "shop" else 0
		if house_broken and fp_depth > 0 and fp_unit == 0:
			fp_unit = mini(FREE_UNIT_LIMIT, ceili(round_no * pow(1.6, mini(fp_depth, 30))))
		var rescued: bool = gold == 0 and not house_broken and not _hunt() and saved.get("at", "") == "bet" and not saved.has("stake_reserved") and HAND_FIELDS.all(func(field): return saved.has(field))
		if rescued:
			gold = 1  # v13 could save a bet with no usable buttons. Classic accepts a partial Low.
		gold_shown = gold
		gold_hold = gold
		scenes[_skin(dealer)] = _texture("res://art/arcade/gloaming_%s.png" % _skin(dealer))
		phase = "shop"
		if str(saved.get("at", "shop")) == "bet" and HAND_FIELDS.all(func(field): return saved.has(field)):
			for field in HAND_FIELDS:
				set(field, saved[field])
			# Optional keys preserve v3 checkpoints. A fight already underway cannot be scored retroactively.
			var old_fight := _final_table() and game_no > 1
			crown_losses = clampi(int(saved.get("crown_losses", CROWN_LIMIT if old_fight else 0)), 0, CROWN_LIMIT)
			first_guard = _final_table() and bool(saved.get("first_guard", not old_fight))
			queen_bonus = int(saved.get("queen_bonus", 0))
			stack_shown = dealer_stack
			if not _hunt_table() or boss != "":
				queen_full = maxi(queen_full, dealer_stack)
			opening_seen = true
			# A legacy hand can still contain the previous market's dealer.
			if not saved.get("route_reserved",false) or not DEALERS.has(next_dealer):
				_reserve_next()
			_to_bet()                    # back at the start of the hand
			if phase == "bet":
				message = Words.t("Welcome back. The hand starts over.")
				if rescued:
					message = Words.t("Your saved hand has 1 gold for Low.")
				_teach_pursuit()
				first_hand.arrive(self)
		elif saved.get("market_tricks") is Array:
			market_tricks = saved["market_tricks"].duplicate()
		else:
			if not DEALERS.has(next_dealer):
				_reserve_next()
			_reserve_market_tricks()
		return
	preview_boot = true
	_fresh_run()
	preview_boot = false
	phase = "title"                      # the title screen first, each time the cabinet is opened (10 Dec)
	title_open = 0.0
	sounds_due.clear()                   # (the first dealer says hello when you sit down, not over the title)
	said_t = 0.0


# The song the table wants (scripts/music_director.gd asks): the heavier version for the cold and dark dealers and
# for free play, otherwise the two table themes turn about, a dealer each. The song changes with a short fade.
func music() -> String:
	if phase == "book" and book_origin == "title" and is_instance_valid(opening):
		return ""  # The hidden title still owns the soundtrack.
	# the title's music: four bars of build, a hit as the title lands, then the table theme, on through the first
	# dealer (tools/dev/gloaming_title_music.py)
	if phase == "title" and _opening_node() != null:
		return ""                        # the opening plays its own score
	if phase == "title" or (round_no == 1 and not house_broken and not opening_seen):
		return "gloaming_table_title"
	if house_broken or boss != "" or dealer in ["thorn_queen", "winter_king", "moth_queen", "spider", "coin_hag", "queen", "mirror_maid"]:
		return "gloaming_table_boss"
	return "gloaming_table_main" if round_no % 2 == 1 else "gloaming_table_main_2"


func spell_keys() -> String:
	# Fifth key stays available for older saves and extra dark spells.
	return "1-%d" % mini(5, maxi(max_spells, spells.size()))


func hint() -> String:
	if _af_busy():
		return "DEALER DEFEATED"
	if phase == "shop":
		return "ESC LEAVE AND RESUME HERE"
	if phase == "title":
		return "CLICK, SPACE OR ENTER TO PLAY   ESC LEAVE"
	if phase == "decks":
		return Words.t("1-%d PICK A DECK   ARROWS OATH   ENTER PLAY   ESC LEAVE") % DECKS.size()
	return Words.t("H HIT   S END TURN   D DOUBLE   P SPLIT   %s SPELLS   ESC LEAVE") % spell_keys()


func _fresh_run() -> void:
	rivals.reset()
	rat_wins = 0
	rat_due = 0
	royal_open = false
	double_draw = -1
	mimic_meal = ""
	mimic_preview = ""
	mimic_at = -10.0
	bin_hint_until = -1.0
	market_tricks = []
	hunt_story = -1
	ride_left = -1
	trail_spent = false
	ride_time = -100.0
	ride_from = -1
	ride_gain = 0
	ride_clock_last = -1
	waymarks = Waymarks.new()
	_tally_skip()
	hand_save = {}
	mvp_gold = {}
	over_why = ""
	_build_deck()
	spells = ["flip", "peek"]
	seals.clear()
	dark.clear()
	seats = START_SEATS + (2 if _oath(4) else 0)
	max_spells = START_SPELLS - (1 if _oath(4) else 0)
	rented.clear()
	prism.clear()
	patrons.clear()
	if deck_id == "unseelie":
		patrons.append("magpie")
	if deck_id == "moon":
		patrons.append("moonhare")
	if deck_id == "bones":
		spells.append("redraw")
	wagers.clear()
	wager_on = ""
	dealers_met.clear()
	gold = START_GOLD - (4 if deck_id == "seelie" else 0)
	round_no = 1
	rounds_done = 0
	new_best = false
	unlock_note = 0
	win_run = 0
	loss_run = 0
	lost_here = 0
	house_broken = false
	games_won = 0
	held.clear()
	finish_slot = -1
	charm_bar.page = 0
	armed = -1
	fp_depth = 0
	fp_unit = 0
	gold_power = 0
	fp_entry = 0
	deck_view = false
	pile.clear()
	house.clear()
	moon_run = 0
	cu_ready = false
	boss = ""
	final_boss = str(FINAL_BOSSES.keys()[_rand(FINAL_BOSSES.size())])
	bee_stacks = 0
	harp_stacks = 0
	lep_pot = 0
	pool_at = -1
	games_played = 0
	peak_gold = START_GOLD
	best_win = 0
	beaten.clear()
	legacy_clears = 0
	record_all = false
	_begin_round()


# The run's deck, by deck_id (DECKS).
func _build_deck() -> void:
	deck.clear()
	for suit in 4:
		for rank in range(1, 14):
			if deck_id == "seelie" and rank in [2, 3]:
				continue
			if deck_id == "hollow" and rank in [2, 3, 4]:
				continue
			if deck_id == "moon" and rank >= 11:
				continue
			var c := _card(rank, suit)
			match deck_id:
				"fair":
					if suit == 2 and rank == 5: c["neg"] = true        # a shadow 5 of Autumn
					elif suit == 1 and rank == 9: c["gilt"] = true     # a gilded 9 of Summer
					elif suit == 0 and rank == 4: c["die"] = true      # a die card (the 4 of Spring)
					elif suit == 3 and rank == 6: c["opts"] = [2, 4, 6]   # an Even Steven (the 6 of Winter)
				"unseelie":
					if suit >= 2 and rank >= 2 and rank <= 6: c["neg"] = true
				"seelie":
					if rank >= 11: c["gilt"] = true
				"bones":
					if suit <= 1 and rank >= 2 and rank <= 6: c["die"] = true
				"hunt":
					if rank == 1: c["star"] = true
			deck.append(c)
	if deck_id == "moon":                # four more Aces: one more of each court
		for suit in 4:
			deck.append(_card(1, suit))


# The Changeling Deck: as each new dealer sits down, four of your cards (not wild ones) turn to another rank, for good.
func _changeling_shift() -> void:
	var pool := deck.filter(func(c): return not bool(c["star"]) and not bool(c.get("name", false)))
	for c in _some(pool, 4):
		var r := int(c["rank"])
		while r == int(c["rank"]):
			r = 1 + _rand(13)
		c["rank"] = r


# How many runs have been won (each unlocks the next deck), and whether a deck is open yet.
func _wins() -> int:
	return int(host.best.get("cards_wins", 0))


# The full version's new cards each open with a challenge, like Balatro's locked jokers (Z, 12 Dec: "some are
# unlocked by doing specific things, like winning with under 15, or bankrupting your first dealer, 5+ card win").
# Done once, kept in best["cards_unlocked"]; a banner says so. Until then a card never shows in the market and its
# Grimoire page says what opens it. [what to do]
const UNLOCKS := {
	"patron/heron": "Win a hand on 14 or less.",
	"patron/gancanagh": "Win a hand holding two Queens.",
	"patron/salamander": "Win a hand holding two 7s.",
	"patron/ghillie": "Win a hand with five or more cards.",
	"patron/bogle": "Bust on exactly 22, three times.",
	"patron/cusith": "Win a hand right after losing three in a row.",
	"patron/clurichaun": "Win five hands in a row.",
	"patron/knocker": "Use 10 charms.",
	"patron/hedgehog": "Open 10 packs.",
	"patron/wyrm": "Have five patrons at the table at once.",
	"spell/hex": "Bankrupt a dealer.",
	"spell/fortune": "Win a hand holding two Aces.",
	"spell/wane": "Bust 10 times.",
	"charm/crystal": "Win 100 gold or more in one hand.",
	"charm/ember": "Beat a dealer without losing a game to her.",
	"charm/seal_moon": "Cast 25 spells.",
	"charm/drops": "Win a run on the Hunt.",
	"wager/seven": "Win a wager.",
	"wager/natural": "Get twenty-one on the deal.",
	"wager/even": "Push five times.",
	"wager/trio": "Win a hand with three or more cards of one court.",
}
var unlock_queue: Array = []    # cards just opened, for the banner: [id, when it began]


func _unlocked(o: String) -> bool:
	if not UNLOCKS.has(o):
		return true
	var got = host.best.get("cards_unlocked", {})
	return got is Dictionary and (got as Dictionary).has(o)


func _unlock(o: String) -> void:
	if _unlocked(o):
		return
	if not host.best.get("cards_unlocked", null) is Dictionary:
		host.best["cards_unlocked"] = {}
	host.best["cards_unlocked"][o] = 1
	unlock_note += 1
	unlock_queue.append([o, -1.0])
	host.sfx("gt_af_rare", 1.0, -3.0)


func _unlock_count(key: String, at: int, o: String) -> void:
	_stat_add(key)
	if int(_stats().get(key, 0)) >= at:
		_unlock(o)


# After each hand is settled: how it went, what you held and what it paid.
func _unlock_hand(how: String, natural: bool, bust: bool, paid: int) -> void:
	if natural:
		_unlock("wager/natural")
	if how == "win":
		var queens := 0
		var sevens := 0
		var aces := 0
		var courts := {}
		for c in mine:
			var r := int(c["rank"])
			queens += 1 if r == 12 else 0
			sevens += 1 if r == 7 else 0
			aces += 1 if r == 1 else 0
			courts[int(c["suit"])] = int(courts.get(int(c["suit"]), 0)) + 1
		if _my_total() <= 14:
			_unlock("patron/heron")
		if queens >= 2:
			_unlock("patron/gancanagh")
		if sevens >= 2:
			_unlock("patron/salamander")
		if aces >= 2:
			_unlock("spell/fortune")
		if mine.size() >= 5:
			_unlock("patron/ghillie")
		for k in courts:
			if int(courts[k]) >= 3:
				_unlock("wager/trio")
		if loss_run >= 3:
			_unlock("patron/cusith")
		win_run += 1
		loss_run = 0
		if win_run >= 5:
			_unlock("patron/clurichaun")
		if paid >= 100:
			_unlock("charm/crystal")
	elif how == "push":
		_unlock_count("pushes", 5, "wager/even")
	else:
		win_run = 0
		loss_run += 1
		lost_here += 1
		if bust:
			_unlock_count("busts", 10, "spell/wane")
			if _my_total() == _limit() + 1:
				_unlock_count("busts_by_one", 3, "patron/bogle")


# The banner for a card just opened, at the top of the table.
func _draw_unlocks(felt: Rect2) -> void:
	if first_hand.active() or unlock_queue.is_empty() or record_all or not dice_wait.is_empty():
		return
	var e: Array = unlock_queue[0]
	if float(e[1]) < 0.0:
		e[1] = clock
	var t := clock - float(e[1])
	if t > 3.6:
		unlock_queue.pop_front()
		return
	var a := clampf(minf(t / 0.3, (3.6 - t) / 0.4), 0.0, 1.0)
	a = a * a * (3.0 - 2.0 * a)
	var o := str(e[0])
	var d: Array = _describe(o)
	var w := maxf(200.0, host.width(str(d[1]).to_upper(), "strong") + 40)
	var results := phase in ["won", "over"]
	if results:
		w = minf(w, 214)
	var r := Rect2((felt.position.x + 113 if results else felt.get_center().x) - w / 2.0, felt.position.y + 22 - 8 * (1.0 - a), w, 38)
	var cv: CanvasItem = host.canvas
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not UiFrames.nine(cv, "small_frame", r, Color(1, 1, 1, a)):
		cv.draw_colored_polygon(host.cut_rect(r, 3), Color(0.08, 0.05, 0.15, 0.96 * a))
	host.txt_c(r.get_center().x, r.position.y + 5, "UNLOCKED  -  NEW IN THE MARKET", "micro", Color(host.TEAL, a))
	host.txt_c(r.get_center().x, r.position.y + 17, str(d[1]).to_upper(), "strong", Color(host.GOLD, a))


func _open_charms() -> Array:
	var out: Array = []
	for id in CHARMS:
		if id == "false_trail": continue
		if _unlocked("charm/" + str(id)):
			out.append(id)
	return out


func _deck_open(id: String) -> bool:
	return DECKS.keys().find(id) <= _wins()


# Your name, at the final table: a wild card for whoever draws it.
func _name_card() -> Dictionary:
	var c := _card(1, 0, false, true)
	c["name"] = true
	return c


func _card(rank: int, suit: int, neg: bool = false, star: bool = false, gilt: bool = false) -> Dictionary:
	_uid += 1
	return {"id": _uid, "rank": rank, "suit": suit, "neg": neg, "star": star, "gilt": gilt, "die": false}


# Rules shared by the two builds. The only persistent additions are a wager
# counter and the Mimic's meal. The slot count already lives in the save.
func _patron_text(text: String) -> String:
	return Words.t(text)


func _mimics(p: String) -> bool:
	return mimic_meal != "" and p == mimic_meal and has("mimic")


func _owns_patron(p: String) -> bool:
	return patrons.has(p) or (mimic_meal != "" and p == mimic_meal)


func _royal_pair() -> bool:
	if mine.size() != 2 or not split_done.is_empty() or not split_wait.is_empty() or not has("matchmaker"):
		return false
	for c in mine:
		if c.neg or c.star or c.has("pick") or c.has("opts") or c.die:
			return false
	return (mine[0].rank == 12 and mine[1].rank == 13) or (mine[0].rank == 13 and mine[1].rank == 12)


func _rat_damage() -> int:
	var low := _next_low_bet() if phase == "shop" else int(_bets()[0])
	return maxi(1, low) * (1 + mini(2, floori(rat_wins / 3.0))) * maxi(1, _n("ratking"))


# Wagers can resolve before insurance or after the last split. Settle their
# purse effect once at the end of the deal, within the same boss guard.
func _rat_collect() -> void:
	var drain := mini(rat_due, dealer_stack)
	rat_due = 0
	if _final_table():
		if queen_guard_left >= 0:
			drain = mini(drain, queen_guard_left)
		elif first_guard or hunt_guard_used:
			drain = mini(drain, maxi(0, dealer_stack - ceili(queen_full * 0.5)))
	if drain <= 0:
		return
	dealer_stack -= drain
	message += "  " + _patron_text("Rat King -%d gold") % drain
	_chimes(["ratking"], 0.1)
	seat_pop["ratking"] = clock
	_word(_mountain_at() + Vector2(0, -14), "-%d" % drain, host.GOLD)
	_sparks(_mountain_at(), 12, host.GOLD)


# Track the actual draw across Trim, Switch and split settlement. A borrowed
# card or a broken crystal has no matching permanent card to gild.
func _smith_gild() -> void:
	if not doubled or double_draw < 0 or not has("goldsmith"):
		return
	var original = _twin({"id": double_draw})
	if original == null or not Effects.can_gild(original):
		return
	_set_finish(original, "gilt")
	var strike := {"wait": 0.28, "do": "chime", "patron": "goldsmith", "fx": "gilt", "card": double_draw}
	for i in mine.size():
		if int(mine[i].id) == double_draw:
			mine[i].gilt = true
			strike["at"] = _mine_center(i)
			break
	_tally_add(strike)


func _charm_cost() -> int:
	return 4 if _mimics("fetch") else 2


func _pot_owner() -> String:
	return "mimic" if mimic_meal == "leprechaun" else "leprechaun"


func _can_match() -> bool:
	var q := false
	var k := false
	for c in deck:
		if not c.neg and not c.star and not c.get("die", false) and not c.has("opts"):
			q = q or c.rank == 12
			k = k or c.rank == 13
	return q and k


func _mimic_action(id: String) -> bool:
	if id == "mimic_feed":
		mimic_preview = Feast.neighbor(self) if Feast.ready(self) else ""
		market.page = 0
		return true
	if id == "mimic_confirm":
		if not Feast.feed(self):
			host.sfx("deny")
		mimic_preview = ""
		market.page = 0
		return true
	if id != "market_page":
		mimic_preview = ""
	return false


func has(p: String) -> bool:
	return _n(p) > 0


# How many of a patron are working for you: your own, and every Echo Bell copying it (the patron to a bell's right;
# a bell beside a bell copies whatever that one copies). Effects that add up count each one.
func _n(p: String) -> int:
	if _mimics(p):
		return _seats_for(p).size() + 1
	if not patrons.has(p):
		return 0
	if hag_took == "" and not patrons.has("echo"):
		return patrons.count(p)
	return _seats_for(p).size()


# The patrons an Echo Bell can copy: those whose effect adds up with more of them (Zachary, 10 Dec: "the echo like in
# Balatro should say if it's compatible or not"). The rest are a yes-or-no, so a second one does nothing.
const ECHO_OK := ["magpie", "moth", "hare", "bee", "harper", "squirrel", "spider", "mouse", "dragonfly", "thorn", "wisp", "pixie", "redcap",
	"hobgoblin", "bowerbird", "horn", "fetch", "gancanagh", "salamander", "heron", "cusith", "knocker", "hedgehog", "clurichaun", "cat", "ghillie"]


# What the Echo Bell at seat i copies ("" if nothing: it's the last seat, or only bells to its right).
func _echo_target(i: int) -> String:
	var j := i + 1
	while j < patrons.size() and patrons[j] == "echo":
		j += 1
	return str(patrons[j]) if j < patrons.size() else ""


# The Spinner can freeze a patron. Only the Hag's trick turns its power against you.
func _hag_uses(id: String) -> bool:
	return hag_took == id and _trick("coin_hag")


# One shared list drives both the effect count and the payout animation.
func _seats_for(p: String) -> Array:
	var out: Array = []
	var held_at := _held_seat()
	for i in patrons.size():
		if i == held_at:
			continue
		if patrons[i] == p or (patrons[i] == "mimic" and p == mimic_meal and p != "") or (patrons[i] == "echo" and ECHO_OK.has(p) and _echo_target(i) == p):
			out.append(i)
	return out


func _held_seat() -> int:
	if hag_took == "":
		return -1
	if hag_seat >= 0 and hag_seat < patrons.size() and patrons[hag_seat] == hag_took:
		return hag_seat
	return patrons.find(hag_took)


func _hold_patron() -> void:
	hag_seat = _rand(patrons.size())
	hag_took = str(patrons[hag_seat])


func _remove_patron_at(i: int) -> void:
	if patrons[i] == "mimic":
		if mimic_meal == "leprechaun" and not patrons.has("leprechaun"):
			lep_pot = 0
		mimic_meal = ""
	if patrons[i] == "ratking" and patrons.count("ratking") == 1:
		rat_wins = 0
	mimic_preview = ""
	var held_at := _held_seat()
	if i == held_at:
		hag_took = ""
		hag_seat = -1
	elif held_at >= 0:
		hag_seat = held_at - int(i < held_at)
	patrons.remove_at(i)


func _rand(n: int) -> int:
	return rng.randi_range(0, n - 1)


func _some(from: Array, n: int) -> Array:
	var pool: Array = from.duplicate()
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var i := _rand(pool.size())
		out.append(pool[i])
		pool.remove_at(i)
	return out


func _texture(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


# ---------------------------------------------------------------- counting
func _limit(h: Array = []) -> int:
	return 21 + _n("moth") + (2 if has("kelpie") else 0)


func _high_dealer_limit() -> bool:
	return _trick("moth_queen") or (dealer == "queen" and queen_phase >= 2)


func _dealer_limit(visible_only: bool = false) -> int:
	var flames := 0
	for i in theirs.size():
		if visible_only and (_face_down(i) or (i == 1 and clock - flip_at < TURN_OVER * 0.5)):
			continue
		if _hk(theirs[i]) == "flame":
			flames += 1
	return (22 if _high_dealer_limit() else 21) + (1 if _hag_uses("moth") else 0) + flames + rivals.lights(dealer)


func _show_limits() -> bool:
	return dealer == "lamplighter" or _limit() != 21 or _dealer_limit(true) != 21 or _free_pressure()


func _limit_label(limit_value: int) -> String:
	return Words.t("Limit %d") % limit_value


func _score_width(value: String, cap: int, face: String) -> float:
	var width: float = host.width(value, face)
	if _show_limits():
		width = maxf(width, host.width(_limit_label(cap), "label" if host.touch else "micro"))
	return width + 8


# Resolve the explanation from the same visible cap as the tag.
# In particular, a face-down Flame must never enter a tooltip early.
func _limit_note(cap: int, house_row: bool) -> String:
	var parts := PackedStringArray(["21"])
	if house_row:
		var queen := _high_dealer_limit()
		var stolen := _hag_uses("moth")
		if queen:
			parts.append("1 (%s)" % (Words.t("The Moth Queen") if _trick("moth_queen") else Words.t("Queen")))
		if stolen:
			parts.append("1 (%s)" % Words.t("Moth"))
		var lamps := rivals.lights(dealer)
		if lamps > 0:
			parts.append("%d (%s)" % [lamps, Words.t("Lamps")])
		var flames := cap - 21 - int(queen) - int(stolen) - lamps
		if flames > 0:
			parts.append("%d (%s)" % [flames, Words.t("FLAME")])
	else:
		if has("kelpie"):
			parts.append("2 (%s)" % Words.t("Kelpie"))
		if _n("moth") > 0:
			parts.append("%d (%s)" % [_n("moth"), Words.t("Moth")])
	return _limit_label(cap) + " = " + " + ".join(parts)


func _score(at: Vector2, value: String, cap: int, tint: Color, face: String, house_row := false) -> void:
	if not _show_limits():
		_tag(at, value, tint, face)
		return
	var w := _score_width(value, cap, face)
	var r := Rect2(at.x, at.y + 7 - (18 if host.touch else 15), w, 36 if host.touch else 30)
	host.canvas.draw_colored_polygon(host.cut_rect(r, 3), Color(0.04, 0.03, 0.09, 0.9))
	host.txt_c(r.get_center().x, r.position.y, value, face, tint)
	host.txt_c(r.get_center().x, r.position.y + (18 if host.touch else 15), _limit_label(cap),
		"label" if host.touch else "micro", host.TEAL if cap > 21 else host.MUTED)
	if cap > 21 and phase in ["turn", "result", "insure"]:
		host.hits.append(["limit/dealer" if house_row else "limit/player", r, false])
		if r.has_point(host.pointer()):
			tip = _limit_note(cap, house_row)


# Does the dealer take another card on t? Normally she draws to 17. Against the Kelpie she plays freely: she can
# see your hand, and draws until she has it beaten.
func _dealer_hits(t: int) -> bool:
	if hushed and theirs.size() > hush_at:
		return false                     # (Zachary, 10 Dec: Hush was too strong; she gets one more card if she wants it)
	# Late Free Play dealers match the strongest live hand. Stall still
	# returns them to the ordinary shortened draw rule unless Kelpie applies.
	if has("kelpie") or (_free_pressure() and not stalled):
		var target: int = mini(_to_beat(), _dealer_limit())
		return t < target or (t == target and has("cat") and t < _dealer_limit())
	return t < (18 if dealer == "queen" and queen_phase >= 1 else 17) - (1 if stalled else 0)


func _roll(c: Dictionary) -> void:
	if bool(c.get("die", false)):
		c["d1"] = rng.randi_range(1, 6)
		c["d2"] = rng.randi_range(1, 6)


func _value(c: Dictionary) -> int:
	var r: int = int(c["rank"])
	var v: int = 1 if r == 1 else mini(r, 10)
	if bool(c["neg"]):
		return -v * (2 if has("banshee") else 1)
	return v


func total(hand: Array, lim: int = 21) -> int:
	# a mirror card counts as a copy of the card before it, or 2; a frost card counts nothing if it would bust her.
	# Each takes whichever reading gives the best hand that isn't over (or, if every reading is over, the lowest).
	for i in hand.size():
		var kind := _hk(hand[i])
		if kind != "mirror" and kind != "frost":
			continue
		var a: Dictionary = hand[i].duplicate()
		var b: Dictionary = hand[i].duplicate()
		a.erase("hk")
		b.erase("hk")
		if kind == "mirror":
			a["rank"] = 2
			a["neg"] = false
			if i > 0:
				var prev: Dictionary = hand[i - 1]
				for f in ["rank", "neg", "star", "die", "pick", "opts"]:
					b.erase(f)
					if prev.has(f):
						b[f] = prev[f]
				if _hk(prev) != "":
					b["hk"] = prev["hk"]     # (a mirror of a mirror, or of frost, reads the same way)
			else:
				b = a
		else:
			b["rank"] = 0
		var ha := hand.duplicate()
		var hb := hand.duplicate()
		ha[i] = a
		hb[i] = b
		var ta := total(ha, lim)
		var tb := total(hb, lim)
		if ta <= lim and tb <= lim:
			return maxi(ta, tb)
		if ta <= lim:
			return ta
		if tb <= lim:
			return tb
		return mini(ta, tb)
	var sum := 0
	var aces := 0
	var stars := 0
	var dice: Array = []
	var flex: Array = []
	for c in hand:
		if bool(c["star"]):
			stars += 1
			continue
		if bool(c.get("die", false)):
			dice.append(c)
			continue
		if c.has("opts"):
			flex.append(c)
			continue
		sum += _value(c)
		if int(c["rank"]) == 1 and not bool(c["neg"]):
			aces += 1
	for c in dice:                  # a die card counts what you picked from its two dice (nothing until you have)
		sum += (-1 if bool(c["neg"]) else 1) * int(c.get("pick", 0))
	for c in flex:                  # Even Steven and Odd Todd count the number you picked (nothing until you have)
		sum += (-1 if bool(c["neg"]) else 1) * int(c.get("pick", 0))
	# Each wild spans 1..11. Each positive ace can promote by ten, including
	# several aces when shadow cards have lowered the hand.
	sum += stars
	var room := maxi(0, lim - sum)
	sum += 10 * mini(aces, room / 10)
	sum += mini(10 * stars, maxi(0, lim - sum))
	return sum


# The best total you're standing on (after a split: the better of the two hands that isn't over).
func _to_beat() -> int:
	var best := 0
	var hands: Array = [mine]
	for h in split_done:
		hands.append(h["cards"])
	for h in hands:
		var t := total(h, _limit(h))
		if t <= _limit(h):
			best = maxi(best, t)
	return best


func _my_total() -> int:
	return 21 if royal_open else total(mine, _limit())


# ---------------------------------------------------------------- rounds and games
func _uses(id: String) -> int:
	if str(seals.get(id, "")) == "glass":
		return 99
	return 1 + (1 if str(seals.get(id, "")) == "red" else 0) + _n("spider")


func _choose_dealer(number: int) -> String:
	if _hunt_table() and number >= HUNT_LEN:
		return str(FINAL_BOSSES[final_boss][1])
	if number > RUN_LEN and not house_broken and not _hunt():
		return "queen"
	if _hunt_table() and HUNT_BOSSES.has(number):
		var mids: Array = MID_BOSSES.filter(func(m): return not dealers_met.has(m))
		if mids.is_empty():
			mids = MID_BOSSES.duplicate()
		return str(mids[_rand(mids.size())])
	var tier: int = clampi((number - 2) / 3, 0, 2)
	if _hunt_table():
		tier = 0 if number <= 3 else (1 if number <= 6 else 2)
	var left: Array = []
	for id in (DEALER_TIERS[tier] if not house_broken else _regulars()):
		if not dealers_met.has(id):
			left.append(id)
	if left.is_empty():
		for id in _regulars():
			if not dealers_met.has(id):
				left.append(id)
	if left.is_empty():
		dealers_met.clear()
		left = _regulars()
	return str(left[_rand(left.size())])


# Reserve one seat ahead. next_dealer is already part of both checkpoint formats.
func _reserve_next() -> void:
	if not house_broken and round_no >= (HUNT_LEN if _hunt() else RUN_LEN+1):
		next_dealer = ""
	else:
		next_dealer = _choose_dealer(round_no + 1)


func _deal_tricks(who: String, table: int, mid: bool) -> Array:
	var crown := table >= RUN_LEN or house_broken
	var count := 1 if table >= 6 else 0
	if crown:
		count = 2 + (fp_depth / 2 if house_broken else 0)
	if mid:
		count = 1
	if count == 0:
		return []
	var pool: Array = []
	for id in TRICK_SHORT:
		if house_broken and id == "piper":
			continue  # Free Play prices the Piper only as the visible dealer.
		if id != who and not (id == "winter_king" and not crown):
			pool.append(id)
	return _free_tricks(pool, count) if _free_pressure() else _some(pool, count)


func _reserve_market_tricks() -> void:
	market_tricks = []
	var table := round_no + 1
	if house_broken or table > RUN_LEN or (_hunt_table() and table >= HUNT_LEN):
		return
	market_tricks = _deal_tricks(next_dealer, table, _hunt_table() and HUNT_BOSSES.has(table))


func _begin_round() -> void:
	gold_round = false
	lost_here = 0
	if house_broken:
		fp_unit = _next_free_unit()
		fp_entry = 0
		fp_depth += 1
	if has("fetch") and not held.is_empty() and str(held[-1].id) != "false_trail":
		var last := str(held[held.size() - 1]["id"])
		for k in _n("fetch"):
			held.append({"id": last, "dark": true})   # the Fetch: a shadow double
		_chimes(["fetch"], 1.0)
	borrowed.clear()
	outlast_said = false
	shed_due = false
	crowned = false
	queen_games = 0
	crown_losses = 0
	queen_phase = 0
	boss = ""
	game_no = 1                          # (before her purse is counted: the Huntress doubles every third game's bets)
	if _hunt_table():
		if round_no >= HUNT_LEN:
			boss = "final"
		elif HUNT_BOSSES.has(round_no):
			boss = "mid"
	if round_no == 1:
		dealer = "sorrel"
	elif boss == "final":
		dealer = str(FINAL_BOSSES[final_boss][1])          # her own dealer entry (the erlking boss keeps its key for saves)
		dealers_met.append(dealer)
		borrowed = Array(FINAL_BOSSES[final_boss][3]).duplicate()
		crowned = true
	elif rounds_done >= RUN_LEN and not house_broken and not _hunt():
		dealer = "queen"                 # the final table
		_af_encounter(10)
	else:
		dealer = next_dealer if next_dealer != "" else _choose_dealer(round_no)
		dealers_met.append(dealer)
		# later dealers borrow tricks: one from dealer 6, two for the tenth (Crowned) and in free play
		crowned = round_no >= RUN_LEN or house_broken
		borrowed = market_tricks if not market_tricks.is_empty() else _deal_tricks(dealer, round_no, boss == "mid")
	market_tricks = []
	if not scenes.has(_skin(dealer)):
		scenes[_skin(dealer)] = _texture("res://art/arcade/gloaming_%s.png" % _skin(dealer))
	dealer_stack = (QUEEN_PURSE if dealer == "queen" else (12 if crowned else 9)) * _bets()[0]
	if _hunt_table():
		dealer_stack = int(FINAL_PURSE.get(final_boss, HUNT_PURSE[boss]) if boss == "final" else HUNT_PURSE[boss]) * int(_bets()[0])
		if boss != "final":              # each table's purse 30% deeper than the last, compounding (Z, 12 Dec: "a little easy")
			dealer_stack = ceili(dealer_stack * pow(HUNT_GROWTH, maxi(0, round_no - 1)))
		else:                            # the final boss grows too, so she's still the biggest table (Z, 12 Dec)
			dealer_stack = ceili(dealer_stack * pow(HUNT_GROWTH, 3))
	queen_bonus = _queen_bonus_for(gold, dealer_stack) if dealer == "queen" and not house_broken else 0
	dealer_stack += queen_bonus
	if deck_id == "hunt":
		dealer_stack = int(dealer_stack * 1.5)
	dealer_stack = _oath_purse(dealer_stack)
	if _mimics("horn"):
		dealer_stack *= 2
	for k in _seats_for("horn"):
		if patrons[k] == "mimic":
			continue
		dealer_stack = int(dealer_stack * 1.5)  # the Hunt Horn's price: every dealer's purse half again
	if house_broken:
		dealer_stack = _free_purse(fp_depth, int(_bets()[0]), queen_full)
	queen_full = dealer_stack
	first_guard = _final_table()
	bar_ghost = dealer_stack
	stack_seen = dealer_stack
	if boss != "":
		_af_encounter(maxi(0, AF_CAST.find(_skin(dealer))), 0.3)   # the Hunt's bosses get a title card too
	shift_done = true
	queen_gone = false
	dealer_left = false
	enter_at = -10.0
	if dealer == "queen":
		enter_at = clock + 0.3           # she arrives on a gust of petals and gold light
		enter_len = 2.0
		flash = 0.5
		flash_col = Color("#fff2c4")
		for k in 60:
			_petal(Vector2(felt_at.position.x + rng.randf_range(0, felt_at.size.x), felt_at.position.y - rng.randf_range(0, 40)), true)
		sounds_due.append([0.3, "gt_sparkle", 0.8, -4.0])
		sounds_due.append([0.9, "gt_sparkle", 1.2, -6.0])
	game_no = 1
	owl_used = false
	crow_used = false
	charges.clear()
	for id in spells:
		charges[id] = _uses(id)
	tied = ""
	frost_card = {}
	if _trick("spider") and not spells.is_empty():
		tied = str(spells[_rand(spells.size())])
		_sheet_play("weaving")
	if has("pixie"):
		gold += 3 * _n("pixie")
		_chimes(["pixie"], 1.2)
	if not preview_boot:
		_reserve_next()
	var welcome: bool = not _seen("dealer/" + dealer) and TALK.get(dealer, {}).has("welcome")
	_saw("dealer/" + dealer)
	for id in spells:
		_saw("spell/" + str(id))
	for id in patrons:
		_saw("patron/" + str(id))
	host.sfx("gt_arrive", 1.0, -2.0)    # a new dealer sits down: a rush, a harp, a gong (10 Dec)
	if deck_id == "changeling" and round_no > 1:
		_changeling_shift()
	_rentals_leave()
	_shadow_toll()
	_shuffle_shoe()                      # she shuffles and cuts a fresh shoe
	_to_bet()
	if deck_id == "changeling" and round_no > 1:
		message = Words.t("The Changeling deck stirs: four of your cards have changed rank.")
	if rent_note != "":
		message = rent_note
		rent_note = ""
	if not first_hand.arrive(self):
		_talk("welcome" if welcome else "sit")


func _name() -> String:
	if boss == "final":
		return str(FINAL_BOSSES[final_boss][0])
	if dealer == "queen":
		return "Queen Aurelith, the %s Queen" % ("Shadow" if _look_id() == "shadow_queen" else "Gilded")
	return str(DEALERS[dealer][0]) + (", Crowned" if crowned else "")


# The dealers a run is made of (not Sorrel, who always deals first, nor the Queen, who deals last).
func _regulars() -> Array:
	var out: Array = []
	for id in DEALERS:
		if not id in ["sorrel", "queen", "cailleach", "morrigan", "erl_queen", "moth_empress"] and not MID_BOSSES.has(id):
			out.append(id)
	return out


func _shadow() -> bool:
	return dealer == "queen" and queen_phase >= SHADOW_AT


# Whose face, voice and manner are at the table: the Queen turns into the Shadow Queen, and a new dealer wears
# her stand-in's face until her own art arrives.
func _art_id() -> String:
	return "shadow_queen" if _shadow() else _skin(dealer)


func _skin(id: String) -> String:
	return str(STAND_IN.get(id, id))


# What's drawn: the Shadow Queen only once the gold mask has finished breaking.
func _look_id() -> String:
	if _shadow() and clock - shift_at < SHIFT_SWAP:
		return "queen"
	return _art_id()


# Does this dealer play this trick (their own, or one they've borrowed)?
func _trick(id: String) -> bool:
	return dealer == id or borrowed.has(id)


# The Huntress: every third game is the Hunt, and the bets are doubled.
func _hunt_game() -> bool:
	return not house_broken and _trick("huntress") and game_no % 3 == 0


# High and Pursuit risk the same amount. Only the third button trades profit for purse damage.
func _bet_names() -> Array:
	return ["Low", "High", "Pursuit"] if _hunt_table() else ["Low", "Bet", "High"]


# Base figures, before hand bonuses and penalties. Show these separately
# from the table message so the horn, gate and extra drain remain readable.
func _pursuit_terms() -> Array:
	var bets := _bets()
	var low := int(bets[0])
	var cost := int(bets[2])
	return [Words.t("Pursuit · Base"), Words.t("Win %d, she loses %d") % [2 * low, 5 * low],
		Words.t("Lose %d, she gains %d") % [cost, cost]]


func _draw_pursuit(felt: Rect2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var parts := _pursuit_terms()
	var face := "micro"
	var widths := PackedFloat32Array()
	var w := 0.0
	for f in (["read", "body", "label", "micro"] if host.touch else ["body", "label", "micro"]):
		face = f
		widths.clear()
		w = 0
		for label in parts:
			var part_w := ceilf(host.width(label, f)) + 18
			widths.append(part_w)
			w += part_w
		if w <= felt.size.x - 24:
			break
	var r := Rect2(roundf(felt.get_center().x - w * 0.5), felt.position.y + 208, w, 23)
	var cv: CanvasItem = host.canvas
	cv.draw_colored_polygon(host.cut_rect(r.grow(1), 4), Color(host.COPPER_LIT, alpha * 0.8))
	cv.draw_colored_polygon(host.cut_rect(r, 4), Color("#171126", alpha * 0.97))
	var x := r.position.x
	var colors := [host.GOLD, host.TEAL, Color("#ffb49d")]
	var dy := 2 if face == "read" else (3 if face == "body" else 5)
	for i in 3:
		if i:
			cv.draw_rect(Rect2(x, r.position.y + 4, 1, 15), Color(host.COPPER_LIT, alpha * 0.65))
		host.txt_c(x + floorf(widths[i] / 2), r.position.y + dy, parts[i], face, Color(colors[i], alpha))
		x += widths[i]


# The first stake comes from the boss. Subsequent base stakes rise by
# 8x, 14x, 20x... up to 50x. Give the player a shot at the next
# table. Freeze that ceiling before shopping so spending never lowers it.
func _next_free_unit() -> int:
	var unit := clampi(ceili(queen_full * 1.25 / FREE_OPENING_UNITS), 32, FREE_UNIT_LIMIT)
	if fp_unit > 0:
		var growth := mini(FREE_GROWTH, 2 + 6 * fp_depth)
		unit = mini(FREE_UNIT_LIMIT, fp_unit * growth)
		# Give the eighth clear some breathing room. Past it the full curve
		# resumes so even the largest multipliers cannot coast indefinitely.
		if fp_depth < 8:
			unit = mini(unit, maxi(10000000000, ceili(fp_unit * 2.5)))
	if fp_entry > 0:
		unit = mini(unit, maxi(1, fp_entry / (2 if next_dealer == "piper" else 1)))
	return unit


# Only change denomination BETWEEN dealers. Even in extreme runs this
# keeps multipliers away from 64-bit overflow without flattening the bets.
# Round fractional chips up, preserving at least the value of the player's gold.
func _bundle(value: int) -> int:
	return value / GOLD_BUNDLE + int(value % GOLD_BUNDLE > 0)


func _bundle_free_gold() -> void:
	if not house_broken or fp_depth < 8 or fp_unit < FREE_UNIT_LIMIT / FREE_GROWTH:
		return
	gold_power += 6
	gold = _bundle(gold)
	lep_pot = _bundle(lep_pot)
	peak_gold = _bundle(peak_gold)
	best_win = _bundle(best_win)
	for id in mvp_gold:
		mvp_gold[id] = _bundle(int(mvp_gold[id]))
	fp_unit = _bundle(fp_unit)
	queen_full = _bundle(queen_full)
	gold_shown = float(gold)
	gold_hold = gold
	tick_last = gold


func _gold_suffix(power: int) -> String:
	if power == 6:
		return "M"
	if power == 12:
		return "T"
	return "" if power == 0 else "e%d" % power


func _free_low(unit: int, piper: bool) -> int:
	return maxi(1, unit) * (2 if piper else 1)


func _free_purse(depth: int, low: int, last: int) -> int:
	# Avoid compounding both the number of bets required and the price of a bet.
	var target := low * maxi(12, FREE_OPENING_UNITS - 5 * (depth - 1))
	if deck_id == "hunt":
		target = ceili(target * 1.5)
	if _oath(2):
		target = ceili(target * 1.25)
	if _mimics("horn"):
		target *= 2
	for i in _seats_for("horn"):
		if patrons[i] == "mimic":
			continue
		target = ceili(target * 1.5)
	return mini(FREE_PURSE_LIMIT, maxi(target, last + ceili(last * 0.25)))


func _free_pressure() -> bool:
	return house_broken and fp_depth >= 2


# Replace one more random trick with a signature trick each table. The
# caller already removed the dealer's own power and any unquoted Piper.
func _free_tricks(pool: Array, n: int) -> Array:
	var picks := _some(pool, pool.size())
	var count := mini(FREE_TRICKS.size(), mini(n, fp_depth - 1))
	for i in range(count - 1, -1, -1):
		var key: String = FREE_TRICKS[i]
		if picks.has(key):
			picks.erase(key)
			picks.push_front(key)
	return picks.slice(0, n)


func _next_free_purse() -> int:
	return _free_purse(fp_depth + 1, _next_low_bet(), queen_full)


# Extra damage on a net win starts on deal ten. A purse-relative floor
# also helps very deep or legacy runs where the stake hit its safety ceiling.
func _free_drain() -> int:
	if not house_broken or game_no < HUNT_PACE_GAME:
		return 0
	var step := maxi(int(_bets()[0]), ceili(queen_full / 64.0))
	return mini(dealer_stack, step * (game_no - HUNT_PACE_GAME + 1))


func _bets() -> Array:
	if house_broken and fp_depth > 0:
		var low := _free_low(fp_unit, _trick("piper"))
		return [low, low * 2, low * 4]
	var u: int = round_no * (2 if _trick("piper") else 1)
	if dealer == "queen" or boss == "final":
		u = (round_no + queen_games) * (2 if _trick("piper") else 1)   # the stakes rise every game at the final table
	if _hunt_table():                    # the Hunt's stakes climb a little faster: 10% more per table, compounding (Z, 12 Dec)
		u = ceili(u * pow(HUNT_BET_GROWTH, maxi(0, round_no - 1)))
	if _hunt_game():
		u *= 2
	if _hunt_table():
		return [u, u * 3, u * 3]
	return [u, u * 2, u * 3]


var over_at := 0.0              # when the run's result screen came up
var mvp_gold := {}              # patron id -> gold their multipliers and adds brought in this run (the results' MVP)
var tally_prev_sum := -1
var over_why := ""              # how the run ended, when it wasn't simply running out of gold


func _to_bet() -> void:
	rivals.reset()
	royal_open = false
	double_draw = -1
	rat_due = 0
	open_hand = false
	spun = ""  # Habetrot can only hold a spell for the deal on which she took it.
	pursuit_unit = 0
	mine.clear()
	theirs.clear()
	queue.clear()
	glam_extra.clear()
	split_wait = []
	split_done = []
	hag_took = ""
	hag_seat = -1
	message = ""
	phase = "bet"
	if deck.is_empty():
		phase = "over"
		over_at = clock
		over_why = Words.t("You have no cards left.")
		new_best = host.record(rounds_done)
		host.sfx("gt_over")
		return
	# free play: if you can't cover her lowest bet, you're out (Zachary, 10 Dec: "if you can't cover the bet then
	# it's another game over")
	var minimum := int(_bets()[0]) if house_broken or _hunt() else 1
	if gold < minimum:
		_lep_cash_in()
	if gold < minimum:
		phase = "over"
		over_at = clock
		over_why = Words.t("You couldn't cover her lowest bet (%d).") % minimum
		new_best = host.record(rounds_done)
		host.sfx("gt_over")
	if phase == "bet":
		_warn_riders()
		hand_save = _snapshot("bet")     # the checkpoint a continued run comes back to


# Out of gold with the Leprechaun still seated (even one the Hag is holding): he sells himself for his pot before the
# run can end (Zachary, 12 Dec: "i still had pot of gold so maybe that should auto sell if you cant cover").
func _lep_cash_in() -> void:
	var owner := _pot_owner()
	var k := patrons.find(owner)
	if k < 0:
		return
	var pot := _sell_price(owner)
	_end_rental("patron", owner)
	_undark("patron/" + owner)
	_remove_patron_at(k)
	lep_pot = 0
	gold += pot
	message = ("%s  " % message if message != "" else "") + Words.t("The Leprechaun cashes in his pot: +%d gold.") % pot
	_sparks(_mountain_at(), 18, host.GOLD)
	host.sfx("gt_sell", 1.0, -2.0)


func _bet(i: int) -> void:
	if phase != "bet" or i < 0 or i > 2:
		return
	var fee := _selected_wager_fee()
	var available := gold - fee
	var bets := _bets()
	var b := int(bets[i])
	if available <= 0 or ((i > 0 or house_broken or _hunt()) and available < b):
		return
	pursuit_unit = int(bets[0]) if i == 2 and _hunt_table() else 0
	wager_paid = fee
	wager_won_hand = 0
	gold -= fee
	actions = 3 - (1 if fee > 0 and _trick("winter_king") else 0)
	stake = mini(b, available)
	if af_kind == "encounter":
		boss_hide_at = clock
	# Matched stakes use the same stack of chips and consume the same cosmetic RNG.
	var chips := 6 if _hunt_table() and i > 0 else 2 + 2 * i
	_coins(_mountain_at() + Vector2(0, -10), _hand_at() + Vector2(-64, 2), chips, stake)
	for k in chips:
		sounds_due.append([0.05 * k, "gt_chip", 0.9 + 0.05 * k + rng.randf_range(-0.03, 0.03), -5.0 - (0.0 if k == 0 else 3.0)])
	_deal()


func _deal() -> void:
	rivals.reset()
	royal_open = false
	double_draw = -1
	rat_due = 0
	if pile.size() < _cut_at() or house.size() < _cut_at():
		_shuffle_shoe()
		message = Words.t("The cut card: she reshuffles.")
	else:
		host.sfx("gt_card", 0.9, -8.0)
	hidden = true
	born.clear()
	flip_at = -10.0
	hand_fx = ""
	stamp = ""
	house_bust_at = -10.0
	insured = 0
	doubled = false
	split_wait = []
	split_done = []
	warded = false
	nudged = false
	hushed = false
	hexed = false
	stalled = false
	fortuned = false
	armed = -1
	peeked = false
	tithed = false
	glimpsed = false
	foresight = []
	foresight_id = -1
	puck_used = false
	washed = false
	morr_used = false
	owl_snatched = false
	won_last = false
	last_how = ""
	guard_blocked = false
	hunt_guard_used = false
	dealer_bust = false
	glam_extra.clear()
	dice_wait.clear()
	pick_later.clear()
	message = ""
	hag_took = ""
	hag_seat = -1
	shades_open = false
	spun = ""
	spun_used = false
	if _trick("coin_hag") and not patrons.is_empty():
		_hold_patron()
		_sheet_play("coin_flip")
		message = Words.t("The Hag takes your %s for this game.") % Words.t(PATRONS[hag_took][0])
	if _trick("spinner"):
		# Habetrot spins away a patron and a spell for this game only (Z, 12 Dec): what she doesn't use, she loses
		var took: Array = []
		if hag_took == "" and not patrons.is_empty():
			_hold_patron()
			took.append(Words.t(PATRONS[hag_took][0]))
		var live: Array = spells.filter(func(id): return id != tied and int(charges.get(id, 0)) > 0)
		if not live.is_empty():
			spun = str(live[_rand(live.size())])
			took.append(Words.t(SPELLS[spun][0]) + ("" if SPIN_CASTS.has(spun) else Words.t(" (frozen)")))
		if not took.is_empty():
			_sheet_play("weaving")
			message = Words.t("Habetrot spins away your %s for this game.") % Words.t(" and ").join(PackedStringArray(took))
	phase = "deal"
	queue = [[0.25, "p"], [0.25, "d"], [0.25, "p"], [0.25, "d"]]
	if _trick("glamourer"):
		queue.append([0.25, "g"])
	if _trick("changeling"):
		queue.append([0.4, "swap"])
		_sheet_play("shift")
	elif _trick("piper"):
		_sheet_play("playing")              # her tune: every bet doubled
	queue.append([0.2, "check"])


# A fresh shoe: your whole deck shuffled and cut, and her own deck the same (your name goes in both at the final table).
func _shuffle_shoe() -> void:
	pile = deck.duplicate(true)
	house.clear()
	for suit in 4:
		for rank in range(1, 14):
			house.append(_card(rank, suit))
	if dealer == "queen":
		pile.append(_name_card())        # your name, in your deck and hers
		house.append(_name_card())
	house.shuffle()
	_mark_house()
	pile.shuffle()
	house.shuffle()
	shuffle_at = clock
	host.sfx("gt_shuffle", 0.95, -3.0)
	sounds_due.append([0.45, "gt_shuffle", 1.1, -4.0])
	sounds_due.append([0.95, "gt_flip", 0.8, -3.0])      # the cut


# The dealer's house deck: some of her cards are special (HOUSE_DECKS). Her borrowed tricks bring a little of
# their owners' decks with them.
func _house_kinds() -> Dictionary:
	var out: Dictionary = {}
	var own: Dictionary = HOUSE_DECKS.get(final_boss if boss == "final" else dealer, {})
	for k in own:
		out[k] = int(own[k])
	if crowned:
		out["gilt"] = int(out.get("gilt", 0)) + 2
	for b in borrowed:
		if b == "mirror_maid":
			out["mirror"] = int(out.get("mirror", 0)) + 2
		elif b == "brollachan":
			out["shade"] = int(out.get("shade", 0)) + 2
	# Mark cards in the existing shuffled deck. Only drawn Flames raise her limit.
	if _free_pressure():
		out["flame"] = mini(38, int(out.get("flame", 0)) + 7 * (fp_depth - 1))
	return out


func _mark_house() -> void:
	var kinds := _house_kinds()
	var at := 0
	for k in kinds:
		for n in int(kinds[k]):
			while at < house.size() and bool(house[at]["star"]):
				at += 1
			if at >= house.size():
				return
			var c: Dictionary = house[at]
			at += 1
			if k == "gilt":
				c["gilt"] = true
				continue
			c["hk"] = k
			if k == "mirror":
				c["rank"] = 2            # (a mirror card shows a 2: what it counts when there's nothing to copy)


func _hk(c: Dictionary) -> String:
	return str(c.get("hk", ""))


# A change to a card in your deck reaches its copy waiting in the shoe (or takes it out, if it's gone from the deck).
func _pile_sync(id: int) -> void:
	var original = _twin({"id": id})
	for k in range(pile.size()-1, -1, -1):
		if int(pile[k]["id"]) == id:
			if original == null:
				pile.remove_at(k)
			else:
				pile[k] = (original as Dictionary).duplicate(true)


func _draw_mine() -> void:
	if pile.is_empty():
		pile = deck.duplicate(true)
		pile.shuffle()
	if fortuned:
		fortuned = false                 # Fortune: the nearest Ace or face card in the shoe comes up next
		for i in range(pile.size() - 1, -1, -1):
			var r := int(pile[i]["rank"])
			if (r == 1 or r >= 11) and not bool(pile[i]["neg"]):
				pile.append(pile.pop_at(i))
				break
	_take(pile.pop_back())
	host.sfx("gt_card", rng.randf_range(1.0, 1.15), -4.0)


# A card comes into your hand. A die card rolls, and waits for you to pick one die or both.
func _take(c: Dictionary) -> void:
	if _trick("bean_nighe") and not washed and int(c["rank"]) >= 11 and not bool(c["star"]) and not bool(c["neg"]):
		washed = true                    # the Bean Nighe washes your first face card of the game into a shadow
		c["neg"] = true
		message = Words.t("The Bean Nighe washes your %s into a shadow.") % _card_name(c)
		_sparks(_hand_at(), 12, Color("#8fb8e0"), 60.0)
	mine.append(c)
	if gold_round:
		_gild_face(c)
	dip_t = 0.14
	born[int(c["id"])] = clock
	if bool(c.get("die", false)) or c.has("opts"):
		c.erase("pick")
		if phase == "deal":
			pick_later.append(c)         # on the deal: asked once all the cards are out
		else:
			_ask_pick(c)


# Open the pick for a die card (it rolls first) or an Even Steven / Odd Todd.
func _ask_pick(c: Dictionary) -> void:
	dice_wait = [c]
	if bool(c.get("die", false)):
		_roll(c)
		dice_t = 0.0
		dice_sel = [false, false]
		dice_landed = false
	else:
		dice_t = DICE_ROLL               # no tumble, just your pick of the three
		dice_sel = [false, false, false]
		dice_landed = true


func _dice_confirm() -> void:
	if dice_wait.is_empty() or dice_t < DICE_ROLL or not dice_sel.has(true):
		return
	var c: Dictionary = dice_wait[0]
	if c.has("opts"):
		c["pick"] = int(c["opts"][dice_sel.find(true)])
	else:
		c["pick"] = (int(c["d1"]) if bool(dice_sel[0]) else 0) + (int(c["d2"]) if bool(dice_sel[1]) else 0)
	dice_wait.clear()
	host.sfx("click")
	_bust_check()


# The dealer's turn (10 Dec; Zachary: "the dealers cards need more of the tension ... slow it down and make it
# dramtic"). Before each card she draws a rising swell, longer the nearer she is to busting; the card lands with her
# new total called out over her hand, each call a note higher; a heartbeat underneath quickens as her total climbs;
# when she stands, a drumroll before the verdict.
func _tension() -> void:
	var t := total(theirs, _dealer_limit())
	host.sfx("gt_tension", clampf(0.75 + 0.03 * (t - 8), 0.75, 1.25), -4.0)
	dip_t = 0.3                          # she reaches for the shoe


# How long she holds the card before it lands: longer from twelve up, where it could break her.
func _suspense(t: int) -> float:
	return 0.55 + 0.55 * clampf((t - 11) / 5.0, 0.0, 1.0)


func _call_theirs() -> void:
	if theirs.is_empty():
		return
	var dl := _dealer_limit()
	var t := total(theirs, dl)
	var n := theirs.size()
	var mid := felt_at.get_center().x
	var at := Vector2(_theirs_center(n - 1).x, _play_y(true) - 6)
	card_pop[int(theirs[n - 1]["id"])] = clock
	var step: int = clampi(n - 2, 0, PENTA.size() - 1)
	var note: float = minf(2.2, pow(2.0, float(PENTA[step]) / 12.0))
	if t > dl and _shades_dark():
		_word(at, "?", host.IVORY)       # (a shade card hides her count until the hand is over)
		host.sfx("gt_score", note * 0.7, -3.0)
	elif _shades_dark():
		_word(at, "?", host.IVORY)
		host.sfx("gt_score", note * 0.7, -3.0)
	elif t > dl:
		_word(at, Words.t("BUST %d") % t, Color("#7fd6b4"))
		_sparks(at + Vector2(0, 16), 22, Color("#7fd6b4"), 110.0)
		host.sfx("gt_mult", 0.8, -2.0)
	else:
		_word(at, str(t), Color("#e0607a") if t >= 17 else host.IVORY)
		_sparks(at + Vector2(0, 16), 6 + 2 * step, Color("#c9c2e8"), 50.0)
		host.sfx("gt_score", note * 0.7, -3.0)


func _draw_theirs() -> void:
	var c: Dictionary = house.pop_back()
	if hexed:
		hexed = false                    # Hex: this one comes as a shadow (her own deck keeps the card as it was)
		c = c.duplicate()
		c["neg"] = true
		_sparks(_house_at(), 12, Color(str(SPELLS["hex"][2])), 70.0)
	theirs.append(c)
	dip_t = 0.14
	born[int(c["id"])] = clock
	host.sfx("gt_card", rng.randf_range(0.82, 0.95), -4.0)
	if not (hidden and theirs.size() == 2):          # (her hidden card pricks when it's turned up)
		_thorn(c)
		_house_card(c)


# A house card's effect as she draws it (the Horn and the Spindle; the rest work in the count or the payout).
func _house_card(c: Dictionary) -> void:
	match _hk(c):
		"horn":
			if house_broken:
				return
			stake += int(_bets()[0])
			message = Words.t("A horn card: the bet rises to %d.") % stake
			host.sfx("gt_arrive", 1.4, -8.0)
		"spindle":
			var live: Array = spells.filter(func(id): return int(charges.get(id, 0)) > 0 and int(charges.get(id, 0)) < 99)
			if not live.is_empty():
				var id := str(live[_rand(live.size())])
				charges[id] = int(charges[id]) - 1
				message = Words.t("A spindle card: your %s loses a charge.") % Words.t(SPELLS[id][0])
				_sparks(_house_at(), 10, Color(str(HOUSE_KINDS["spindle"][2])), 60.0)


# Her shade cards still dark?
func _shades_dark() -> bool:
	if shades_open or phase in ["result", "farewell", "over"]:
		return false
	for c in theirs:
		if _hk(c) == "shade":
			return true
	return false


# In Free Play Thorns heal the dealer on a paid loss instead of changing
# the chosen stake. The regular rule still applies throughout the campaign.
func _dealer_rule(id: String, free: bool) -> String:
	if free and id == "thorn_queen":
		return Words.t("On a loss, each face card she shows restores one extra Low to her purse.")
	return Words.t(DEALERS[id][1])

func _thorn(c: Dictionary) -> void:
	if not house_broken and _trick("thorn_queen") and int(c["rank"]) >= 11:
		stake += int(_bets()[0])
		message = Words.t("A thorn: the bet rises to %d.") % stake
		_sheet_play("bloom")
		host.sfx("hurt", 1.3, -10.0)


func _face_down(i: int) -> bool:
	if i < theirs.size() and _hk(theirs[i]) == "shade" and not shades_open and not phase in ["result", "farewell", "over"]:
		return true                      # a shade card stays dark until the hand is over
	if i == 0 and hidden and _trick("brollachan") and not (has("firefly") or glimpsed):
		return true                      # the Brollachan: her face-up card is dark too
	if not hidden:
		return false
	if i == 1:
		if _shadow():
			return true                  # the Shadow Queen's hidden card stays dark
		return not (has("firefly") or glimpsed or open_hand)
	return i == 0 and has("wisp")


func _run(action: String) -> void:
	match action:
		"p":
			if _trick("cailleach") and mine.is_empty() and not frost_card.is_empty():
				var fc: Dictionary = frost_card.duplicate(true)   # the Cailleach: your frozen first card, back again
				_uid += 1
				fc["frozen_from"] = int(frost_card.id)
				fc["id"] = _uid
				fc["frozen"] = true
				_take(fc)
				host.sfx("gt_card", 0.7, -4.0)
				_sparks(_hand_at() + Vector2(-17, 0), 10, Color("#a8e0ff"))
			else:
				_draw_mine()
				if _trick("cailleach") and mine.size() == 1 and frost_card.is_empty():
					frost_card = mine[0].duplicate(true)
					mine[0]["frozen"] = true
					message = Words.t("The Cailleach breathes on your first card: it freezes.")
		"d":
			_draw_theirs()
		"g":
			glam_extra = [house.pop_back()]
			born[int(glam_extra[0]["id"])] = clock
			host.sfx("gt_card", 0.9, -4.0)
		"swap":
			pick_later.erase(mine[0])
			mine[0] = house.pop_back()
			born[int(mine[0]["id"])] = clock
			_sparks(_hand_at() + Vector2(-17, 0), 10, Color("#c9c2e8"))
			message = Words.t("The Changeling swaps your first card.")
			host.sfx("gt_flip", 0.8, -2.0)
		"check":
			if not pick_later.is_empty():
				_ask_pick(pick_later.pop_front())            # the deal's picks first, one at a time, then back here
				queue.push_front([0.1, "check"])
				return
			if not glam_extra.is_empty() and total([glam_extra[0], theirs[1]], _dealer_limit()) > total(theirs, _dealer_limit()):
				var keep: Dictionary = glam_extra[0]         # the Glamourer uses whichever face-up card suits her
				glam_extra[0] = theirs[0]
				theirs[0] = keep
			royal_open = _royal_pair()
			var note := _wager_deal()
			if _can_insure():
				held_note = note
				phase = "insure"
				message = Words.t("An ace is showing. Insurance costs %d: it pays double if the hidden card makes twenty-one.") % _insure_cost()
			else:
				_naturals(note)
		"reveal":
			hidden = false
			if not open_hand:
				flip_at = clock
			if theirs.size() > 1:
				_thorn(theirs[1])
				_house_card(theirs[1])
			if not open_hand:
				host.sfx("gt_flip", 1.0, -2.0)
			queue.append([TURN_OVER, "callout"])
		"callout":
			_call_theirs()                   # her total, called out as the card turns face up
			queue.append([0.65, "step"])
		"draw":
			_draw_theirs()
			_call_theirs()
			queue.append([0.6, "step"])
		"step":
			var dl := _dealer_limit()
			var t := total(theirs, dl)
			if _spin_cast(t, dl):
				queue.append([0.7, "step"])
				return
			if t > dl:
				if _trick("puck") and not puck_used:
					puck_used = true
					_break_card(theirs[theirs.size() - 1], _theirs_center(theirs.size() - 1), true)
					theirs.pop_back()
					_draw_theirs()
					message = Words.t("Puck swaps his last card.")
					queue.append([0.6, "step"])
				else:
					queue.append([0.55, "end"])        # (her bust lands on the card: no drumroll)
			elif _dealer_hits(t):
				_tension()
				queue.append([_suspense(t), "draw"])
			elif nudged:
				nudged = false
				# 10 Dec (Zachary: "Nudge is super OP"): the card she's nudged into is a low one, Ace to 6, so it busts
				# her less often (from 17: a third of the time, not two in three) and can even help her
				for k in range(house.size() - 1, -1, -1):
					if int(house[k]["rank"]) <= 6:
						house.append(house.pop_at(k))
						break
				_tension()
				message = Words.t("Nudge: one more card for the house.")
				queue.append([_suspense(t), "draw"])
			elif _trick("morrigan") and not morr_used and _my_total() <= _limit() and t < _to_beat():
				morr_used = true             # the Morrigan: losing, she takes one more card
				_tension()
				message = Words.t("The Morrigan takes one more card.")
				queue.append([_suspense(t), "draw"])
			elif _owl_snatch():
				queue.append([0.9, "draw"])
			else:
				queue.append([0.3, "roll"])
		"roll":
			# a drumroll before the verdict
			host.sfx("gt_roll", 1.0, -3.0)
			queue.append([0.95, "end"])
		"end":
			if _shades_dark():
				shades_open = true       # her shade cards turn up
				flip_at = clock
				host.sfx("gt_flip", 0.8, -2.0)
				_call_theirs()
				queue.append([0.8, "end"])
				return
			_finish()


# Habetrot casts the spell she's spun away, once, when it helps her: Trim, Redraw, Wane or Flip to save a bust, Echo
# to catch up when she'd stand and lose. It costs you its charge.
func _spin_cast(t: int, dl: int) -> bool:
	if spun == "" or spun_used or not SPIN_CASTS.has(spun) or theirs.size() < 2:
		return false
	var last: Dictionary = theirs[theirs.size() - 1]
	var did := false
	if t > dl:
		match spun:
			"trim":
				theirs.pop_back()
				did = true
			"redraw":
				theirs.pop_back()
				_draw_theirs()
				did = true
			"wane":
				if int(last["rank"]) >= 3 and not bool(last["star"]):
					var w: Dictionary = last.duplicate()
					w["rank"] = 8 if int(w["rank"]) >= 11 else int(w["rank"]) - 2
					theirs[theirs.size() - 1] = w
					did = total(theirs, dl) <= dl
					if not did:
						theirs[theirs.size() - 1] = last
			"flip":
				if not bool(last["neg"]):
					var f: Dictionary = last.duplicate()
					f["neg"] = true
					theirs[theirs.size() - 1] = f
					did = true
	elif spun == "echo" and not _dealer_hits(t) and _my_total() <= _limit() and t < _to_beat():
		var e: Dictionary = last.duplicate()
		_uid += 1
		e["id"] = _uid
		if total(theirs + [e], dl) <= dl:
			theirs.append(e)
			born[_uid] = clock
			did = true
	if not did:
		return false
	spun_used = true
	charges[spun] = maxi(0, int(charges.get(spun, 0)) - 1)
	message = Words.t("Habetrot casts your %s on her own hand.") % Words.t(SPELLS[spun][0])
	_sparks(_house_at(), 16, Color(str(SPELLS[spun][2])), 90.0)
	host.sfx("gt_sparkle", 0.9, -4.0)
	return true


# "the 7 of Autumn", for a line of text.
func _card_name(c: Dictionary) -> String:
	return Words.t("%s of %s") % [RANKS[int(c["rank"])], Words.t(COURTS[int(c["suit"])])]


# The Winter Owl (Zachary, 11 Dec): once a game, when the dealer stands on a hand that beats yours and a Winter card is
# in it, the Owl snatches that card and she draws again; then, 1 in 2, the Owl flies off for good.
func _owl_snatch() -> bool:
	if not has("owl") or owl_snatched or str(_outcome()[0]) != "lose" or _my_total() > _limit():
		return false
	for k in range(theirs.size() - 1, 0, -1):            # (never her first card, the one face up from the start)
		var c: Dictionary = theirs[k]
		if int(c["suit"]) == 3 and not bool(c["star"]):
			owl_snatched = true
			theirs.remove_at(k)
			_chimes(["owl"], 0.0)
			_critter("owl", Vector2.ZERO, _house_at() + Vector2(-34 + 34 * k, 0))
			fx[fx.size() - 1]["card"] = 3
			_sparks(_house_at(), 18, Color("#bfe6ff"), 100.0)
			if rng.randf() < 0.5:
				_remove_patron_at(_seats_for("owl")[0])
				message = Words.t("The Owl snatches her %s ... and flies off with it.") % _card_name(c)
				host.sfx("gt_shatter", 1.2, -6.0)
			else:
				message = Words.t("The Owl snatches her %s. She draws again.") % _card_name(c)
			return true
	return false


# How the hand in `mine` comes out against the dealer: [win / lose / push, why, did you bust].
func _outcome() -> Array:
	var dl := _dealer_limit()
	var me := _my_total()
	var them := total(theirs, dl)
	if me == _limit() + 1 and has("bogle"):
		return ["push", "Bust by one: the Bogle calls it a push.", false]
	if me > _limit():
		return ["lose", "Bust at %d." % me, true]
	if me == -21:
		return ["win", MINUS_21, false]              # the easter egg: it wins whatever the dealer holds
	# the Toad (Zachary, 10 Dec: "toad is OP with a lot of negative cards ... auto win is too OP, even auto 21, so
	# 20"): five cards that aren't shadows, without busting, and your hand counts as 20. Then it's played out as usual.
	var toad := ""
	if has("toad") and me < 20 and _light_cards() >= (4 if has("ghillie") else 5):
		me = 20
		toad = ("Four cards: the Ghillie Dhu and the Toad make it 20.  " if has("ghillie") else "Five cards: the Toad makes it 20.  ")
	if _hag_uses("toad") and theirs.size() >= 5 and them <= dl and them < 20:
		them = 20                                    # the Hag has your Toad: her five cards count as 20
	if them > dl:
		return ["win", toad + "%s busts with %d." % [_name(), them], false]
	if me > them:
		return ["win", toad + "%d beats %d." % [me, them], false]
	if me < them:
		return ["lose", toad + "%d loses to %d." % [me, them], false]
	if has("cat") and _cat_tie():
		return ["win", toad + "%d all. The Cat takes ties." % me, false]
	if has("cat"):
		return ["push", toad + "%d all. The Cat yawns: a push." % me, false]
	if _hag_uses("cat"):
		return ["lose", toad + "%d all. The Hag has your Cat: ties are hers." % me, false]
	return ["push", toad + "%d all: a push." % me, false]


# The Cat Sith takes a tie half the time (Z, 12 Dec: "1-2 chance a tie counts as win"); each Cat is another chance.
func _cat_tie() -> bool:
	return _mimics("cat") or rng.randf() < 1.0 - pow(0.5, _n("cat"))


# Insurance is offered when an ace is face up on the dealer's side, you don't hold twenty-one yourself, and you can
# cover it on top of your bet.
func _insure_cost() -> int:
	return ceili(stake / 2.0)


func _can_insure() -> bool:
	if theirs.is_empty() or _face_down(0) or _my_total() == 21 or gold < stake + _insure_cost():
		return false
	if int(theirs[0]["rank"]) == 1:
		return true
	return not glam_extra.is_empty() and int(glam_extra[0]["rank"]) == 1


func _insure(yes: bool) -> void:
	if phase != "insure":
		return
	if yes:
		insured = _insure_cost()
		gold -= insured
		host.sfx("gt_op_insure", 1.0, -3.0)
	_naturals(held_note)


# Twenty-one on the deal, yours or the dealer's, settles the game at once; otherwise your turn starts.
func _naturals(note: String) -> void:
	var me21: bool = _my_total() == 21
	var they21: bool = total(theirs, _dealer_limit()) == 21
	if insured > 0:
		if they21:
			gold += insured * 3              # the insurance back, and double on top (paid before the bet is lost)
			note = (note + "  " if note != "" else "") + Words.t("Insurance pays +%d.") % (insured * 2)
			_sparks(_hand_at() + Vector2(70, 0), 12, Color("#7fd6b4"), 90.0)
		else:
			note = (note + "  " if note != "" else "") + Words.t("No twenty-one: the insurance is lost (-%d).") % insured
		insured = 0
	if me21 or they21:
		hidden = false
		flip_at = clock
		if me21 and they21:
			var takes := has("cat") and _cat_tie()
			_settle("win" if takes else "push", "Both of you have twenty-one.", takes and royal_open)
		elif me21:
			_settle("win", "Twenty-one on the deal!", true)
		else:
			_settle("lose", "%s turns over twenty-one." % _name())
	else:
		phase = "turn"
		if message.begins_with(Words.t("An ace is showing")):
			message = ""
	if note != "":
		message = note if phase == "turn" else message + "  " + note
	# Never expose a card before the insurance decision, alter the shoe,
	# or settle early. Reveal effects still resolve on the dealer's turn.
	if phase == "turn" and dealer == "sorrel" and game_no == 1 and round_no == 1 and not house_broken and theirs.size() == 2 and not _face_down(0) and not _shades_dark():
		if _face_down(1):
			flip_at = clock
			host.sfx("gt_flip", 1.0, -2.0)
		open_hand = true
	rivals.offer(self)
	first_hand.dealt(self)


# Sorrel teaches the table on your first run (Zachary, 10 Dec: "the first run the dealer explains some of the rules
# to you, maybe foreshadowing she likes you and the romance-ish after you defeat the Queen"). Each lesson is said once,
# ever (best["cards_tip_<id>"]), and only at her table.
const LESSONS := {
	"sit": "First time? Sit close. Get nearer 21 than me, but go over and you lose. Pick a bet.",
	"hit": "Hit for another card, or end your turn. Faces count 10. Aces, 1 or 11.",
	"spells": "Your spells, on the side: each one works once per dealer. Don't tell anyone I told you.",
	"shoe": "Cards you've seen stay out till the next dealer shuffles. Watch the count by the shoe. If you're clever.",
	"won": "The gold's yours, love. Empty my purse for a prize. Save some for the market!",
	"lost": "Unlucky. If the Queen weren't watching, I'd slip that back to you.",
	"purse": "Empty my purse before the fifth game and you're paid for every game skipped.",
	"out": "Cleaned out! Meaner dealers come next, then the Queen. Win your name back... then come find me?",
}
# The same lessons on the Hunt (Z, 12 Dec: the Queen is dead there, and your name's already won).
const LESSONS_HUNT := {
	"pursuit": "Pursuit, love? Risk %d gold. You win %d and I lose %d. If I win, I get your %d gold bet, even with a full purse!",
	"lost": "Unlucky. On the Hunt, what you lose goes into my purse. Every dealer's the same.",
	"purse": "You have 36 deals to empty my purse, love. Every loss fills it back up.",
	"out": "Cleaned out! Seven more tables, three of them bosses. Beat the last and the realm lets you go.",
}


func _teaching(id: String) -> bool:
	return dealer == "sorrel" and not house_broken and not host.best.has("cards_tip_" + id)


func _teach(id: String) -> bool:
	if not _teaching(id):
		return false
	host.best["cards_tip_" + id] = 1
	said = Words.t(str(LESSONS_HUNT[id] if _hunt() and LESSONS_HUNT.has(id) else LESSONS[id]))
	if id == "pursuit":
		var low := int(_bets()[0])
		said = said % [3 * low, 2 * low, 5 * low, 3 * low]
	said_t = 9.0 if id == "pursuit" else 7.0
	_voice(said, 0.9 if id in ["sit", "pursuit"] else 0.0)
	return true


# A separate lesson for returning players who already met Sorrel in Classic.
func _teach_pursuit() -> bool:
	return not preview_boot and _hunt_table() and round_no == 1 and game_no == 1 and _teach("pursuit")


# Lessons that wait for a quiet moment at the table (checked every frame).
func _tutor() -> void:
	if first_hand.active() or dealer != "sorrel" or said_t > 4.5 or not dice_wait.is_empty():
		return
	if phase == "turn":                  # (the first turn's lesson may cut in on her welcome once it's been read a while)
		if not _teach("hit") and game_no >= 2 and not spells.is_empty():
			_teach("spells")
	elif phase == "bet" and said_t < 3.0 and game_no == 2:
		_teach("purse")
	elif phase == "bet" and said_t < 3.0 and game_no >= 3:
		_teach("shoe")


# The dealer says one of their lines for this moment (a bubble by their head, for a few seconds).
func _talk(what: String) -> void:
	if preview_boot and what == "sit":
		return
	if what == "sit" and (_teach_pursuit() or _teach("sit")):
		return
	if what == "out" and _teach("out"):
		return
	var who: String = dealer if TALK.has(dealer) and not _shadow() else _art_id()
	var lines: Array = TALK.get(who, {}).get(what, [])
	if what == "outlast":
		lines = TALK_OUTLAST.get(who, TALK_OUTLAST["sorrel"])
	if _hunt_table() and TALK_HUNT.get(who, {}).has(what):
		lines = TALK_HUNT[who][what]
	elif _hunt_table() and TALK_HUNT_EXTRA.get(who, {}).has(what):
		lines = lines + TALK_HUNT_EXTRA[who][what]
	if lines.is_empty():
		return
	said = str(lines[_rand(lines.size())])
	said_t = 4.0
	_voice(said, 0.9 if what == "sit" else 0.0)


# Each dealer's own voice (10 Dec; Zachary, later the same night: "each dealer should have a slightly different
# voice"): their own six syllables (audio/gt_v_<dealer>_1..6.ogg, tools/dev/gloaming_sounds.py), and how quickly
# they talk. Their laugh, gasp and "hmph" are gt_laugh_<dealer>, gt_gasp_<dealer> and gt_hmph_<dealer>.
const SYLLABLE := {"selkie": 0.11, "lamplighter": 0.079,
	"sorrel": 0.075, "thorn_queen": 0.095, "winter_king": 0.125, "glamourer": 0.095, "puck": 0.06,
	"moth_queen": 0.1, "piper": 0.08, "spider": 0.085, "coin_hag": 0.09, "changeling": 0.075, "queen": 0.085, "shadow_queen": 0.115,
	"brollachan": 0.11, "mirror_maid": 0.09, "huntress": 0.085, "spinner": 0.1, "bean_nighe": 0.115, "glaistig": 0.085, "cailleach": 0.12, "morrigan": 0.1, "erl_queen": 0.105, "moth_empress": 0.1}


# A line said aloud: a syllable for every few letters, with a lilt, rising at a question and bright at a "!".
func _voice(line: String, after: float = 0.0) -> void:
	_voice_as(_art_id(), dealer, line, after)


# (who: the dealer, for her quirks; voice: whose syllables. mood: her pitch for the face she's pulling; most: the
# longest a line runs, in syllables)
func _voice_as(voice: String, who: String, line: String, after: float = 0.0, mood: float = 1.0, most: int = 11) -> void:
	var n := clampi(line.length() / 5, 3, most)
	var gap: float = float(SYLLABLE.get(voice, 0.08))
	var asks := line.strip_edges().ends_with("?")
	var cries := line.find("!") != -1
	var db := -3.0 if who in ["moth_queen", "spider"] else -5.0
	for k in n:
		var lilt := mood * (1.0 + 0.06 * sin(float(k) * 1.9) + rng.randf_range(-0.04, 0.04))
		if asks and k >= n - 2:
			lilt *= 1.12 + 0.08 * float(k - (n - 2))
		elif k == n - 1:
			lilt *= 0.92                 # a sentence falls at its end
		if cries and k == 0:
			lilt *= 1.1
		var when := after + float(k) * gap * rng.randf_range(0.9, 1.25) + (0.06 if k > 0 and k % 4 == 0 else 0.0)
		if who == "changeling":
			lilt *= 1.35 if rng.randf() < 0.3 else 1.0     # her voice slips between two people
		sounds_due.append([when, "gt_v_" + voice, lilt, db + (1.5 if cries and k == 0 else 0.0)])


func _finish() -> void:
	var dl := _dealer_limit()
	dealer_bust = total(theirs, dl) > dl
	if split_done.is_empty():
		var o: Array = _outcome()
		_settle(str(o[0]), str(o[1]), false, bool(o[2]))
		return
	# split hands against the one dealer hand: each is paid on its own, and the line shows them all
	phase = "result"
	hidden = false
	queue.clear()
	dice_wait.clear()
	var second := {"cards": mine, "stake": stake, "doubled": doubled, "draw_id": double_draw}
	var before := gold
	var won := false
	var all_push := true
	var words: Array = []
	for h in split_done + [second]:
		mine = h["cards"]
		stake = int(h["stake"])
		doubled = bool(h["doubled"])
		double_draw = int(h.get("draw_id", -1))
		var o := _outcome()
		var resolved := _resolve_hand(str(o[0]), str(o[1]), bool(o[2]))
		var how := str(resolved[0])
		var start := gold
		_pay(how, str(resolved[1]), false, bool(resolved[2]))
		_unlock_hand(how, false, bool(resolved[2]), gold - start)
		won = won or how == "win"
		all_push = all_push and how == "push"
		words.append(Words.t({"win": "wins", "lose": "loses", "push": "pushes"}[how]))
	# A win on either leg counts for the dialogue. Even Odds needs a push on every leg.
	won_last = won
	last_how = "push" if all_push else ("win" if won else "lose")
	if gold - before >= 100:
		_unlock("charm/crystal")
	if words.size() == 2:
		message = Words.t("First hand %s, second %s.  %s%d gold") % [words[0], words[1], "+" if gold >= before else "", gold - before]
	else:
		message = Words.t("Hands: %s.  %s%d gold") % [", ".join(PackedStringArray(words)), "+" if gold >= before else "", gold - before]
	if gold > before:
		_react("win", "WIN", Color("#f0cc60"))
	elif gold < before:
		_react("lose", "LOSE", Color("#e0607a"))
	else:
		_react("push", "PUSH", Color("#d9f2e2"))
	best_win = maxi(best_win, gold - before)
	_stat_max("payout", best_win)
	_score_final_deal(before)
	_settle_end()


# Apply tie rules and loss rescues once per completed hand, split or otherwise.
func _resolve_hand(how: String, why: String, bust: bool) -> Array:
	if how == "lose" and bust and has("bogle") and _my_total() == _limit() + 1:
		how = "push"
		bust = false
		why = "Bust by one: the Bogle calls it a push."
		_chimes(["bogle"], 0.3)
	if how == "push" and has("clurichaun") and not why.begins_with("Bust by one"):
		how = "lose"
		why = why.replace("a push", "the Clurichaun calls it a loss")
		_chimes(["clurichaun"], 0.3)
	if how == "lose":
		for c in mine:
			if bool(c.get("clover", false)) and rng.randf() < 0.1:
				how = "push"             # Four-Leaf luck: the loss slips away
				why = "Four-leaf luck! It's a push."
				_card_fx("clover", _hand_at() + Vector2(0, -10))
				break
	return [how, why, bust]


func _settle(how: String, why: String, natural: bool = false, bust: bool = false) -> void:
	var resolved := _resolve_hand(how, why, bust)
	how = str(resolved[0])
	why = str(resolved[1])
	bust = bool(resolved[2])
	phase = "result"
	hidden = false
	queue.clear()
	dice_wait.clear()
	won_last = how == "win"
	last_how = how
	var before := gold
	_pay(how, why, natural, bust)
	_unlock_hand(how, natural, bust, gold - before)
	if why == MINUS_21:
		_react("win", "MINUS 21!", Color("#b995e8"))
	elif natural:
		_react("win", "TWENTY-ONE!", Color("#f0cc60"))
	elif how == "win":
		_react("win", "WIN", Color("#f0cc60"))
	elif how == "push":
		_react("push", "PUSH", Color("#d9f2e2"))
	else:
		_react("bust" if bust else "lose", "BUST" if bust else "LOSE", Color("#e0607a"))
	best_win = maxi(best_win, gold - before)
	_stat_max("payout", best_win)
	_score_final_deal(before)
	_settle_end()


# How each dealer takes a result (10 Dec; Zachary: "little laughing or giggling when you bust so stuff like some might
# move their hand over their face, shrug their shoulders i just want the dealers to feel alive and each one a little
# unique"). event: bust (you went over), lose, win, big (they bust, or you won on twenty-one or a double), push.
# Each is [pose, face, sound]: pose laugh (a hand to the mouth), cover (a hand over the eyes) or shrug (palms up);
# face laugh, gasp, happy or sad; sound laugh, gasp or hmph (their own: gt_<sound>_<dealer>). "" for none.
# Animated dealers (11 Dec, Zachary's Sorrel pack: "i dont want them changed at all"): a sheet of 128 x 128 cells,
# one row per clip, centred at x 233 (128 wide at 169, 21; 192 wide at 137, 21) in the 466-wide scene, drawn over the table. These replace the old layered
# dealer (wings, face pieces, arms) whenever art/arcade/dealers/<id>/table.png exists.
const FX := preload("res://art/arcade/enchant/enchant.gd")    # Z's enchanted frame, sidebar and seal finishes (12 Dec)
const DealerTiming := preload("res://scripts/glimmer_dealer_timing.gd")   # each pack's clips (tools/dev/glimmer_dealer_timing.py)
const SHEET_TRANSITIONS := ["crack", "chip", "unmask"]   # Aurelith's mask breaking: nothing interrupts these
const SHEET_EVENT := {"bust": "laughing", "lose": "happy", "win": "sad", "big": "angry", "push": "fidget"}


const REACT_DEFAULT := {
	"bust": ["laugh", "laugh", "laugh"],
	"lose": ["", "happy", ""],
	"win": ["", "sad", "hmph"],
	"big": ["cover", "gasp", "gasp"],
	"push": ["shrug", "", "hmph"],
}
const REACT := {
	"sorrel": {},
	"thorn_queen": {"win": ["cover", "sad", "hmph"]},                                  # a little dramatic
	"winter_king": {"big": ["shrug", "sad", "hmph"], "push": ["", "", "hmph"]},       # nothing much moves him
	"glamourer": {"win": ["shrug", "happy", "hmph"]},                                 # all charm, even losing
	"puck": {"lose": ["laugh", "laugh", "laugh"], "win": ["shrug", "laugh", "laugh"]},  # it's all a joke to him
	"moth_queen": {"bust": ["laugh", "laugh", "laugh"], "big": ["cover", "sad", "gasp"]},
	"piper": {"win": ["shrug", "", "hmph"]},
	"spider": {"lose": ["", "happy", "laugh"]},
	"coin_hag": {"lose": ["laugh", "laugh", "laugh"], "big": ["cover", "gasp", "gasp"]},  # cackles at every coin
	"changeling": {"lose": ["laugh", "laugh", "laugh"], "win": ["", "laugh", "hmph"]},   # never quite the face you expect
	"brollachan": {"lose": ["", "sad", "hmph"], "win": ["laugh", "happy", "laugh"]},    # the dark grins when it wins
	"mirror_maid": {"lose": ["cover", "gasp", "gasp"], "win": ["", "happy", "laugh"]},  # vain: a loss is a crack in the glass
	"huntress": {"lose": ["shrug", "", "hmph"], "win": ["laugh", "happy", "laugh"], "big": ["cover", "gasp", "hmph"]},  # a good sport, until the quarry bites
	"spinner": {"lose": ["", "sad", "hmph"], "win": ["", "happy", "laugh"], "big": ["shrug", "gasp", "hmph"]},  # patient; every thread comes back round
	"bean_nighe": {"lose": ["", "sad", "sad"], "win": ["", "", "happy"], "big": ["cover", "sad", "gasp"]},  # mournful either way; she has seen how it ends
	"glaistig": {"lose": ["shrug", "", "hmph"], "win": ["laugh", "laugh", "laugh"]},  # sweet on the hillside, delighted when you fall
	"cailleach": {"lose": ["", "", "hmph"], "win": ["", "happy", "laugh"], "big": ["shrug", "sad", "hmph"]},  # old as winter, hard to move
	"morrigan": {"lose": ["", "", "hmph"], "win": ["laugh", "laugh", "laugh"], "big": ["shrug", "gasp", "hmph"]},  # war is her joy; a loss barely lands
	"erl_queen": {"lose": ["", "", "hmph"], "win": ["", "happy", "laugh"], "big": ["cover", "gasp", "hmph"]},  # cool and regal at the head of the Hunt
	"moth_empress": {"lose": ["cover", "sad", "hmph"], "win": ["", "happy", "laugh"]},  # all glow and grace, until the flame gutters
	"queen": {"bust": ["laugh", "laugh", "laugh"], "lose": ["", "happy", "laugh"], "win": ["", "happy", "hmph"]},   # all smiles, even losing
	"shadow_queen": {"bust": ["laugh", "laugh", "laugh"], "win": ["cover", "sad", "hmph"], "big": ["cover", "gasp", "gasp"]},
}
# How each dealer sits (10 Dec): breaths a second (as a rate), how far they bob, how far they sway, a habit now and
# then while you play, and how often (seconds).
const MOTION := {
	"selkie": [1.3, 1.0, 0.0, "shrug", 12.0],
	"lamplighter": [2.1, 1.0, 1.0, "laugh", 10.0],
	"sorrel": [1.7, 1.0, 0.0, "laugh", 13.0],
	"thorn_queen": [1.1, 1.0, 0.0, "", 0.0],
	"winter_king": [0.7, 1.0, 0.0, "", 0.0],
	"glamourer": [1.3, 1.0, 1.0, "laugh", 15.0],
	"puck": [2.6, 2.0, 2.0, "shrug", 8.0],
	"moth_queen": [0.9, 2.0, 0.0, "", 0.0],        # floats: a slow rise and fall
	"piper": [2.2, 1.0, 1.0, "shrug", 11.0],
	"spider": [1.3, 1.0, 0.0, "twitch", 5.0],
	"coin_hag": [1.5, 1.0, 1.0, "laugh", 12.0],
	"changeling": [1.6, 1.0, 0.0, "glitch", 7.0],
	"queen": [1.0, 1.0, 0.0, "laugh", 14.0],
	"shadow_queen": [2.2, 1.0, 1.0, "twitch", 4.0],      # shaking with rage
	"brollachan": [0.8, 2.0, 0.0, "glitch", 9.0],         # drifts like smoke, and sometimes loses her shape
	"mirror_maid": [1.2, 1.0, 1.0, "laugh", 14.0],        # poised, admiring herself
	"huntress": [1.6, 1.0, 1.0, "shrug", 10.0],           # alert, a hand on the hound
	"spinner": [1.0, 1.0, 0.0, "shrug", 12.0],            # steady as the wheel
	"bean_nighe": [0.8, 1.0, 1.0, "", 0.0],               # slow, swaying like the ford
	"glaistig": [1.4, 1.0, 1.0, "laugh", 11.0],           # light on her goat's feet
	"cailleach": [0.7, 1.0, 0.0, "", 0.0],                # still as frost
	"morrigan": [1.1, 1.0, 1.0, "laugh", 13.0],           # a queen of battle, at her ease
	"erl_queen": [0.9, 1.0, 1.0, "shrug", 14.0],          # cold and stately, the riders behind her
	"moth_empress": [1.0, 2.0, 0.0, "laugh", 15.0],       # hovers like her moths
}


func _reaction(event: String) -> void:
	var clip := str(SHEET_EVENT.get(event, ""))
	if event == "lose" and total(theirs, _dealer_limit()) == 21:
		clip = "victory"           # she beat you on twenty-one
	if clip != "":
		_sheet_play(clip)
	var r: Array = REACT.get(_art_id(), {}).get(event, REACT_DEFAULT.get(event, ["", "", ""]))
	_gesture(str(r[0]), str(r[1]), 1.6 if r[0] == "laugh" else 1.3)
	if str(r[2]) != "":
		sounds_due.append([0.3, "gt_%s_%s" % [str(r[2]), _art_id()], rng.randf_range(0.97, 1.03), -3.0])


# A dealer's setting from the stage pack: background, ambient loop and table (466 x 195 at y 124), or {}.
func _stage(id: String) -> Dictionary:
	if not stages.has(id):
		var bg: Texture2D = _texture("res://art/arcade/gloaming_%s_background.png" % id)
		stages[id] = {} if bg == null else {"bg": bg, "amb": _texture("res://art/arcade/gloaming_%s_ambient.png" % id),
			"table": _texture("res://art/arcade/gloaming_%s_table.png" % id)}
		if id == "morrigan" and not stages[id].is_empty():
			# Z's Morrigan pack (v3): five ambient strips, one with the crows flying now and then (scripts/morrigan_crows.gd)
			var strips: Array = []
			for suffix in CrowTiming.SUFFIXES:
				strips.append(_texture("res://art/arcade/gloaming_morrigan_ambient%s.png" % suffix))
			stages[id]["crows"] = strips
	return stages[id]


# Whose setting: Aurelith's palace until her unmask passes frame 35, then the darkened one.
func _stage_now(look_id: String) -> Dictionary:
	if dealer == "queen" and sheet_clip == "unmask" and not _sheet_over():
		return _stage("queen" if sheet_frame < 35 else "shadow_queen")
	return _stage(look_id)


# Frame of the stage pack's unmask wave to show (0-15), or -1.
func _unmask_frame() -> int:
	if dealer == "queen" and sheet_clip == "unmask" and not _sheet_over() and sheet_frame >= 20 and sheet_frame < 36:
		return sheet_frame - 20
	return -1


func _draw_stage_table(felt: Rect2, stage: Dictionary, old: Texture2D) -> void:
	var tt: Texture2D = stage.get("table", old) if not stage.is_empty() else old
	if tt == null:
		return
	if tt.get_height() < 300:
		# scaled evenly (the felt is 456 x 319, the art 466 x 319): the dealers' hands are placed for this rim, and
		# stretching it left a dark line above the table (Z, 12 Dec). The unmask frames are drawn to match instead.
		var k := Vector2.ONE * felt.size.x / 466.0
		host.canvas.draw_texture_rect(tt, Rect2(felt.position + Vector2(0, 124) * k, Vector2(466, 195) * k), false)
	else:
		host.canvas.draw_texture_rect(tt, felt, false)


func _sheet_id(id: String) -> String:
	return "queen" if id == "shadow_queen" else id          # Aurelith's one sheet holds both of her


func _sheet(id: String) -> Texture2D:
	var sid := _sheet_id(id)
	if not sheets.has(sid):
		sheets[sid] = _texture("res://art/arcade/dealers/%s/table.png" % sid) if DealerTiming.DEALERS.has(sid) else null
	return sheets[sid]


func _sheet_info() -> Dictionary:
	return DealerTiming.DEALERS.get(_sheet_id(_art_id()), {})


# Which form Aurelith is in: gilded, cracked (a quarter gone), fractured (half gone) or shadow.
func _queen_form() -> String:
	if _shadow():
		return "shadow"
	return ["gilded", "cracked", "fractured", "fractured"][clampi(queen_phase, 0, 3)]


# A clip's name in this dealer's sheet: her own, or Aurelith's for the form she's in ("" if she hasn't one).
func _clip_name(clip: String) -> String:
	var clips: Dictionary = _sheet_info().get("clips", {})
	if clips.has(clip):
		return clip
	if dealer == "queen" and clips.has(_queen_form() + "_" + clip):
		return _queen_form() + "_" + clip
	return ""


func _sheet_play(clip: String) -> void:
	if _clip_name(clip) == "":
		return
	if sheet_clip in SHEET_TRANSITIONS and not clip in SHEET_TRANSITIONS and not _sheet_over():
		return                                           # (the mask is still breaking)
	sheet_clip = clip
	sheet_at = clock


func _sheet_len(name: String) -> float:
	var c: Array = _sheet_info().get("clips", {}).get(name, [0, true, [1.0]])
	var n := 0.0
	for t in c[2]:
		n += float(t)
	return n


func _sheet_over() -> bool:
	var name := _clip_name(sheet_clip)
	return name == "" or clock - sheet_at >= _sheet_len(name)


# The cell to draw now: a one-off clip plays once and goes back to idle (or talking, while she's speaking).
func _sheet_cell() -> Vector2i:
	var info := _sheet_info()
	var name := _clip_name(sheet_clip)
	if name == "":
		sheet_clip = "idle"
		sheet_at = clock
		name = _clip_name("idle")
		if name == "":
			return Vector2i.ZERO
	var c: Array = info["clips"][name]
	var times: Array = c[2]
	var length := _sheet_len(name)
	var t := clock - sheet_at
	if not bool(c[1]) and t >= length:
		sheet_clip = "talking" if said_t > 0.0 else "idle"
		sheet_at = clock
		return _sheet_cell()
	if bool(c[1]):
		if sheet_clip == "talking" and said_t <= 0.0:
			sheet_clip = "idle"
			sheet_at = clock
			return _sheet_cell()
		if sheet_clip == "idle" and said_t > 0.0:
			sheet_clip = "talking"
			sheet_at = clock
			return _sheet_cell()
		t = fmod(t, length)
	var i := 0
	while i < times.size() - 1 and t >= float(times[i]):
		t -= float(times[i])
		i += 1
	sheet_frame = i
	var cols := int(info.get("cols", 16))
	return Vector2i(i % cols, int(c[0]) + i / cols)


func _gesture(p: String, face: String, sec: float) -> void:
	pose = p
	pose_face = face
	pose_len = sec
	pose_t = sec


# Idle habits while you play: Puck and the Piper shrug, Sorrel and the Hag giggle to themselves, the Weaver twitches,
# the Changeling's face slips.
func _habits(delta: float) -> void:
	if not phase in ["bet", "turn"] or pose_t > 0.0:
		return
	var m: Array = MOTION.get(_art_id(), [1.7, 1.0, 0.0, "", 0.0])
	if str(m[3]) == "" or float(m[4]) <= 0.0:
		return
	habit_t -= delta
	if habit_t > 0.0:
		return
	habit_t = float(m[4]) * rng.randf_range(0.7, 1.4)
	if _sheet(_art_id()) != null:
		_sheet_play("fidget")
		return
	match str(m[3]):
		"twitch": twitch_t = 0.18
		"glitch": _gesture("", ["laugh", "sad", "gasp"][_rand(3)], 0.22)
		"laugh": _gesture("laugh", "laugh", 0.9)
		_: _gesture(str(m[3]), "", 1.0)


# How the table takes a result: your cards move, a word is stamped, and the dealer's face changes.
func _react(how: String, word: String, col: Color) -> void:
	hand_fx = how
	hand_fx_at = clock
	stamp = word
	stamp_col = col
	host.sfx("gt_stamp", 1.0, -4.0)
	if word == "TWENTY-ONE!":
		host.sfx("gt_twentyone")
	elif word != "MINUS 21!":
		host.sfx("gt_" + how)            # gt_win, gt_lose, gt_bust or gt_push
	games_played += 1
	_stat_add("hands")
	if how == "win":
		games_won += 1
		_stat_add("wins")
		mood = "sad"
		mood_t = 2.2
	elif how != "push":
		mood = "happy"
		mood_t = 2.2
	var event := how
	if how == "win" and (dealer_bust or word != "WIN" or doubled):
		event = "big"
	_reaction(event)
	if dealer_bust:
		house_bust_at = clock


func _light_cards() -> int:
	var count := 0
	for c in mine:
		if not bool(c["neg"]):
			count += 1
	return count


# The broad multipliers stack within a patron. Two Wisps pay x3, not x4.
func _stacked_win(amount: int, id: String) -> int:
	var mult := int(_run_multiplier(id, _n(id)))
	if mult == 1:
		return amount
	var next := amount * mult
	_tally_add({"wait": 0.5, "do": "mult", "text": "x%d" % mult, "sum": next, "patron": id})
	return next


# Each distinct seasonal patron after the first whose suit is in the hand adds one low bet.
const SEASON_PATRONS := ["hare", "bee", "fox", "owl"]


func _season_bonus() -> int:
	if patrons.size() < 2 or mine.size() < 2:
		return 0
	var suits := {}
	for c in mine:
		if not bool(c["star"]):
			var suit := int(c["suit"])
			if suit >= 0 and suit < SEASON_PATRONS.size() and has(SEASON_PATRONS[suit]):
				suits[suit] = true
	return maxi(0, suits.size() - 1) * int(_bets()[0])


# Settle one hand's bet using the cards in mine and the current stake.
func _pay(how: String, why: String, natural: bool, bust: bool) -> void:
	if how == "win":
		var base: int = stake
		if natural:
			base = ceili(stake * 1.5)
			if has("harper"):
				harp_stacks += _n("harper")  # the Harper grows (Zachary, 11 Dec sheet)
		if why == MINUS_21:
			base = stake * 3
			flash = 0.3
			flash_col = Color("#b995e8")
			_sparks(_hand_at(), 40, Color("#b995e8"), 130.0)
			_sparks(_hand_at(), 20, Color("#f0cc60"), 90.0)
			host.best["minus21"] = int(host.best.get("minus21", 0)) + 1
			host.sfx("gt_minus21")
			said = Words.t("Minus twenty-one? In all my years...")
			said_t = 5.0
			_voice(said, 0.8)
		# the count: every card, then the bet, each multiplier, each bonus, and the payout (10 Dec)
		_tally_begin()
		var spots := _card_spots()
		var broken := {}
		var start := 0.75
		if royal_open:
			_tally_add({"wait": start, "do": "chime", "patron": "matchmaker"})
			start = 0.35
		if why.ends_with("The Cat takes ties."):
			_tally_add({"wait": start, "do": "chime", "patron": "cat"})
			start = 0.35
		if (why.begins_with("Five cards: the Toad") or why.begins_with("Four cards: the Ghillie")) and how == "win":
			_tally_add({"wait": start, "do": "chime", "patron": "toad"})
			start = 0.35
		# (10 Dec, Zachary: "the dealers cards need more of the tension then the player cards since we know our score":
		# your cards aren't counted out again; the count starts at your bet)
		_tally_add({"wait": start, "do": "add", "at": _hand_at() + Vector2(0, -40), "text": Words.t("BET %d") % stake, "sum": stake})
		if why == MINUS_21:
			_tally_add({"wait": 0.5, "do": "mult", "text": "x3", "sum": base, "patron": ""})
		elif natural:
			_tally_add({"wait": 0.5, "do": "mult", "text": "x1.5", "sum": base, "patron": ""})
		# Zachary's balance sheet (11 Dec): the flat-gold patrons became multipliers, so they keep up late in the run
		var sp := 0
		var sh := 0
		for c in mine:
			if not bool(c["star"]):
				if int(c["suit"]) == 0:
					sp += 1
				if bool(c["neg"]):
					sh += 1
		if has("hare") and sp > 0:
			var hm2 := 1.0 + 0.5 * sp * _n("hare")
			base = ceili(base * hm2)
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%s" % str(snappedf(hm2, 0.1)), "sum": base, "patron": "hare"})
		var su := 0
		for c in mine:
			if int(c["suit"]) == 1 and not bool(c["star"]):
				su += 1
		if has("bee") and su > 0:
			bee_stacks += su * _n("bee")     # the Summer Bee: each Summer card in a win, for good
		if has("bee") and bee_stacks > 0:
			var bm := _run_multiplier("bee")
			base = ceili(base * bm)
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%s" % str(snappedf(bm, 0.1)), "sum": base, "patron": "bee"})
		if has("harper") and harp_stacks > 0:
			var hp := _run_multiplier("harper")
			base = ceili(base * hp)
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%s" % str(snappedf(hp, 0.1)), "sum": base, "patron": "harper"})
		if _my_total() == 21:
			for seat in _seats_for("dragonfly"):
				var dragon := 6 if patrons[seat] == "mimic" else 3
				base *= dragon
				_tally_add({"wait": 0.5, "do": "mult", "text": "x%d" % dragon, "sum": base, "patron": "dragonfly", "seat": seat})
		if has("lonelyking"):
			base = _stacked_win(base, "lonelyking")
		base = _stacked_win(base, "wisp")
		if has("magpie") and sh > 0:
			var mg: int = sh * _n("magpie") * int(_bets()[0]) * (2 if has("banshee") else 1)
			base += mg
			_tally_add({"wait": 0.5, "do": "add", "text": "+%d" % mg, "sum": base, "patron": "magpie"})
		if doubled:
			for seat in _seats_for("redcap"):
				var red := 3.0 if patrons[seat] == "mimic" else 1.5
				base = ceili(base * red)
				_tally_add({"wait": 0.5, "do": "mult", "text": "x%s" % str(red), "sum": base, "patron": "redcap", "seat": seat})
		base = _stacked_win(base, "thorn")
		if has("horn") and rounds_done > 0:
			var hm := _run_multiplier("horn", _n("horn"))      # the Hunt Horn: every dealer you've run down
			base = ceili(base * hm)
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%s" % str(snappedf(hm, 0.1)), "sum": base, "patron": "horn"})

		for k in mine.size():
			var c: Dictionary = mine[k]
			if bool(c.get("crystal", false)):
				base *= 2
				if rng.randf() < 0.25:
					broken[k] = "crystal"
				_tally_add({"wait": 0.5, "do": "mult", "card": int(c.id), "at": spots[k], "text": Words.t("CRYSTAL x2"), "sum": base, "patron": "", "fx": "crystal"})
		for k in mine.size():
			if bool(mine[k].get("rainbow", false)):     # a Rainbow-sealed card: x1.5
				base = ceili(base * 1.5)
				_tally_add({"wait": 0.5, "do": "mult", "card": int(mine[k]["id"]), "at": spots[k], "text": "RAINBOW x1.5", "sum": base, "patron": ""})
		for pid in prism:
			if has(str(pid)):
				for k in int(prism[pid]):   # Rainbow Drops: the sealed patron's x1.5
					base = ceili(base * 1.5)
					_tally_add({"wait": 0.5, "do": "mult", "text": "x1.5", "sum": base, "patron": str(pid)})
		if has("moonhare") and moon_run > 0:
			var m := _run_multiplier("moonhare")
			base = ceili(base * m)
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%s" % str(m), "sum": base, "patron": "moonhare", "moon_bound": true})
		moon_run += 1
		var queens := 0
		var sevens := 0
		for c in mine:
			if not bool(c["star"]):
				queens += 1 if int(c["rank"]) == 12 else 0
				sevens += 1 if int(c["rank"]) == 7 else 0
		if has("gancanagh") and queens > 0:
			var gm := 1 + queens * _n("gancanagh") + int(_mimics("gancanagh"))
			base *= gm
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%d" % gm, "sum": base, "patron": "gancanagh"})
		if has("salamander") and sevens == 3:
			for seat in _seats_for("salamander"):
				var heat := 10 if patrons[seat] == "mimic" else 5
				base *= heat
				_tally_add({"wait": 0.5, "do": "mult", "text": "x%d" % heat, "sum": base, "patron": "salamander", "seat": seat})
		elif has("salamander") and sevens > 0:
			var sm := 1 + sevens * _n("salamander") + int(_mimics("salamander"))
			base *= sm
			_tally_add({"wait": 0.5, "do": "mult", "text": "x%d" % sm, "sum": base, "patron": "salamander"})
		if has("heron") and _my_total() <= 16 and why != MINUS_21:
			for k in _n("heron"):
				base *= 2
				_tally_add({"wait": 0.5, "do": "mult", "text": "x2", "sum": base, "patron": "heron"})
		if has("cusith") and cu_ready:
			for k in _n("cusith"):
				base *= 2
				_tally_add({"wait": 0.5, "do": "mult", "text": "x2", "sum": base, "patron": "cusith"})
		cu_ready = false
		base = _stacked_win(base, "clurichaun")
		for c in mine:
			if bool(c.get("name", false)):
				base *= 3                # won with your own name in your hand
				_tally_add({"wait": 0.6, "do": "mult", "text": "YOUR NAME x3", "sum": base, "patron": ""})
				break
		var bonus := _season_bonus()
		if bonus > 0:
			_tally_add({"wait": 0.4, "do": "add", "text": Words.t("SEASONS +%d") % bonus, "sum": base + bonus})
		if has("ghillie") and _light_cards() >= 4:
			var extra := int(_bets()[0]) * _n("ghillie")
			bonus += extra
			_tally_add({"wait": 0.4, "do": "add", "text": "+%d" % extra, "sum": base + bonus, "patron": "ghillie"})
		for k in mine.size():
			var c: Dictionary = mine[k]
			var got := 0
			var who := ""
			if bool(c["gilt"]):
				got += 2
			if int(c.get("bloom", 0)) > 0:   # a bloom pays, and grows
				got += int(c["bloom"])
				_grow_bloom(c)
			if got > 0:
				bonus += got
				_tally_add({"wait": 0.32, "do": "add", "card": int(c["id"]), "at": spots[k], "text": "+%d" % got,
					"sum": base + bonus, "patron": who, "fx": "bloom" if int(c.get("bloom", 0)) > 0 else ("gilt" if bool(c["gilt"]) else "")})
		for k in mine.size():
			var c: Dictionary = mine[k]
			if int(c.get("ember", 0)) > 0:
				base = ceili(base * 1.5)
				var left := int(c.ember) - 1
				if left == 0:
					broken[k] = "ember"
				else:
					_update_counter(c, "ember", left)
					c["ember_wait"] = true
				_tally_add({"wait": 0.4, "do": "mult", "card": int(c.id), "at": spots[k], "text": Words.t("EMBER x1.5"),
					"sum": base + bonus, "patron": "", "fx": "ember", "burn": c})
		for k in mine.size():
			var c: Dictionary = mine[k]
			if not bool(c.get("clover", false)):
				continue
			var luck := rng.randf()      # Four-Leaf (Z's sheet, 12 Dec): 1 in 8 for x2, else 1 in 4 for +10
			if luck < 0.125:
				base *= 2
				_tally_add({"wait": 0.4, "do": "mult", "card": int(c["id"]), "at": spots[k], "text": "LUCKY x2", "sum": base + bonus, "patron": ""})
			elif luck < 0.375:
				bonus += 10
				_tally_add({"wait": 0.4, "do": "add", "card": int(c["id"]), "at": spots[k], "text": "LUCKY +10", "sum": base + bonus, "fx": "clover"})
		if tithed:
			bonus += 3
			tithed = false               # (once: a split pays two hands)
			_tally_add({"wait": 0.38, "do": "add", "at": _hand_at() + Vector2(0, -40), "text": "TITHE +3", "sum": base + bonus})
		# Pursuit trades one low bet of profit for two extra low bets of damage per win.
		# Apply after multipliers so the trade is fixed and the tally and pot use the real payout.
		var damage := base + 2 * pursuit_unit
		if pursuit_unit > 0:
			base -= pursuit_unit
			_tally_add({"wait": 0.38, "do": "add", "text": Words.t("PURSUIT -%d") % pursuit_unit, "sum": base + bonus})
		# Pay the entire hand first, even for a sealed Crystal or the last Ember.
		for k in broken:
			var c: Dictionary = mine[k]
			_destroy_played(c)
			_tally_add({"wait": 0.62 if broken[k]=="ember" else 0.3, "do": "spent", "face": c, "kind": broken[k], "at": spots[k]})
		_smith_gild()
		gold += base + bonus
		if has("leprechaun"):
			var dep: int = maxi(1, ceili((base + bonus) * (0.2 if _mimics("leprechaun") else 0.1)))    # (no Echo: Zachary, 11 Dec)
			lep_pot += dep
			_tally_add({"wait": 0.4, "do": "chime", "patron": "leprechaun"})
		var low: int = maxi(1, int(_bets()[0]))
		var ratio := float(base + bonus) / low
		var tier: int = 1 if ratio < 2.0 else (2 if ratio < 4.0 else (3 if ratio < 8.0 else 4))
		_tally_add({"wait": 0.55, "do": "pay", "amount": base + bonus, "tier": tier, "natural": natural})
		_take_from_dealer(damage, why == MINUS_21)
		message = Words.t("%s  +%d gold") % [Words.result(why), base + bonus]
	elif how == "lose":
		why = Words.result(why)
		moon_run = 0
		cu_ready = true
		var cost: int = stake
		if bust:
			cost *= 1 + _n("thorn") + int(_mimics("thorn"))
		if _hag_uses("thorn"):
			cost *= 2
		if _shadow():
			cost *= 2
		if _oath(5):
			cost = ceili(cost * 1.25)
		if has("mouse"):
			cost = maxi(1, floori(cost * (0.8 * pow(0.9, _n("mouse") - 2) if _mimics("mouse") else pow(0.9, _n("mouse")))))
			_chimes(["mouse"], 0.2)
		if has("pixie"):
			cost += _n("pixie")
		var hounds := 0
		var gilts := 0
		for c in theirs:
			hounds += 1 if _hk(c) == "hound" else 0
			gilts += 1 if bool(c["gilt"]) else 0
		if hounds + gilts > 0:
			cost += hounds * maxi(1, int(_bets()[0])) + gilts * 2      # her house cards bite
			why += Words.t("  Her %s cost you more.") % Words.t("hounds" if gilts == 0 else ("gilded cards" if hounds == 0 else "hounds and gilt"))
		var silvered := false
		for c in mine:
			if bool(c.get("silver", false)):
				silvered = true
		if silvered and cost > 1:
			cost -= cost / 2             # Silver Thread: half your bet back
			why += Words.t("  Silver saves half.")
			_card_fx("silver", _hand_at() + Vector2(0, -10))
		if warded:
			message = Words.t("%s  The ward holds: it costs nothing.") % why
			_sparks(_hand_at(), 14, Color("#7fd6b4"))
			host.sfx("gt_ward", 1.1, -4.0)
		elif has("brownie") and not owl_used:
			owl_used = true
			message = Words.t("%s  The Brownie tidies it away.") % why
			_sparks(_hand_at(), 14, Color("#7fd6b4"))
			host.sfx("gt_pt_brownie", 1.0, -3.0)
		else:
			cost = mini(cost, gold)
			_tally_begin()
			gold -= cost
			var grew := false
			if dealer == "queen" or boss != "":
				# a boss keeps what she takes, even past the purse she sat down with (Z, 12 Dec: "it punishes
				# players who have a lot of gold they think they can waste"); her bar's full mark rises with it
				dealer_stack += cost
				grew = dealer_stack > queen_full
				queen_full = maxi(queen_full, dealer_stack)
			elif _hunt_table() or house_broken:
				# Low and High may refill the opening purse, never erase or refill a Pursuit surplus.
				var room := maxi(0, queen_full - dealer_stack)
				var refill := cost
				if house_broken and cost > 0 and _trick("thorn_queen"):
					for card in theirs:
						if int(card.rank) >= 11:
							refill += int(_bets()[0])
				dealer_stack += cost if pursuit_unit > 0 else mini(refill, room)
				grew = pursuit_unit > 0 and cost > room
			_tally_add({"wait": 0.6, "do": "drain", "amount": cost})
			message = Words.t("%s  -%d gold%s") % [why, cost, Words.t("  Her purse grows.") if grew else ""]
	else:
		message = Words.result(why)


func _final_table() -> bool:
	return not house_broken and (dealer == "queen" or boss == "final")


# Keep the old long-table drain, independently of the dealer prize.
# Net wins erode an unchased purse by 1, 2, 3... Low bets on deals 10, 11, 12...
# This is never paid to the player and applies once after all split hands.
func _hunt_drain() -> int:
	if not _hunt_table() or game_no < HUNT_PACE_GAME:
		return 0
	var scale := game_no - HUNT_PACE_GAME + 1 if not _riding() else 1
	return int(_bets()[0]) * scale


func _start_riders() -> void:
	ride_left = RIDE_START
	ride_from = ride_left
	ride_gain = 0
	ride_time = clock


func _riding() -> bool:
	return _hunt_table() and round_no in [4,5,7] and boss == ""


func _ride_deal() -> void:
	# Called once, after the full split has been paid. Never tick on an animation,
	# hit, bet, purchase, reward, pause or second press of Continue.
	if _hunt_table() and round_no == 6 and dealer_stack <= 0 and ride_left >= 0 and ride_clock_last != games_played:
		ride_clock_last = games_played
		ride_from = ride_left
		ride_gain = RIDE_REPRIEVE
		ride_left += ride_gain
		ride_time = clock
		return
	if not _riding() or ride_left < 0 or ride_clock_last == games_played:
		return
	ride_clock_last = games_played
	ride_time = clock
	ride_from = ride_left
	ride_left = maxi(0, ride_left - 1)
	ride_gain = RIDE_REPRIEVE if dealer_stack <= 0 else 0
	ride_left += ride_gain
	if ride_left == RIDE_WARN and ride_from > RIDE_WARN and dealer_stack > 0 and gold > 0:
		host.sfx("riders_horn", 1.0, -4.0)


func _ride_finish() -> bool:
	if not _hunt_table() or dealer_stack <= 0:
		return false
	if _riding() and ride_left == 0:
		over_why = RIDE_FELL
	elif not _riding() and game_no >= HUNT_WINDOW:
		over_why = GATE_SHUT
	else:
		return false
	phase = "over"
	over_at = clock
	new_best = host.record(rounds_done)
	host.sfx("gt_over")
	return true


# Score the main deal after ALL split hands and before any end wager or reward.
func _score_final_deal(before: int) -> void:
	if won_last and gold > before and dealer_stack > 0 and not hunt_guard_used:
		var drain := _free_drain() if house_broken else mini(dealer_stack, _hunt_drain())
		if drain > 0:
			dealer_stack -= drain
			message += (Words.t("  Extra drain: %d.") if house_broken else Words.t("  Hunt drains %d.")) % drain
	if _final_table() and gold < before:
		crown_losses = mini(crown_losses + 1, CROWN_LIMIT)


# Aurelith judges the player's bankroll once, on arrival. Both forms get the
# same bonus. Keep the original floor and at most double the base purse.
func _queen_bonus_for(entry_gold: int, base_purse: int) -> int:
	return clampi(floori(entry_gold * 0.20) - base_purse, 0, base_purse)


# Damage and payouts are separate. Both hands of a split share Aurelith's
# first-win limit. Her next form starts a new guard. Hunt keeps its exceptions.
func _take_from_dealer(amount: int, minus_21: bool) -> void:
	if first_guard and _final_table():
		first_guard = false
		if dealer == "queen":
			queen_guard_left = floori(queen_full * 0.5)
		elif not doubled and not minus_21 and _my_total() != 21:
			var cap := maxi(1, ceili(queen_full * 0.5))
			hunt_guard_used = true
			guard_blocked = amount > cap
			amount = mini(amount, cap)
	if queen_guard_left >= 0:
		guard_blocked = guard_blocked or amount > queen_guard_left
		amount = mini(amount, queen_guard_left)
		queen_guard_left -= amount
	dealer_stack = maxi(0, dealer_stack - amount)


# The end of a game, once its hand (or both hands) are paid: the wager, and whether you're out of gold.
func _settle_end() -> void:
	var end_note := _wager_end()
	_rat_collect()
	queen_guard_left = -1
	_ride_deal()
	if end_note != "":
		message += "  " + end_note
	# (Z, 12 Dec: the win badge and its fire should count everything the hand won) the wager's winnings join the count
	if won_last and wager_won_hand > 0:
		_tally_add({"wait": 0.4, "do": "add", "at": _hand_at() + Vector2(-70, -30), "text": Words.t("WAGER +%d") % wager_won_hand, "sum": wager_won_hand})
		wager_won_hand = 0
	if dealer_stack <= 0:
		_talk("out")
	elif won_last and said_t < 4.5 and _teach("won"):
		pass
	elif not won_last and last_how != "push" and _teach("lost"):
		pass
	elif won_last and said_t < 4.5 and (_my_total() == 21 or rng.randf() < 0.4):       # (not over the minus twenty-one line)
		_talk("lose")
	elif not won_last and last_how != "push" and rng.randf() < 0.4:
		_talk("win")
	_queen_check()
	if guard_blocked:
		message += Words.t("  Guard held.")
	if gold <= 0 and not won_last:
		gold = maxi(gold, 0)
		_lep_cash_in()
	if gold <= 0 and not won_last:
		gold = 0
		phase = "over"
		over_at = clock
		new_best = host.record(rounds_done)
		host.sfx("gt_over")


# ---------------------------------------------------------------- the title screen (10 Dec)
# Zachary: "a game start screen with that new music build up like balatro has a cool intro animation and title
# screen", then "a bit more detailed and even a tiny bit longer using the music fade in like balatro ... more details
# in background for magic vibe, some more dings timed with the cards ... a little more epic".
# It runs to the music (audio/music/gloaming_table_title.ogg, six bars of build):
#   bars 1-2   out of the dark: stars, a fae wood's edge, light through the trees; a sigil draws itself, a line
#              and a chime on each beat
#   bars 3-5   the cards fly in, one every two beats, each with a chime a note higher, and circle the sigil;
#              the Fae-and-Fool card last, small, in the middle
#   bar 6      everything quickens: a chime on every beat, then every half beat, the sigil blazing, the room shaking
#   the hit    a gold flash; the cards fan out, the double card lands square and the name slams down
# A click before the hit shows the title at once; a click after it starts the run.
const TITLE_HIT := 18.03               # where the band comes in (tools/dev/gloaming_title_music.py WIND_UP)
const TITLE_BEAT := 0.5606             # the wind-up's beat (107.0 bpm), measured from its onsets back from the hit
const TITLE_ONE := 0.09                # its first beat: TITLE_ONE + 32 beats = TITLE_HIT
# How hard the music hits on each beat of the wind-up (0-32; the onset strength, 1 = the strongest), so the way in
# pulses with it (Zachary, 10 Dec: "it just needs effects timed with music")
const TITLE_ACCENT := [0.33, 0.51, 0.34, 0.52, 0.35, 0.43, 0.4, 0.68, 0.24, 0.6, 0.35, 0.59, 0.33, 0.49, 0.55, 0.79,
	0.52, 0.62, 0.67, 0.58, 0.52, 0.66, 0.8, 1.0, 0.73, 0.69, 0.59, 0.67, 0.54, 0.38, 0.62, 0.89, 0.94]
const TITLE_WORD := "GLIMMERJACK"          # (10 Dec: the game's working name, Zachary's pick)
const TITLE_SCALE := [0, 3, 5, 7, 10, 12, 15, 17, 19, 22, 24]   # C minor pentatonic over C5 (gt_ding's note; the theme is in C minor)
const TITLE_ARRIVE := TITLE_ONE + 16 * TITLE_BEAT       # the first card in (bar 5); one every two beats after
const TITLE_LETTERS := TITLE_BEAT * 1.0                  # the name starts spelling itself a beat after the hit
const TITLE_PORTAL := TITLE_ONE + 14.0 * TITLE_BEAT    # through the way in to the wood (_draw_portal)


# What the title plays, on the music's beats: [seconds, sound, step up TITLE_SCALE (dings), db, an octave down?]
func _title_dings() -> Array:
	var out: Array = []
	var at := func(b: float) -> float: return TITLE_ONE + b * TITLE_BEAT
	for k in 8:                                          # the sigil, a line every two beats over the first four bars
		out.append([at.call(2.0 * k), "gt_ding", k % 6, -17.0 + k * 0.5, true])
	for i in 5:                                          # the cards fly in (the fifth: the double card)
		out.append([at.call(16.0 + 2.0 * i) - 0.12, "gt_card", 0, -6.0, false])
		out.append([at.call(16.0 + 2.0 * i), "gt_ding", 2 + i, -11.0, false])
	out.append([at.call(24.0), "gt_flip", 0, -4.0, false])
	for k in 2:                                          # the last bar: on the beat, then the half beat
		out.append([at.call(28.0 + k), "gt_ding", 5 + k, -10.0, false])
	for k in 4:
		out.append([at.call(30.0 + k * 0.5), "gt_ding", 7 + k, -9.0, false])
		out.append([at.call(30.0 + k * 0.5), "gt_card", 0, -12.0, false])
	out.append([TITLE_HIT, "gt_shuffle", 0, -3.0, false])     # the fan opening as the band comes in
	for i in TITLE_WORD.length():                        # the letters landing
		out.append([TITLE_HIT + TITLE_LETTERS + i * TITLE_BEAT * 0.25, "gt_ding", i % 11, -15.0, false])
	return out


var title_heard := -1.0               # the music time the chimes have been played up to


func _title_sounds() -> void:
	var t := _title_time()
	if t < title_heard - 1.0 or t - title_heard > 0.4:
		title_heard = t                  # (a jump, a skip or the song going round: no burst of chimes)
		return
	for dg in _title_dings():
		if float(dg[0]) > title_heard and float(dg[0]) <= t:
			var pitch := 1.0
			if str(dg[1]) == "gt_ding":
				pitch = pow(2.0, float(TITLE_SCALE[mini(int(dg[2]), TITLE_SCALE.size() - 1)]) / 12.0) * (0.5 if bool(dg[4]) else 1.0)
			else:
				pitch = rng.randf_range(0.92, 1.08)
			host.sfx(str(dg[1]), pitch, float(dg[3]))
	title_heard = t


func _title_time() -> float:
	var t := title_open - 2.0
	var d = host.main.music_director if host.main != null and "music_director" in host.main else null
	if d != null and d.has_method("song_time"):
		var at: float = d.song_time("gloaming_table_title")
		if at >= 0.0:
			t = at
		elif title_open < 2.0:
			t = 0.0                      # (the music is still fading in: wait for it)
	if title_skip:
		t = maxf(t, TITLE_HIT + 0.6)
	return t


func _on_hunt_revealed() -> void:
	host.best["cards_hunt_revealed"] = true
	if host.main != null and host.main.has_method("save_game"):
		host.main.save_game()


func _opening_node() -> Node:
	if opening != null and is_instance_valid(opening):
		return opening
	if not ResourceLoader.exists("res://opening/opening.tscn"):
		return null
	opening = (load("res://opening/opening.tscn") as PackedScene).instantiate()
	opening.set("show_prompt",false)        # no "click to play" in the standalone: the title menu takes its place (Z, 12 Dec)
	var seen := bool(host.best.get("cards_hunt_revealed",false))
	var unlocked := seen or _oath_open() >= 1
	opening.set("hunt_unlocked",unlocked)
	opening.set("hunt_reveal",unlocked)     # the burn plays on every visit to the title once it's unlocked (Z, 12 Dec)
	if unlocked and not seen:
		opening.connect("hunt_revealed",_on_hunt_revealed,CONNECT_ONE_SHOT)
	opening.get_node("Music").bus = "Music"
	host.add_child(opening)
	# the cabinet's own keys and clicks drive it (_title_go). (Turned off after it joins the tree: Godot turns a
	# script's _unhandled_input back on when it's ready, and then a click was seen twice, skipped and then restarted.)
	opening.set_process_unhandled_input(false)
	opening.play_requested.connect(func(): pass)
	opening.leave_requested.connect(func(): pass)
	opening_seen = true
	return opening


func _opening_close() -> void:
	if opening != null and is_instance_valid(opening):
		opening.queue_free()
	opening = null


func _title_go() -> void:
	var op := _opening_node()
	if op != null:
		# as the scene does it: the first press jumps to the finished title, the next one plays
		if float(op.time) < 20.75:
			op.time = 20.75
			op.get_node("Music").play(20.75)
			op.paused = false
			return
		op.get_node("Music").stop()
		_opening_close()
		_to_decks()
		return
	if _title_time() < TITLE_HIT:
		title_skip = true                # the first click shows the title
		host.sfx("gt_sparkle", 1.0, -4.0)
		return
	_to_decks()


# The deck screen: pick the deck for this run (the last one played is picked to start with).
func _open_book() -> void:
	album_focus = ""
	book_origin = phase
	phase = "book"
	if is_instance_valid(opening):
		opening.visible = false
	host.sfx("gt_pack_shake", 1.2, -8.0)


func _close_book() -> void:
	phase = book_origin
	if phase == "title":
		title_skip = true
		if is_instance_valid(opening):
			opening.visible = true
	host.hover = ""


func _to_decks() -> void:
	phase = "decks"
	var last := str(host.best.get("cards_deck", "fair"))
	deck_sel = last if DECKS.has(last) and _deck_open(last) else "fair"
	oath_sel = clampi(int(host.best.get("cards_oath_sel", 0)), 0, _oath_open())
	if _wins() > 0 and not host.best.has("cards_hunt_told"):
		_story_open(HUNT_STORY, HUNT_STORY_FACES, "cards_hunt_told", "On to the Hunt")
	elif _wins() == 0 and not host.best.has("cards_intro_told"):
		_story_open(INTRO_STORY, INTRO_STORY_FACES, "cards_intro_told", "Let's play")
	host.sfx("gt_shuffle", 1.0, -6.0)


func _deck_go() -> void:
	deck_id = deck_sel
	oath = clampi(oath_sel, 0, _oath_open())
	host.best["cards_oath_sel"] = oath
	first_hand.request(self)
	_stat_add("runs")
	host.best["cards_deck"] = deck_id
	_fresh_run()                         # (Sorrel sits down and says hello)
	host.sfx("gt_shuffle", 1.0, -2.0)
	_sparks(felt_at.get_center(), 30, Color("#f0cc60"), 120.0)


func _deck_pick(i: int) -> void:
	var ids: Array = DECKS.keys()
	if i < 0 or i >= ids.size():
		return
	if not _deck_open(str(ids[i])):
		host.sfx("deny")
		return
	if deck_sel == str(ids[i]):
		_deck_go()                       # (a second click on the picked deck plays it)
		return
	deck_sel = str(ids[i])
	host.sfx("gt_flip", 1.0, -6.0)


# Keep the deck badges and Grimoire personal bests separate from shared access.
# A Classic win is 0. A deck with no wins has -1.
func _oath_won(id: String) -> int:
	var won := int(host.best.get("cards_won_" + id, 0)) > 0
	# Up to v18 the Hunt switch also wrote cards_oath_hunt, the Wild Hunt
	# Deck's record. Ignore that preference unless the deck actually won.
	if id == "hunt" and not won:
		return -1
	return clampi(int(host.best.get("cards_oath_" + id, 0 if won else -1)), -1, OATHS.size() - 1)


# Derive this from the existing records so older players keep their progress.
# Only read known deck IDs. A remembered menu selection is never a win.
func _oath_open() -> int:
	var top := 1 if _wins() > 0 else 0
	for id in DECKS:
		top = maxi(top, _oath_won(id) + 1)
	return mini(top, OATHS.size() - 1)


# The Hunt is on (and not yet won: free play after it plays as it always has).
func _hunt() -> bool:
	return oath >= 1


func _hunt_table() -> bool:
	return _hunt() and not house_broken


func _oath_step(d: int) -> void:
	var top := _oath_open()
	var to := clampi(oath_sel + d, 1, top) if oath_sel >= 1 and top >= 1 else 0
	if to == oath_sel:
		host.sfx("deny")
		return
	oath_sel = to
	host.sfx("gt_flip", 0.9 + 0.04 * to, -6.0)


# The Hunt on or off (Z, 12 Dec: "maybe have a checkmark to switch on and off hunt mode but after you defeat classic
# it's auto switched on"). Off is Classic; on goes back to the last oath you swore for the Hunt.
func _hunt_toggle() -> void:
	var top := _oath_open()
	if top < 1:
		host.sfx("deny")
		return
	if oath_sel >= 1:
		host.best["cards_hunt_choice"] = oath_sel
		oath_sel = 0
	else:
		var last := int(host.best.get("cards_hunt_choice", host.best.get("cards_oath_hunt", 1)))
		oath_sel = clampi(last, 1, top)
	host.sfx("gt_flip", 1.0, -5.0)


# Sorrel tells you about the Hunt, once, the first time you're back at the decks after a win (Z, 12 Dec: "a
# cutscene after you win the first time of Sorrel explaining what hunt mode is, maybe a line about if you defeat the
# hunt you can leave the realm... maybe I'll join you").
const RIDER_STORY := [
	"Hear those hooves, love? The Wild Hunt is 24 deals behind you. Watch the road above. If they catch you, it's over.",
	"At tables 4, 5 and 7, they gain one step per deal. Even a split counts just once. Take your time in the Market.",
	"Clear a table to gain 4 deals. They wait at the next boss, and beating her still earns you 4. Get past table 7 and you're safe.",
	"Pick False Trail from the Charm pack. When the horn sounds at 6 deals or fewer, use it once to push them back a tile. That's 8 deals!",
]
const RIDER_FACES := ["fidget", "talking", "happy", "victory"]
const RIDER_KEY := "cards_riders_told"


func _rider_lesson() -> bool:
	return phase == "sweep" and hunt_story >= 0 and story_key == RIDER_KEY


func _warn_riders() -> void:
	if phase != "bet" or not _riding() or ride_left != RIDE_WARN or ride_from <= RIDE_WARN:
		return
	var ready := _can_throw_trail() and held.any(func(h): return h.id == "false_trail")
	said = Words.t("Six deals left! Use False Trail now to gain eight.") if ready else Words.t("Hear the horn? Six deals left. Empty my purse to gain four.")
	said_t = 7.0
	var before := rng.state
	_voice(said, 0.1)
	rng.state = before


const HUNT_STORY := [
	"You did it. The Gilded Queen is gone, and your name is yours again. But the realm doesn't let go that easily.",
	"Now the Wild Hunt rides. Bankrupt every dealer to move on, and whatever you lose refills her purse. Purses grow at every table.",
	"Bosses guard tables 3, 6 and 8. After the first boss, watch the road above. I'll show you how to shake the riders.",
	"Beat the Hunt and the way out of the realm opens. You could leave this place for good... and maybe I'll join you.",
]
# Sorrel's welcome on the very first visit to the deck screen (Z, 12 Dec: "for first time runs Sorrel should talk
# you through the rules and objective, a little tutorial"). Her table tips (LESSONS) still teach the rest in play.
const INTRO_STORY := [
	"Welcome to the Gloaming, stranger. I'm Sorrel. I deal the first table, and I'll be gentle.",
	"Queen Aurelith took your name when you wandered in. Without it, you can never leave the realm.",
	"Ten dealers sit between you and her. At each table, last five games, or empty her purse sooner for a big prize.",
	"Your fairy gold is your life: run out and it's over. Between tables, spend it at the market on patrons, spells and charms.",
	"Beat the Queen and your name is yours again. Now pick a deck and sit with me. I'll show you the rest as we play.",
]
const INTRO_STORY_FACES := ["happy", "talking", "fidget", "talking", "happy"]
var hunt_story := -1                 # the page of Sorrel's telling that's up (-1: none); which telling is story_lines
var hunt_story_t := 0.0
var story_lines: Array = []
var story_faces: Array = []
var story_key := ""
var story_end := ""


func _story_open(lines: Array, faces: Array, key: String, end: String) -> void:
	story_lines = lines
	story_faces = faces
	story_key = key
	story_end = end
	hunt_story = 0
	hunt_story_t = clock
	_story_say()
# (Z: "can she have expressions in the window") each line's face from her portrait sheet: it plays once, then she
# talks a moment, then idles
const HUNT_STORY_FACES := ["victory", "talking", "fidget", "happy"]
var sorrel_pic: Texture2D = null     # (kept: loading it each frame draws white)


func _hunt_story_next() -> void:
	hunt_story += 1
	hunt_story_t = clock
	host.sfx("gt_flip", 1.1, -6.0)
	if hunt_story >= story_lines.size():
		hunt_story = -1
		host.best[story_key] = 1
	_story_say()


# (Z, 12 Dec: speaking sounds for Sorrel's tellings) each page said in her own voice, pitched to the face she pulls;
# a page turned early cuts the last one short
const STORY_MOOD := {"happy": 1.04, "victory": 1.07, "fidget": 0.95, "talking": 1.0}


func _story_say() -> void:
	sounds_due = sounds_due.filter(func(d): return str(d[1]) != "gt_v_sorrel")
	if hunt_story < 0 or hunt_story >= story_lines.size():
		return
	var before := rng.state
	var face := str(story_faces[hunt_story]) if hunt_story < story_faces.size() else "talking"
	_voice_as("sorrel", "sorrel", str(story_lines[hunt_story]), 0.15, float(STORY_MOOD.get(face, 1.0)), 16)
	if story_key == RIDER_KEY:
		rng.state = before  # Voice timing must never reroll the reward.


func _draw_hunt_story(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	cv.draw_rect(host.modal_bounds(felt), Color(0.04, 0.02, 0.08, 0.72))
	var face := "story" if host.touch else "label"
	var gap := 23.0 if host.touch else 13.0
	var size := Vector2(380, 148)
	if host.touch:
		size.x = minf(felt.size.x - 36, 600)
		# Size the plate once for the longest page so Next stays under the finger.
		size.y = 188
		for line in story_lines:
			size.y = maxf(size.y, 74 + gap * host.lines(size.x - 140, str(line), face))
	var r := Rect2(felt.get_center() - size * 0.5, size)
	r.position = r.position.round()
	# (Z: "can it have the art like the rest of the UI") the run record's gem-cornered frame, her picture in a
	# gold rim, and her name on a plate cut from the button art
	_af_frame(r, host.GOLD, true)
	if sorrel_pic == null:
		sorrel_pic = _texture("res://art/arcade/dealers/sorrel/portrait.png")
	var pic: Texture2D = sorrel_pic
	var pr := Rect2(r.position + Vector2(12, 12), Vector2(96, 96))
	cv.draw_rect(pr.grow(2), Color("#080611"))
	cv.draw_rect(pr.grow(1), Color(host.GOLD, 0.7))
	cv.draw_rect(pr, Color("#2a1f45"))
	if pic != null:
		var cell := _portrait_cell("sorrel", str(story_faces[hunt_story]), clock - hunt_story_t)
		cv.draw_texture_rect_region(pic, pr, Rect2(cell * 128, Vector2(128, 128)))
	UiFrames.nine(cv, "portrait_frame", pr.grow(4))         # (Z's portrait frame over the gold rim)
	TableButtons._part(cv, Vector2(pr.get_center().x - 36, pr.end.y + 6), int(TableButtons.ORIGINS[72]), 0, 72, 20)
	host.txt_c(pr.get_center().x, pr.end.y + (5 if host.touch else 7), "Sorrel", "read" if host.touch else "label", host.GOLD)
	host.wrap(Vector2(r.position.x + 122, r.position.y + 16), r.size.x - (140 if host.touch else 136), str(story_lines[hunt_story]), face, host.IVORY, gap)
	for i in story_lines.size():
		cv.draw_rect(Rect2(Vector2(r.position.x + 122 + i * 10, r.end.y - 16), Vector2(6, 2)), host.GOLD if i <= hunt_story else host.MUTED)
	var button := Vector2(144, 40) if host.touch else Vector2(100, 20)
	TableButtons.draw(host, clock, "hunt_story", Rect2(r.end - Vector2(12, 12) - button, button), "Next" if hunt_story < story_lines.size() - 1 else story_end, true)


# Which cell of a dealer's portrait sheet (128 x 128, same rows and timing as her table sheet) to show, t seconds
# into a face: the face plays once (or a while, if it loops), then she talks for a moment, then idles.
func _portrait_cell(id: String, face: String, t: float) -> Vector2:
	var clips: Dictionary = DealerTiming.DEALERS.get(id, {}).get("clips", {})
	if clips.is_empty():
		return Vector2.ZERO
	var order: Array = [[face, 2.2 if face == "talking" else -1.0], ["talking", 1.6 if face != "talking" else 0.0], ["idle", 1e9]]
	for step in order:
		var form := _queen_form() + "_" if id == "queen" else ""
		var c: Array = clips.get(form + str(step[0]), clips.get(form + "idle", []))
		if c.is_empty():
			continue
		var cols: int = DealerTiming.DEALERS[id].get("cols", 16)
		var durs: Array = c[2]
		var total := 0.0
		for d in durs:
			total += float(d)
		var span: float = float(step[1]) if float(step[1]) >= 0.0 else total
		if t < span or str(step[0]) == "idle":
			var tt := fmod(t, total)
			for i in durs.size():
				tt -= float(durs[i])
				if tt < 0.0:
					return Vector2(i % cols, int(c[0]) + i / cols)
			return Vector2((durs.size() - 1) % cols, int(c[0]) + (durs.size() - 1) / cols)
		t -= span
	return Vector2.ZERO


# Does this run's oath include rule k?
func _oath(k: int) -> bool:
	return oath >= k


func _oath_purse(p: int) -> int:
	if _oath(2):
		p = ceili(p * 1.25)
	if _oath(6) and (dealer == "queen" or boss != ""):
		p = ceili(p * 1.5)
	return p


func _cut_at() -> int:
	return CUT_AT


func _draw_title(area: Rect2) -> void:
	if _opening_node() != null:
		return                           # (the opening scene draws over the whole cabinet)
	var cv: CanvasItem = host.canvas
	var t := _title_time()
	var c := area.get_center() + Vector2(0, -4)
	var hit_age := t - TITLE_HIT
	var landed := hit_age >= 0.0
	var build := clampf(t / TITLE_HIT, 0.0, 1.0)
	var dawn := clampf(t / (TITLE_BEAT * 16.0), 0.0, 1.0)           # out of the dark over the first four bars
	var last_bar := clampf((t - (TITLE_HIT - TITLE_BEAT * 4.0)) / (TITLE_BEAT * 4.0), 0.0, 1.0)
	var beat_k := fposmod(t - TITLE_ONE, TITLE_BEAT) / TITLE_BEAT
	var after := maxf(0.0, 1.0 - hit_age / 1.2) if landed else 0.0
	if title_cards.is_empty():
		# Match the opening fan even if the title scene is unavailable.
		title_cards = [_card(1, 0), _card(13, 1), _card(12, 2), _card(7, 3)]
	if title_card == null:
		title_card = _texture("res://art/arcade/title/fae_fool.png")
	if title_art.is_empty():
		for part_ in ["sky", "hill", "trees_back", "trees_front", "logo"]:
			title_art[part_] = _texture("res://art/arcade/title/%s.png" % part_)
	# the camera: a slow push in towards the hollow hill's door over the wind-up (each layer by its own depth)
	var zoom := 1.0 + 0.22 * pow(build, 1.5)
	var hill_y := area.end.y - 62.0
	var hx := area.position.x + area.size.x * 0.74
	var door_at := Vector2(hx, hill_y - 12)
	# the door: it opens wide on the hit
	var door_open := 0.0
	if landed:
		door_open = maxf(door_open, 1.0 - 0.4 * clampf(hit_age / 1.5, 0.0, 1.0))
	var shake := Vector2.ZERO
	if not landed and last_bar > 0.0:
		shake = Vector2(sin(t * 21.0), cos(t * 17.0)) * 1.2 * last_bar * last_bar
	elif landed and hit_age < 0.35:
		shake = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * roundf(4.0 * (1.0 - hit_age / 0.35))
	# the sky: night violet, a dusk glow low down that rises with the build
	cv.draw_rect(area, Color("#08060f"))
	if title_art["sky"] != null:
		cv.draw_texture_rect(title_art["sky"], area, false, Color(1, 1, 1, 0.2 + 0.8 * dawn))
	var glow := (0.15 + 0.55 * build) * dawn + 0.35 * after + (0.15 if landed else 0.0)
	for k in 16:
		var h := area.size.y / 16.0
		var a := glow * pow(k / 15.0, 1.6) * 0.32
		cv.draw_rect(Rect2(area.position.x, area.position.y + k * h, area.size.x, h + 1), Color(0.45, 0.2, 0.6, a))
	# stars, twinkling in as it dawns
	for i in 70:
		var sx := fposmod(float(i) * 131.7, area.size.x)
		var sy := fposmod(float(i) * 71.3, area.size.y * 0.7)
		var tw := 0.4 + 0.6 * maxf(0.0, sin(t * (1.0 + float(i % 4) * 0.6) + i))
		var on := clampf(dawn * 1.6 - float(i % 9) / 9.0, 0.0, 1.0)
		var big := 1 if i % 11 != 0 else 2
		cv.draw_rect(Rect2(area.position.x + sx, area.position.y + sy, big, big), Color(0.95, 0.9, 1.0, tw * on * 0.8))
	# after the title lands: cards drifting up through the sky, swaying side to side and tumbling over as they go
	# (face, back, face), the far ones small, slow and dim, the near ones bigger and quicker (Zachary, 10 Dec: "more
	# movement animation of the title loop of some of the background cards")
	if landed:
		var come := clampf(hit_age / 1.5, 0.0, 1.0)
		for i in 11:
			var near := float((i * 7) % 4) / 3.0                         # 0 far .. 1 near
			var size := lerpf(0.55, 1.1, near)
			var fx0 := area.position.x + 24.0 + fposmod(float(i) * 59.0, area.size.x - 48.0) + sin(t * (0.35 + 0.1 * near) + i * 1.3) * (10.0 + 16.0 * near)
			var fy0 := area.end.y + 30.0 - fposmod(hit_age * lerpf(8.0, 22.0, near) + float(i) * 53.0, area.size.y + 70.0)
			if fy0 < area.position.y + 26.0:
				continue
			var tumble := cos(t * lerpf(0.5, 1.1, near) + i * 2.1)       # end over end: the card's width
			var rot := sin(t * 0.3 + i) * 0.5 + t * 0.12 * (1.0 if i % 2 == 0 else -1.0)
			cv.draw_set_transform(Vector2(fx0, fy0), rot, Vector2(size * maxf(0.08, absf(tumble)), size))
			_draw_card(title_cards[i % title_cards.size()], Vector2(-15, -21), tumble < 0.0)
			cv.draw_colored_polygon(host.cut_rect(Rect2(-16, -22, 32, 44), 3), Color(0.05, 0.03, 0.1, (0.75 - 0.35 * near) * come + (1.0 - come)))
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# light through the trees: slanted shafts, swaying
	for i in 5:
		var x0 := area.position.x + 70.0 + i * 120.0 + sin(t * 0.5 + i) * 10.0
		var wv := 26.0 + 10.0 * float(i % 3)
		var a := (0.04 + 0.05 * build) * dawn * (0.7 + 0.3 * sin(t * 0.9 + i * 2.0)) + 0.06 * after
		cv.draw_colored_polygon(PackedVector2Array([Vector2(x0, area.position.y), Vector2(x0 + wv, area.position.y),
			Vector2(x0 + wv - 140, area.end.y), Vector2(x0 - 140, area.end.y)]), Color(0.85, 0.75, 1.0, a))
	# the sigil: a square and a diamond (an eight-pointed star) and a diamond inside. (Zachary, 10 Dec: the two squares
	# being drawn felt like waiting on them, "the most boring part".) Now it traces itself in one smooth sweep as you
	# come through the way in, both shapes at once; light runs round its edges, quicker as the build goes; each card
	# that comes out of the gate lights one of its runes; in the last bar it draws in on the gate, feeding it, and on
	# the hit it is flung back out with the burst.
	var sweep := clampf((t - (TITLE_PORTAL - TITLE_BEAT)) / (TITLE_BEAT * 3.0), 0.0, 1.0)
	sweep = sweep * sweep * (3.0 - 2.0 * sweep)
	var shrink := 1.0
	if not landed:
		var lb := last_bar * last_bar * (3.0 - 2.0 * last_bar)
		shrink = 1.0 - 0.72 * lb
	else:
		var back := clampf(hit_age / 0.9, 0.0, 1.0)
		shrink = lerpf(0.28, 1.0, 1.0 - pow(1.0 - back, 3.0))
	var r := 96.0 * shrink
	var sq := [c + Vector2(-r * 0.7, -r * 0.7), c + Vector2(r * 0.7, -r * 0.7), c + Vector2(r * 0.7, r * 0.7), c + Vector2(-r * 0.7, r * 0.7)]
	var dm := [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]
	var sig := (0.3 + 0.35 * build + 0.35 * last_bar) * (1.0 - 0.7 * float(landed)) + 0.3 * after
	var shapes := [sq, [dm[0], dm[3], dm[2], dm[1]]]       # the diamond runs the other way round
	for si in 2:
		var pts: Array = shapes[si]
		# traced in: each side in turn, the pen at its tip
		for k in 4:
			var part := clampf(sweep * 4.0 - k, 0.0, 1.0)
			if part <= 0.0:
				continue
			var p0: Vector2 = pts[k] + shake
			var p1: Vector2 = (pts[k] as Vector2).lerp(pts[(k + 1) % 4], part) + shake
			cv.draw_line(p0, p1, Color(0.55, 0.35, 0.85, sig * 0.6), 3.0)
			cv.draw_line(p0, p1, Color(0.95, 0.82, 0.45, sig), 1.0)
			if part < 1.0:
				cv.draw_rect(Rect2(p1 - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.95, 0.8, 0.9))
		# light running round the edges: two comets on each shape, a short trail behind each
		if sweep >= 1.0:
			var run := 0.10 * t + 0.9 * pow(build, 3.0) + 0.5 * last_bar
			for q in 2:
				for tr in 6:
					var ph := fposmod(run * (1.0 if si == 0 else -1.0) * 1.0 + q * 0.5 - (tr * 0.012 if si == 0 else -tr * 0.012), 1.0) * 4.0
					var side := int(ph) % 4
					var at: Vector2 = (pts[side] as Vector2).lerp(pts[(side + 1) % 4], ph - floorf(ph)) + shake
					var ca := (1.0 - tr / 6.0) * (0.5 + 0.5 * sig) * (1.0 - 0.6 * float(landed))
					var sz := 2.0 if tr == 0 else 1.0
					cv.draw_rect(Rect2(at - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(1.0, 0.92, 0.7, ca))
	if sweep >= 1.0:
		var ir := r * 0.38 * (1.0 + 0.04 * _swell(t))
		cv.draw_polyline(PackedVector2Array([c + Vector2(0, -ir), c + Vector2(ir, 0), c + Vector2(0, ir), c + Vector2(-ir, 0), c + Vector2(0, -ir)]), Color(0.95, 0.82, 0.45, sig * 0.8), 1.0)
	# the runes at the eight points: each lit by a card coming out of the gate (the last two in the last bar)
	for k in 8:
		var lit_at := TITLE_ARRIVE + k * TITLE_BEAT * 2.0
		var lit := clampf((t - lit_at) / 0.4, 0.0, 1.0)
		var on := sweep * (0.18 + 0.82 * lit)
		if on <= 0.01:
			continue
		var at: Vector2 = (sq[k / 2] if k % 2 == 0 else dm[k / 2]) + shake
		var fl := 0.75 + 0.25 * sin(t * 2.0 + k * 1.7)
		if lit > 0.0 and lit < 1.0:
			var gr_ := 6.0 + 8.0 * lit
			cv.draw_polyline(PackedVector2Array([at + Vector2(0, -gr_), at + Vector2(gr_, 0), at + Vector2(0, gr_), at + Vector2(-gr_, 0), at + Vector2(0, -gr_)]), Color(1.0, 0.9, 0.6, (1.0 - lit) * 0.8), 1.0)
		_rune(at, k, Color(0.95, 0.82, 0.45, minf(1.0, on * fl * (sig + 0.4 * lit))))
	# the pulse: a diamond out from the middle on every beat once the cards are in (slower after the hit)
	var pk := fposmod(t - TITLE_ONE, TITLE_BEAT * (4.0 if landed else 1.0)) / (TITLE_BEAT * (4.0 if landed else 1.0))
	if t > TITLE_PORTAL:
		var rad := 18.0 + pk * (110.0 + 140.0 * build)
		var pa := (1.0 - pk) * (0.25 + 0.45 * build) * (0.5 if landed else 0.8)
		var nb := int(floorf((t - TITLE_ONE) / TITLE_BEAT))
		_frame(c, rad, Color("#b995e8") if nb % 2 == 0 else Color("#f0cc60"), pa, 1.0 + pk, nb)
	# far off: the hollow hill, where the Fair Folk keep their casino, its door lit and windows glowing
	_cam(door_at, 1.0 + (zoom - 1.0) * 0.5, shake * 0.5)
	var hill_tex: Texture2D = title_art["hill"]
	if hill_tex != null:
		# painted: its door (bottom middle, a fifth of the way up) set where the drawn door stands
		var hw_ := 300.0
		var hh_ := hw_ * hill_tex.get_height() / hill_tex.get_width()
		cv.draw_texture_rect(hill_tex, Rect2(hx - hw_ / 2.0, hill_y - 12.0 + 0.2 * hh_ - hh_, hw_, hh_), false, Color(1, 1, 1, 0.3 + 0.7 * dawn))
	else:
		_draw_hill(hx, hill_y)
	var door := minf(1.0, (0.5 + 0.5 * build) * dawn + 0.4 * after + door_open)
	var dw := 4.0 + 5.0 * door_open
	var drawn_door := hill_tex == null          # the painted hill has its own door (Zachary, 11 Dec: the drawn one didn't match)
	if drawn_door:
		cv.draw_colored_polygon(PackedVector2Array([Vector2(hx - 4, hill_y - 18), Vector2(hx, hill_y - 24), Vector2(hx + 4, hill_y - 18),
			Vector2(hx + 4, hill_y - 6), Vector2(hx - 4, hill_y - 6)]), Color("#2a1030"))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(hx - dw, hill_y - 18), Vector2(hx, hill_y - 18 - dw * 1.5), Vector2(hx + dw, hill_y - 18),
			Vector2(hx + dw, hill_y - 6), Vector2(hx - dw, hill_y - 6)]).slice(0, 5) if door_open > 0.0 else PackedVector2Array([Vector2(hx - 4, hill_y - 18), Vector2(hx, hill_y - 24), Vector2(hx + 4, hill_y - 18),
			Vector2(hx + 4, hill_y - 6), Vector2(hx - 4, hill_y - 6)]), Color(1.0, 0.78, 0.4, door))
	if door_open > 0.0:
		# light spilling out of the open door, up across the sky
		cv.draw_colored_polygon(PackedVector2Array([Vector2(hx - dw, hill_y - 16), Vector2(hx + dw, hill_y - 16), Vector2(hx + 40, hill_y - 170), Vector2(hx - 70, hill_y - 170)]),
			Color(1.0, 0.82, 0.5, 0.07 * door_open))
	if drawn_door:
		cv.draw_colored_polygon(PackedVector2Array([Vector2(hx - 10, hill_y - 6), Vector2(hx + 10, hill_y - 6), Vector2(hx + 22, hill_y + 4), Vector2(hx - 22, hill_y + 4)]), Color(1.0, 0.78, 0.4, door * 0.25))
	for wnd in ([] if hill_tex != null else [Vector2(-34, -30), Vector2(26, -36), Vector2(52, -22)]):
		var fl := 0.6 + 0.4 * sin(t * 2.3 + wnd.x)
		cv.draw_rect(Rect2(hx + wnd.x, hill_y + wnd.y, 2, 3), Color(1.0, 0.85, 0.5, door * fl))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# fae lanterns drifting over the wood: small diamonds of light, bobbing, each on its own string of glow
	for i in 7:
		var on := clampf(dawn * 1.5 - float(i) / 10.0, 0.0, 1.0)
		var lx := area.position.x + fposmod(40.0 + i * 89.0 + t * (3.0 + i % 3), area.size.x)
		var ly := area.end.y - 110.0 - float(i % 4) * 22.0 + sin(t * 0.8 + i * 1.9) * 5.0
		var lc: Color = [Color(1.0, 0.75, 0.4), Color(0.75, 0.6, 1.0), Color(0.55, 1.0, 0.8)][i % 3]
		var lg := (0.55 + 0.25 * sin(t * 2.0 + i)) * on
		cv.draw_colored_polygon(PackedVector2Array([Vector2(lx, ly - 7), Vector2(lx + 5, ly), Vector2(lx, ly + 7), Vector2(lx - 5, ly)]), Color(lc, lg * 0.18))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(lx, ly - 3), Vector2(lx + 2, ly), Vector2(lx, ly + 3), Vector2(lx - 2, ly)]), Color(lc, lg))
		cv.draw_line(Vector2(lx, ly + 3), Vector2(lx, ly + 7), Color(lc, lg * 0.4), 1.0)
	# petals and leaves falling slowly, turning
	for i in 14:
		var on := clampf(dawn * 2.0 - float(i % 5) / 5.0, 0.0, 1.0)
		var py_ := area.position.y + fposmod(float(i) * 47.0 + t * (9.0 + i % 4 * 3.0), area.size.y)
		var px_ := area.position.x + fposmod(float(i) * 113.0 + sin(t * 0.9 + i) * 18.0 + t * 5.0, area.size.x)
		var pcol: Color = Color("#f3b8d0") if i % 3 != 0 else Color("#e0b546")
		var flip_ := sin(t * 3.0 + i) > 0.0
		cv.draw_rect(Rect2(px_, py_, 2 if flip_ else 1, 1 if flip_ else 2), Color(pcol, 0.7 * on))
	# the wood's edge: two rows of angular trees and toadstools, the far one paler
	for row in 2:
		_cam(door_at, 1.0 + (zoom - 1.0) * (0.8 if row == 0 else 1.4), shake)
		var strip: Texture2D = title_art["trees_back" if row == 0 else "trees_front"]
		if strip != null:
			# painted: the strip laid along the bottom, repeated across
			var sw_ := area.size.x
			var sh_ := sw_ * strip.get_height() / strip.get_width()
			var sx_ := area.position.x - 60.0
			while sx_ < area.end.x + 60.0:
				cv.draw_texture_rect(strip, Rect2(sx_, area.end.y + (10.0 if row == 0 else 26.0) - sh_, sw_, sh_), false)
				sx_ += sw_
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		var col := Color("#1a1030") if row == 0 else Color("#0c0818")
		var base := area.end.y - (34.0 if row == 0 else 14.0)
		var x := area.position.x - 60.0
		var i := 0
		while x < area.end.x + 60.0:
			var hgt := 30.0 + float((i * 37 + row * 11) % 5) * 9.0 - row * 6.0
			var wdt := 18.0 + float((i * 13) % 3) * 6.0
			if (i + row) % 4 == 3:
				# a toadstool: a slanted cap on a stem (no curves)
				cv.draw_rect(Rect2(x + wdt / 2.0 - 2, base - 12, 4, 13), col)
				cv.draw_colored_polygon(PackedVector2Array([Vector2(x, base - 11), Vector2(x + 5, base - 17), Vector2(x + wdt - 5, base - 17), Vector2(x + wdt, base - 11)]), col)
				if row == 0:
					cv.draw_rect(Rect2(x + 6, base - 15, 1, 1), Color(0.9, 0.6, 1.0, 0.5 * dawn))
			else:
				cv.draw_colored_polygon(PackedVector2Array([Vector2(x, base), Vector2(x + wdt / 2.0, base - hgt), Vector2(x + wdt, base)]), col)
				cv.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, base - hgt * 0.45), Vector2(x + wdt / 2.0, base - hgt * 1.1), Vector2(x + wdt - 3, base - hgt * 0.45)]), col)
			x += wdt - 2.0
			i += 1
		cv.draw_rect(Rect2(area.position.x - 40, base, area.size.x + 80, area.end.y - base + 40), col)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# mist through the trees, drifting in long bands
	for i in 3:
		var my := area.end.y - 52.0 + i * 13.0
		var mx := fposmod(t * (6.0 + i * 3.0) + i * 140.0, 260.0) - 260.0
		var ma := (0.05 + 0.03 * i) * dawn
		var xx := area.position.x + mx
		while xx < area.end.x:
			cv.draw_colored_polygon(PackedVector2Array([Vector2(xx, my), Vector2(xx + 90, my - 4), Vector2(xx + 200, my), Vector2(xx + 110, my + 5)]), Color(0.8, 0.75, 0.95, ma))
			xx += 260.0
	# fireflies, drifting on their own paths with short trails
	for i in 18:
		var on := clampf(dawn * 2.0 - float(i % 6) / 6.0, 0.0, 1.0)
		if on <= 0.0:
			continue
		for tr in 3:
			var tt := t - tr * 0.08
			var fx_ := area.position.x + fposmod(float(i) * 61.0 + sin(tt * (0.3 + i * 0.03) + i) * 60.0 + tt * 4.0, area.size.x)
			var fy_ := area.end.y - 60.0 - fposmod(float(i) * 23.0, 140.0) + sin(tt * (0.7 + float(i % 3) * 0.2) + i * 2.0) * 14.0
			var br := (0.5 + 0.5 * sin(t * 3.0 + i)) * on * (1.0 - tr * 0.35)
			# in the last bar they gather round the sigil in a diamond, faster and tighter; on the hit they scatter
			var ang_ := tt * (1.5 + 3.0 * last_bar) + float(i) * TAU / 18.0
			var dv := Vector2(cos(ang_), sin(ang_))
			dv /= absf(dv.x) + absf(dv.y)
			var ring := c + dv * Vector2(110.0, 80.0) * (1.0 - 0.35 * last_bar)
			var pull := last_bar * last_bar
			if landed:
				var out_ := clampf(hit_age / 1.4, 0.0, 1.0)
				ring = c + dv * Vector2(110.0, 80.0) * (0.65 + 2.5 * out_)
				pull = 1.0 - out_
			var fp := Vector2(fx_, fy_).lerp(ring, pull)
			cv.draw_rect(Rect2(fp.x, fp.y, 1 if tr > 0 else 2, 1 if tr > 0 else 2), Color(0.85, 1.0, 0.6, minf(1.0, br + pull * 0.4)))
	if t >= TITLE_PORTAL:
		_draw_gate(c + shake, t, hit_age, landed)       # (before then the way in draws it, over the dark)
	# the cards: each flies in on its beat and circles the sigil, quicker as the build goes; on the hit, out to a fan
	var n := title_cards.size()
	var spin_all := 0.35 * t + 1.2 * TITLE_HIT * pow(build, 6.0)
	for i in n:
		var arrive := TITLE_ARRIVE + i * TITLE_BEAT * 2.0
		if t < arrive:
			continue
		var pos: Vector2
		var ang: float
		if not landed:
			var th := spin_all + float(i) * TAU / n
			var dist := lerpf(150.0, 40.0, last_bar * last_bar)
			var orbit := c + Vector2(cos(th) * 1.25, sin(th) * 0.55) * dist
			var fly := clampf((t - arrive) / 0.45, 0.0, 1.0)
			var fly_e := 1.0 - pow(1.0 - fly, 3.0)
			pos = c.lerp(orbit, fly_e) + Vector2(0, -40.0 * sin(fly * PI))      # out of the gate, in an arc
			ang = th * 0.5 + (1.0 - fly) * 6.0
			if fly < 1.0 or t - arrive < 0.6:
				var flash := maxf(0.0, 1.0 - (t - arrive - 0.45) / 0.3)
				if fly >= 1.0 and flash > 0.0 and rng.randf() < 0.6:
					_sparks(pos, 3, Color("#f0cc60"), 70.0)
		else:
			var e := 1.0 - pow(1.0 - clampf(hit_age / 0.45, 0.0, 1.0), 3.0)
			# spread wide enough that all four show either side of the double jack
			var off := float(i) - (n - 1) / 2.0
			var fan := off * 0.3
			var home := c + Vector2(signf(off) * (absf(off) * 44.0 + 40.0), -50.0 + absf(off) * 10.0 + 4.0 + sin(t * 1.6 + i) * 2.0)
			pos = c.lerp(home, e)
			ang = lerpf(0.0, fan, e) + sin(t * 1.3 + i * 0.7) * 0.03
			# a wave along the fan every four beats: each card in turn hops up and tips out
			var wave := fposmod(hit_age - 1.0 - float(i) * TITLE_BEAT * 0.5, TITLE_BEAT * 4.0) / (TITLE_BEAT * 0.9)
			if hit_age > 1.0 and wave < 1.0:
				var hop := sin(wave * PI)
				pos += Vector2(sin(fan) * 6.0, -9.0) * hop
				ang += fan * 0.4 * hop
		var grow := 1.6
		var turn := 1.0
		if landed and hit_age > 3.0:
			# every sixteen beats the fan turns over, card by card, and back again
			var into := fposmod(hit_age - 3.0 - float(i) * TITLE_BEAT * 0.5, TITLE_BEAT * 16.0)
			if into < TITLE_BEAT * 3.0:
				turn = cos(clampf(into / (TITLE_BEAT * 3.0), 0.0, 1.0) * TAU)
		if not landed:
			grow = lerpf(0.15, 1.6, clampf((t - arrive) / 0.45, 0.0, 1.0))      # small in the gate, full size here
		cv.draw_set_transform(pos + shake, ang, Vector2(grow * maxf(0.06, absf(turn)), grow))
		_draw_card(title_cards[i], Vector2(-15, -21), (not landed and i % 2 == 1) or turn < 0.0)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the Fae and the Fool: in last, small and spinning in the middle, growing; square on the hit; then every eight
	# beats it turns end over end, so the Fool is up a while, then the Fae again (Zachary, 10 Dec: "a duel card like
	# how they have a top and bottom on top a fae and on the bottom a fool")
	var card_in := TITLE_ARRIVE + 4 * TITLE_BEAT * 2.0
	if title_card != null and t > card_in:
		var spin := 0.0
		var k := clampf((t - card_in) / (TITLE_HIT - card_in), 0.0, 1.0)
		var big := 0.3 + 1.2 * k * k
		var at := c + Vector2(0, -52)
		if not landed:
			spin = pow(1.0 - k, 2.0) * TAU * 3.0
			at = c.lerp(at, k)
		else:
			big = 1.5 + 0.4 * maxf(0.0, 1.0 - hit_age / 0.25)
			var cycle := TITLE_BEAT * 8.0
			var turns := floorf(maxf(0.0, hit_age - 2.0) / cycle)
			var into := fposmod(maxf(0.0, hit_age - 2.0), cycle)
			var turning := clampf((into - (cycle - 0.5)) / 0.5, 0.0, 1.0) if hit_age > 2.0 else 0.0
			spin = PI * (turns + (1.0 - pow(1.0 - turning, 3.0)))
			at.y += sin(t * 1.4) * 2.0
		if landed:
			at.y += sin(t * 0.7) * 2.0                                       # a slow sway on top of the bob
			spin += sin(t * 0.9) * 0.04
		cv.draw_set_transform(at + shake, spin, Vector2(big, big))
		cv.draw_colored_polygon(host.cut_rect(Rect2(-29, -39, 60, 84), 5), Color(0, 0, 0, 0.45))
		var halo := (0.25 + 0.15 * sin(t * 3.0)) if landed else 0.5 * last_bar
		if halo > 0.0:
			cv.draw_colored_polygon(host.cut_rect(Rect2(-33, -45, 66, 90), 7), Color(0.94, 0.8, 0.38, halo))
		cv.draw_texture_rect(title_card, Rect2(-30, -42, 60, 84), false)
		if landed:
			# a shine across the face: it sweeps by every few seconds
			var sx := -60.0 + 120.0 * fposmod((hit_age + 0.4) / 3.6, 1.0)
			var band := PackedVector2Array()
			for v in [Vector2(sx, -40), Vector2(sx + 9, -40), Vector2(sx - 15, 40), Vector2(sx - 24, 40)]:
				band.append(Vector2(clampf(v.x, -26.0, 26.0), v.y))
			if band[1].x - band[0].x > 0.5 or band[2].x - band[3].x > 0.5:
				cv.draw_colored_polygon(band, Color(1.0, 0.98, 0.9, 0.22))
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the flash on the hit
	if landed and hit_age < 0.5:
		cv.draw_rect(area, Color(1.0, 0.9, 0.6, 0.7 * (1.0 - hit_age / 0.5)))
	if landed and hit_age < 0.05:
		for k in 8:
			_sparks(c + Vector2(0, -20), 12, [Color("#f0cc60"), Color("#b995e8"), Color("#7fd6b4")][k % 3], 160.0)
	if not landed:
		_draw_fx()
		if t < TITLE_PORTAL:
			_draw_portal(area, c, t)
		return
	# the name: the letters drop in one at a time on the music's sixteenths, each landing with a bounce and a tick
	# up the scale; then a ripple runs along it now and then
	var w: float = host.width(TITLE_WORD, "strong")
	var top := c.y + 40.0
	var logo: Texture2D = title_art["logo"]
	if logo != null:
		# painted: the whole name drops in on the beat with a bounce (the letter chimes still play)
		var lw := minf(280.0, 64.0 * logo.get_width() / logo.get_height())
		var lh := lw * logo.get_height() / logo.get_width()
		var dt := hit_age - TITLE_LETTERS
		var fall := clampf((dt + 0.25) / 0.25, 0.0, 1.0)
		var dy := -80.0 * (1.0 - fall) * (1.0 - fall) - (6.0 * sin(clampf(dt / 0.3, 0.0, 1.0) * PI) if dt > 0.0 else 0.0)
		if dt > -0.25:
			cv.draw_texture_rect(logo, Rect2(c.x - lw / 2.0 + shake.x, top - lh / 2.0 + dy + shake.y, lw, lh), false)
		w = lw / 2.0
	else:
		cv.draw_set_transform(Vector2(c.x, top) + shake, 0.0, Vector2(2.0, 2.0))
	var x := -w / 2.0
	for i in (0 if logo != null else TITLE_WORD.length()):
		var ch := TITLE_WORD.substr(i, 1)
		var drop_t := hit_age - (TITLE_LETTERS + i * TITLE_BEAT * 0.25)
		if drop_t < -0.18:
			x += host.width(ch, "strong")
			continue
		var fall := clampf((drop_t + 0.18) / 0.18, 0.0, 1.0)
		var bob := -roundf(24.0 * (1.0 - fall) * (1.0 - fall))
		if fall >= 1.0 and drop_t < 0.2:
			bob = -roundf(3.0 * sin(drop_t / 0.2 * PI))
		elif hit_age > TITLE_LETTERS + TITLE_WORD.length() * TITLE_BEAT * 0.25 + 0.6 and sin(t * 2.4 - i * 0.5) > 0.8:
			bob = -1.0                    # (whole pixels)
		if fall >= 1.0 and drop_t < 0.04 and rng.randf() < 0.7:
			_sparks(Vector2(c.x + (x + 3) * 2.0, top + 8), 3, Color("#f0cc60"), 50.0)
		host.txt(Vector2(x + 1, -7 + bob + 1), ch, "strong", Color("#2a1c47"))
		host.txt(Vector2(x, -7 + bob), ch, "strong", Color("#f0cc60").lerp(Color("#fff2c4"), 0.5 + 0.5 * sin(t * 2.0 - i * 0.6)))
		x += host.width(ch, "strong")
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var spelled := TITLE_LETTERS + TITLE_WORD.length() * TITLE_BEAT * 0.25
	if hit_age > spelled:
		var fade := clampf((hit_age - spelled) / 0.6, 0.0, 1.0)
		if logo == null:
			_title_wings(Vector2(c.x, top) + shake, w + 8.0, t, fade)
		# the subtitle in the name's own gold letters, letter-spaced, with a dark edge (no box)
		var sub := Words.t("FAE CASINO")
		var gap := 2.0
		var sw: float = host.width(sub, "strong") + gap * (sub.length() - 1)
		var sx := roundf(c.x - sw / 2.0)
		for i in sub.length():
			var ch := sub.substr(i, 1)
			var p := Vector2(sx, top + 17)
			for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2), Vector2(1, 2)]:
				host.txt(p + o, ch, "strong", Color("#2a1c47", fade))
			host.txt(p, ch, "strong", Color(Color("#d9a83e").lerp(Color("#fff2c4"), 0.35 + 0.35 * sin(t * 2.0 - i * 0.6)), fade))
			sx += host.width(ch, "strong") + gap
		var blink := 0.75 + 0.25 * sin(t * 4.0)
		host.txt_c(c.x, top + 48, "Click to play", "label", Color(host.IVORY, fade * blink))
		var best: int = int(host.best.get("cards", 0))
		if best > 0:
			host.txt_c(c.x, area.end.y - 12, Words.t("Best: %d dealer%s outlasted") % [best, "" if best == 1 or Words.locale != "en" else "s"], "label", Color("#c6badf", fade * 0.8))
	_draw_fx()


# Fae wings either side of the name (stand-in until the painted logo): faceted, straight and 45-degree
# edges only, two panes a side that beat slowly.
func _title_wings(c: Vector2, half: float, t: float, fade: float) -> void:
	var cv: CanvasItem = host.canvas
	var flap := 0.82 + 0.18 * sin(t * 2.2)
	for side in [-1.0, 1.0]:
		var root := c + Vector2(side * half, 2)
		var up := PackedVector2Array([Vector2(0, 0), Vector2(10, -14), Vector2(26, -22), Vector2(40, -22), Vector2(36, -12), Vector2(22, -2)])
		var low := PackedVector2Array([Vector2(0, 2), Vector2(18, 4), Vector2(28, 12), Vector2(24, 20), Vector2(12, 18)])
		for pane in [[up, 1.0], [low, 0.92]]:
			var pts := PackedVector2Array()
			for q in pane[0]:
				pts.append(root + Vector2(side * q.x * flap * pane[1], q.y))
			cv.draw_colored_polygon(pts, Color(0.72, 0.58, 0.91, 0.32 * fade))
			var edge := pts.duplicate()
			edge.append(pts[0])
			cv.draw_polyline(edge, Color(0.94, 0.8, 0.38, 0.85 * fade), 1.0)
			# veins from the root to every other point
			for k in range(2, pts.size(), 2):
				cv.draw_line(pts[0], pts[k], Color(0.94, 0.8, 0.38, 0.35 * fade), 1.0)
		# a glint running out along the top edge
		var g := fmod(t * 0.5 + (0.5 if side > 0 else 0.0), 1.0)
		var gp := root + Vector2(side * lerpf(10.0, 38.0, g) * flap, lerpf(-14.0, -22.0, minf(1.0, g * 1.6)))
		cv.draw_rect(Rect2(gp - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.95, 0.75, fade * (1.0 - g)))


# The hollow hill, drawn (until a painted one comes back from the handoff).
# A frame of the way in: a diamond with a suit at each point (the portal's, the gate's, the beat's).
func _frame(c: Vector2, fr: float, col: Color, a: float, width: float, seed_: int) -> void:
	if a <= 0.01:
		return
	var cv: CanvasItem = host.canvas
	var pts := PackedVector2Array([c + Vector2(0, -fr), c + Vector2(fr, 0), c + Vector2(0, fr), c + Vector2(-fr, 0), c + Vector2(0, -fr)])
	cv.draw_polyline(pts, Color(col, minf(1.0, a * 0.8)), width)
	var k := 1.5 + fr * 0.045
	for q in 4:
		_suit((seed_ + q) % 4, pts[q], k, Color(col, minf(1.0, a * 0.9)))


# The gate (after the way in): the way you came through, small now, standing in the middle of the wood. It glows with
# the other world's light and beats with the music; each card comes out of it, opening it a moment; on the hit it
# blows open, frames rushing out the way they did as you came in; after, it sits behind the title, breathing.
func _draw_gate(c: Vector2, t: float, hit_age: float, landed: bool) -> void:
	# (Zachary, 10 Dec: "maybe that purple prism in the middle is always there", so the screen is never empty: it is
	# the first thing you see, in the dark, and the way in opens round it)
	var cv: CanvasItem = host.canvas
	var come := clampf((t - 0.2) / 1.6, 0.0, 1.0)
	come = come * come * (3.0 - 2.0 * come)
	var pulse := _swell(t) * 0.7
	var open_ := 0.0
	for i in 5:
		var dt := t - (TITLE_ARRIVE + i * TITLE_BEAT * 2.0)
		if dt > -0.4 and dt < 0.8:
			var w := 1.0 - absf(dt - 0.1) / 0.7
			open_ = maxf(open_, w * w * (3.0 - 2.0 * w))
	var gr := (14.0 + 2.0 * pulse + 6.0 * open_) * come
	if landed:
		gr = lerpf(56.0, 22.0, clampf(hit_age / 1.2, 0.0, 1.0)) + 2.0 * sin(t * 1.6)
		# the hit: the gate blows open, frames rushing out
		if hit_age < 2.0:
			for j in 5:
				var z := hit_age / 2.0 + float(j) * 0.12
				_frame(c, gr + pow(z, 1.6) * 520.0, Color("#f0cc60") if j % 2 == 0 else Color("#b995e8"), (1.0 - hit_age / 2.0) * 0.9, 2.0, j)
	if gr < 1.0:
		return
	# the light of the other world inside, layered from violet out to a pale core
	for k in 4:
		var rr := gr * (1.0 - 0.22 * k)
		var cols := [Color(0.3, 0.15, 0.5, 0.55), Color(0.5, 0.3, 0.8, 0.45), Color(0.8, 0.65, 1.0, 0.4), Color(1.0, 0.95, 0.85, 0.45)]
		var col: Color = cols[k]
		col.a *= come * (0.7 + 0.5 * pulse + 0.4 * open_)
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -rr), c + Vector2(rr, 0), c + Vector2(0, rr), c + Vector2(-rr, 0)]), col)
	_frame(c, gr + 2.0, Color("#f0cc60"), come * (0.6 + 0.4 * pulse), 1.0, 0)


# The way in (Zachary, 10 Dec: "the beginning of the intro needs something to make us feel we are being pulled into
# another world"): the dark, a spark, and a diamond opening in it with the wood beyond; frame after frame of fae
# diamonds rush out past us on each chime, starlight streaks out of the middle, and the hole grows faster and faster
# until we are through, into the wood, as the first card comes out of the hill.
func _draw_portal(area: Rect2, c: Vector2, t: float) -> void:
	# (Zachary, 10 Dec, on the first try: "makes me nauseous, very jarring, not smooth like Balatro's intro; whatever
	# we do it's got to be smooth". So nothing here jumps: the hole opens on an eased curve, the frames glide out at
	# one steady pace, and the music only swells the light, softly, never the size or speed.)
	var cv: CanvasItem = host.canvas
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var u := clampf(t / TITLE_PORTAL, 0.0, 1.0)
	var swell := _swell(t)
	var fade_in := clampf(t / 2.0, 0.0, 1.0)
	var reach := area.size.x / 2.0 + area.size.y / 2.0 + 30.0          # a diamond this big covers the screen
	var e := u * u * (3.0 - 2.0 * u)                                    # eased in and out: no lurch at either end
	var r := 1.5 + (reach - 1.5) * pow(e, 2.4)
	var dark := Color("#050309")
	var far := 4000.0
	var tp := c + Vector2(0, -r); var rp := c + Vector2(r, 0); var bp := c + Vector2(0, r); var lp := c + Vector2(-r, 0)
	cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-far, -far), c + Vector2(far, -far), c + Vector2(far, 0), rp, tp, lp, c + Vector2(-far, 0)]), dark)
	cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-far, far), c + Vector2(far, far), c + Vector2(far, 0), rp, bp, lp, c + Vector2(-far, 0)]), dark)
	# motes drifting out of the middle, slowly
	for i in 28:
		var ang := float(i) * 2.399 + float(i % 5) * 0.3
		var dv := Vector2(cos(ang), sin(ang))
		var d := fposmod(float(i) * 0.137 + t * 0.07 * (0.8 + 0.1 * float(i % 4)), 1.0)
		var d0 := r + 6.0 + d * d * reach * 1.2
		var d1 := d0 * (1.02 + 0.03 * d)
		var a := sin(d * PI) * fade_in * (0.25 + 0.2 * swell)
		var col := Color(0.85, 0.8, 1.0, a) if i % 3 != 0 else Color(0.95, 0.82, 0.45, a)
		cv.draw_line(c + dv * d0, c + dv * d1, col, 1.0)
	# frames of the way: diamonds with a suit at each point, gliding out from the hole at one steady pace
	for j in 7:
		var z := fposmod(float(j) / 7.0 + t * 0.06, 1.0)              # 0 at the hole .. 1 gone past us
		var fr := r * 1.06 + 4.0 + (reach * 1.4) * z * z
		var a := sin(z * PI) * fade_in * (0.3 + 0.3 * swell)
		_frame(c, fr, Color("#b995e8") if j % 2 == 0 else Color("#f0cc60"), a, 1.0, j)
	# the rim of the way in: a lit edge round the hole, swelling softly with the music
	var rim := Color(1.0, 0.9, 0.62, (0.45 + 0.35 * swell) * fade_in)
	cv.draw_polyline(PackedVector2Array([tp, rp, bp, lp, tp]), rim, 1.0)
	var g := r + 3.0
	cv.draw_polyline(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0), c + Vector2(0, -g)]), Color(0.72, 0.55, 1.0, (0.12 + 0.15 * swell) * fade_in), 3.0)
	# the prism in the middle, there from the start: the way in opens round it
	_draw_gate(c, t, t - TITLE_HIT, false)


# The music's swell at time t, smooth: brightest on each beat (as hard as that beat hits), easing away between.
func _swell(t: float) -> float:
	var x := (t - TITLE_ONE) / TITLE_BEAT
	if x < 0.0:
		return 0.0
	var b := clampi(int(floorf(x)), 0, TITLE_ACCENT.size() - 1)
	var nb := mini(b + 1, TITLE_ACCENT.size() - 1)
	var f := x - floorf(x)
	var acc := lerpf(float(TITLE_ACCENT[b]), float(TITLE_ACCENT[nb]), f * f * (3.0 - 2.0 * f))
	return acc * (0.6 + 0.4 * cos(f * TAU))


func _draw_hill(hx: float, hill_y: float) -> void:
	var cv: CanvasItem = host.canvas
	cv.draw_colored_polygon(PackedVector2Array([Vector2(hx - 170, hill_y + 40), Vector2(hx - 90, hill_y - 50), Vector2(hx - 30, hill_y - 74),
		Vector2(hx + 30, hill_y - 70), Vector2(hx + 100, hill_y - 40), Vector2(hx + 180, hill_y + 40)]), Color("#1d1234"))
	cv.draw_colored_polygon(PackedVector2Array([Vector2(hx - 90, hill_y - 50), Vector2(hx - 30, hill_y - 74), Vector2(hx - 20, hill_y - 66), Vector2(hx - 76, hill_y - 44)]), Color("#2a1c48"))


# Draw what follows as seen by the title's camera: pushed in by `s` about `pivot` (a layer's depth sets its push).
func _cam(pivot: Vector2, s: float, shake: Vector2) -> void:
	host.canvas.draw_set_transform(pivot * (1.0 - s) + shake, 0.0, Vector2(s, s))


# The sigil's runes are Ogham, the old Irish tree letters (Zachary, 10 Dec: "specific fae symbols like runes",
# pointing at an Ogham gallery). All straight strokes off a stem, read bottom to top, so they fit the no-circles
# rule. Round the sigil, clockwise from the top left, they spell AOS SIDHE, the folk of the fairy mounds, one letter
# lighting as each card comes out of the gate.
#   [group, strokes]: "B" to the right of the stem, "H" to the left, "M" slanting across, "A" (vowels) notches across
const OGHAM := {"A": ["A", 1], "O": ["A", 2], "U": ["A", 3], "E": ["A", 4], "I": ["A", 5],
	"B": ["B", 1], "L": ["B", 2], "F": ["B", 3], "S": ["B", 4], "N": ["B", 5],
	"H": ["H", 1], "D": ["H", 2], "T": ["H", 3], "C": ["H", 4], "Q": ["H", 5],
	"M": ["M", 1], "G": ["M", 2], "NG": ["M", 3], "Z": ["M", 4], "R": ["M", 5]}
const SIGIL_OGHAM := ["A", "O", "S", "S", "I", "D", "H", "E"]


func _rune(at: Vector2, k: int, col: Color) -> void:
	_ogham(at, str(SIGIL_OGHAM[k % SIGIL_OGHAM.size()]), col)


# One Ogham letter on its own stem, centred on at.
func _ogham(at: Vector2, letter: String, col: Color) -> void:
	var cv: CanvasItem = host.canvas
	var g: Array = OGHAM.get(letter, ["A", 1])
	var n := int(g[1])
	var half := maxi(4, n + 2)                           # the stem: a little past the strokes at each end
	var x := roundf(at.x) + 0.5
	var y := roundf(at.y) + 0.5
	cv.draw_line(Vector2(x, y - half), Vector2(x, y + half), col, 1.0)
	for k in n:
		var sy := y + float(n - 1) - 2.0 * k             # from the bottom up, two pixels apart
		match str(g[0]):
			"B": cv.draw_line(Vector2(x, sy), Vector2(x + 3.0, sy), col, 1.0)
			"H": cv.draw_line(Vector2(x - 3.0, sy), Vector2(x, sy), col, 1.0)
			"M": cv.draw_line(Vector2(x - 2.0, sy + 2.0), Vector2(x + 2.0, sy - 2.0), col, 1.0)
			_: cv.draw_line(Vector2(x - 1.0, sy), Vector2(x + 2.0, sy), col, 1.0)


# ---------------------------------------------------------------- the count (10 Dec)
const PENTA := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28, 31]   # each step a note higher, up a pentatonic scale


func _tally_begin() -> void:
	if holding:
		return                           # (a split's second hand joins the first's count)
	holding = true
	gold_hold = gold
	tally_prev_sum = -1
	tally_net = 0
	tally_n = 0
	tally_sum = 0
	pay_from = 0.0
	pay_to = 0


func _tally_add(st: Dictionary) -> void:
	if _mimics(str(st.get("patron", ""))) and not patrons.has(mimic_meal):
		st["patron"] = "mimic"
	if st.has("sum"):
		var who := str(st.get("patron", ""))
		if who != "" and tally_prev_sum >= 0 and int(st["sum"]) > tally_prev_sum:
			mvp_gold[who] = int(mvp_gold.get(who, 0)) + int(st["sum"]) - tally_prev_sum
		tally_prev_sum = int(st["sum"])
		# Patron credit and multipliers belong to this hand only. The badge
		# also includes the net from earlier hands in the same deal.
		st["sum"] = tally_net + tally_prev_sum
	elif st["do"] == "pay" or st["do"] == "drain":
		# Keep the original amount for chips and wallet effects.
		tally_net += int(st["amount"]) if st["do"] == "pay" else -int(st["amount"])
		st["sum"] = tally_net
	if tally.is_empty():
		tally_t = float(st["wait"])
	tally.append(st)


func _tally_tick(delta: float) -> void:
	if tally.is_empty():
		return
	tally_t -= delta
	while not tally.is_empty() and tally_t <= 0.0:
		_tally_step(tally.pop_front())
		if tally.is_empty():
			holding = false
			tally_done_at = clock
		else:
			tally_t += float(tally[0]["wait"])


# Where each of your cards sits (its top middle), as the hand is drawn.
func _card_spots() -> Array:
	var out: Array = []
	var px := _hand_x0(mine.size())
	var pstep := _card_step(mine.size())
	for i in mine.size():
		out.append(Vector2(px + i * pstep + _play_size().x * 0.5, _play_y()))
	return out


func _seat_geometry(felt: Rect2, shown: int) -> Vector2:
	var start := felt.position.x + (PHONE_SEAT_START if host.touch else 228.0)
	var end := felt.end.x - 7
	var in_market := market.active(self)
	if in_market:
		start = felt.position.x + 128
		end = felt.end.x - 104
	var step := minf(PATRON_W + 4.0 if in_market else PATRON_W + 3.0, (end - start - PATRON_W) / maxf(1.0, shown - 1.0))
	var width := PATRON_W + step * (shown - 1)
	return Vector2((start + end - width) * 0.5 if in_market else end - width, step)


# Where a patron sits along the bottom of the felt (as _draw_seats lays them out).
func _seat_rect(i: int) -> Rect2:
	var felt := felt_at
	var shown: int = patrons.size() + maxi(0, seats - _seats_used())
	var row := _seat_geometry(felt, shown)
	var x0 := row.x
	var step := row.y
	return Rect2(roundf(x0 + i * step), felt.end.y - PATRON_H - 6, PATRON_W, PATRON_H)


# A card effect going off (Zachary, 10 Dec: "we need animations and sounds for card effects"): its own sound, and a
# burst in its own colour and shape off the card.
const CARD_FX := {"gilt": "#ffd75a", "clover": "#5fd06a", "bloom": "#ff8ac8", "silver": "#d8e4f8", "charm": "#7fd6b4", "crystal": "#a8e4ff", "ember": "#ff9a50"}


func _card_fx(kind: String, at: Vector2) -> void:
	var col := Color(str(CARD_FX.get(kind, "#ffffff")))
	host.sfx("gt_fx_" + kind, rng.randf_range(0.97, 1.05), -3.0)
	for k in 10:
		fx.append({"kind": "spark", "p": at + Vector2(rng.randf_range(-8, 8), rng.randf_range(0, 12)),
			"v": Vector2(rng.randf_range(-40, 40), -rng.randf_range(40, 110)), "life": rng.randf_range(0.5, 0.9), "col": col})
	if kind in ["clover", "bloom"]:
		for k in 4:                      # a few leaves or petals, bigger, drifting up
			fx.append({"kind": "leaf", "p": at + Vector2(rng.randf_range(-6, 6), 8), "v": Vector2(rng.randf_range(-30, 30), -rng.randf_range(30, 60)),
				"life": 1.0, "col": col, "ph": rng.randf_range(0, TAU)})


func _show_spent(st: Dictionary, skipped: bool) -> void:
	var c: Dictionary = st.face
	c["spent"] = st.kind
	c["spent_at"] = clock - (1.0 if skipped else 0.0)
	if skipped:
		return
	var ember: bool = st.kind == "ember"
	var label := Words.t("BURNED UP") if ember else Words.t("SHATTERED")
	var col := Color("#ff9a50") if ember else Color("#9fe0ff")
	_word(st.at + Vector2(0, -6), label, col)
	if not ember:
		host.sfx("gt_shatter", 1.3, -6.0)


func _tally_step(st: Dictionary) -> void:
	var note: float = minf(2.2, pow(2.0, float(PENTA[mini(tally_n, PENTA.size() - 1)]) / 12.0))   # (up to just past an octave)
	var gold_col := Color("#f0cc60")
	var who: String = str(st.get("patron", ""))
	var at: Vector2 = st.get("at", _hand_at() + Vector2(0, -40))
	if _mimics(who) and not patrons.has(who):
		who = "mimic"
	if who != "" and patrons.has(who):
		# the seat that plays this step: a given one (each copy in turn), or the patron and every bell copying it
		var seats: Array = [int(st["seat"])] if st.has("seat") else _seats_for(who)
		if seats.is_empty():
			seats = [patrons.find(who)]
		for i in seats:
			seat_pop_i[i] = clock
			_sparks(_seat_rect(i).get_center(), 8, gold_col, 60.0)
		host.sfx("gt_pt_" + who, 1.0 if patrons[seats[0]] != "echo" else 1.12, -4.0)
		if SEASON_RUN.has(who) and (who != "moonhare" or st.has("moon_bound")):
			_critter(who, _seat_rect(seats[0]).get_center(), _hand_at())
		if not st.has("at"):
			at = _seat_rect(seats[0]).position + Vector2(PATRON_W / 2.0, -10)
	if st.has("burn") and st.burn.has("ember_wait"):
		st.burn.erase("ember_wait")
		st.burn["ember_at"] = clock
	if st.has("card"):
		card_pop[int(st["card"])] = clock
	if str(st.get("fx", "")) != "":
		_card_fx(str(st["fx"]), at)
	if st.has("sum"):
		tally_sum = int(st["sum"])
		tally_bump = clock
	match str(st["do"]):
		"spent":
			_show_spent(st, false)
		"chime":
			pass
		"card":
			tally_n += 1
			_word(at + Vector2(0, -6), str(st["text"]), host.IVORY)
			_sparks(at + Vector2(0, 10), 5, Color("#c9c2e8"), 40.0)
			host.sfx("gt_score", note * 0.84, -6.0)
		"add":
			tally_n += 1
			_word(at + Vector2(0, -6), str(st["text"]), gold_col)
			_sparks(at + Vector2(0, 4), 8, gold_col, 60.0)
			host.sfx("gt_score", note, -3.0)
		"mult":
			tally_n += 2
			var red := Color("#ff6f8f")
			_word(_hand_at() + Vector2(0, -44), str(st["text"]), red)
			_sparks(_hand_at() + Vector2(0, -20), 18, red, 110.0)
			flash = 0.14
			flash_col = red
			host.sfx("gt_mult", minf(note, 1.6), -2.0)
		"pay":
			var amt: int = int(st["amount"])
			var tier: int = int(st["tier"])
			gold_hold += amt
			_climb(amt, [0.5, 0.75, 1.05, 1.4][tier - 1])
			_word(_hand_at() + Vector2(0, -34), "+%d" % amt, gold_col)
			_coins(felt_at.position + Vector2(_rack_x(), 146), _mountain_at() + Vector2(0, -10), clampi(amt, 3, 4 + 4 * tier), amt)
			_sparks(_hand_at(), 8 + 10 * tier, gold_col, 60.0 + 25.0 * tier)
			if tier >= 3 or bool(st.get("natural", false)):
				flash = 0.22 + 0.08 * (tier - 2)
				flash_col = gold_col
			host.sfx("gt_pay_%d" % tier, 1.0, -1.0)
			host.sfx("gt_coins", 1.0, -4.0)
			sounds_due.append([0.25, "gt_sparkle", rng.randf_range(0.95, 1.1), -9.0 + tier])
		"drain":
			var amt: int = int(st["amount"])
			gold_hold -= amt
			_climb(-amt, 0.0)
			flash = 0.3
			flash_col = Color("#e0607a")
			_word(_hand_at() + Vector2(0, -34), "-%d" % amt, Color("#e0607a"))
			_coins(_mountain_at() + Vector2(0, -10), felt_at.position + Vector2(_rack_x(), 146), clampi(amt, 2, 8), amt)
			host.sfx("gt_chip", 0.7, -6.0)


# The counter's climb after a payout (or slide after a loss): slower for more gold, but never a crawl.
func _climb(amt: int, span: float) -> void:
	climb_from = gold_shown
	climb_amt = float(gold_hold) - gold_shown
	var dur := clampf(0.09 * absf(amt), 0.35, 1.8) if amt > 0 else clampf(0.07 * absf(amt), 0.4, 1.3)
	climb_rate = maxf(4.0, absf(climb_amt) / dur)
	climb_span = span


# Hurry the count to its end (a click, Next, Space or Enter while it runs).
func _tally_skip() -> void:
	var paid := false
	for st in tally:
		if st.has("burn"):
			st.burn.erase("ember_wait")
			st.burn.erase("ember_at")
		# The final step may be a wager even if every payout already played.
		if st.has("sum"):
			tally_sum = int(st["sum"])
		match str(st["do"]):
			"spent":
				_show_spent(st, true)
			"pay":
				gold_hold += int(st["amount"])
				paid = true
			"drain":
				gold_hold -= int(st["amount"])
	if holding and hand_fx == "win" and tally_sum > 0:
		pay_from = float(tally_sum)
		pay_to = tally_sum
		pay_at = clock - _pay_dur()
	tally.clear()
	holding = false
	climb_rate = 0.0
	gold_shown = float(gold)
	tick_last = gold
	tally_done_at = clock
	if paid:
		host.sfx("gt_coins", 1.0, -4.0)


func _pop(c: Dictionary) -> Vector2:
	var t := clock - float(card_pop.get(int(c["id"]), -10.0))
	return Vector2(0, -roundf(7.0 * maxf(0.0, 1.0 - t / 0.3)))


# ---------------------------------------------------------------- wagers
func _can_cover_wager() -> bool:
	var minimum := int(_bets()[0])
	return gold >= _wager_cost() + minimum


func _selected_wager_fee() -> int:
	return _wager_cost() if wagers.has(wager_on) and _can_cover_wager() else 0


func _wager_cost() -> int:
	return int(_bets()[0]) * int(pow(2, _n("hobgoblin")))


func _wager_pays(id: String) -> int:
	return int(WAGERS[id][2]) * int(pow(2, _n("hobgoblin")))


# What a wager pays, as a percent of your bet (its best tier for a tiered one); doubled by each Hobgoblin.
func _wager_pct(id: String) -> int:
	var top: int = int(WAGER_TIERS[id][-1][1]) if WAGER_TIERS.has(id) else int(WAGERS[id][2]) * 100
	return top * int(pow(2, _n("hobgoblin")))


# The wager's pay line for the tooltips: "Pays 300% of your bet." or each tier.
func _wager_pay_text(id: String) -> String:
	var h := int(pow(2, _n("hobgoblin")))
	if not WAGER_TIERS.has(id):
		return Words.t("Pays %d%% of your bet.") % (int(WAGERS[id][2]) * 100 * h)
	var parts := []
	for t in WAGER_TIERS[id]:
		parts.append(Words.t("%s %d%%") % [Words.t(str(t[0])), int(t[1]) * h])
	return Words.t("Pays ") + ", ".join(parts) + Words.t(" of your bet.")


# Your first two cards and her first card as a poker hand: the best tier (0 pair ... 3 straight flush), or -1.
# A wild card stands in for whatever helps most.
func _poker_tier(cards: Array) -> int:
	var best := -1
	var wild := -1
	for i in cards.size():
		if bool(cards[i]["star"]):
			wild = i
	if wild >= 0:
		for r in range(1, 14):
			for su in 4:
				var trial := cards.duplicate()
				trial[wild] = {"rank": r, "suit": su, "star": false}
				best = maxi(best, _poker_tier(trial))
		return best
	var ranks := []
	for c in cards:
		ranks.append(int(c["rank"]))
	ranks.sort()
	var flush: bool = int(cards[0]["suit"]) == int(cards[1]["suit"]) and int(cards[1]["suit"]) == int(cards[2]["suit"])
	var straight: bool = (ranks[1] == ranks[0] + 1 and ranks[2] == ranks[1] + 1) or ranks == [1, 12, 13]
	if straight and flush:
		return 3
	if ranks[0] == ranks[2]:
		return 2
	if straight:
		return 1
	if ranks[0] == ranks[1] or ranks[1] == ranks[2]:
		return 0
	return -1


# Settle this game's wager: it hit or it didn't. Returns the line to show.
func _wager_settle(hit: bool, tier: int = -1) -> String:
	var paid := wager_paid
	wager_paid = 0
	var called := Words.t(WAGERS[wager_on][0])
	if hit:
		_unlock("wager/seven")
		var pct: int = int(WAGERS[wager_on][2]) * 100
		if WAGER_TIERS.has(wager_on):
			var tiers: Array = WAGER_TIERS[wager_on]
			pct = int(tiers[clampi(tier, 0, tiers.size() - 1)][1])
			called = Words.t("%s (%s)") % [called, Words.t(tiers[clampi(tier, 0, tiers.size() - 1)][0])]
		var low: int = maxi(1, int(_bets()[0]))
		# The paid fee already includes every Hobgoblin at the time of the bet.
		var win := maxi(1, ceili(float(stake) * pct * paid / (100.0 * low)))
		gold += win
		if has("ratking"):
			rat_due = _rat_damage()
			rat_wins += 1
		wager_won_hand += win
		_sparks(_hand_at() + Vector2(-70, 0), 14, Color("#7fd6b4"), 90.0)
		_coins(_hand_at() + Vector2(-70, 0), side_at.position + Vector2(16, 24), clampi(win, 3, 10))
		host.sfx("gt_coins", 1.2)
		return Words.t("%s pays +%d.") % [called, win]
	if has("crow") and not crow_used:
		crow_used = true
		gold += paid
		_chimes(["crow"], 0.1)
		return Words.t("%s misses. The Crow brings it back.") % called
	return Words.t("%s misses.") % called


# The wagers on your first two cards, settled as soon as they're dealt.
func _wager_deal() -> String:
	if wager_paid <= 0 or not wager_on in ["pair", "court", "royal", "seven", "natural"] or mine.size() < 2:
		return ""
	var a: Dictionary = mine[0]
	var b: Dictionary = mine[1]
	if wager_on == "seven":
		return _wager_settle(int(a["rank"]) == 7 or bool(a["star"]))
	if wager_on == "natural":
		return _wager_settle(_my_total() == 21)
	if wager_on == "pair":
		var t := _poker_tier([a, b, theirs[0]]) if not theirs.is_empty() else -1
		return _wager_settle(t >= 0, t)
	if bool(a["star"]) or bool(b["star"]):
		return _wager_settle(true)               # a wild card matches anything
	if wager_on == "royal":
		return _wager_settle(int(a["rank"]) >= 11 and int(b["rank"]) >= 11)
	return _wager_settle(int(a["rank"]) == int(b["rank"]) if wager_on == "pair" else int(a["suit"]) == int(b["suit"]))


# The wagers on how the game ends.
func _wager_end() -> String:
	if wager_paid <= 0:
		return ""
	if wager_on == "bust":
		return _wager_settle(dealer_bust, clampi(theirs.size() - 3, 0, 2))
	if wager_on == "long":
		return _wager_settle(mine.size() >= 5 and _my_total() <= _limit())
	if wager_on == "even":
		return _wager_settle(last_how == "push")
	if wager_on == "trio":
		if mine.size() < 3:
			return _wager_settle(false)
		var court := -1
		for c in mine.slice(0, 3):
			if bool(c["star"]):
				continue                 # a wild card matches any court
			if court >= 0 and int(c["suit"]) != court:
				return _wager_settle(false)
			court = int(c["suit"])
		return _wager_settle(true)
	for c in mine:
		if bool(c["neg"]) and not bool(c["star"]):
			return _wager_settle(true)
	return _wager_settle(false)


# Settle the hand first. Resolve the prize only when the dealer leaves.
func _after_game() -> void:
	if phase != "result":
		return
	if holding:
		_tally_skip()                    # the first press hurries the count; the next one moves on
		return
	if _ride_finish():
		return
	# Finish the table exit before offering a reward, a sweep pack or the market.
	# Aurelith has her own change of form and ending.
	var done: bool = dealer_stack <= 0 if (_hunt_table() or house_broken) else (dealer_stack <= 0 or game_no >= GAMES)
	if (dealer != "queen" or house_broken) and done and dealer_stack > 0:
		# (Z, 12 Dec) five games survived but her purse not emptied: she isn't beaten, so no farewell. She waves
		# you on with a line of her own, and the next press moves on.
		if not outlast_said:
			outlast_said = true
			_talk("outlast")
			said_t = 5.0
			message = Words.t("You outlasted %s. On to the next table.") % Words.t(_name())
			return
		_continue_result()
		return
	if (dealer != "queen" or house_broken) and done:
		_af_farewell(dealer)
		return
	_continue_result()


var outlast_said := false           # her "you outlasted me" line has been said this table
var shed_due := false               # the Gilded Queen's purse is empty: she unmasks after the result


func _continue_result() -> void:
	if phase not in ["result", "farewell"]:
		return
	# A won hand pays gold. A push, split or side effect can also end a table,
	# so test the purse, not won_last. The Queen's two forms share one prize.
	var queen_fight := dealer == "queen" and not house_broken
	if dealer_stack > 0 or (queen_fight and not _shadow()):
		_advance()
		return

	# The bonus pack IS the dealer's prize. Claiming it leads directly to the shop.
	if _hunt_table() and boss == "mid":
		sweep_gold = 6 * int(_bets()[0])
	elif not _hunt_table() and not queen_fight and game_no < GAMES:
		sweep_gold = 4 * int(_bets()[0]) * (GAMES - game_no)
	else:
		_offer_rewards()
		return
	gold += sweep_gold
	resume_to = "enter_shop"
	phase = "sweep"
	host.sfx("gt_house", 1.12)
	# Explain the charm before the player chooses a pack, including on v12 upgrades.
	if _trail_possible():
		_start_riders()
		if not host.best.has(RIDER_KEY):
			_story_open(RIDER_STORY, RIDER_FACES, RIDER_KEY, "Continue")


func _advance() -> void:
	if house_broken:
		if dealer_stack <= 0:
			_enter_shop()
		else:
			game_no += 1
			_to_bet()
		return
	if _hunt_table():
		if dealer_stack <= 0:
			if boss == "final":
				_hunt_won()
			else:
				_enter_shop()
			return
		game_no += 1
		if boss == "final":
			queen_games += 1
		if (game_no - 1) % 3 == 0:
			for id in spells:            # no game limit here: your spells come back every three games
				charges[id] = _uses(id)
			message = Words.t("Your spells come back to you.")
		_to_bet()
		return
	if dealer == "queen" and not house_broken:
		var shed := shed_due and dealer_stack <= 0
		shed_due = false
		if dealer_stack <= 0 and not shed:
			_queen_falls()
			return
		if shed:
			_queen_shed()                # the unmask, then her title card and new bar, before the next bet
		queen_games += 1
		game_no += 1
		var said := message if shed else ""
		if queen_games % 3 == 0:
			for id in spells:            # no rounds here: your spells come back every three games
				charges[id] = _uses(id)
			said = Words.t("Your spells come back to you.")
		_to_bet()
		if said != "":
			message = said
		return
	if dealer_stack <= 0 or game_no >= GAMES:
		_enter_shop()
	else:
		game_no += 1
		_to_bet()


func _resume() -> void:
	finish_slot = -1
	if pack_left > 0 and not pack_choices.is_empty():
		phase = "pack"               # a mega pack: keep another
		return
	pack_left = 0
	match resume_to:
		"shop": phase = "shop"
		"turn":
			phase = "turn"
			_bust_check()
		"bet": phase = "bet"
		"enter_shop": _enter_shop()
		_: _advance()


# ---------------------------------------------------------------- your turn
# Going over doesn't end your turn (9 Dec, Zachary: "even if you bust you need to end turn cause of all the speels
# and whatnot you could do to fix it"): it only says so. You end the turn yourself, and ending it while over loses.
func _bust_check() -> void:
	if phase != "turn":
		return
	if _my_total() > _limit():
		message = Words.t("Over at %d. Fix it with a spell, or end your turn.") % _my_total()
	elif message.begins_with(Words.t("Over at")):
		message = ""


func _hit() -> void:
	if phase != "turn":
		return
	if doubled or _my_total() > _limit():
		return                           # no more cards after a double, or while you're over
	if not _act():
		return
	host.sfx("gt_op_hit", rng.randf_range(0.95, 1.05), -4.0)
	if not house_broken and _trick("glaistig") and mine.size() >= 2:
		stake += int(_bets()[0])         # the Glaistig: every hit past your second card raises the bet
		message = Words.t("The Glaistig's toll: the bet rises to %d.") % stake
	if not rivals.hit(self):
		_draw_mine()
		peeked = false
	_bust_check()


# The Winter King allows three actions a game: a wager, a hit, a spell and a double each count as one.
func _act() -> bool:
	if not _trick("winter_king"):
		return true
	if actions <= 0:
		host.sfx("deny")
		return false
	actions -= 1
	return true


# End your turn: the dealer turns her card and plays. If you're over, you lose here.
func _stand() -> void:
	if phase != "turn":
		return
	host.sfx("gt_op_stand", 1.0, -3.0)
	# the Autumn Fox (Zachary, 11 Dec): end your turn over, and he snatches an Autumn card from the hand (the one that
	# leaves you best off) to save it; then, 1 in 4, he's gone
	if has("fox") and mine.size() > 2 and _my_total() > _limit():
		var pick := -1
		var best_t := -999
		for k in mine.size():
			var c: Dictionary = mine[k]
			if int(c["suit"]) != 2 or bool(c["star"]):
				continue
			var rest: Array = mine.duplicate()
			rest.remove_at(k)
			var t := total(rest, _limit(rest))
			if t <= _limit(rest) and t > best_t:
				best_t = t
				pick = k
		if pick >= 0:
			var gone: Dictionary = mine[pick]
			mine.remove_at(pick)
			_chimes(["fox"], 0.0)
			seat_pop["fox"] = clock
			var origin := _seat_rect(_seats_for("fox")[0]).position + Vector2(PATRON_W / 2.0, 17)
			_critter("fox", origin, _hand_at() + Vector2(-34 + 34 * pick, 0))
			fx[fx.size() - 1]["card"] = 2
			_sparks(_hand_at(), 16, Color("#e07a3a"), 90.0)
			if rng.randf() < 0.25:
				_remove_patron_at(_seats_for("fox")[0])
				message = Words.t("The Fox snatches your %s (%d) ... and runs off with it for good.") % [_card_name(gone), _my_total()]
				host.sfx("gt_shatter", 1.2, -6.0)
			else:
				message = Words.t("The Fox snatches your %s: %d.") % [_card_name(gone), _my_total()]
	if not split_wait.is_empty():
		# this hand is done (over or not): put it aside and play the next
		split_done.append({"cards": mine, "stake": stake, "doubled": doubled, "draw_id": double_draw})
		double_draw = -1
		mine = split_wait.pop_front()
		stake = split_stake
		doubled = false
		peeked = false
		message = Words.t("Now your second hand.") if split_done.size() == 1 and split_wait.is_empty() else Words.t("Now hand %d of %d.") % [split_done.size() + 1, split_done.size() + 1 + split_wait.size()]
		_draw_mine()
		_bust_check()
		return
	if _my_total() == -21 and split_done.is_empty():
		hidden = false                   # minus twenty-one: the dealer doesn't get to play
		flip_at = clock
		_finish()
		return
	if _my_total() > _limit():
		if split_done.is_empty():
			_settle("lose", "Bust at %d." % _my_total(), false, true)
			return
		var all_over := true
		for h in split_done:
			if total(h["cards"], _limit(h["cards"])) <= _limit(h["cards"]):
				all_over = false
		if all_over:
			_finish()                    # every hand over: nothing for the dealer to play
			return
	phase = "dealer"
	queue.append([0.6, "reveal"])         # a breath before her card turns


# The Redcap's fee for doubling: a tenth of the bet, at least 1 (each copy).
func _redcap_fee() -> int:
	if _mimics("redcap"):
		return maxi(1, ceili(stake * 0.2)) + maxi(1, ceili(stake * 0.1)) * (_n("redcap") - 2)
	return maxi(1, ceili(stake * 0.1)) * _n("redcap") if has("redcap") else 0


func _can_double() -> bool:
	return phase == "turn" and _my_total() <= _limit() and (mine.size() == 2 or has("wren")) and not doubled and (not _trick("winter_king") or actions > 0) \
		and gold >= stake * 2 + _other_stake() + _redcap_fee()


# What the other hands of a split have riding on them.
func _other_stake() -> int:
	var n: int = split_stake * split_wait.size()
	for h in split_done:
		n += int(h["stake"])
	return n


# A split needs your first two cards to be a pair (the same value: two 7s, any two of 10 / J / Q / K, or a picked
# number that matches), and the gold to cover one more bet. Up to three splits a game.
func _can_split() -> bool:
	if phase != "turn" or mine.size() != 2 or doubled or split_wait.size() + split_done.size() >= MAX_SPLITS:
		return false
	var a := _pair_value(mine[0])
	return a > 0 and a == _pair_value(mine[1]) and gold >= stake * 2 + _other_stake() and (not _trick("winter_king") or actions > 0)


# What a card counts as when looking for a pair to split: its rank, or for a die card, an Even Steven or an Odd Todd
# the number you picked (a 6 and an Even Steven set to 6 are a pair: Zachary, 9 Dec). 0: it can't pair.
func _pair_value(c: Dictionary) -> int:
	if bool(c["star"]):
		return 0
	if bool(c.get("die", false)) or c.has("opts"):
		var picked := int(c.get("pick", 0))
		return picked if picked >= 2 and picked <= 10 else 0
	return mini(int(c["rank"]), 10)      # any two tens pair: a 10, knave, queen or king with any other (Zachary, 9 Dec)


func _split() -> void:
	if not _can_split():
		return
	_act()
	split_stake = stake
	split_wait.push_front([mine.pop_back()])
	peeked = false
	var hands := split_wait.size() + split_done.size() + 1
	message = (Words.t("Split: two hands, %d on each. This is the first.") % stake) if hands == 2 else Words.t("Split again: %d hands, %d on each.") % [hands, stake]
	host.sfx("gt_op_split", 1.0, -2.0)
	_draw_mine()
	_bust_check()


func _double() -> void:
	if not _can_double():
		return
	_act()
	if has("redcap"):
		gold -= _redcap_fee()
	stake *= 2
	doubled = true
	host.sfx("gt_op_double", 1.0, -2.0)
	_sparks(_hand_at() + Vector2(-60, 0), 8, Color("#f0cc60"))
	_draw_mine()
	double_draw = int(mine[-1]["id"])
	_bust_check()                        # (a double no longer ends your turn: you may still cast, then end it)


func _can_cast(id: String) -> bool:
	return phase == "turn" and id != tied and id != spun and int(charges.get(id, 0)) > 0 and not mine.is_empty() and (not _trick("winter_king") or actions > 0)


func _cast(id: String) -> void:
	if not _can_cast(id):
		return
	_unlock_count("casts", 25, "charm/seal_moon")
	match id:
		"flip":
			var c: Dictionary = mine[mine.size() - 1]
			c["neg"] = not bool(c["neg"])
		"redraw":
			_break_card(mine[mine.size() - 1], _mine_center(mine.size() - 1))
			mine.pop_back()
			_draw_mine()
		"peek":
			if pile.is_empty() or peeked:
				return
			peeked = true
		"echo":
			var last: Dictionary = mine[mine.size() - 1]
			var e: Dictionary = _card(int(last["rank"]), int(last["suit"]), bool(last["neg"]), bool(last["star"]), bool(last["gilt"]))
			e["die"] = bool(last.get("die", false))
			if last.has("opts"):
				e["opts"] = last["opts"]
			_take(e)
		"nudge":
			if nudged:
				return
			nudged = true
		"ward":
			if warded:
				return
			warded = true
		"trim":
			if mine.size() < 2:
				return
			_break_card(mine[mine.size() - 1], _mine_center(mine.size() - 1))
			mine.pop_back()
		"tithe":
			if tithed:
				return
			tithed = true
		"glimpse":
			if has("firefly"):
				# her hidden card is already face up: see two cards instead, one of them her next draw
				if glimpsed or house.is_empty():
					return
				glimpsed = true
				var real: Dictionary = house[house.size() - 1]
				var decoy: Dictionary = {}
				for k in 12:                     # another card of her deck with a different rank, if there is one
					var c: Dictionary = house[_rand(house.size())]
					if int(c["rank"]) != int(real["rank"]) or bool(c["star"]) != bool(real["star"]):
						decoy = c
						break
				if decoy.is_empty():
					decoy = _card(1 + (int(real["rank"]) + 4 + _rand(7)) % 13, _rand(4), false, false)
				foresight_id = int(real["id"])
				foresight = [real, decoy] if _rand(2) == 0 else [decoy, real]
				message = Words.t("Glimpse: one of these two is her next card.")
			else:
				if glimpsed or theirs.size() < 2:
					return
				glimpsed = true
		"swap":
			if theirs.is_empty():
				return
			if not glam_extra.is_empty() and switch_take < 0:
				# (Zachary, 11 Dec: at the Glamourer's table you choose which of her two face-up cards to take)
				switch_pick = true
				host.sfx("gt_flip", 1.2, -6.0)
				return
			var mine_last: Dictionary = mine[mine.size() - 1]
			if switch_take == 1:
				mine[mine.size() - 1] = glam_extra[0]
				glam_extra[0] = mine_last
				card_pop[int(glam_extra[0]["id"])] = clock
			else:
				mine[mine.size() - 1] = theirs[0]
				theirs[0] = mine_last
			switch_take = -1
			switch_pick = false
			card_pop[int(mine[mine.size() - 1]["id"])] = clock
			card_pop[int(theirs[0]["id"])] = clock
		"hush":
			if hushed:
				return
			hushed = true
			hush_at = theirs.size()
		"hex":
			if hexed:
				return
			hexed = true
		"stall":
			if stalled:
				return
			stalled = true
		"fortune":
			if fortuned:
				return
			fortuned = true
		"wane":
			var w: Dictionary = mine[mine.size() - 1]
			var r := int(w["rank"])
			if r <= 2 or bool(w.get("die", false)) or w.has("opts") or bool(w["star"]):
				return
			w["rank"] = 8 if r >= 11 else r - 2
			card_pop[int(w["id"])] = clock
		"goldleaf":
			if gold_round:
				return
			gold_round = true            # (Zachary, 10 Dec: "goldleaf all facecards played this round turn gold")
			for g in mine:
				_gild_face(g)
	_act()
	host.sfx("gt_sp_" + id, 1.0, -2.0)     # each spell its own sound (10 Dec)
	cast_id = id
	cast_t = 0.6
	_sparks(_house_at() if id in ["nudge", "glimpse", "hush", "hex", "stall"] else _hand_at(), 16, Color(str(SPELLS[id][2])), 90.0)
	if str(seals.get(id, "")) == "gold":
		var paid := maxi(1, int(_bets()[0])) * mine.size()   # the Gold Seal: the low bet for every card in your hand
		gold += paid
		message = Words.t("The gold seal pays %d.") % paid
		_coins(_hand_at(), side_at.position + Vector2(16, 24), mini(8, mine.size() * 2))
		host.sfx("gt_coins", 1.3, -6.0)
	if str(seals.get(id, "")) == "glass":
		if rng.randf() < 0.25:
			_forget(id)
			message = Words.t("The glass seal shatters: %s is gone.") % Words.t(SPELLS[id][0])
			host.sfx("gt_shatter")
	elif str(seals.get(id, "")) == "moon" and rng.randf() < 1.0 / 3.0:
		message = Words.t("The moonstone glows: %s costs nothing.") % Words.t(SPELLS[id][0])
		host.sfx("gt_fx_moon", 1.0, -4.0)
	else:
		charges[id] = int(charges[id]) - 1
	_bust_check()


func _forget(id: String) -> void:
	_undark("spell/" + id)
	spells.erase(id)
	seals.erase(id)
	charges.erase(id)
	if tied == id:
		tied = ""


# ---------------------------------------------------------------- rewards, charms, spells and packs
func _unknown_spells() -> Array:
	var out: Array = []
	for id in SPELLS:
		if not spells.has(id) and _unlocked("spell/" + str(id)):
			out.append(id)
	return out


func _offer_rewards() -> void:
	resume_to = "advance"
	offers.clear()
	var pool: Array = _unknown_spells()
	if not pool.is_empty():
		offers.append("spell/" + str(pool[_rand(pool.size())]))
	var charms := _open_charms()
	offers.append("charm/" + str(charms[_rand(charms.size())]))
	offers.append("gold")
	phase = "reward"
	offer_at = clock
	for k in offers.size():
		sounds_due.append([0.15 + 0.13 * k, "gt_flip", 1.0 + 0.07 * k, -5.0])


func _reward_gold() -> int:
	return 2 + int(_bets()[0])


# [what kind, its name, what it does] for a reward, a pack's choice or a shop item.
func _describe(o: String) -> Array:
	if o.begins_with("spell/"):
		var id := o.substr(6)
		var seal := str(seals.get(id, ""))
		var kind := Words.t("DARK SPELL") if dark.has("spell/" + id) else Words.t("SPELL")
		return [Words.t(str(SEAL_NAMES.get(seal, kind))), Words.t(SPELLS[id][0]), Words.t(SPELLS[id][1])]
	if o.begins_with("charm/"):
		var id := o.substr(6)
		return [Words.t("CHARM"), Words.t(CHARMS[id][0]), Words.t(CHARMS[id][1])]
	if o.begins_with("patron/"):
		var id := o.substr(7)
		var desc := Words.t(PATRONS[id][1])
		if id == "mimic" and mimic_meal != "":
			desc = _patron_text(Feast.MEALS[mimic_meal])
		if SEASON_PATRONS.has(id):
			desc += Words.t("  Match 2+ seasonal patrons to their suits in a win for a low bet per extra suit.")
		return [Words.t("BARGAIN") if bool(PATRONS[id][3]) else Words.t("PATRON"), Words.t(PATRONS[id][0]), desc]
	if o.begins_with("pack/"):
		var id := o.substr(5)
		return [Words.t("PACK"), Words.t(PACKS[id][0]), Words.t(PACKS[id][1])]
	if o.begins_with("wager/"):
		var id := o.substr(6)
		return [Words.t("WAGER"), Words.t(WAGERS[id][0]), Words.t("A side bet. %s %s") % [Words.t(WAGERS[id][1]), _wager_pay_text(id)]]
	return [Words.t("FAIRY GOLD"), "A purse", Words.t("Take %d gold.") % _reward_gold()]


func _take_reward(i: int) -> void:
	if phase != "reward" or i < 0 or i >= offers.size():
		return
	var o: String = offers[i]
	host.sfx("gt_buy")
	if o.begins_with("spell/"):
		_gain_spell(o.substr(6))
	elif o.begins_with("charm/"):
		_get_charm(o.substr(6))
	else:
		gold += _reward_gold()
		_resume()


# A new spell: straight in if there's a free slot, otherwise you choose one to replace (or keep yours).
func _gain_spell(id: String) -> void:
	if _spells_used() < max_spells:
		_rent("spell", id)
		spells.append(id)
		charges[id] = _uses(id)
		_resume()
	else:
		swap_new = id
		phase = "swap"


func _swap(i: int) -> void:
	if phase != "swap" or i < 0 or i >= spells.size():
		return
	_forget(str(spells[i]))
	_rent("spell", swap_new)
	spells.append(swap_new)
	charges[swap_new] = _uses(swap_new)
	host.sfx("gt_buy")
	_resume()


# A charm is used at once: on one of five cards from your deck, or (a seal) on one of your spells.
func _charm_slots() -> int:
	return CHARM_SLOTS + _n("bowerbird") + (1 if deck_id == "hollow" else 0) - (1 if _oath(4) else 0)


func _held_used() -> int:
	var n := 0
	for h in held:
		if not bool(h["dark"]):
			n += 1
	return n


# A charm you've won or picked: into a free slot, or used now if they're all full.
func _get_charm(id: String) -> void:
	if _held_used() < _charm_slots():
		held.append({"id": id, "dark": false})
		host.sfx("gt_glamour", 1.25, -6.0)
		_resume()
	else:
		_use_charm(id)


# Paying for a charm as you use it (the Fetch's price): false if you can't.
func _charm_hits_reserve() -> bool:
	return has("fetch") and ((phase == "shop" and not _market_allows(_charm_cost())) or (phase == "bet" and gold - _charm_cost() < int(_bets()[0])))


func _charm_warning() -> String:
	return _market_warning() if phase == "shop" else Words.t("Keep %d gold for Low.") % int(_bets()[0])


func _can_spend_held() -> bool:
	if has("fetch"):
		if _charm_hits_reserve():
			message = _charm_warning()
			host.sfx("deny")
			return false
		if gold < _charm_cost():
			message = _patron_text("The Fetch wants %d gold per charm.") % _charm_cost()
			host.sfx("deny")
			return false
	return true


func _spend_held(i: int) -> bool:
	if not _can_spend_held():
		return false
	if has("fetch"):
		gold -= _charm_cost()
	held.remove_at(i)
	armed = -1
	return true


func _held_press(i: int) -> void:
	if i < 0 or i >= held.size():
		return
	var id := str(held[i]["id"])
	if id == "false_trail":
		_throw_trail(i)
		return
	var select_finish := id in Effects.FINISHES and phase in ["shop", "bet"]
	var select_seal := id == "seal_red" and phase in ["shop", "bet", "turn"]
	if select_finish or select_seal:
		if not _can_spend_held():
			return
		resume_to = phase
		_use_charm(id, i)
		return
	if phase == "turn":
		if id.begins_with("seal_"):
			if (id == "seal_shadow" and spells.is_empty() and patrons.is_empty()) or (id != "seal_shadow" and spells.is_empty()):
				return
			if not _spend_held(i):
				return
			resume_to = "turn"
			_use_charm(id)
			return
		armed = -1 if armed == i else i  # then pick a card in your hand
		message = "" if armed < 0 else Words.t("%s: pick a card in your hand.") % Words.t(CHARMS[id][0])
		host.sfx("gt_flip", 1.2, -6.0)
		return
	if phase in ["shop", "bet"]:
		var back := phase
		if not _spend_held(i):
			return
		resume_to = back
		_use_charm(id)


# The armed charm, on a card in your hand: it changes here and now, and in your deck for good.
func _held_on_card(k: int, confirmed: bool = false) -> void:
	if phase != "turn" or armed < 0 or armed >= held.size() or k < 0 or k >= mine.size():
		return
	var id := str(held[armed]["id"])
	var c: Dictionary = mine[k]
	if bool(c["star"]) or (id == "banish" and (mine.size() < 2 or deck.size() <= 1)):
		host.sfx("deny")
		return
	if not confirmed and _confirm_finish(c, id, _held_on_card.bind(k, true)):
		return
	if not _spend_held(armed):
		return
	var twin = _twin(c)
	match id:
		"shadow":
			c["neg"] = true
			if twin != null: twin["neg"] = true
		"gilt", "ember", "bloom", "silver", "crystal", "clover":
			_set_finish(c, id)
		"even", "odd", "die":
			for d in ([c, twin] if twin != null else [c]):
				if id == "die":
					d["die"] = true
					d.erase("opts")
				else:
					d["opts"] = [2, 4, 6] if id == "even" else [3, 5, 7]
					d["die"] = false
			c.erase("pick")
			_ask_pick(c)             # it rolls (or offers its three) right there in your hand
		"mirror":
			var copy: Dictionary = _card(int(c["rank"]), int(c["suit"]), bool(c["neg"]), false, bool(c["gilt"]))
			Effects.mirror(c, copy)
			deck.append(copy)
			message = Words.t("A copy of it goes into your deck.")
		"banish":
			_break_card(mine[k], _mine_center(k))
			mine.remove_at(k)
			_destroy_played(c)
			message = Words.t("Cut from your hand and your deck.")
		"dye0", "dye1", "dye2", "dye3":
			c["suit"] = id.substr(3).to_int()
			if twin != null: twin["suit"] = c["suit"]
		_:
			_enchant(id, c)
			if twin != null: _enchant(id, twin)
	card_pop[int(c["id"])] = clock
	card_turn[int(c["id"])] = clock
	host.sfx("gt_glamour", 0.8 if id in ["shadow", "banish"] else 1.0, -3.0)
	_card_fx("charm", _hand_at() + Vector2(0, -10))
	if message.ends_with(Words.t("pick a card in your hand.")):
		message = ""
	_bust_check()


# The same card in your deck (cards in play are copies of the deck's).
# Keep the original art and the preview in sync. Only the callback changes the run.
func _finish_label(c: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in Effects.FINISHES:
		if not Effects.active(c, key):
			continue
		var title := Words.t(Effects.LABELS[key])
		if key == "bloom":
			title += " +%d" % int(c.bloom)
		elif key == "ember":
			title += " (%d)" % int(c.ember)
		parts.append(title)
	return " + ".join(parts)


func _finish_rule(c: Dictionary) -> String:
	match Effects.finish(c):
		"gilt": return Words.t("+2 gold on a win")
		"silver": return Words.t("Half back on a loss")
		"clover": return Words.t("Chance of a bonus or a push")
		"bloom": return Words.t("Grows by 1 per win")
		"crystal": return Words.t("x2 on a win. 1 in 4 to shatter.")
		"ember": return Words.t("x1.5 until it burns up")
	return ""


func _confirm_finish(c: Dictionary, kind: String, accept: Callable) -> bool:
	if kind not in Effects.FINISHES or Effects.finish(c) == "":
		return false
	if Effects.active(c, kind):
		host.sfx("deny")
		return true
	var after := c.duplicate(true)
	Effects.apply(after, kind)
	var trade := {"cards": [c, after], "labels": [_finish_label(c), _finish_label(after)],
		"rules": [_finish_rule(c), _finish_rule(after)],
		"note": Words.t("The Rainbow Seal stays.") if c.get("rainbow", false) else Words.t("The old finish will be lost.")}
	host.menu.confirm(Words.t("Replace finish?"), accept, trade)
	return true


# Keep copy-specific effects (a temporary Flip, frozen art or a die pick)
# separate from the permanent card in the player's deck.
func _set_finish(c: Dictionary, kind: String) -> void:
	Effects.apply(c, kind)
	var original = _twin(c)
	if original == null:
		return
	Effects.apply(original, kind)
	var id := int(original.id)
	if not frost_card.is_empty() and int(frost_card.id) == id:
		Effects.apply(frost_card, kind)
	_pile_sync(id)


func _update_counter(c: Dictionary, key: String, value: int) -> void:
	c[key] = value
	var original = _twin(c)
	if original != null:
		original[key] = value
		var id := int(original.id)
		if not frost_card.is_empty() and int(frost_card.id) == id:
			frost_card[key] = value
		_pile_sync(id)


# Remove the physical card during settlement, even when the player skips
# the count. Leave the dealt face in place so totals and split hands still
# show which card was paid. The last win includes the Rainbow multiplier.
func _destroy_played(c: Dictionary) -> void:
	var id := Effects.owner(c)
	var original = _twin(c)
	if original != null:
		deck.erase(original)
	_pile_sync(id)
	if not frost_card.is_empty() and int(frost_card.id) == id:
		frost_card = {}


func _twin(c: Dictionary) -> Variant:
	var id := Effects.owner(c)
	for d in deck:
		if int(d["id"]) == id:
			return d
	return null


func _enchant(kind: String, c: Dictionary) -> void:
	match kind:
		"ace": c["rank"] = 1
		"royal": c["rank"] = 12
		_: Effects.apply(c, kind)


func _gild_face(c: Dictionary) -> void:
	if int(c["rank"]) < 11 or not Effects.can_gild(c):
		return
	_set_finish(c, "gilt")
	card_pop[int(c["id"])] = clock
	_sparks(_hand_at(), 8, Color("#ffd75a"), 60.0)


func _grow_bloom(c: Dictionary) -> void:
	_update_counter(c, "bloom", int(c["bloom"]) + 1)


# Your charm slots, under the spells: each charm's little picture; a shadow copy edged in purple.
func _draw_held(r: Rect2) -> void:
	var caption := TableHud.word("CHARMS %d/%d%s") % [_held_used(), _charm_slots(), _patron_text("  %d GOLD EACH") % _charm_cost() if has("fetch") else ""]
	var large: bool = host.touch and host.width(caption,"body") <= r.size.x
	var face := "body" if large else "micro"
	var span: float = minf(r.size.x, host.width(caption, face))
	TableHud.center(host, Rect2(r.position + Vector2(0, -2), Vector2(span, 15)), caption, face, host.TEAL)
	var origin := r.position + Vector2(0, 14)
	var max_side := mini(42, floori(side_at.end.y - 47 - origin.y))
	charm_area = charm_bar.draw(self, origin, r.size.x, max_side)


func _held_box(i: int, t: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var edge := Color("#81b4ad") if i < held.size() else Color("#604e80")
	TableHud.plate(host, t, edge, Color("#171127"), 3)
	if i >= held.size():
		CharmBar.empty(host, t)
		return
	var h: Dictionary = held[i]
	var id := str(h["id"])
	var bid := "held/%d" % i
	host.hits.append([bid, t, true])
	if host.dragging and host.drag_id == bid:
		return  # Only the carried copy should be visible.
	var usable: bool = _can_throw_trail() if id == "false_trail" else phase in ["shop", "bet", "turn"]
	if usable and _charm_hits_reserve():
		usable = false
	if usable and id == "false_trail":
		cv.draw_rect(t.grow(1), Color("#81f3c6"),false,1.0)
	if armed == i:
		cv.draw_rect(t.grow(1), Color("#7fd6b4"), false, 1.0)
	elif host.hover == bid:
		cv.draw_rect(t.grow(-1), host.PANEL_HOVER)
	CharmBar.paint(self, t, i, 2, usable)
	if host.hover == bid:
		cv.draw_rect(t, Color("#7fd6b4", 0.8), false, 1.0)
		if _charm_hits_reserve() and (id != "false_trail" or _can_throw_trail()):
			tip = _charm_warning()
			return
		if id == "false_trail":
			tip = Words.t(CHARMS[id][0]) + "  " + Words.t(CHARMS[id][1])
			return
		tip = Words.t("%s%s: %s %s") % [Words.t("Shadow ") if bool(h["dark"]) else "", Words.t(CHARMS[id][0]), Words.t(CHARMS[id][1]),
			Words.t("%s it, then a card in your hand.") % host.click_word() if phase == "turn" and not id.begins_with("seal_") else (Words.t("Drag to the bin to discard.") if host.touch else Words.t("Click to use it now. Drag it to the bin to throw it away."))]

func _use_charm(id: String, slot: int = -1) -> void:
	pick_kind = id
	finish_slot = slot
	if slot < 0:
		_unlock_count("charms", 10, "patron/knocker")
	if id == "drops":
		_rainbow_drops()
		_resume()
		return
	if id == "seal_red" and spells.is_empty():
		_seal_card_pick()                # nothing to seal but a card
		return
	if id == "seal_shadow":
		if spells.is_empty() and patrons.is_empty():
			_resume()
		else:
			phase = "pickdark"
		return
	if id.begins_with("seal_"):
		if spells.is_empty():
			_resume()
		else:
			phase = "pickspell"
		return
	var pool: Array = []
	for c in deck:
		var ok := true
		match id:
			"shadow": ok = not bool(c["neg"]) and not bool(c["star"])
			"wild": ok = not bool(c["star"])
			"gilt", "clover", "silver", "bloom", "crystal", "ember":
				ok = not Effects.active(c, id) and (id == "gilt" or not bool(c["star"]))
			"die", "even", "odd": ok = not bool(c["star"]) and not bool(c.get("die", false)) and not c.has("opts")
			"banish": ok = deck.size() > 20
			"dye0", "dye1", "dye2", "dye3": ok = int(c["suit"]) != id.substr(3).to_int() and not bool(c["star"])
			"ace": ok = int(c["rank"]) != 1 and not bool(c["star"])
			"royal": ok = int(c["rank"]) != 12 and not bool(c["star"])
		if ok:
			pool.append(c)
	_offer_card_targets(pool)


func _offer_card_targets(pool: Array) -> void:
	# Canceling a trade must not reroll the five targets for free.
	if finish_slot >= 0:
		var ids: Array = held[finish_slot].get("targets", [])
		pick_cards = pool.filter(func(c): return ids.has(int(c.id)))
		if pick_cards.is_empty():
			pick_cards = _some(pool, 5)
			held[finish_slot]["targets"] = pick_cards.map(func(c): return int(c.id))
		else:
			pick_cards.sort_custom(func(a,b): return ids.find(int(a.id)) < ids.find(int(b.id)))
	else:
		pick_cards = _some(pool, 5)
	if pick_cards.is_empty():
		_resume()
	else:
		phase = "pick"


# Rainbow Drops: one patron at random keeps a rainbow seal (x1.5 on wins); the rest are destroyed.
func _rainbow_drops() -> void:
	if patrons.is_empty():
		return
	var keep := str(patrons[_rand(patrons.size())])
	var lost := 0
	for k in range(patrons.size() - 1, -1, -1):
		if str(patrons[k]) != keep or patrons.find(keep) != k:
			_undark("patron/" + str(patrons[k]))
			_remove_patron_at(k)
			lost += 1
	prism[keep] = int(prism.get(keep, 0)) + 1
	seat_pop[keep] = clock
	message = Words.t("Rainbow drops: your %s shines (x1.5 on wins)%s.") % [Words.t(PATRONS[keep][0]), Words.t("; %d other patron%s gone") % [lost, "" if lost == 1 or Words.locale != "en" else "s"] if lost > 0 else ""]
	host.sfx("gt_fx_drops", 1.0, -3.0)
	if lost > 0:
		host.sfx("gt_shatter", 0.9, -4.0)


# The Rainbow Seal on a card instead of a spell.
func _seal_card_pick() -> void:
	pick_kind = "seal_red"
	var pool: Array = []
	for c in deck:
		if not bool(c.get("rainbow", false)) and not bool(c["star"]):
			pool.append(c)
	_offer_card_targets(pool)


func _spend_finish_slot() -> bool:
	if finish_slot < 0:
		return true
	if finish_slot >= held.size() or held[finish_slot].id != pick_kind or not _spend_held(finish_slot):
		return false
	finish_slot = -1
	_unlock_count("charms", 10, "patron/knocker")
	return true


func _pick(i: int, confirmed: bool = false) -> void:
	if phase != "pick" or i < 0 or i >= pick_cards.size():
		return
	var c: Dictionary = pick_cards[i]          # (the deck's own card, not a copy)
	if not confirmed and _confirm_finish(c, pick_kind, _pick.bind(i, true)):
		return
	if not _spend_finish_slot():
		return
	match pick_kind:
		"shadow": c["neg"] = true
		"wild": c["star"] = true
		"gilt", "clover", "silver", "bloom", "crystal", "ember": _set_finish(c, pick_kind)
		"die": c["die"] = true
		"even": c["opts"] = [2, 4, 6]
		"odd": c["opts"] = [3, 5, 7]
		"ace", "royal": _enchant(pick_kind, c)
		"seal_red":
			c["rainbow"] = true
			# A seal can target a card already dealt this turn, including a split.
			if resume_to == "turn":
				var hands: Array = [mine] + split_wait
				for done in split_done:
					hands.append(done.cards)
				for hand in hands:
					for face in hand:
						if Effects.owner(face) == int(c.id):
							face["rainbow"] = true
			if not frost_card.is_empty() and int(frost_card.id) == int(c.id):
				frost_card["rainbow"] = true
		"mirror":
			var twin: Dictionary = _card(int(c["rank"]), int(c["suit"]), bool(c["neg"]), bool(c["star"]), bool(c["gilt"]))
			Effects.mirror(c, twin)
			deck.append(twin)
		"banish":
			_destroy_played(c)
		_: c["suit"] = pick_kind.substr(3).to_int()
	host.sfx("gt_glamour", 0.8 if pick_kind == "shadow" or pick_kind == "banish" else 1.0, -3.0)
	if pick_kind not in Effects.FINISHES and pick_kind != "banish":
		_pile_sync(int(c["id"]))
	_resume()


func _seal(i: int) -> void:
	if phase != "pickspell" or i < 0 or i >= spells.size():
		return
	if not _spend_finish_slot():
		return
	var id: String = spells[i]
	var spent: int = _uses(id) - int(charges.get(id, 0)) if str(seals.get(id, "")) != "glass" else 0
	seals[id] = {"seal_red": "red", "seal_glass": "glass", "seal_gold": "gold", "seal_moon": "moon"}.get(pick_kind, "glass")
	charges[id] = maxi(0, _uses(id) - spent)
	host.sfx("gt_glamour", 1.15, -3.0)
	_resume()


# A Shadow Seal (reworked 10 Dec; Zachary: the old trade "works backwards ... switch it to a dark spell or patron is a
# negative slot count"): like a Negative joker, a dark spell or patron simply takes up no slot. Nothing to undo when it
# goes: it was never counted.
func _darken(what: String) -> void:
	if phase != "pickdark" or dark.has(what):
		return
	dark.append(what)
	host.sfx("gt_dark", 1.0, -3.0)
	_resume()


# The shadow toll (Z, 12 Dec: the Shadow Seal "is too OP it needs a downside"; Z picked a toll): each time a new
# dealer sits down, every dark spell or patron takes a tenth of your gold, so the free slot costs more the richer
# you are.
func _shadow_cost(amount: int, seals_count: int) -> int:
	return mini(amount, ceili(float(amount) * seals_count / 10.0))


func _shadow_toll() -> void:
	if dark.is_empty() or round_no <= 1 or gold <= 0:
		return
	var toll := _shadow_cost(gold, dark.size())
	gold -= toll
	var note := Words.t("The shadows take their toll: -%d gold.") % toll
	rent_note = note if rent_note == "" else rent_note + " " + note
	host.sfx("gt_dark", 0.8, -4.0)


func _undark(what: String) -> void:
	dark.erase(what)


# The slots in use: everything that isn't dark.
func _spells_used() -> int:
	var n := 0
	for id in spells:
		if not dark.has("spell/" + str(id)):
			n += 1
	return n


func _seats_used() -> int:
	var n := 0
	for id in patrons:
		if not dark.has("patron/" + str(id)):
			n += 1
	return n


# ---------------------------------------------------------------- the Moonlit Market
func save_market() -> void:
	if phase == "shop":
		host.best["glimmerjack_market"] = _snapshot("shop")
	elif phase == "over":
		host.best.erase("glimmerjack_market")
	elif not hand_save.is_empty() and not phase in ["title", "decks", "won", "book"]:
		# continue run (Z, 12 Dec: "if you exit you can start back at the beginning of the hand"): the run as it
		# stood when this hand's bet was offered
		host.best["glimmerjack_market"] = hand_save.duplicate(true)


# The run, for the save: the market's fields and the extras since. At a hand ("bet"), the table too.
func _snapshot(at: String) -> Dictionary:
	var snapshot := {}
	for field in MARKET_FIELDS:
		snapshot[field] = get(field)
	snapshot["legacy_clears"] = legacy_clears
	snapshot["fp_unit"] = fp_unit
	snapshot["gold_power"] = gold_power
	if house_broken and at == "shop":
		snapshot["fp_entry"] = fp_entry
	snapshot["oath"] = oath
	snapshot["ride_left"] = ride_left
	snapshot["trail_spent"] = trail_spent
	snapshot["rented"] = rented.duplicate(true)
	snapshot["prism"] = prism.duplicate()
	snapshot["cu_ready"] = cu_ready
	snapshot["rat_wins"] = rat_wins
	snapshot["mimic_meal"] = mimic_meal
	snapshot["final_boss"] = final_boss
	snapshot["route_reserved"] = true
	snapshot["stake_reserved"] = true
	if at == "shop":
		snapshot["market_tricks"] = market_tricks.duplicate()
	snapshot["at"] = at
	if at == "bet":
		snapshot["crown_losses"] = crown_losses
		snapshot["first_guard"] = first_guard
		snapshot["queen_bonus"] = queen_bonus
		for field in HAND_FIELDS:
			snapshot[field] = get(field)
	return snapshot.duplicate(true)


func _enter_shop() -> void:
	tied = ""
	spun = ""
	if house_broken:
		_stat_max("free_play", fp_depth)
		_bundle_free_gold()
	hag_took = ""
	hag_seat = -1
	if lost_here == 0:
		_unlock("charm/ember")
	rounds_done += 1
	if _hunt_table() and round_no == 3 and ride_left < 0:
		_start_riders()
	if _hunt_table() and round_no == 7:
		for i in range(held.size()-1,-1,-1):
			if held[i].id == "false_trail": held.remove_at(i)
	_stat_add("dealers")
	if dealer_stack <= 0:
		beaten.append(_name())
	if has("leprechaun"):
		lep_pot = ceili(lep_pot * (1.2 if _mimics("leprechaun") else 1.1))         # the pot earns its interest
		_chimes(["leprechaun"], 0.9)
	if has("squirrel"):
		gold += mini(100, int(gold / 5.0)) * _n("squirrel")
		_chimes(["squirrel"], 0.6)
	if has("knocker"):
		var gilt := deck.filter(func(c): return bool(c["gilt"])).size()
		if gilt > 0:
			gold += gilt * _n("knocker")
			_chimes(["knocker"], 0.7)
	rerolls = 0
	sell_what = ""
	mine.clear()
	theirs.clear()
	message = ""
	_stock()
	if next_dealer.is_empty():
		_reserve_next()
	_reserve_market_tricks()
	phase = "shop"
	if house_broken:
		fp_entry = gold
	save_market()
	host.sfx("gt_shop")
	if rounds_done >= RUN_LEN and not house_broken:
		message = Words.t("Queen Aurelith is waiting. Spend well.")
	if _hunt_table() and round_no + 1 >= HUNT_LEN:
		message = Words.t("%s is waiting. Spend well.") % Words.t(FINAL_BOSSES[final_boss][0])
	elif _hunt_table() and HUNT_BOSSES.has(round_no + 1):
		message = "The next dealer sits down Crowned: a boss. Spend well."


# A reroll costs more with each dealer you've passed, and more again each time you reroll in the same market
# (Zachary, 9 Dec: "the shop re rolls need to be scaled to be a little more per re roll i thought it was too easy").
# Dealer 1: 3, 5, 7...  Dealer 5: 7, 13, 19...
func _reroll_price() -> int:
	if has("jay") and rerolls == 0:
		return 0
	var price: int = 2 + round_no + rerolls * (1 + round_no)
	return ceili(price / 2.0) if has("weasel") else price


# Payouts and previews use the same run counters. Echo Bell contributes to a
# Harper or Bee when it grows, not a second time when the bonus is read.
func _run_multiplier(id: String, copies: int = 1) -> float:
	match id:
		"lonelyking": return 1.0 + maxi(0, seats - _seats_used()) * copies
		"harper": return 1.0 + 0.5 * harp_stacks
		"bee": return 1.0 + 0.1 * bee_stacks
		"horn": return 1.0 + 0.2 * rounds_done * copies
		"moonhare": return 1.0 + (1.0 if _mimics(id) else 0.5) * moon_run
		"cusith": return pow(2.0, copies) if cu_ready else 1.0
		"thorn", "wisp", "clurichaun": return 1.0 + copies + int(_mimics(id))
	return 1.0


const LIVE_PATRONS := ["harper", "bee", "horn", "moonhare", "cusith", "thorn", "wisp", "clurichaun"]


func _patron_copies(id: String, adding: bool) -> int:
	var count := _n(id)
	if adding:
		count += 1
		# A purchase is appended to the bar, so trailing Bells gain a target.
		if ECHO_OK.has(id):
			for i in range(patrons.size() - 1, -1, -1):
				if patrons[i] != "echo":
					break
				if i != _held_seat():
					count += 1
	return count


func _patron_value(id: String, adding: bool = false) -> String:
	if id not in LIVE_PATRONS:
		return ""
	var m := _run_multiplier(id, _patron_copies(id, adding))
	return "x" + (str(int(m)) if is_equal_approx(m, roundf(m)) else ("%.1f" % m))


func _patron_status(id: String, adding: bool = false, seat: int = -1) -> String:
	if id in ["lonelyking", "ratking", "goldsmith", "mimic"]:
		return Feast.status(self, id, adding)
	var value := _patron_value(id, adding)
	var lead := Words.t("If taken" if adding else "Now")
	match id:
		"horn": return Words.t("%s %s  /  %d cleared") % [lead, value, rounds_done]
		"moonhare": return Words.t("Next win %s  /  Streak %d") % [value, moon_run]
		"cusith": return Words.t("Next win %s") % value
		"cat": return Words.t("%d%% to win a tie") % roundi(100.0 * (1.0 - pow(0.5, _patron_copies(id, adding))))
		"leprechaun": return "" if adding else Words.t("Sell for %d gold") % _sell_price(id)
		"brownie": return "" if adding else Words.t("Used this round" if owl_used else "Ready")
		"crow": return "" if adding else Words.t("Used this round" if crow_used else "Ready")
		"knocker":
			var gilt := deck.filter(func(c): return bool(c["gilt"])).size()
			return Words.t("+%d gold per dealer") % (gilt * _patron_copies(id, adding))
		"squirrel": return Words.t("+%d at current gold") % (mini(100, int(gold / 5.0)) * _patron_copies(id, adding))
		"echo":
			if not adding and seat >= 0:
				var target := _echo_target(seat)
				if target in ECHO_OK:
					return Words.t("Copying %s %s") % [Words.t(PATRONS[target][0]), _patron_value(target)]
	return "%s %s" % [lead, value] if not value.is_empty() else ""


func _sell_price(id: String) -> int:
	if id == "mimic" and mimic_meal == "leprechaun":
		return maxi(_sell_price("leprechaun"), lep_pot)
	if has("wyrm") and id != "leprechaun":
		return 0
	var half := maxi(1, _patron_price(id) / 2)
	return maxi(half, lep_pot) if id == "leprechaun" else half


# First visit is the base price. Increase linearly, rounding up only on the final price.
func _market_price(base: int) -> int:
	return (base * (100 + MARKET_STEP * maxi(0,round_no-1)) + 99) / 100


func _patron_price(id: String) -> int:
	var price := maxi(1, _market_price(int(PATRONS[id][2])) - (2 if has("wyrm") else 0))
	return (price + 1) / 2 if _oath(3) else price


# Dear Market (oath 3): what the market sells stays for two dealers, then leaves.
func _rent(kind: String, id: String) -> void:
	if _oath(3) and (phase == "shop" or resume_to == "shop"):
		rented.append([kind, id, rounds_done])


# How many more dealers a rental stays for (counting the one at the table), or -1 if it isn't one.
func _rent_left(kind: String, id: String) -> int:
	for e in rented:
		if str(e[0]) == kind and str(e[1]) == id:
			return int(e[2]) + 2 - rounds_done
	return -1


# A rental's mark: a red tag with a crack and the dealers it has left.
func _rent_badge(at: Vector2, n: int) -> void:
	var cv: CanvasItem = host.canvas
	var r := Rect2(at, Vector2(17, 11))
	cv.draw_colored_polygon(host.cut_rect(r, 2), Color("#7a1e2e" if n > 1 else "#c0283e"))
	cv.draw_polyline(PackedVector2Array([at + Vector2(3, 1), at + Vector2(5, 5), at + Vector2(3, 7), at + Vector2(5, 10)]), Color("#ffd0d8"), 1.0)
	host.txt(at + Vector2(8, 1), str(n), "micro", Color("#ffd0d8"))


func _rentals_leave() -> void:
	var gone: Array = []
	for k in range(rented.size() - 1, -1, -1):
		var e: Array = rented[k]
		if int(e[2]) + 2 - rounds_done > 0:
			continue
		rented.remove_at(k)
		var id := str(e[1])
		if str(e[0]) == "patron":
			var at := patrons.find(id)
			if at < 0:
				continue
			_undark("patron/" + id)
			_remove_patron_at(at)
			gone.append(Words.t(PATRONS[id][0]))
		elif spells.has(id):
			_forget(id)
			gone.append(Words.t(SPELLS[id][0]))
	if not gone.is_empty():
		rent_note = Words.t("Rentals break: %s %s gone.") % [Words.t(" and ").join(PackedStringArray(gone)), ("is" if gone.size() == 1 else "are") if Words.locale == "en" else ""]
		host.sfx("gt_shatter", 1.1, -4.0)


func _seat_patron(id: String) -> void:
	_rent("patron", id)
	patrons.append(id)
	if patrons.size() >= 5:
		_unlock("patron/wyrm")
	if id == "pool":
		pool_at = rounds_done


func _pool_ready() -> bool:
	return pool_at >= 0 and rounds_done > pool_at


# The Reflecting Pool, sold or thrown away once it's ready: one of your other patrons, at random, doubled.
func _pool_reflects() -> void:
	var ready := _pool_ready()
	pool_at = -1
	if not ready:
		return
	var pool: Array = []
	for p in patrons:
		if p not in ["pool", "mimic"]:
			pool.append(p)
	if pool.is_empty():
		return
	var twin := str(pool[_rand(pool.size())])
	patrons.append(twin)
	seat_pop[twin] = clock
	message = Words.t("The pool reflects your %s: now there are two.") % Words.t(PATRONS[twin][0])
	host.sfx("gt_pt_pool", 1.0, -2.0)
	_chimes([twin], 0.6)


func _unowned() -> Array:
	var out: Array = []
	for id in PATRONS:
		if not _owns_patron(id) and _unlocked("patron/" + str(id)):
			if id == "matchmaker" and not _can_match():
				continue
			# The Moon Deck starts without Queens. Offer rank specialists once their rank exists.
			if id in ["gancanagh", "salamander"]:
				var rank := 12 if id == "gancanagh" else 7
				if not deck.any(func(c): return not bool(c["star"]) and int(c["rank"]) == rank):
					continue
			if id == "pool" and rng.randf() > 0.2:
				continue                 # the Reflecting Pool is rare: offered one time in five
			out.append(id)
	return out


func _stock() -> void:
	shop_items.clear()
	for id in _some(_unowned(), 2):
		shop_items.append({"kind": "patron", "id": id, "price": _patron_price(id), "sold": false})
	for k in 2:
		var id: String = str(["charm", "patron", "spell"][_rand(3)])
		if rng.randf() < 0.25:
			id = "mega_" + id            # a mega pack: keep two of five
		shop_items.append({"kind": "pack", "id": id, "price": _market_price(int(PACKS[id][2])), "sold": false})
	# the last stall sells a wager about half the time, while you can still own another
	var new_wagers: Array = []
	for id in WAGERS:
		if not wagers.has(id) and _unlocked("wager/" + str(id)):
			new_wagers.append(id)
	# (always, until you own your first: Zachary, 9 Dec, two dealers in: "i dont see side bets")
	if wagers.size() < MAX_WAGERS and not new_wagers.is_empty() and (wagers.is_empty() or rng.randf() < 0.5):
		var w: String = str(new_wagers[_rand(new_wagers.size())])
		shop_items[shop_items.size() - 1] = {"kind": "wager", "id": w, "price": _market_price(int(WAGERS[w][3])), "sold": false}
	if _oath(3):
		# Dear Market (Z, 12 Dec: "like Balatro's rented jokers: every spell and patron is cheap, but they break"):
		# Patrons were already discounted during pricing. Only halve eligible packs here.
		for item in shop_items:
			if _rental(item) and item.kind == "pack":
				item.price = (int(item.price) + 1) / 2


func _rental(item: Dictionary) -> bool:
	return _oath(3) and (str(item["kind"]) == "patron" or (str(item["kind"]) == "pack" and not str(item["id"]).ends_with("charm")))


# Match the next table's settlement order without mutating its deck, RNG or rentals.
func _entry_gold(amount: int) -> int:
	var seals_left := dark.size()
	for rental in rented:
		if int(rental[2]) + 2 <= rounds_done and dark.has(str(rental[0]) + "/" + str(rental[1])):
			seals_left -= 1
	var cash := amount + 3 * _n("pixie")
	return cash - _shadow_cost(cash, maxi(0, seals_left))


func _market_allows(price: int) -> bool:
	if price == 0:
		return true
	var left := gold - price
	var low := _next_low_bet()
	return left >= low and _entry_gold(left) >= low


func _market_warning() -> String:
	var low := _next_low_bet()
	if _entry_gold(low) < low:
		return Words.t("Keep %d gold for the minimum bet after the Shadow toll.") % low
	return Words.t("Keep %d gold for the next minimum bet.") % low


func _can_reach_bet() -> bool:
	var required := _next_low_bet() if house_broken or _hunt() else 1
	var cash := _entry_gold(gold)
	var owner := _pot_owner()
	if cash < required and patrons.has(owner) and _rent_left("patron", owner) != 0:
		cash += _sell_price(owner)
	return cash >= required


func _can_buy(item: Dictionary) -> bool:
	if bool(item["sold"]) or not _market_allows(int(item["price"])):
		return false
	if str(item["kind"]) == "wager":
		return wagers.size() < MAX_WAGERS and not wagers.has(str(item["id"]))
	# (never a second of a patron you own: one bought from a pack could still be on a stall)
	return str(item["kind"]) != "patron" or (_seats_used() < seats and not _owns_patron(str(item["id"])))


func _buy(i: int) -> void:
	if phase != "shop" or i < 0 or i >= shop_items.size():
		return
	if not _can_buy(shop_items[i]):
		if not shop_items[i].sold and not _market_allows(int(shop_items[i].price)):
			message = _market_warning()
			host.sfx("deny")
		return
	var item: Dictionary = shop_items[i]
	gold -= int(item["price"])
	item["sold"] = true
	host.sfx("gt_buy")
	if str(item["kind"]) == "patron":
		_seat_patron(str(item["id"]))
		_chimes([str(item["id"])], 0.18)          # it says hello
	elif str(item["kind"]) == "wager":
		wagers.append(str(item["id"]))
		if wager_on == "":
			wager_on = str(item["id"])
	else:
		resume_to = "shop"
		_open_pack(str(item["id"]))


func _pack_revealing() -> bool:
	return phase == "pack" and not pack_choices.is_empty() and not market._revealed(self, pack_choices.size() - 1)


func _reveal_pack() -> void:
	if not _pack_revealing():
		return
	pack_at = clock - PACK_BURST - 1.5
	pack_burst = true
	pack_skip_after = clock + 0.45
	sounds_due = sounds_due.filter(func(cue): return not cue[1] in ["gt_pack_shake", "gt_pack_burst", "gt_af_wax", "gt_af_fan", "gt_flip", "gt_sparkle"])
	host.sfx("gt_af_fan", 1.0, -4.0)


func _open_pack(id: String) -> void:
	sell_what = ""
	pack_kind = id
	_unlock_count("packs", 10, "patron/hedgehog")
	var mega: bool = id.begins_with("mega_")
	var n: int = 5 if mega else 3
	pack_left = mini(n, (2 if mega else 1) + _n("hedgehog"))
	pack_choices.clear()
	match id.trim_prefix("mega_"):
		"charm":
			for c in _some(_open_charms(), n):
				pack_choices.append("charm/" + str(c))
			if phase == "sweep" and _trail_possible() and not pack_choices.is_empty():
				pack_choices[0] = "charm/false_trail"
		"patron":
			for p in _some(_unowned(), n):
				pack_choices.append("patron/" + str(p))
		_:
			for s in _some(_unknown_spells(), n):
				pack_choices.append("spell/" + str(s))
	phase = "pack"
	host.sfx("gt_pack")
	pack_at = clock
	pack_burst = false
	pack_skip_after = clock + PACK_BURST + 0.13 * maxi(0, pack_choices.size() - 1) + 0.54
	sounds_due.append([0.15, "gt_pack_shake", 1.0, -5.0])
	sounds_due.append([PACK_BURST, "gt_pack_burst", 1.0, -2.0])
	sounds_due.append([PACK_BURST, "gt_af_wax", 1.0, -2.0])
	sounds_due.append([PACK_BURST + 0.2, "gt_af_fan", 1.0, -4.0])
	for k in pack_choices.size():
		var o: String = pack_choices[k]
		sounds_due.append([PACK_BURST + 0.1 + 0.13 * k, "gt_flip", 1.0 + 0.07 * k, -4.0])
		if _rare(o):
			sounds_due.append([PACK_BURST + 0.3 + 0.13 * k, "gt_sparkle", 1.15, -4.0])


func _pack_pick(i: int) -> void:
	if phase != "pack" or i < 0 or i >= pack_choices.size():
		return
	var o: String = pack_choices[i]
	if o == "charm/false_trail" and (_held_used() >= _charm_slots() or not _trail_possible()):
		message = Words.t("Free a charm slot first.")
		host.sfx("deny")
		return
	if o.begins_with("patron/") and (_seats_used() >= seats or _owns_patron(o.substr(7))):
		return
	sell_what = ""
	pack_choices.remove_at(i)
	pack_left -= 1
	if o.begins_with("patron/"):
		_seat_patron(o.substr(7))
		host.sfx("gt_buy")
		_resume()
	elif o.begins_with("spell/"):
		host.sfx("gt_buy")
		_gain_spell(o.substr(6))
	else:
		host.sfx("gt_buy")
		_get_charm(o.substr(6))


func _reroll() -> void:
	if phase != "shop":
		return
	if not _market_allows(_reroll_price()):
		message = _market_warning()
		host.sfx("deny")
		return
	gold -= _reroll_price()
	rerolls += 1
	_stock()
	host.sfx("gt_reroll", 1.0 + 0.04 * mini(rerolls, 6), -3.0)


# One selection and price for both the market and the pack footer. A sale never consumes a pick.
func _sale_label() -> String:
	if sell_what.begins_with("seat/"):
		var k := sell_what.substr(5).to_int()
		if k >= 0 and k < patrons.size():
			var id := str(patrons[k])
			return Words.t("Sell %s  +%d") % [Words.t(PATRONS[id][0]), _sell_price(id)]
	elif sell_what.begins_with("spell/") and spells.has(sell_what.substr(6)):
		return Words.t("Sell %s  +%d") % [Words.t(SPELLS[sell_what.substr(6)][0]), SELL_SPELL]
	return ""


# A sold rental must not expire a new copy bought later.
func _end_rental(kind: String, id: String) -> void:
	for i in rented.size():
		if rented[i][0] == kind and rented[i][1] == id:
			rented.remove_at(i)
			return


func _sell() -> void:
	if phase not in ["shop", "pack"] or _sale_label() == "":
		return
	if sell_what.begins_with("seat/"):
		var k := sell_what.substr(5).to_int()
		var gone := str(patrons[k])
		gold += _sell_price(gone)
		_end_rental("patron", gone)
		_undark("patron/" + gone)
		_remove_patron_at(k)
		if not patrons.has(gone):
			prism.erase(gone)
		if gone == "leprechaun":
			lep_pot = 0
		if gone == "pool":
			_pool_reflects()
	else:
		_end_rental("spell", sell_what.substr(6))
		_forget(sell_what.substr(6))
		gold += SELL_SPELL
	sell_what = ""
	host.sfx("gt_sell", 1.0, -2.0)


# Her purse falls past a quarter: her face cracks (or, in shadow, she rages), and she plays harder (QUEEN_POWERS),
# borrowing tricks she keeps. Her gilded purse emptied, she sheds her skin and comes back with a new one (_queen_shed).
func _queen_check() -> void:
	if dealer != "queen" or house_broken or queen_full <= 0:
		return
	if dealer_stack <= 0:
		if not _shadow():
			shed_due = true              # one form down, still the same dealer
		return
	var f := float(dealer_stack) / float(queen_full)
	var q := 0 if f > 0.75 else (1 if f > 0.5 else (2 if f > 0.25 else 3))
	var want := q + (SHADOW_AT if _shadow() else 0)
	if want <= queen_phase:
		return
	var was := queen_phase
	queen_phase = want
	_queen_powers(was)
	crack_at = clock
	var face := _queen_face()
	if not _shadow():
		flash = 0.25
		flash_col = Color("#f0cc60")
		_sparks(face, 30, Color("#f0cc60"), 90.0)
		host.sfx("gt_crack", [1.0, 1.0, 0.85, 0.75][queen_phase], -2.0)
		_gesture("cover", "gasp", 1.4)
		_talk("crack%d" % queen_phase)
		if queen_phase <= 2:
			_sheet_play(["", "crack", "chip"][queen_phase])   # the gold seams, then a cheek and an eye fall away
		message = Words.t("She cracks!  %s") % Words.t(QUEEN_POWERS[queen_phase])
	else:
		flash = 0.35
		flash_col = Color("#6a2aa8")
		_sparks(face, 40, Color("#d070ff"), 120.0)
		for k in 16:
			_smoke(face + Vector2(rng.randf_range(-40, 40), rng.randf_range(-10, 60)), 30.0)
		host.sfx("gt_crack", 0.6, -2.0)
		sounds_due.append([0.3, "gt_laugh_shadow_queen", 0.85, -2.0])
		_talk("rage%d" % queen_phase)
		_sheet_play("angry")
		message = Words.t("Her shadow deepens!  %s") % Words.t(QUEEN_POWERS[queen_phase])


# Every power from the last step up to this one: the tricks she borrows (she keeps them all).
func _queen_powers(was: int) -> void:
	for k in range(was + 1, queen_phase + 1):
		if QUEEN_TRICKS.has(k) and not borrowed.has(QUEEN_TRICKS[k]):
			borrowed.append(QUEEN_TRICKS[k])


# The Gilded Queen's purse is empty: her mask shakes, sheds gold and bursts, and the Shadow Queen sits down with a
# new purse (the bar fills again, red). What's left over from the blow that broke her doesn't carry over.
func _queen_shed() -> void:
	var was := queen_phase
	queen_phase = SHADOW_AT
	_queen_powers(was)
	crack_at = clock
	shift_at = clock                     # the mask shakes and sheds gold, then bursts (_queen_tick)
	shift_done = false
	sheet_clip = "unmask"                # the mask shatters and shadow spreads through her wings (5.4 s)
	sheet_at = clock
	_af_encounter(11, 5.4)               # then her name card, once the shadow has her, and her red bar refills
	var face := _queen_face()
	_sparks(face, 30, Color("#f0cc60"), 110.0)
	host.sfx("gt_crack", 0.7, 0.0)
	sounds_due.append([0.45, "gt_crack", 0.6, -2.0])
	sounds_due.append([SHIFT_SWAP + 0.3, "gt_laugh_shadow_queen", 0.9, -1.0])
	_talk("crack3")
	queen_full = _oath_purse(QUEEN_PURSE * int(_bets()[0]) + queen_bonus)
	dealer_stack = queen_full
	first_guard = true
	stack_shown = 0.0                    # (the bar refills before your eyes)
	bar_ghost = 0.0
	message = Words.t("Her mask falls! The Shadow Queen, with a new purse. Double losses, dark card.")


# You bankrupt her: she cracks all over, shatters, and is gone. Sorrel comes back to the table (_queen_tick), then
# _queen_beaten() shows the win.
func _queen_falls() -> void:
	if not _shadow() or not shift_done:            # (broke in one blow: the mask is off at once)
		queen_phase = maxi(queen_phase, SHADOW_AT)
		shift_at = clock - SHIFT_SWAP
		shift_done = true
	phase = "dying"
	die_at = clock
	die_steps = 0
	mine.clear()
	theirs.clear()
	split_wait.clear()
	split_done.clear()
	message = ""
	stamp = ""
	die_rays.clear()
	for k in 11:
		var ray: Array = [Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))]
		var ang := TAU * k / 11.0 + rng.randf_range(-0.2, 0.2)
		for q in 5:
			ang += rng.randf_range(-0.5, 0.5)
			ray.append(Vector2(ray[-1]) + Vector2.RIGHT.rotated(ang) * rng.randf_range(5, 11))
		die_rays.append(ray)
	_talk("die")
	_gesture("cover", "gasp", DIE_SHATTER)
	host.sfx("gt_crack", 0.8, 0.0)
	_record_queen_win()


# The Hunt is won: the final boss is bankrupt. On to the victory screen, then free play.
func _hunt_won() -> void:
	_unlock("charm/drops")
	rounds_done += 1
	_stat_add("dealers")
	beaten.append(_name())
	house_broken = true
	new_best = host.record(rounds_done)
	_record_win()
	phase = "won"
	over_at = clock
	host.sfx("gt_house")


func _record_queen_win() -> void:
	rounds_done += 1
	beaten.append(Words.t("Queen Aurelith"))
	house_broken = true
	new_best = host.record(rounds_done)
	_record_win()
	flirt_line = ""


# A victory advances the shared ladder and records a win on this deck only.
func _record_win() -> void:
	# Read the old score before setting the first-win flag (legacy Wild Hunt saves).
	var best_oath := maxi(_oath_won(deck_id), oath)
	host.best["cards_wins"] = _wins() + 1          # each win opens the next deck
	host.best["cards_won_" + deck_id] = 1
	_stat_add("queens")
	if crown_losses < CROWN_LIMIT:
		_stat_add("crowns")
	host.best["cards_oath_" + deck_id] = best_oath
	if int(host.best.get("cards_oath_sel", 0)) == 0:
		host.best["cards_oath_sel"] = 1                # (Z: the Hunt "becomes the default play option")


func _queen_beaten() -> void:
	if phase != "dying":
		return
	phase = "won"
	over_at = clock
	host.sfx("gt_house")


# Her death, step by step: cracks run all over her, she shatters, Sorrel fades into the empty chair and has a word.
func _dying_tick() -> void:
	var t := clock - die_at
	var face := _queen_face()
	if die_steps == 0 and t >= 0.7:
		die_steps = 1
		host.sfx("gt_crack", 0.7, -1.0)
		_sparks(face, 20, Color("#fff0c0"), 80.0)
	if die_steps == 1 and t >= 1.3:
		die_steps = 2
		host.sfx("gt_crack", 0.55, 0.0)
		host.sfx("gt_gasp_shadow_queen", 0.85, -1.0)
		_sparks(face, 30, Color("#e070ff"), 110.0)
	if die_steps == 2 and t >= DIE_SHATTER:
		die_steps = 3
		queen_gone = true
		flash = 0.9
		flash_col = Color("#fff6e8")
		host.sfx("gt_crack", 0.4, 2.0)
		host.sfx("gt_house", 0.7, -2.0)
		var cols := [Color("#5a3a82"), Color("#3e2662"), Color("#5a2a9a"), Color("#d070ff"), Color("#ffd75a"), Color("#8fd0ff")]
		var kx := felt_at.size.x / 466.0
		for k in 90:
			var at := felt_at.position + Vector2((233.0 + rng.randf_range(-60, 60)) * kx, rng.randf_range(24, 150))
			qfx.append({"kind": "shard", "p": at, "v": (at - face).normalized() * rng.randf_range(60, 200) + Vector2(0, -60),
				"life": rng.randf_range(1.0, 1.8), "col": cols[rng.randi_range(0, cols.size() - 1)], "rot": rng.randf_range(0, TAU),
				"spin": rng.randf_range(-9, 9), "size": rng.randf_range(2.0, 5.0)})
		for k in 30:
			_smoke(face + Vector2(rng.randf_range(-40, 40), rng.randf_range(-10, 70)), 40.0)
		_sparks(face, 60, Color("#ffd75a"), 180.0)
		said_t = 0.0
		dealer = "sorrel"                # (the felt changes under the flash; she's not in her chair yet)
		borrowed.clear()
		crowned = false
		enter_at = die_at + DIE_SORREL
		enter_len = 1.0
	if die_steps == 3 and t >= DIE_SORREL:
		die_steps = 4
		queen_gone = false
		host.sfx("gt_arrive", 1.1, -4.0)
		for k in 24:
			_sparks(face + Vector2(rng.randf_range(-30, 30), rng.randf_range(-10, 60)), 1, Color("#a7f0e0"), 30.0)
	if die_steps == 4 and t >= DIE_TALK:
		die_steps = 5
		var first := int(host.best.get("cards_flirted", 0)) == 0
		host.best["cards_flirted"] = 1
		_talk("flirt_first" if first else "flirt")
		flirt_line = said
		said_t = DIE_END - DIE_TALK
		_gesture("", "happy", 2.5)
	if t >= DIE_END:
		_queen_beaten()


func _petal(at: Vector2, gust: bool = false) -> void:
	var cols := [Color("#ffb8dc"), Color("#fff2c4"), Color("#ffd0f0"), Color("#f0f8ff"), Color("#a8f090")]
	qfx.append({"kind": "petal", "p": at, "v": Vector2(rng.randf_range(20, 70) if gust else rng.randf_range(-6, 6), rng.randf_range(12, 26)),
		"life": rng.randf_range(2.5, 4.5), "col": cols[rng.randi_range(0, cols.size() - 1)], "ph": rng.randf_range(0, TAU)})


func _smoke(at: Vector2, rise: float = 18.0) -> void:
	qfx.append({"kind": "smoke", "p": at, "v": Vector2(rng.randf_range(-6, 6), -rng.randf_range(rise * 0.5, rise)),
		"life": rng.randf_range(1.2, 2.2), "max": 2.2, "col": Color("#7a3ab0") if rng.randf() < 0.6 else Color("#2a1040"), "ph": rng.randf_range(0, TAU)})


# Each frame for the Queen: her coins spill when you take her gold, the mask bursts, petals or smoke, her death.
func _queen_tick(delta: float) -> void:
	var face := _queen_face()
	var kx := felt_at.size.x / 466.0
	if dealer == "queen" and phase != "dying":
		if dealer_stack < stack_seen:
			recoil_at = clock            # she flinches, and gold spills from her
			var n := clampi((stack_seen - dealer_stack) * 3 / maxi(1, int(_bets()[0])), 8, 36)
			for k in n:
				qfx.append({"kind": "coin", "p": face + Vector2(rng.randf_range(-18, 18), rng.randf_range(10, 40)),
					"v": Vector2(rng.randf_range(-90, 90), -rng.randf_range(60, 150)), "life": rng.randf_range(1.0, 1.5), "ph": rng.randf_range(0, TAU)})
		stack_seen = dealer_stack
		if not shift_done and clock - shift_at >= SHIFT_SWAP:
			shift_done = true            # the gold mask bursts: a purple flash, smoke, and there she is
			flash = 0.8
			flash_col = Color("#6a2aa8")
			twitch_t = 0.8
			_sparks(face, 50, Color("#f0cc60"), 160.0)
			_sparks(face, 40, Color("#d070ff"), 130.0)
			for k in 40:
				_smoke(face + Vector2(rng.randf_range(-50, 50), rng.randf_range(-20, 80)), 30.0)
			host.sfx("gt_crack", 0.5, 1.0)
			sounds_due.append([0.2, "gt_house", 0.6, -3.0])     # the new name lands
	if not queen_gone and dealer == "queen":
		if _look_id() == "queen":
			if rng.randf() < delta * (3.5 - mini(queen_phase, 3)):       # petals off the flower crown, fewer as she cracks
				_petal(felt_at.position + Vector2((233.0 + rng.randf_range(-16, 16)) * kx, rng.randf_range(24, 34)))
		elif rng.randf() < delta * 9.0:                         # smoke curling off her
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			_smoke(felt_at.position + Vector2((233.0 + side * rng.randf_range(14, 60)) * kx, rng.randf_range(60, 150)))
	if phase == "dying":
		if not queen_gone and rng.randf() < delta * 30.0:
			_smoke(face + Vector2(rng.randf_range(-40, 40), rng.randf_range(0, 90)), 26.0)
		_dying_tick()
	for f in qfx.duplicate():
		f["life"] = float(f["life"]) - delta
		var v: Vector2 = f["v"]
		match str(f["kind"]):
			"petal":
				v.x = move_toward(v.x, 10.0 * sin(clock * 2.0 + float(f["ph"])), 30.0 * delta)
			"smoke":
				v *= pow(0.6, delta)
			"shard":
				v += Vector2(0, 260) * delta
				f["rot"] = float(f["rot"]) + float(f["spin"]) * delta
			"coin":
				v += Vector2(0, 320) * delta
		f["v"] = v
		f["p"] = Vector2(f["p"]) + v * delta
		if float(f["life"]) <= 0.0 or Vector2(f["p"]).y > felt_at.end.y + 10:
			qfx.erase(f)


func _draw_qfx(smoke: bool) -> void:
	var cv: CanvasItem = host.canvas
	for f in qfx:
		var kind := str(f["kind"])
		if (kind == "smoke") != smoke:
			continue
		var p: Vector2 = f["p"]
		var life := float(f["life"])
		match kind:
			"petal":                     # a fleck that flutters: wide, then edge-on, then wide
				var a := clampf(life, 0.0, 1.0)
				var w := 3.0 if sin(clock * 6.0 + float(f["ph"])) > 0.0 else 1.0
				cv.draw_rect(Rect2(p.round() - Vector2(w / 2.0, 1), Vector2(w, 2)), Color(f["col"], a))
			"smoke":                     # swelling as it rises and thins (cut squares, no circles)
				var k := 1.0 - life / float(f["max"])
				var r := 3.0 + 9.0 * k
				var a := 0.28 * clampf(life, 0.0, 1.0) * minf(1.0, k * 6.0)
				cv.draw_colored_polygon(host.cut_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), r * 0.4), Color(f["col"], a))
			"shard":
				var a := clampf(life * 1.5, 0.0, 1.0)
				var sz := float(f["size"])
				var pts := PackedVector2Array()
				for q in 3:
					pts.append(p + Vector2.RIGHT.rotated(float(f["rot"]) + q * 2.3) * sz * (1.0 if q != 1 else 0.6))
				cv.draw_colored_polygon(pts, Color(f["col"], a))
			"coin":                      # a coin spinning: its width comes and goes
				var a := clampf(life * 2.0, 0.0, 1.0)
				var w := maxf(1.0, roundf(3.0 * absf(sin(clock * 12.0 + float(f["ph"])))))
				cv.draw_rect(Rect2(p.round() - Vector2(w / 2.0, 1.5), Vector2(w, 3)), Color("#f0cc60", a))
				cv.draw_rect(Rect2(p.round() - Vector2(w / 2.0, 1.5), Vector2(w, 1)), Color("#fff2c4", a))


# Her name across the table, like a boss's title card (Zachary, 10 Dec: "Queen Aurelith - The Gilded Queen, then when
# she sheds her skin, a dramatic transformation of the name: Queen Aurelith - The Shadow Queen"). When she sits down
# it fades in, gold; as her mask shakes, the gold title shakes with it, cracks and falls away, and THE SHADOW QUEEN
# slams down in its place.
func _draw_queen_names() -> void:
	var cv: CanvasItem = host.canvas
	var mid := felt_at.get_center().x
	var y := felt_at.position.y + 92
	var t := -1.0
	var shift := false
	if _shadow() and clock - shift_at < SHIFT_SWAP + 3.0:
		t = clock - shift_at
		shift = true
	elif queen_phase == 0 and clock - enter_at < 3.8:
		t = clock - enter_at - 0.4
	if t < 0.0:
		return
	var end := (SHIFT_SWAP + 3.0) if shift else 3.4
	var open := clampf(t / 0.35, 0.0, 1.0)
	var fade := clampf((end - t) / 0.5, 0.0, 1.0)
	open = open * open * (3.0 - 2.0 * open)
	var bw := 300.0 * open
	cv.draw_rect(Rect2(mid - bw / 2.0, y, bw, 52), Color(0.03, 0.02, 0.07, 0.78 * fade))
	var dark := shift and t >= SHIFT_SWAP
	var edge := Color("#d070ff") if dark else Color("#f0cc60")
	cv.draw_rect(Rect2(mid - bw / 2.0, y, bw, 1), Color(edge, fade))
	cv.draw_rect(Rect2(mid - bw / 2.0, y + 51, bw, 1), Color(edge, fade))
	if open < 1.0:
		return
	var a := fade * clampf((t - 0.35) / 0.3, 0.0, 1.0) if not shift else fade
	var jit := Vector2.ZERO
	if shift and t < SHIFT_SWAP:
		jit = Vector2(rng.randi_range(-1, 1), rng.randi_range(-1, 1)) * roundf(1.0 + 2.0 * t / SHIFT_SWAP)
	_draw_queen_title(Vector2(mid, y + 3), t, shift, a, jit)
	var sub_y := y + 34
	if not dark:
		var sub := "THE GILDED QUEEN"
		var sw: float = host.width(sub, "label")
		host.txt(Vector2(mid - sw / 2.0, sub_y) + jit, sub, "label", Color("#f0cc60", a))
		if shift and t > SHIFT_SWAP * 0.5:           # a crack runs through her gold title
			var k := clampf((t - SHIFT_SWAP * 0.5) / (SHIFT_SWAP * 0.4), 0.0, 1.0)
			var x0 := mid - sw / 2.0 - 4
			cv.draw_line(Vector2(x0, sub_y + 7) + jit, Vector2(x0 + (sw + 8) * k, sub_y + 3 + 2.0 * sin(k * 9.0)) + jit, Color("#fff6e0", a), 1.0)
	else:
		var since := t - SHIFT_SWAP
		# the gold letters fall away ...
		var drop := 60.0 * since * since
		if since < 0.7:
			var sub := "THE GILDED QUEEN"
			var sw: float = host.width(sub, "label")
			var half := sw / 2.0
			host.txt(Vector2(mid - half - 10.0 * since, sub_y + drop), sub.substr(0, 8), "label", Color("#f0cc60", 1.0 - since / 0.7))
			host.txt(Vector2(mid - half + host.width(sub.substr(0, 8), "label") + 10.0 * since, sub_y + drop * 1.3), sub.substr(8), "label", Color("#f0cc60", 1.0 - since / 0.7))
		# ... and the new title slams down, big, then settles
		var land := clampf((since - 0.15) / 0.18, 0.0, 1.0)
		if since >= 0.15:
			var sub := "THE SHADOW QUEEN"
			var size := 2.4 - 1.4 * land
			var sw: float = host.width(sub, "strong")
			var shake := Vector2(rng.randi_range(-2, 2), rng.randi_range(-1, 1)) if since < 0.55 else Vector2.ZERO
			cv.draw_set_transform(Vector2(mid, sub_y + 5) + shake, 0.0, Vector2(size, size))
			host.txt(Vector2(-sw / 2.0 + 1, -5), sub, "strong", Color(0, 0, 0, fade * land))
			host.txt(Vector2(-sw / 2.0, -6), sub, "strong", Color(Color("#ff5a8a").lerp(Color("#d070ff"), 0.5 + 0.5 * sin(clock * 4.0)), fade * land))
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _hash01(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


# QUEEN AURELITH in big letters, one letter at a time (Zachary, 10 Dec: "cracking the letters like her face"). She
# arrives: the gold letters drop in one by one and a shine runs along them. She turns: cracks of light run through
# the gold, flakes fall off, then the gold letters burst apart and spin away while purple ones fly in out of the
# smoke and lock into place.
func _draw_queen_title(at: Vector2, t: float, shift: bool, a: float, jit: Vector2) -> void:
	var cv: CanvasItem = host.canvas
	var top := "QUEEN AURELITH"
	var sc := 2.0
	var w: float = host.width(top, "strong") * sc
	var hh := 11.0 * sc                          # (the strong font is about 11 high)
	var x0 := at.x - w / 2.0
	var since := t - SHIFT_SWAP if shift else -1.0
	for i in top.length():
		var ch := top.substr(i, 1)
		if ch == " ":
			continue
		var cw: float = host.width(ch, "strong") * sc
		var home := Vector2(x0 + host.width(top.substr(0, i), "strong") * sc + cw / 2.0, at.y + hh / 2.0)
		var r1 := _hash01(i + 1.0)
		var r2 := _hash01(i + 31.0)
		var r3 := _hash01(i + 77.0)
		if not shift:
			# dropping in one by one, then a glint running along
			var k := clampf((t - 0.3 - 0.06 * i) / 0.3, 0.0, 1.0)
			if k <= 0.0:
				continue
			var e := 1.0 - (1.0 - k) * (1.0 - k)
			var glint := maxf(0.0, 1.0 - absf((t - 1.4) * 260.0 - (home.x - x0)) / 30.0)
			var col := Color("#ffe08a").lerp(Color.WHITE, glint)
			_title_letter(ch, home + Vector2(0, -14.0 * (1.0 - e)), 0.0, sc, Color(col, a * k))
			continue
		if since < 0.0:
			# shaking, each letter on its own, worse as the mask goes
			var q := t / SHIFT_SWAP
			var wob := Vector2(rng.randi_range(-1, 1), rng.randi_range(-1, 1)) * roundf(q * 2.0)
			_title_letter(ch, home + jit + wob, (r1 - 0.5) * 0.12 * q, sc, Color("#ffe08a", a))
			continue
		# the gold letter bursts away ...
		if since < 0.9:
			var v := Vector2((r1 - 0.5) * 260.0 + (home.x - at.x) * 1.2, -60.0 - 120.0 * r2)
			var p := home + v * since + Vector2(0, 300.0 * since * since)
			_title_letter(ch, p, (r3 - 0.5) * 14.0 * since, sc, Color("#f0cc60", a * (1.0 - since / 0.9)))
		# ... and the shadow letter flies in from the smoke and locks in place
		var k := clampf((since - 0.2 - 0.03 * i) / 0.45, 0.0, 1.0)
		if k > 0.0:
			var e := k * k * (3.0 - 2.0 * k)
			var from := home + Vector2((r2 - 0.5) * 220.0, (r1 - 0.5) * 120.0)
			var lock := maxf(0.0, 1.0 - (since - 0.65 - 0.03 * i) / 0.25) if k >= 1.0 else 0.0
			var col := Color("#e8c8ff").lerp(Color("#d070ff"), 0.4 + 0.4 * sin(clock * 3.0 + i * 0.6)).lerp(Color.WHITE, lock)
			_title_letter(ch, from.lerp(home, e), (r3 - 0.5) * 3.0 * (1.0 - e), sc, Color(col, a * e))
	# cracks of light running through the gold as she shakes, and flakes falling off
	if shift and since < 0.0:
		var q := clampf(t / (SHIFT_SWAP * 0.85), 0.0, 1.0)
		for n in 6:
			var cx := x0 + w * (0.08 + 0.84 * _hash01(n + 5.0))
			var pts := PackedVector2Array([Vector2(cx, at.y - 1)])
			var steps := 4
			for st in steps:
				var py := at.y - 1 + (hh + 2) * (st + 1) / float(steps)
				pts.append(Vector2(cx + (_hash01(n * 7.0 + st) - 0.5) * 12.0, py))
			var shown := int(ceilf(q * steps))
			for st in shown:
				var pa: Vector2 = pts[st] + jit
				var pb: Vector2 = pts[st + 1] + jit
				cv.draw_line(pa, pb, Color(1.0, 0.95, 0.7, 0.35 * a), 3.0)
				cv.draw_line(pa, pb, Color("#2a1408", a), 1.0)
				cv.draw_line(pa + Vector2(1, 0), pb + Vector2(1, 0), Color("#fff6e0", a), 1.0)
		if rng.randf() < 0.5:
			_sparks(Vector2(x0 + rng.randf_range(0, w), at.y + hh), 1, Color("#f0cc60"), 30.0)


func _title_letter(ch: String, centre: Vector2, rot: float, sc: float, col: Color) -> void:
	var cv: CanvasItem = host.canvas
	var cw: float = host.width(ch, "strong")
	cv.draw_set_transform(centre + Vector2(1, 1).rotated(rot) * sc * 0.5, rot, Vector2(sc, sc))
	host.txt(Vector2(-cw / 2.0, -5.5), ch, "strong", Color(0, 0, 0, col.a * 0.6))
	cv.draw_set_transform(centre, rot, Vector2(sc, sc))
	host.txt(Vector2(-cw / 2.0, -5.5), ch, "strong", col)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# The cracks that run all over her as she dies, white-gold light pouring out of them.
func _draw_death_cracks(felt: Rect2, off: Vector2) -> void:
	var cv: CanvasItem = host.canvas
	var k := clampf((clock - die_at) / (DIE_SHATTER - 0.1), 0.0, 1.0)
	var kx := felt.size.x / 466.0
	var o := felt.position + Vector2(233.0 * kx, 56.0) + off
	for ray in die_rays:
		var segs: int = ray.size() - 1
		var shown := k * segs
		for q in segs:
			if q >= shown:
				break
			var a: Vector2 = o + Vector2(ray[q])
			var b: Vector2 = o + Vector2(ray[q]).lerp(Vector2(ray[q + 1]), minf(1.0, shown - q))
			cv.draw_line(a, b, Color(1.0, 0.85, 0.5, 0.25 + 0.3 * k), 3.0)
			cv.draw_line(a, b, Color("#fff6e0"), 1.0)


# Where her face is on the table (the picture's 233, 50).
func _queen_face() -> Vector2:
	return felt_at.position + Vector2(233.0 * felt_at.size.x / 466.0, 50.0)


func _leave_shop() -> void:
	if phase != "shop":
		return
	if host.menu != null and not _can_reach_bet():
		host.menu.confirm(Words.t("You need more gold to bet. You can go back to sell. End this run?"), _depart_market)
		return
	_depart_market()


func _depart_market() -> void:
	if dealer == "sorrel":
		host.best["cards_tip_market_done"] = 1
	if phase != "shop":
		return
	host.best.erase("glimmerjack_market")
	round_no += 1
	_begin_round()


# ---------------------------------------------------------------- each frame and input
# ---------------------------------------------------------------- effects
# Patrons paying in: each its own sound, one after another, every one a little higher, like jokers going off (10 Dec).
func _chimes(ids: Array, after: float) -> void:
	for k in ids.size():
		sounds_due.append([after + 0.22 * k, "gt_pt_" + str(ids[k]), pow(1.06, k), -3.0])


# What the music should be doing (scripts/music_director.gd turns its layers up and down with this, 10 Dec):
# "market" in the market and on the reward and pack screens, "tense" when the stakes are high (from the sixth
# dealer, in free play, or with your gold down to two bets), "over" on the end screen, else "table".
func music_mood() -> String:
	match phase:
		"over":
			return "over"
		"shop", "pack", "reward", "pick", "pickspell", "pickdark", "swap", "sweep", "won":
			return "market"
	if house_broken or round_no >= 6 or gold <= 2 * int(_bets()[0]):
		return "tense"
	return "table"


# Main table cards use the original 30 x 42 art. The same bounds drive the
# drawing, dealing, flips, effects, totals and touch targets. Previews in
# the deck browser, Peek, packs and inactive split hands keep their own sizes.
const HAND_SPAN := 268.0
const CARD_SIZE := Vector2(30, 42)


# On phones the space between the two hands is also the result row.
# Leave the left end for the payout badge, and the right end for Peek.
func _table_message(felt: Rect2, say: String, alpha: float) -> void:
	var cv: CanvasItem = host.canvas
	var mid := felt.get_center().x
	var left := felt.position.x
	var right := felt.end.x
	var face := "label"
	var y := felt.position.y + 187
	var offset := 1
	var height := 17
	if host.touch:
		var compact := not mine.is_empty()
		if compact and phase == "result":
			left += 134
		if compact and peeked:
			right -= 64
		for option in (["body", "label", "micro"] if compact else ["read", "body", "label", "micro"]):
			face = option
			if host.width(say, face) + 16 <= right - left:
				break
		height = 17 if compact else 21
		y = felt.position.y + (182 if compact else 185)
		offset = {"read": 0, "body": -1, "label": 0, "micro": 1}[face] + (0 if compact or face == "read" else 2)
	var text_w: float = host.width(say, face)
	var w := text_w + 16
	if host.touch:
		w = minf(w, right - left)
		mid = clampf(mid, left + w * 0.5, right - w * 0.5)
	cv.draw_rect(Rect2(mid - w * 0.5, y, w, height), Color(0.04, 0.03, 0.09, 0.8 * alpha))
	if host.touch and text_w > w - 8:
		cv.draw_set_transform(Vector2(mid, y + offset), 0, Vector2((w - 8) / text_w, 1))
		host.txt_c(0, 0, say, face, Color(host.IVORY, alpha))
		cv.draw_set_transform(Vector2.ZERO)
	else:
		host.txt_c(mid, y + offset, say, face, Color(host.IVORY, alpha))


func _play_size(house_row: bool = false) -> Vector2:
	if not host.touch:
		return CARD_SIZE
	return Vector2(35, 49) if house_row else Vector2(40, 56)


func _play_y(house_row: bool = false) -> float:
	if house_row:
		return felt_at.position.y + (132 if host.touch else 138)
	return felt_at.position.y + (200 if host.touch else 208)


# Leave space on the right for split hands, the total and Peek.
func _player_right() -> float:
	var count := split_wait.size() + split_done.size()
	var spare := (64 if peeked else 0) + (maxi(66, 39 * count) if count > 0 else 0)
	var margin := 44.0
	if _show_limits():
		margin = maxf(margin, _score_width("00", _limit(), "strong") + 8)
	return felt_at.end.x - margin - spare


func _card_step(n: int, house_row: bool = false) -> float:
	var w := _play_size(house_row).x
	var span := HAND_SPAN
	if house_row:
		span = _dealer_span()
	elif host.touch:
		span = minf(span, _player_right() - felt_at.position.x - 76)
	return minf(w + 4.0, (span - w) / maxf(1.0, n - 1.0))


func _hand_x0(n: int, house_row: bool = false) -> float:
	var span := maxi(0, n - 1) * _card_step(n, house_row) + _play_size(house_row).x
	var x := felt_at.get_center().x - span * 0.5
	# With just the opening pair, the tide card may occupy the left side.
	if house_row and n < 3:
		return minf(x, _shoe_left() - ROW_PAD - _dealer_tag_space() - ROW_GAP - span)
	return minf(x, _player_right() - span) if host.touch and not house_row else x


func _play_rect(i: int, n: int, house_row: bool = false) -> Rect2:
	var x := _hand_x0(n, house_row) + i * _card_step(n, house_row)
	return Rect2(Vector2(x, _play_y(house_row)), _play_size(house_row))


func _hand_at() -> Vector2:
	var n := mine.size()
	var first := _play_rect(0, n).get_center()
	return first.lerp(_play_rect(maxi(0, n - 1), n).get_center(), 0.5)


func _house_at() -> Vector2:
	return Vector2(felt_at.get_center().x, _play_y(true) + _play_size(true).y * 0.5)


# Your chips on the felt, bottom left: where winnings land and bets come from.
func _mountain_at() -> Vector2:
	return felt_at.position + Vector2(54, 256)


# Center the cards between the two stacks. The total and its limit move as
# one unit. Leave room for the widest shoe control, including its touch area.
const ROW_PAD := 9.0
const ROW_GAP := 6.0


func _rack_x() -> float:
	return 54.0


func _shoe_left() -> float:
	return _shoe_at().x + TableHud.SHOE_PLATE_RIGHT - TableHud.SHOE_PLATE_W


func _dealer_tag_space() -> float:
	return ceilf(_score_width("-99", _dealer_limit(true), "strong" if host.touch else "micro"))


func _dealer_span() -> float:
	var center := felt_at.get_center().x
	var chips := felt_at.position.x + _rack_x() + 25.0
	var left := chips + ROW_PAD + _dealer_tag_space() + ROW_GAP
	var right := _shoe_left() - ROW_PAD
	return minf(HAND_SPAN, 2.0 * minf(center - left, right - center))


func _dealer_tag_x(first: float, last_edge: float, width: float) -> float:
	if last_edge + ROW_GAP + width <= _shoe_left() - ROW_PAD:
		return last_edge + ROW_GAP
	return first - ROW_GAP - width


func _shoe_at() -> Vector2:
	return felt_at.position + Vector2(382, 145)      # the front-facing shoe (Z's pack: centred at 394, 174 on screen)


func _sparks(at: Vector2, n: int, col: Color, speed: float = 70.0) -> void:
	for k in n:
		fx.append({"kind": "spark", "p": at + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)),
			"v": Vector2.RIGHT.rotated(rng.randf_range(0, TAU)) * rng.randf_range(0.3, 1.0) * speed, "life": rng.randf_range(0.35, 0.8), "col": col})


# The season patrons run out onto the felt when they go off (Zachary, 11 Dec: "they should have fun animations when
# they trigger"): the Hare hops to your hand and away, the Bee loops round it, the Fox dashes in for the card and
# off with it, the Owl swoops down on the dealer's card and carries it off. Each leaves its season behind it:
# petals, pollen, falling leaves, snow.
const SEASON_RUN := {"moonhare": ["moon", 1.5, ["#ffdf89", "#c9b7ff", "#90eaff"]],
	"hare": ["hop", 1.5, ["#ff9ac8", "#9fe07a", "#fff2c4"]], "bee": ["loop", 1.6, ["#ffd75a", "#fff2c4", "#f0a050"]],
	"fox": ["dash", 1.3, ["#e07a3a", "#c0403a", "#f0a050"]], "owl": ["swoop", 1.6, ["#ffffff", "#d8e4f8", "#bfe6ff"]]}


func _critter(id: String, from: Vector2, to: Vector2) -> void:
	var run: Array = SEASON_RUN[id]
	fx.append({"kind": "critter", "id": id, "a": from, "b": to, "t": 0.0, "dur": float(run[1]), "life": float(run[1]), "path": str(run[0])})


# The Moon Hare springs from its seat, clears the cards, then bounds off the edge.
# Keep it above the Spring Hare's path so both patrons can play in the same count.
func _moon_bound(a: Vector2, b: Vector2, k: float) -> Array:
	var dir := -1.0 if b.x <= a.x else 1.0
	var near := b + Vector2(-dir * 131, -20)
	var far := b + Vector2(dir * 122, -20)
	var exit := Vector2(felt_at.position.x - 26 if dir < 0 else felt_at.end.x + 26, b.y - 50)
	var step := minf(3.0, k * 3.0)
	var leg := mini(2, int(step))
	var start: Vector2 = [a, near, far][leg]
	var finish: Vector2 = [near, far, exit][leg]
	var u := step - leg
	var lift: float = [21.0, 108.0, 45.0][leg]
	# Gather and land on the ground frames of the strip.
	var flight := clampf((u - 0.1) / 0.78, 0.0, 1.0)
	var pos := start.lerp(finish, smoothstep(0.0, 1.0, u))
	if leg == 0:
		# Clear the hand total sideways before rising from the patron rail.
		pos.x = lerpf(start.x, finish.x, 1.0 - pow(1.0 - u, 3.0))
		pos.y = lerpf(start.y, finish.y, u * u)
	pos.y -= 4.0 * flight * (1.0 - flight) * lift
	return [pos, finish.x > start.x]


# Sample past positions instead of rolling random particles in the deal's RNG.
func _moon_trail(cv: CanvasItem, f: Dictionary, k: float, fade: float) -> void:
	var palette: Array = SEASON_RUN["moonhare"][2]
	for j in 11:
		var t := k - float(j + 1) * 0.013
		if t < 0.0:
			break
		var point: Vector2 = _moon_bound(f["a"], f["b"], t)[0]
		var p := (point + Vector2(0, sin(t * 91.0) * 4.0 + j * 0.8)).round()
		var tint := Color(Color(palette[j % 3]), fade * (1.0 - j * 0.08))
		cv.draw_rect(Rect2(p, Vector2(2, 2)), tint)
		if j % 4 == 1:
			cv.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(4, 1)), tint)
			cv.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 6)), tint)


# Where a critter is at time k (0 to 1), and which way it faces.
func _critter_at(f: Dictionary, k: float) -> Array:
	var a: Vector2 = f["a"]
	var b: Vector2 = f["b"]
	var away := Vector2(felt_at.position.x - 30 if b.x < a.x else felt_at.end.x + 30, b.y - 30)
	match str(f["path"]):
		"moon":
			return _moon_bound(a, b, k)
		"hop":
			# hops to the hand in three bounds, then three more off the far side
			var leg := k * 2.0
			var from_: Vector2 = a if leg < 1.0 else b
			var dest: Vector2 = b if leg < 1.0 else Vector2(away.x, b.y + 10)
			var u := fmod(leg, 1.0)
			var bounce := -absf(sin(u * PI * 3.0)) * 18.0
			return [from_.lerp(dest, u) + Vector2(0, bounce), dest.x > from_.x]
		"loop":
			# flies to the hand, two figure-eights round it, then up and away
			if k < 0.25:
				var u := k / 0.25
				return [a.lerp(b + Vector2(0, -20), u * u * (3.0 - 2.0 * u)) + Vector2(0, -sin(u * PI) * 20.0), b.x > a.x]
			if k < 0.8:
				var u := (k - 0.25) / 0.55 * TAU * 2.0
				return [b + Vector2(0, -20) + Vector2(sin(u) * 40.0, sin(u * 2.0) * 12.0), cos(u) > 0.0]
			var u2 := (k - 0.8) / 0.2
			return [(b + Vector2(0, -20)).lerp(Vector2(b.x + 60, felt_at.position.y - 20), u2 * u2), true]
		"dash":
			# a low dash in, a stop at the card, and off the other way with it
			if k < 0.4:
				var u := clampf((k - 0.10) / 0.30, 0.0, 1.0)
				return [a.lerp(b, 1.0 - pow(1.0 - u, 3.0)), b.x > a.x]
			if k < 0.55:
				return [b + Vector2(0, -absf(sin((k - 0.4) / 0.15 * PI)) * 6.0), b.x > a.x]
			var u := (k - 0.55) / 0.45
			var off := Vector2(felt_at.position.x - 40, b.y + 6)
			return [b.lerp(off, u * u), false]
		_:
			# the swoop: down from the top of the felt onto the card, and up and away
			var top := Vector2(felt_at.end.x - 60, felt_at.position.y - 10)
			if k < 0.45:
				var u := k / 0.45
				return [top.lerp(b, u * u * (3.0 - 2.0 * u)) + Vector2(0, -sin(u * PI) * 10.0), b.x > top.x]
			if k < 0.6:
				return [b + Vector2(0, -2), false]
			var u := (k - 0.6) / 0.4
			return [b.lerp(Vector2(felt_at.position.x + 40, felt_at.position.y - 30), u * u), false]


func _critter_trail(f: Dictionary) -> void:
	var k := clampf(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
	var p: Vector2 = _critter_at(f, k)[0]
	var cols: Array = SEASON_RUN[str(f["id"])][2]
	var col := Color(str(cols[rng.randi_range(0, cols.size() - 1)]))
	match str(f["id"]):
		"bee":
			fx.append({"kind": "spark", "p": p + Vector2(rng.randf_range(-3, 3), 2), "v": Vector2(rng.randf_range(-8, 8), rng.randf_range(-12, 4)), "life": 0.6, "col": col})
		"owl":
			fx.append({"kind": "leaf", "p": p + Vector2(rng.randf_range(-10, 10), 0), "v": Vector2(rng.randf_range(-6, 6), 18), "life": 1.0, "col": col, "ph": rng.randf() * TAU})
		_:
			fx.append({"kind": "leaf", "p": p + Vector2(rng.randf_range(-6, 6), 4), "v": Vector2(rng.randf_range(-14, 14), rng.randf_range(10, 26)), "life": 0.9, "col": col, "ph": rng.randf() * TAU})


# The season critters' animated strips (Z's pack, 11 Dec): art/arcade/seasonal/<id>.png, twelve 48 x 48 frames facing right.
# id: [frames a second, the point a carried card hangs from in each frame (fox jaw, owl talons), or []]
const SEASON_FRAMES := {
	"moonhare": [24, []],
	"hare": [18, []],
	"bee": [25, []],
	"fox": [24, [Vector2(41, 29), Vector2(42, 27), Vector2(43, 26), Vector2(44, 26), Vector2(44, 27), Vector2(44, 28), Vector2(43, 30), Vector2(42, 31), Vector2(41, 31), Vector2(40, 31), Vector2(40, 30), Vector2(40, 30)]],
	"owl": [16, [Vector2(41, 36), Vector2(41, 37), Vector2(40, 38), Vector2(39, 40), Vector2(38, 40), Vector2(37, 39), Vector2(37, 37), Vector2(37, 35), Vector2(38, 34), Vector2(39, 34), Vector2(40, 34), Vector2(41, 35)]],
}


func _draw_critter(f: Dictionary) -> void:
	var id := str(f["id"])
	if not art.has(id):
		art[id] = _texture("res://art/arcade/patrons/%s.png" % id)
	if not art.has("run_" + id):
		art["run_" + id] = _texture("res://art/arcade/critters/%s.png" % id)   # (from the art handoff's batch K)
	var run_pic: Texture2D = art["run_" + id]
	if not art.has("strip_" + id):
		art["strip_" + id] = _texture("res://art/arcade/seasonal/%s.png" % id)
	var strip: Texture2D = art["strip_" + id]
	var k := clampf(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
	var at: Array = _critter_at(f, k)
	var p: Vector2 = Vector2(at[0]).round()
	var right: bool = at[1]
	var cv: CanvasItem = host.canvas
	var fade := clampf(minf(k, 1.0 - k) * 10.0, 0.0, 1.0)
	var wob := sin(float(f["t"]) * 18.0) * 0.12 if str(f["path"]) in ["loop", "swoop"] and strip == null else 0.0
	var sf: Array = SEASON_FRAMES.get(id, [12, []])
	var frame := int(float(f["t"]) * float(sf[0])) % 12
	if id == "moonhare":
		_moon_trail(cv, f, k, fade)
	else:
		cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 13), p + Vector2(9, 13), p + Vector2(6, 15), p + Vector2(-6, 15)]), Color(0, 0, 0, 0.25 * fade))
	cv.draw_set_transform(p, wob, Vector2(1.0 if right else -1.0, 1.0))
	if strip != null:
		cv.draw_texture_rect_region(strip, Rect2(-24, -24, 48, 48), Rect2(frame * 48, 0, 48, 48), Color(1, 1, 1, fade))
	elif run_pic != null:
		cv.draw_texture_rect(run_pic, Rect2(-run_pic.get_width() / 2.0, -run_pic.get_height() / 2.0, run_pic.get_width(), run_pic.get_height()), false, Color(1, 1, 1, fade))
	elif art[id] != null:
		cv.draw_texture_rect(art[id], Rect2(-12, -11, 24, 21), false, Color(1, 1, 1, fade))
	else:
		_suit(0, Vector2.ZERO, 8.0, Color(1, 1, 1, fade))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the snatched card, carried off by the Fox or the Owl
	if id in ["fox", "owl"] and f.has("card") and k > (0.55 if id == "fox" else 0.6):
		var hold := p + Vector2(-6, 6)
		var pts: Array = sf[1]
		if strip != null and not pts.is_empty():
			var c: Vector2 = Vector2(pts[frame]) - Vector2(24, 24)      # the jaw or the talons, this frame
			hold = p + Vector2(c.x * (1.0 if right else -1.0) - 6.0, c.y - 1.0)
		cv.draw_colored_polygon(host.cut_rect(Rect2(hold, Vector2(12, 16)), 2), Color(0.96, 0.93, 0.85, fade))
		_suit(int(f["card"]), hold + Vector2(6, 8), 3.5, Color(COURT_INK[int(f["card"])], fade))


# ---------------------------------------------------------------- After Dark (Z's pack, 12 Dec): farewells, entrances,
# and little events behind the dealer. Motes: art/arcade/flourish/motes.png, 16 x 16 pairs, one pair per dealer in
# AF_CAST order, then leaves (12), birds (13) and shards (14). Dealers after the pack (the Brollachan on) borrow the
# Shadow Queen's motes (11) until the sheet has their own.
const AF_CAST := ["sorrel", "winter_king", "glamourer", "puck", "moth_queen", "piper", "spider", "coin_hag", "changeling", "thorn_queen", "queen", "shadow_queen", "brollachan", "mirror_maid", "huntress", "spinner", "bean_nighe", "glaistig", "cailleach", "morrigan", "erl_queen", "moth_empress", "selkie", "lamplighter"]
const AF_MOTE_OF := {12: 11, 13: 2, 14: 12, 15: 6, 16: 14, 17: 0, 18: 1, 19: 13, 20: 11, 21: 4, 22: 14, 23: 10}   # the Brollachan has the Shadow Queen's motes, the Mirror Maid the Glamourer's, the Huntress leaves, Habetrot the Weaver's threads, the Bean Nighe water drops (14), the Glaistig heather (Sorrel's flowers), the Cailleach snow, the Morrigan crows, the Erl-Queen moons (as on her wings), the Moth Empress moths
const AF_TONES := ["#ffc2df", "#a1e7ff", "#ff8fd0", "#f0a050", "#ffdfa7", "#f0cc60", "#b995e8", "#d8aa3f", "#7fd6b4", "#ff7280", "#f0cc60", "#cb84ff", "#cc65ec", "#c8e0f0", "#9fd070", "#f0b8a0", "#9cc8dc", "#e0a0d8", "#dceeff", "#d04050", "#7fe0d0", "#ffb060", "#83ebde", "#ffb156"]
var af_at := -10.0              # when the last farewell or entrance began
var af_k := 0
var af_kind := ""               # "farewell" or "encounter"
var af_name := ""


const AF_EXIT_SECONDS := 2.0


func _af_farewell(who: String) -> void:
	_unlock("spell/hex")                 # (only a bankrupt dealer bids farewell)
	phase = "farewell"
	af_k = maxi(0, AF_CAST.find(_skin(who)))
	af_name = Words.t(_name()).to_upper()
	af_kind = "farewell"
	af_at = clock
	dealer_left = true                   # as in the pack's preview: she turns sad, then fades out in her colour
	mood = "sad"
	mood_t = 2.2
	_sheet_play("sad")
	host.sfx("gt_af_farewell", 1.0, -2.0)


func _af_encounter(k: int, after: float = 0.0) -> void:
	boss_intro.prepare(str(AF_CAST[k]), _name(), boss == "final")
	boss_hide_at = INF
	af_k = k
	af_kind = "encounter"
	af_at = clock + after
	sounds_due.append([after, "gt_af_rare", 1.0, -2.0])
	_bar_reveal_sounds(after)


# The health bar fills in with the title card (Z, 12 Dec: "time the health bar and health bar title reveal with the
# new title splash"): empty as the card sweeps in, filling from 0.6 s to 1.8 s with rising ticks, its title line
# fading in from 1.2 s, a flash and a chime as it's full. [how full to draw it, the title line's alpha, the flash]
const BAR_FILL_AT := 0.6
const BAR_FULL_AT := 1.8
const BAR_TITLE_AT := 1.2


func _bar_reveal() -> Array:
	if af_kind != "encounter":
		return [1.0, 1.0, 0.0]
	var t := clock - af_at
	if t >= BAR_FULL_AT + 0.4:
		return [1.0, 1.0, 0.0]
	var u := clampf((t - BAR_FILL_AT) / (BAR_FULL_AT - BAR_FILL_AT), 0.0, 1.0)
	var flash_a := clampf(1.0 - (t - BAR_FULL_AT) / 0.4, 0.0, 1.0) if t >= BAR_FULL_AT else 0.0
	return [u * u * (3.0 - 2.0 * u), clampf((t - BAR_TITLE_AT) / 0.4, 0.0, 1.0), flash_a]


func _bar_reveal_sounds(after: float) -> void:
	for i in 8:
		sounds_due.append([after + BAR_FILL_AT + i * (BAR_FULL_AT - BAR_FILL_AT) / 8.0, "gt_tick", 0.9 + 0.08 * i, -8.0])
	sounds_due.append([after + BAR_FULL_AT, "gt_ding", 1.0, -4.0])


func _af_busy() -> bool:
	return phase == "farewell"


# The Gilded Queen unmasking before the next bet: no bets until her title card is in and her new bar is full.
func _shedding() -> bool:
	return dealer == "queen" and phase == "bet" and af_kind == "encounter" and af_k == 11 and clock - af_at < BAR_FULL_AT + 0.2


func _af_mote(k: int, p: Vector2, t: float, size: float = 1.0, a: float = 1.0, ang: float = 0.0) -> void:
	var tex := _pack_part("motes")
	if tex == null or a <= 0.01:
		return
	var n := k * 2 + posmod(int(t * 7.0), 2)
	var cv: CanvasItem = host.canvas
	cv.draw_set_transform(p.round(), ang, Vector2(size, size))
	cv.draw_texture_rect_region(tex, Rect2(-8, -8, 16, 16), Rect2(16 * (n % 6), 16 * (n / 6), 16, 16), Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _af_spark(p: Vector2, size: float, col: Color, a: float) -> void:
	if a <= 0.01 or size < 0.5:
		return
	var cv: CanvasItem = host.canvas
	var r := roundf(size)
	cv.draw_rect(Rect2(p.x - r, p.y, r * 2 + 1, 1), Color(col, a * 0.7))
	cv.draw_rect(Rect2(p.x, p.y - r, 1, r * 2 + 1), Color(col, a * 0.7))
	cv.draw_rect(Rect2(p.x, p.y, 1, 1), Color(Color.WHITE, a))


func _af_frame(r: Rect2, tone: Color, art: bool = false) -> void:
	var cv: CanvasItem = host.canvas
	if art and UiFrames.nine(cv, "window_frame", r):                 # (Z's window frame, art/arcade/ui)
		return
	cv.draw_rect(r.grow(2), Color("#080611"))
	cv.draw_rect(r, tone)
	cv.draw_rect(r.grow(-1), Color("#1c1630"))
	cv.draw_rect(r.grow(-3), Color("#3a2a58"))
	cv.draw_rect(r.grow(-4), Color("#0d0a18"))
	for corner in [r.position, Vector2(r.end.x - 1, r.position.y), Vector2(r.position.x, r.end.y - 1), r.end - Vector2(1, 1)]:
		var g: Vector2 = corner + Vector2(4 if corner.x < r.get_center().x else -4, 4 if corner.y < r.get_center().y else -4)
		cv.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -3), g + Vector2(3, 0), g + Vector2(0, 3), g + Vector2(-3, 0)]), tone)


# A dealer beaten: their colour floods the table, their motes scatter their own way, and the name card says so.
# Draw only while the table owns the farewell. Menus open after it finishes.
func _draw_af_farewell(felt: Rect2) -> void:
	var t := clock - af_at
	if not _af_busy() or af_kind != "farewell" or t >= AF_EXIT_SECONDS:
		return
	var cv: CanvasItem = host.canvas
	var k := af_k
	var col := Color(str(AF_TONES[k]))
	var cover := clampf((AF_EXIT_SECONDS - t) / 0.55, 0.0, 1.0)
	var c := Vector2(felt.get_center().x, felt.position.y + 90)
	# (no tinted diamond behind her: the dealer's own farewell art is there. Z, 12 Dec)
	for i in 44:
		var a := (t - 0.17 - fmod(i * 0.271, 0.57)) / 0.98
		if a <= 0.0 or a >= 1.0:
			continue
		var side := 1.0 if i % 2 else -1.0
		var p := c + Vector2(sin(i * 22.71) * 66.0, cos(i * 14.67) * 43.0)
		var ang := a * PI * side
		var r := sin(a * PI)
		match k:
			0: p += Vector2(84 * a + 17 * sin(i + 5 * a), -89 * a)
			1: p += Vector2(22 * sin(i + 4 * a), 118 * a * a - 35 * a)
			2: p = c + Vector2.from_angle(i + 4 * a) * Vector2(135, 72) * a
			3: p += Vector2(side * (40 + 65 * sin(i)) * a, 178 * a * a - 132 * a)
			4: p = p.lerp(Vector2(c.x, c.y - 56), a) + Vector2(32 * sin(9 * a + i), 18 * cos(7 * a + i)) * r
			5:
				p += Vector2(125 * a, 19 * sin(i + 6 * a) - 56 * a)
				ang = sin(a * 6 + i) * 0.32
			6: p = p.lerp(Vector2(c.x + side * 184, felt.position.y + 18 + (i * 51) % 176), a)
			7: p += Vector2(47 * sin(i * 71) * a, 182 * a * a - 86 * a)
			8: p += Vector2(side * 136 * a, 16 * sin(a * PI * 3 + i))
			9: p += Vector2(side * 85 * a, 87 * a * a - 103 * a + 9 * sin(13 * a + i))
			10: p += Vector2(sin(i * 5) * 89 * a, 195 * a * a - 113 * a)
			11: p = c + Vector2.from_angle(i + 5 * a) * Vector2(120, 80) * (1 - a)
			12: p += Vector2(24 * sin(i + 3 * a), -130 * a + 10 * sin(7 * a + i))     # the Brollachan: smoke, rising
			13: p = c + Vector2.from_angle(i * 2.4) * Vector2(150, 90) * a               # the Mirror Maid: glass bursting outward
			14: p += Vector2(side * 210 * a, 22 * sin(i * 3 + 9 * a) - 30 * a)            # the Huntress: leaves swept off in the chase
			15: p = c + Vector2.from_angle(i * 0.9 + 9 * a) * Vector2(40 + 130 * a, 26 + 70 * a)   # Habetrot: thread unwinding off the wheel
			16: p += Vector2(14 * sin(i * 7 + 2 * a), 160 * a * a + 10 * a)                 # the Bean Nighe: dripping away like wash water
			17: p += Vector2(-150 * a + 20 * sin(i * 5 + 6 * a), -60 * a + 26 * sin(i + 4 * a))   # the Glaistig: heather blown off the hill
			18: p = c + Vector2.from_angle(i * 2.4 + 2 * a) * Vector2(170, 100) * a + Vector2(0, 40 * a * a)   # the Cailleach: a blizzard swirling out
			19:                                                                              # the Morrigan: a flock of crows taking off
				p += Vector2(side * (60 + 40 * sin(i * 3)) * a, -150 * a + 14 * sin(i + 10 * a))
				ang = side * 0.25
			20: p += Vector2(side * 240 * a, 30 * a - 25 * sin(a * PI) + 8 * sin(i * 4 + 18 * a))   # the Erl-Queen: the Hunt riding off in an arc
			21: p = p.lerp(Vector2(c.x, felt.position.y + 20), a) + Vector2.from_angle(i + 8 * a) * 40 * r   # the Moth Empress: moths spiralling up to the light
			22: p += Vector2(side * 115 * a, -65 * a + 15 * sin(9 * a + i))  # spray off the surf
			23: p += Vector2(16 * sin(7 * a + i), -105 * a)                 # fireflies
		if not felt.grow(-2).has_point(p):
			continue
		if i % 3:
			_af_mote(int(AF_MOTE_OF.get(k, k)), p, float(i) if k == 8 else t + i, 0.45 + (0.4 + (i % 3) * 0.12) * r, r * cover, ang)
		else:
			_af_spark(p, 3.0 * r, col, r * cover)
	var tag := af_name + Words.t("   /   DEFEATED")
	if k == 10:
		tag = "THE GILDED MASK BREAKS"
	var box := Rect2(c.x - 134, felt.position.y + 226, 268, 36)
	if cover > 0.05:
		_af_frame(box, Color(col, cover))
		host.txt_c(c.x, box.position.y + 12, tag, "label", Color(host.IVORY, cover))


# Aurelith and the Hunt bosses share the same three-second entrance.
func _intro_alpha() -> float:
	var t := clock - af_at
	if af_kind != "encounter" or t < 0.0 or t >= 3.0 or clock >= boss_hide_at + 0.18:
		return 0.0
	var out := 1.0 - smoothstep(2.4, 3.0, t)
	if clock >= boss_hide_at:
		out *= 1.0 - smoothstep(0.0, 0.18, clock - boss_hide_at)
	return out


func _draw_af_encounter(felt: Rect2) -> void:
	var alpha := _intro_alpha()
	if alpha > 0.0:
		boss_intro.draw(host.canvas, Vector2(felt.get_center().x, felt.position.y + 209), clock - af_at, alpha)


# Now and then, behind the dealer: fireflies, drifting leaves, a flock far off, a shooting star (one every 23 s or so).
func _af_ambient(felt: Rect2) -> void:
	var i := int(clock / 23.0)
	var k := posmod(i * 3 + 2, 4)
	var t := fmod(clock, 23.0) - 11.0 - 4.0 * sin(i * 13.78)
	if t < 0.0 or t >= 4.0:
		return
	var o := felt.position - Vector2(8, 28)
	var op := clampf(t / 0.44, 0.0, 1.0) * (1.0 - clampf((t - 3.38) / 0.62, 0.0, 1.0))
	match k:
		0:
			for j in 12:
				var p := o + Vector2(34 + j * 12 + 18 * sin(t * 1.33 + j * 0.73) + 14 * t, 102 + 25 * cos(1.6 * t + j * 2.51))
				_af_spark(p, 1.55, Color("#f0cc60"), op * (0.32 + 0.64 * (0.5 + 0.5 * sin((t + 0.34 * j) * TAU / 1.55))))
		1:
			for j in 14:
				var u := fmod(j * 0.327 + t * 0.26, 1.0)
				var p := o + Vector2(87 + (j * 113) % 303 + 55 * u + 16 * sin(8 * u + j), 40 + u * 116)
				_af_mote(12, p, j * 0.5, 0.56, op * sin(PI * u), t * 1.9 + j)
		2:
			for j in 5:
				var p := o + Vector2(20 + t * 109 - j * 13, 94 - 31 * sin(t * 0.9) + (j % 3) * 6 + 3 * sin(j + t * 4))
				if p.x >= felt.position.x + 9 and p.x < felt.end.x - 9:
					_af_mote(13, p, t + j * 0.31, 0.69, op)
		3:
			var a := clampf(t / 1.16, 0.0, 1.0)
			if a < 1.0:
				var head := o + Vector2(411, 39) + Vector2(-194, 67) * a
				for q in 14:
					var tail := head - Vector2(-194, 67).normalized() * q * 2.5
					_af_spark(tail, 1.5 * (1.0 - q / 14.0), Color("#8fd0ff"), (1.0 - q / 14.0) * sin(a * PI))


# Break a card where it lies (shadow cards go up in smoke, gilded ones in gilt, the rest shatter like glass); the
# rules have already taken it out of the hand. art/arcade/flourish/deck/<finish>_<court>_<rank>.png
func _break_card(c: Dictionary, center: Vector2, house_row: bool = false) -> void:
	if bool(c["star"]) or bool(c.get("die", false)) or c.has("opts"):
		return                           # (no sheet for the trick cards)
	var finish := "smoke" if bool(c["neg"]) else ("gilt" if bool(c["gilt"]) else "glass")
	var tex := _texture("res://art/arcade/flourish/deck/%s_%d_%d.png" % [finish, int(c["suit"]), int(c["rank"])])
	if tex == null:
		return
	fx.append({"kind": "break", "tex": tex, "at": center, "t": 0.0, "life": 1.6, "scale": _play_size(house_row).x / CARD_SIZE.x})
	host.sfx("gt_af_" + finish, 1.0, -3.0)


# Where a card sits now: the middle of card i of your hand or hers.
func _mine_center(i: int) -> Vector2:
	return _play_rect(i, mine.size()).get_center()


func _theirs_center(i: int) -> Vector2:
	return _play_rect(i, theirs.size(), true).get_center()


func _coins(from: Vector2, to: Vector2, n: int, amount: int = 0) -> void:
	for k in n:
		fx.append({"kind": "coin", "denom": FeltFX.rank_for(ceili(float(amount) / maxi(1, n))), "a": from + Vector2(rng.randf_range(-10, 10), rng.randf_range(-6, 6)), "b": to + Vector2(rng.randf_range(-4, 4), 0),
			"t": -0.05 * k, "dur": rng.randf_range(0.45, 0.6), "life": 2.0})


func _word(at: Vector2, text: String, col: Color) -> void:
	fx.append({"kind": "word", "p": at, "v": Vector2(0, -22), "life": 1.1, "col": col, "text": text})


func _fx_tick(delta: float) -> void:
	var goal := float(gold_hold) if holding else float(gold)
	var rate := climb_rate if climb_rate > 0.0 else maxf(10.0, absf(goal - gold_shown) * 5.0)
	gold_shown = move_toward(gold_shown, goal, rate * delta)
	# the counter rolling up ticks, each tick a little higher, like a till filling (10 Dec); after a payout it climbs
	# slower, a tick a coin, and higher the bigger the win; after a loss it slides down on falling ticks
	tick_gap -= delta
	if climb_rate > 0.0:
		var prog := clampf(absf(gold_shown - climb_from) / maxf(1.0, absf(climb_amt)), 0.0, 1.0)
		if int(gold_shown) != tick_last and tick_gap <= 0.0:
			if int(gold_shown) > tick_last:
				tick_gap = 0.05
				host.sfx("gt_tick", minf(1.0 + climb_span * prog, 2.4), -8.0)
			else:
				tick_gap = 0.085
				host.sfx("gt_drain", 1.0 - 0.3 * prog, -9.0)
		if gold_shown == goal:
			climb_rate = 0.0
	else:
		if int(gold_shown) > tick_last and tick_gap <= 0.0:
			tick_gap = 0.045
			tick_climb += 1
			host.sfx("gt_tick", minf(1.0 + 0.035 * tick_climb, 1.9), -9.0)
		if int(gold_shown) == gold:
			tick_climb = 0
	tick_last = int(gold_shown)
	stack_shown = move_toward(stack_shown, float(dealer_stack), maxf(10.0, absf(dealer_stack - stack_shown) * 5.0) * delta)
	flash = maxf(0.0, flash - delta)
	cast_t = maxf(0.0, cast_t - delta)
	if dice_wait.is_empty() and (not host.touch or (not host.touch_reading and host.touch_armed == "")):
		said_t = maxf(0.0, said_t - delta)
	mood_t = maxf(0.0, mood_t - delta)
	pose_t = maxf(0.0, pose_t - delta)
	twitch_t = maxf(0.0, twitch_t - delta)
	_habits(delta)
	dip_t = maxf(0.0, dip_t - delta)
	peak_gold = maxi(peak_gold, gold)
	_stat_max("gold", peak_gold)
	if phase == "won" and rng.randf() < delta * 14.0:     # gold falls over the win screen
		_sparks(Vector2(rng.randf_range(felt_at.position.x + 20, felt_at.end.x - 20), felt_at.position.y + rng.randf_range(10, 60)), 3, Color("#f0cc60"), 50.0)
	for f in fx.duplicate():
		f["life"] = float(f["life"]) - delta
		if str(f["kind"]) == "coin":
			f["t"] = float(f["t"]) + delta
			if float(f["t"]) >= float(f["dur"]):
				f["life"] = 0.0
		elif str(f["kind"]) == "break":
			f["t"] = float(f["t"]) + delta
		elif str(f["kind"]) == "critter":
			f["t"] = float(f["t"]) + delta
			if f["id"] != "moonhare" and rng.randf() < delta * 40.0:
				_critter_trail(f)
		else:
			f["p"] = Vector2(f["p"]) + Vector2(f["v"]) * delta
			if str(f["kind"]) == "spark":
				f["v"] = Vector2(f["v"]) * pow(0.12, delta) + Vector2(0, 40) * delta
		if float(f["life"]) <= 0.0:
			fx.erase(f)


func _draw_fx() -> void:
	var cv: CanvasItem = host.canvas
	if flash > 0.0:
		cv.draw_rect(felt_at, Color(flash_col, minf(0.3, flash)))
	if not first_hand.active() and said_t > 0.0 and dice_wait.is_empty() and not switch_pick and host.touch_armed == "" and not waymarks.inspecting(self,host.pointer()) and phase in ["bet", "deal", "insure", "turn", "dealer", "result", "dying"]:
		# the dealer's words: a bubble to the right of their head, its tail pointing back at them
		var face := "read" if host.touch else "label"
		var gap := 17.0 if host.touch else 12.0
		var bw := minf(176.0 if host.touch else 150.0, host.width(said, face) + 14.0)
		var bh: float = gap * host.lines(bw - 12.0, said, face) + 8.0
		var b := Rect2(felt_at.get_center().x + 46, felt_at.position.y + 56, bw, bh)
		if host.touch:
			# The longest tutorial bubbles grow upwards, leaving the cards visible.
			b.position.y = maxf(felt_at.position.y + 3, minf(b.position.y, felt_at.position.y + 129 - bh))
		var fade := clampf(said_t * 3.0, 0.0, 1.0)
		cv.draw_colored_polygon(host.cut_rect(b.grow(1), 3), Color(0.08, 0.06, 0.14, fade))
		cv.draw_colored_polygon(host.cut_rect(b, 3), Color(1.0, 0.96, 0.86, fade))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(b.position.x + 1, b.position.y + 8), Vector2(b.position.x - 8, b.position.y + 14), Vector2(b.position.x + 1, b.position.y + 15)]), Color(1.0, 0.96, 0.86, fade))
		host.wrap(Vector2(b.position.x + 6, b.position.y + (2 if host.touch else 4)), bw - 12.0, said, face, Color(0.16, 0.11, 0.24, fade), gap)
		waymarks.corner(cv,b,_look_id(),fade)
	# (her code-drawn name banner, _draw_queen_names, is off: the pack's name card, _draw_af_encounter, says it. Z, 12 Dec)
	var stamp_age := clock - hand_fx_at
	var stamp_life := 1.8                # (it stays while the count runs, and a moment after)
	if holding:
		stamp_life = stamp_age + 1.0
	elif tally_done_at > hand_fx_at:
		stamp_life = maxf(1.8, tally_done_at - hand_fx_at + 1.6)
	if hand_fx == "win" and pay_to > 0:
		stamp_life = maxf(stamp_life, pay_at - hand_fx_at + _pay_dur() + 1.2)   # (the count finishes before it fades)
	if stamp != "" and stamp_age < stamp_life and phase == "result":
		# the result, stamped under your hand: it lands big and settles
		var land := clampf(stamp_age / 0.14, 0.0, 1.0)
		var size := 1.8 - 0.8 * land
		var fade := clampf((stamp_life - stamp_age) * 3.0, 0.0, 1.0) * land
		if hand_fx == "win" and tally_sum > 0:
			# Z's Payout Fire pack: one badge right of your cards, flame by the hand's winnings
			var right_edge := _play_rect(maxi(0, mine.size() - 1), mine.size()).end.x
			var split_layout := not split_done.is_empty() or not split_wait.is_empty()
			HandPayout.stamp(host, felt_at, stamp, stamp_col, _pay_shown(), clock, fade, right_edge, split_layout)
		else:
			var sw: float = host.width(stamp, "strong") + 16.0
			var stamp_at := Vector2(felt_at.get_center().x, felt_at.position.y + 261)
			if host.touch:
				stamp_at = felt_at.position + Vector2(66, 196)
			cv.draw_set_transform(stamp_at, 0.0, Vector2(size, size))
			cv.draw_colored_polygon(host.cut_rect(Rect2(-sw / 2.0 - 1, -10, sw + 2, 20), 3), Color(stamp_col, fade))
			cv.draw_colored_polygon(host.cut_rect(Rect2(-sw / 2.0, -9, sw, 18), 3), Color(0.07, 0.05, 0.13, fade))
			host.txt(Vector2(-sw / 2.0 + 8, -7), stamp, "strong", Color(stamp_col, fade))
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if cast_t > 0.0 and SPELLS.has(cast_id):
		var k := cast_t / 0.6
		_motif(cast_id, Vector2(felt_at.get_center().x, felt_at.position.y + 196), 8.0 + 26.0 * (1.0 - k), 0.85 * k)
	for f in fx:
		match str(f["kind"]):
			"break":                     # a card breaking up (Z's After Dark pack): 48 frames of 112 x 112 at 30 a second
				var n := mini(47, int(float(f["t"]) * 30.0))
				var at: Vector2 = Vector2(f["at"]).round()
				var size := Vector2(112, 112) * float(f.get("scale", 1))
				cv.draw_texture_rect_region(f["tex"], Rect2(at - size * 0.5, size), Rect2((n % 8) * 112, (n / 8) * 112, 112, 112))
			"spark":
				var p: Vector2 = f["p"]
				var a := clampf(float(f["life"]) * 2.5, 0.0, 1.0)
				host.dot(p, 1.5, Color(f["col"], a))
			"leaf":
				var p: Vector2 = Vector2(f["p"]).round()
				var a := clampf(float(f["life"]) * 2.0, 0.0, 1.0)
				var w := 2.0 if sin(clock * 7.0 + float(f["ph"])) > 0.0 else 1.0
				for d in [Vector2(0, -w), Vector2(w, 0), Vector2(0, w), Vector2(-w, 0)]:
					cv.draw_rect(Rect2(p + d - Vector2(1, 1), Vector2(2, 2)), Color(f["col"], a))
			"critter":
				_draw_critter(f)
			"coin":
				if float(f["t"]) < 0.0:
					continue
				var k := float(f["t"]) / float(f["dur"])
				var p: Vector2 = Vector2(f["a"]).lerp(f["b"], k * k * (3.0 - 2.0 * k)) + Vector2(0, -34.0 * sin(k * PI))
				FeltFX.draw_chip(cv, p, int(f.get("denom", 0)))
			"word":
				var a := clampf(float(f["life"]) * 2.0, 0.0, 1.0)
				var text := str(f["text"])
				var at: Vector2 = f["p"]
				host.txt(Vector2(at.x - host.width(text, "strong") / 2.0 + 1, at.y + 1), text, "strong", Color(0.04, 0.03, 0.09, a))
				host.txt(Vector2(at.x - host.width(text, "strong") / 2.0, at.y), text, "strong", Color(f["col"], a))


# The badge's figure, eased in and out up to the hand's winnings: longer for bigger wins (up to 2 s).
func _pay_dur() -> float:
	return clampf(0.6 + 0.4 * log(maxf(1.0, float(pay_to))) / log(10.0), 0.6, 2.0)


func _pay_shown() -> int:
	if tally_sum != pay_to:
		var k := clampf((clock - pay_at) / _pay_dur(), 0.0, 1.0)
		pay_from = lerpf(pay_from, float(pay_to), k * k * (3.0 - 2.0 * k))
		pay_to = tally_sum
		pay_at = clock
	var t := clampf((clock - pay_at) / _pay_dur(), 0.0, 1.0)
	return maxi(1, int(roundf(lerpf(pay_from, float(pay_to), t * t * (3.0 - 2.0 * t)))))


# How far one of your cards is from its place after a result: a win hops along the hand, a bust shakes then drops,
# a loss sinks.
func _hand_shift(i: int) -> Vector2:
	var t := clock - hand_fx_at
	match hand_fx:
		"win":
			if t < 1.3:
				var lift := 2.0 if host.touch and message != "" else 5.0
				return Vector2(0, -roundf(lift * maxf(0.0, sin(t * 9.0 - i * 0.8))))
		"bust":
			if t < 0.45:
				return Vector2(rng.randi_range(-2, 2), rng.randi_range(-1, 1))
			return Vector2(0, 3)
		"lose":
			return Vector2(0, roundf(minf(3.0, t * 14.0)))
	return Vector2.ZERO


# Where a card is drawn: on its way from the shoe for a moment after it's dealt, then at its place.
func _slide(c: Dictionary, to: Vector2) -> Vector2:
	var age := clock - float(born.get(int(c["id"]), -10.0))
	if age >= SLIDE:
		return to
	var k := clampf(age / SLIDE, 0.0, 1.0)
	# yours come out of the shoe's mouth; hers from under her hand (she deals from her own cards, not your shoe)
	var mine_card := false
	for m in mine:
		if int(m["id"]) == int(c["id"]):
			mine_card = true
	for h in split_wait:
		for m in h:
			if int(m["id"]) == int(c["id"]):
				mine_card = true
	var from: Vector2 = _shoe_at() + DealRoute.SLOT if mine_card else Vector2(felt_at.get_center().x + 14, felt_at.position.y + 118)
	if int(c["id"]) == rivals.tide_id:
		from = RivalTables.card_center(felt_at)
	return (from - _play_size(not mine_card) * 0.5).lerp(to, 1.0 - (1.0 - k) * (1.0 - k))


func update(delta: float) -> void:
	clock += delta
	if deck_view:
		return                           # (the table waits while you look through your deck)
	if dealer == "queen" or phase == "dying" or not qfx.is_empty():
		_queen_tick(delta)
	if dealer == "queen" or boss != "":
		bar_ghost = stack_shown if bar_ghost < stack_shown else move_toward(bar_ghost, stack_shown, maxf(4.0, float(queen_full) * 0.12) * delta)
		if queen_phase in [1, 2, 3] and rng.randf() < delta * (0.6 * queen_phase):
			_sparks(_queen_face() + Vector2(rng.randf_range(-10, 10), rng.randf_range(-8, 12)), 1, Color("#f0cc60"), 20.0)   # bits falling
	if phase == "title":
		title_open += delta
		if _opening_node() == null:
			_title_sounds()
	elif opening != null and phase != "book":
		_opening_close()
	_fx_tick(delta)
	waymarks.tick(self,delta)
	if _af_busy():
		if clock - af_at >= AF_EXIT_SECONDS:
			af_kind = ""
			_continue_result()
		return
	# A natural is already settled. Let the player see the payout after the lesson.
	if not first_hand.active():
		_tally_tick(delta)
	_tutor()
	if phase == "pack" and not pack_burst and clock - pack_at >= PACK_BURST:
		pack_burst = true
		var mid := Vector2(felt_at.get_center().x, felt_at.position.y + 128)
		var tint := Color(str({"charm": "#7fd6b4", "patron": "#f0cc60", "spell": "#b995e8"}[pack_kind.trim_prefix("mega_")]))
		_sparks(mid, 50, tint, 200.0)
		_sparks(mid, 30, Color("#fff2c4"), 150.0)
		flash = 0.25
		flash_col = Color.WHITE
	if phase == "dealer":
		heart_t -= delta                 # a heartbeat under her turn, quicker as her total climbs
		if heart_t <= 0.0:
			var t: int = 0 if hidden else total(theirs, _dealer_limit())
			heart_t = lerpf(0.95, 0.5, clampf((t - 10) / 11.0, 0.0, 1.0))
			host.sfx("gt_heart", 1.0 + 0.1 * clampf((t - 10) / 11.0, 0.0, 1.0), -7.0)
	else:
		heart_t = 0.25
	for due in sounds_due.duplicate():
		due[0] = float(due[0]) - delta
		if float(due[0]) <= 0.0:
			sounds_due.erase(due)
			host.sfx(str(due[1]), float(due[2]), float(due[3]))
	if not dice_wait.is_empty():
		dice_t += delta                  # the dice tumble, then wait for your pick: nothing else moves
		if dice_t >= DICE_ROLL and not dice_landed:
			dice_landed = true
			host.sfx("gt_dice", 1.0, -2.0)
		return
	if queue.is_empty():
		return
	queue[0][0] = float(queue[0][0]) - delta
	if float(queue[0][0]) <= 0.0:
		var action: String = queue.pop_front()[1]
		_run(action)


var record_all := false


# Only actions that spend something on this tap get an extra button. Choosing a
# card for a charm, marking a spell for sale and applying Shadow keep their own flow.
func touch_action_label(id: String) -> String:
	if deck_view or not dice_wait.is_empty() or _af_busy() or _shedding():
		return ""
	if market.is_card(self, id):
		return market.touch_label(self, id)
	if id.begins_with("cast/"):
		var spell := id.substr(5)
		if spells.has(spell) and _can_cast(spell):
			return Words.t(SPELLS[spell][0])
	elif id.begins_with("held/"):
		var i := id.substr(5).to_int()
		if i >= 0 and i < held.size():
			var charm := str(held[i]["id"])
			if charm == "false_trail":
				return Words.t("False Trail +8") if _can_throw_trail() else ""
			if phase in ["shop", "bet"] or (phase == "turn" and charm.begins_with("seal_")):
				return Words.t(CHARMS[charm][0])
	return ""


func press(id: String) -> void:
	if _rider_lesson():
		if id == "hunt_story":
			_hunt_story_next()
		return
	if _af_busy() or _shedding():
		return
	if id == "trash_help":
		bin_hint_until = clock + 2.5
		return
	bin_hint_until = -1.0
	if id.begins_with("seat/") and phase in ["turn", "bet", "insure", "result"] and not deck_view and dice_wait.is_empty():
		var index := id.substr(5).to_int()
		inspecting_patron = -1 if index == inspecting_patron else index
		return
	inspecting_patron = -1
	if _mimic_action(id):
		return
	if market.active(self) and not deck_view:
		if id == "market_accept":
			market.commit(self, market.action)
			return
		if id == "market_page":
			market.page = (market.page + 1) % market.page_count
			return
		if id == "market_cancel":
			sell_what = ""
			return
		if market.is_card(self, id):
			market.unpin()
	if run_record.press(self, id):
		return
	if id.begins_with("look/"):
		return                       # a card's effects, read on hover; nothing to click
	if phase == "shop":
		save_market()  # Recover the last complete transaction if a pack choice is interrupted.
	if phase == "title":
		_title_go()
		return
	if phase == "decks" and hunt_story >= 0:
		_hunt_story_next()                # (Sorrel's telling: any click goes on)
		return
	if phase == "decks":
		if id == "hunt_toggle":
			_hunt_toggle()
			return
		if id.begins_with("deck/"):
			_deck_pick(id.substr(5).to_int())
		elif id == "deck_go":
			_deck_go()
		elif id == "oath_down":
			_oath_step(-1)
		elif id == "oath_up":
			_oath_step(1)
		elif id == "book":
			_open_book()
		return
	if phase == "book":
		if id.begins_with("book_entry/"):
			var next_key := id.trim_prefix("book_entry/")
			if next_key == "patron/" + album_focus and clock - album_at >= PatronMotion.SPAN:
				album_focus = ""
			book_focus = next_key
			return
		book_focus = ""
		if id.begins_with("book_tab/"):
			book_tab = id.substr(9).to_int()
			book_page = 0
		elif id.begins_with("book_leaf/"):
			book_page += id.substr(10).to_int()
			host.sfx("gt_flip", 1.1, -6.0)
			host.sfx("gt_flip", 1.1, -6.0)
		elif id == "book_close":
			_close_book()
		return
	if deck_view:
		deck_view = false
		return
	if id == "deckview":
		deck_view = true
		host.sfx("gt_shuffle", 1.2, -8.0)
		return
	if id == "charm_page" and dice_wait.is_empty():
		if armed >= 0:
			armed = -1
			message = ""
		charm_bar.advance()
		return
	if id.begins_with("held/") and dice_wait.is_empty():
		_held_press(id.substr(5).to_int())
		return
	if id.begins_with("hand/") and dice_wait.is_empty():
		_held_on_card(id.substr(5).to_int())
		return
	if not dice_wait.is_empty():
		if id.begins_with("die/") and dice_t >= DICE_ROLL:
			var k := id.substr(4).to_int()
			if k >= dice_sel.size():
				return
			if dice_wait[0].has("opts"):
				dice_sel = [false, false, false]         # one number only
				dice_sel[k] = true
			else:
				dice_sel[k] = not bool(dice_sel[k])
		elif id == "die_ok":
			_dice_confirm()
		return
	if id.begins_with("glam/") and switch_pick:
		switch_take = id.substr(5).to_int()
		_cast("swap")
		switch_take = -1
		return
	switch_pick = false
	if id == "hit": _hit()
	elif id == "stand": _stand()
	elif id == "double": _double()
	elif id == "split": _split()
	elif id.begins_with("insure/"): _insure(id == "insure/1")
	elif id == "next": _after_game()
	elif id.begins_with("bet/"): _bet(id.substr(4).to_int())
	elif id.begins_with("wager/"):
		if phase == "bet":
			wager_on = "" if wager_on == id.substr(6) else id.substr(6)
			host.sfx("gt_op_gem_on" if wager_on != "" else "gt_op_gem_off", 1.0, -4.0)
	elif id.begins_with("cast/"):
		if phase in ["shop", "pack"]:
			sell_what = "" if sell_what == "spell/" + id.substr(5) else "spell/" + id.substr(5)
		elif phase == "pickdark":
			_darken("spell/" + id.substr(5))
		else:
			_cast(id.substr(5))
	elif id.begins_with("offer/"): _take_reward(id.substr(6).to_int())
	elif id.begins_with("pick/"): _pick(id.substr(5).to_int())
	elif id.begins_with("swap/"): _swap(id.substr(5).to_int())
	elif id.begins_with("seal/"): _seal(id.substr(5).to_int())
	elif id == "seal_card":
		if phase == "pickspell" and pick_kind == "seal_red":
			_seal_card_pick()
	elif id.begins_with("buy/"): _buy(id.substr(4).to_int())
	elif id.begins_with("pack/"): _pack_pick(id.substr(5).to_int())
	elif id.begins_with("sweep/"):
		if phase == "sweep":
			_open_pack(str(PACKS.keys()[clampi(id.substr(6).to_int(), 0, PACKS.size() - 1)]))
	elif id == "pack_reveal":
		_reveal_pack()
	elif id == "skip":
		if phase == "pack":
			if _pack_revealing():
				_reveal_pack()
				return
			if clock < pack_skip_after:
				return
		if phase in ["reward", "pack", "swap", "pickspell", "pick", "pickdark"]:
			if phase == "pack":
				sell_what = ""
				pack_left = 0
			_resume()
	elif id == "reroll": _reroll()
	elif id == "sell": _sell()
	elif id == "leave_shop": _leave_shop()
	elif id.begins_with("seat/"):
		if phase in ["shop", "pack"]:
			sell_what = "" if sell_what == id else id
		elif phase == "pickdark" and id.substr(5).to_int() < patrons.size():
			_darken("patron/" + str(patrons[id.substr(5).to_int()]))
	elif id == "again": _to_decks()
	elif id == "keep":
		if phase == "won":
			phase = "shop"               # on into free play, by way of the market
			rerolls = 0
			_stock()
			next_dealer = _choose_dealer(round_no + 1)
			fp_entry = gold
			save_market()
	elif id == "leave": host.hide_game()


# Dragging to the trash (10 Dec). scripts/arcade.gd asks draggable() on a press, and calls drop() when a drag ends
# (a press without moving is still a plain press).
func draggable(id: String) -> bool:
	if market.is_card(self, id):
		return market.can_drag(self, id)
	if _af_busy():
		return false
	if not dice_wait.is_empty() or phase in ["over", "won", "pick", "pickspell", "pickdark", "swap", "dealer", "deal"]:
		return false
	if id.begins_with("seat/"):
		return id.substr(5).to_int() < patrons.size()
	if id.begins_with("held/"):
		return id.substr(5).to_int() < held.size()
	return id.begins_with("cast/") and spells.has(id.substr(5))


func drop(id: String, at: Vector2) -> void:
	bin_hint_until = -1.0
	inspecting_patron = -1
	if market.is_card(self, id):
		market.drop(self, id, at)
		return
	if not draggable(id):
		return
	if not TableHud.over_bin(trash_at, at):
		if id.begins_with("seat/"):
			_reorder(id.substr(5).to_int(), at)
		return
	var what := ""
	if id.begins_with("seat/"):
		var k := id.substr(5).to_int()
		what = Words.t(PATRONS[patrons[k]][0])
		_end_rental("patron", str(patrons[k]))
		_undark("patron/" + str(patrons[k]))
		var gone := str(patrons[k])
		_remove_patron_at(k)
		if not patrons.has(gone):
			prism.erase(gone)
		if gone == "pool":
			_pool_reflects()
	elif id.begins_with("held/"):
		var k := id.substr(5).to_int()
		what = Words.t(CHARMS[str(held[k]["id"])][0])
		held.remove_at(k)
		armed = -1
	else:
		var sid := id.substr(5)
		what = Words.t(SPELLS[sid][0])
		_end_rental("spell", sid)
		_forget(sid)
	sell_what = ""
	message = Words.t("You threw away %s.") % what
	host.sfx("gt_trash", 1.0, -2.0)
	_sparks(trash_at.get_center() + Vector2(0, -6), 10, Color("#b995e8"), 50.0)


func _spell_strip(id: String, inner: Rect2, moving: bool, alpha: float) -> void:
	if not tile_art.has("bar_" + id):
		tile_art["bar_" + id] = _texture("res://art/arcade/spells/%s.png" % id)
	var tex = tile_art["bar_" + id]
	if tex == null:
		return
	# The sheet is a vertical stack of 132 x 19 frames. Sample only the
	# interior of ONE frame, then fill the slot, including both hover passes.
	# A narrow phone can crop the left pattern to protect the icon at right.
	var w := minf(inner.size.x, 130.0)
	var h := minf(inner.size.y, 17.0)
	var to := Rect2(inner.position + Vector2(inner.size.x - w, floorf((inner.size.y - h) / 2)), Vector2(w, h))
	var x := 1.0
	if host.touch and inner.size.y > 17:
		to = inner
		w = clampf(roundf(17.0 * inner.size.x / inner.size.y), 94.0, 130.0)
		x = 131.0 - w
	var frames: int = maxi(1, (tex as Texture2D).get_height() / 19)
	if not moving or frames == 1:
		host.canvas.draw_texture_rect_region(tex, to, Rect2(x, 1, w, h), Color(1, 1, 1, alpha))
		return
	# one loop every 2 seconds (the v2 pack's 24 frames at 12 fps), each frame faded into the next so it glides
	var pos := fposmod(clock / 2.0, 1.0) * frames
	var f := int(pos) % frames
	var g := (f + 1) % frames
	host.canvas.draw_texture_rect_region(tex, to, Rect2(x, f * 19 + 1, w, h), Color(1, 1, 1, alpha))
	host.canvas.draw_texture_rect_region(tex, to, Rect2(x, g * 19 + 1, w, h), Color(1, 1, 1, alpha * (pos - floorf(pos))))


# A band of light sweeping across a picture, left to right, once every `every` seconds (the patrons' hover, 10 Dec).
func _shine(r: Rect2, every: float = 1.8) -> void:
	var t := fposmod(clock, every) / every
	var x0 := r.position.x - 12.0 + (r.size.x + 24.0) * t
	for x in range(int(r.position.x), int(r.end.x)):
		# the band leans: at the top it's further right than at the bottom
		var lo := (x0 - float(x)) * 2.0
		var y0 := clampf(r.position.y + lo, r.position.y, r.end.y)
		var y1 := clampf(r.position.y + lo + 12.0, r.position.y, r.end.y)
		if y1 > y0:
			host.canvas.draw_rect(Rect2(x, y0, 1, y1 - y0), Color(1, 1, 1, 0.22))


# What's being carried, drawn under the pointer.
func _draw_carried() -> void:
	if not host.dragging:
		return
	var m: Vector2 = host.pointer()
	if market.is_card(self, host.drag_id):
		market.carried(self, host.drag_id, m)
		return
	# Keep the bin visible under an approaching finger. Drop uses the actual
	# release point, independent of the position of this floating preview.
	if trash_at.has_area() and trash_at.grow(24).has_point(m):
		m.y = minf(m.y, trash_at.position.y - 38)
		m.x = minf(m.x, trash_at.end.x - (62 if host.drag_id.begins_with("cast/") else 28))
	if host.drag_id.begins_with("held/"):
		var idx := str(host.drag_id).substr(5).to_int()
		if idx < held.size():
			var tile := Rect2(m.round() - Vector2(18, 18), Vector2(36, 36))
			TableHud.plate(host, tile, host.GOLD, host.PANEL)
			CharmBar.paint(self, tile, idx, 2)
		return
	if host.drag_id.begins_with("seat/"):
		var k := str(host.drag_id).substr(5).to_int()
		if k < patrons.size():
			_patron_card(k, Rect2(m - Vector2(PATRON_W / 2.0, PATRON_H / 2.0), Vector2(PATRON_W, PATRON_H)), true)
	elif host.drag_id.begins_with("cast/"):
		var sid := str(host.drag_id).substr(5)
		if spells.has(sid):
			var r := Rect2(m - Vector2(60, 9), Vector2(120, 19))
			host.canvas.draw_rect(r.grow(2), Color(Color(str(SPELLS[sid][2])), 0.35))
			host.canvas.draw_rect(r, Color(str(SPELLS[sid][2])))
			host.canvas.draw_rect(r.grow(-1), host.PANEL)
			_spell_strip(sid, r.grow(-1), true, 1.0)
			_motif(sid, Vector2(r.position.x + 9, r.get_center().y), 5.0, 0.95)
			host.txt(Vector2(r.position.x + 20, r.position.y + 3), Words.t(SPELLS[sid][0]), "label", host.INK)


# The sound a button makes as it's pressed: "" where the move plays its own (10 Dec).
func press_sound(id: String) -> String:
	if _af_busy():
		return ""
	for own in ["look/", "hit", "stand", "double", "split", "insure/1", "bet/", "wager/", "cast/", "buy/", "reroll", "sell", "pick/", "seal/", "seat/"]:
		if id.begins_with(own):
			return ""
	return "gt_press"


func click() -> void:
	if inspecting_patron >= 0 and not deck_view:
		inspecting_patron = -1
		return
	if _pack_revealing() and not deck_view:
		_reveal_pack()
		return
	if market.active(self):
		market.unpin()
	if _af_busy():
		return
	if deck_view:
		deck_view = false
		return
	if phase == "title":
		_title_go()
		return
	if not dice_wait.is_empty():
		return
	if phase == "result":
		_after_game()
	elif phase == "dying" and clock - die_at >= DIE_TALK:
		_queen_beaten()


func cancel() -> void:
	# An unfinished prize is still part of this deal until the market checkpoint.
	host.hide_game()


func key(code: int) -> void:
	if _pack_revealing() and not deck_view and code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_reveal_pack()
		return
	if _rider_lesson():
		if code in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			_hunt_story_next()
		return
	if record_all:
		match code:
			KEY_LEFT, KEY_PAGEUP: press("record_prev")
			KEY_RIGHT, KEY_PAGEDOWN: press("record_next")
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE: press("record_all")
		return
	if _af_busy() or _shedding():
		return
	if deck_view:
		deck_view = false
		return
	if not dice_wait.is_empty():
		if code >= KEY_1 and code <= KEY_3:
			press("die/%d" % (code - KEY_1))
		elif code == KEY_ENTER or code == KEY_SPACE:
			_dice_confirm()
		return
	if phase == "decks" and hunt_story >= 0:
		if code in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			_hunt_story_next()
		return
	if phase == "decks" and code == KEY_H:
		_hunt_toggle()
		return
	if phase == "decks" and code in [KEY_LEFT, KEY_RIGHT]:
		_oath_step(-1 if code == KEY_LEFT else 1)
		return
	if phase == "decks" and code >= KEY_6 and code <= KEY_9:
		_deck_pick(code - KEY_1)
		return
	match code:
		KEY_H: _hit()
		KEY_S: _stand()
		KEY_D: _double()
		KEY_P: _split()
		KEY_Y: _insure(true)
		KEY_N: _insure(false)
		KEY_SPACE, KEY_ENTER:
			if phase == "title": _title_go()
			elif phase == "decks": _deck_go()
			elif phase == "result": _after_game()
			elif phase == "dying" and clock - die_at >= DIE_TALK: _queen_beaten()
			elif phase == "over": _to_decks()
			elif phase == "won": press("keep")
	if code >= KEY_1 and code <= KEY_5:
		var i := code - KEY_1
		match phase:
			"decks": _deck_pick(i)
			"bet": _bet(i)
			"turn":
				if i < spells.size(): _cast(str(spells[i]))
			"reward": _take_reward(i)
			"pick": _pick(i)
			"pack": _pack_pick(i)
			"swap": _swap(i)
			"pickspell": _seal(i)
			"shop": _buy(i)
			"sweep": press("sweep/%d" % i)


# ---------------------------------------------------------------- drawing
func draw(area: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	tip = ""
	# Keep the authored 456 x 319 stage intact. Give spare width to the
	# sidebar and share it with the market only when its overlay is up.
	var extra: float = host.MobileLayout.shop_extra(phase, host.view.size.x)
	var side := 150.0 + maxf(0, area.size.x - 620.0)
	var felt := Rect2(area.position.x + 2, area.position.y + 2, area.size.x - side - 14, 319)
	var taller := maxf(0, area.size.y - 323.0)
	if taller > 0:
		cv.draw_texture_rect(host.MobileLayout.SKY, area, false, Color("#776b97"))
		felt.position.y += floorf(taller * 0.5)
	felt_at = felt
	side_at = Rect2(felt.end.x + 12, area.position.y, side, area.size.y)
	if phase == "title":
		_draw_title(area)
		return
	if phase == "decks":
		DeckPicker.draw(self, area)
		return
	if extra > 0:
		felt.size.x += extra
		side -= extra
		felt_at = felt
	if market.active(self):
		# Draw no hand underneath a shop. Its stale card hits would take taps.
		_draw_table_ui(felt, area, side)
		return
	var look_id := _look_id()
	if not scenes.has(look_id):
		scenes[look_id] = _texture("res://art/arcade/gloaming_%s.png" % look_id)
	var scene: Texture2D = scenes.get(look_id)
	# Modern native sheets include the whole dealer. They only need the stage
	# and its table, without the old flattened scene or individual arm layers.
	if not layers.has(look_id) and scene == null and _sheet(look_id) != null:
		var native := _stage(look_id)
		if native.get("table") != null:
			layers[look_id] = {"table": native["table"]}
	if not layers.has(look_id):
		var got := {}
		for part in ["back", "wings", "dealer", "table", "blink", "happy", "sad", "laugh", "gasp", "arms", "arms_laugh", "arms_cover", "arms_shrug"]:
			got[part] = _texture("res://art/arcade/gloaming_%s_%s.png" % [look_id, part])
		layers[look_id] = got if got["back"] != null and got["dealer"] != null and got["table"] != null else {}
	var parts: Dictionary = layers[look_id]
	if not parts.is_empty():
		cv.draw_rect(felt.grow(2), Color("#0d0a18"))
		cv.draw_rect(felt.grow(1), host.EDGE)
		var stage := _stage_now(look_id)
		var unmask := _unmask_frame()
		if unmask >= 0:
			# Aurelith's unmask: a wave of shadow sweeps the palace and table (frames 20-35 of her clip)
			if unmask_tex == null:
				unmask_tex = _texture("res://art/arcade/gloaming_unmask.png")     # (kept: loading it each frame draws white)
			var ut: Texture2D = unmask_tex
			if ut != null:
				# laid out like the stage it covers: the palace stretched to the felt, the table (rows 124 on) scaled
				# evenly like _draw_stage_table, so nothing hops as the wave starts or ends (Z, 12 Dec)
				var ux := (unmask % 4) * 466
				var uy := (unmask / 4) * 319
				var uk := felt.size.x / 466.0
				cv.draw_texture_rect_region(ut, felt, Rect2(ux, uy, 466, 319))
				cv.draw_texture_rect_region(ut, Rect2(felt.position + Vector2(0, 124) * uk, Vector2(466, 195) * uk), Rect2(ux, uy + 124, 466, 195))
		elif not stage.is_empty():
			cv.draw_texture_rect(stage["bg"], felt, false)
			if look_id == "lamplighter":
				rivals.canal(self, felt, stage["bg"])
			if stage["amb"] != null:
				var af := int(clock * 8.0) % 12                  # 12 frames of 466 x 144, 4 across, at 8 a second
				var kk := felt.size.x / 466.0
				var amb: Texture2D = stage["amb"]
				if stage.has("crows"):
					var strip: Texture2D = stage["crows"][CrowTiming.strip_index(int(clock * 1000.0))]
					if strip != null:
						amb = strip
				cv.draw_texture_rect_region(amb, Rect2(felt.position, Vector2(466, 144) * kk), Rect2((af % 4) * 466, (af / 4) * 144, 466, 144))
			_af_ambient(felt)
		else:
			cv.draw_texture_rect(parts["back"], felt, false)
		# the figure: a slow breath, a lean as a card is dealt, a shudder when they bust
		# each dealer's own way of sitting (MOTION), then the pose's own movement
		var m: Array = MOTION.get(look_id, [1.7, 1.0, 0.0, "", 0.0])
		var bob := float(m[1])
		var breath := roundf(bob * sin(clock * float(m[0]))) if bob > 1.0 else (1.0 if sin(clock * float(m[0])) > 0.25 else 0.0)
		var off := Vector2(roundf(float(m[2]) * sin(clock * float(m[0]) * 0.5)), breath + (2.0 if dip_t > 0.0 else 0.0))
		if pose_t > 0.0:
			var into := pose_len - pose_t
			match pose:
				"laugh": off.y += 1.0 if fmod(into * 9.0, 1.0) < 0.5 else 0.0      # shaking with it
				"shrug": off.y -= 2.0 if into < pose_len * 0.6 else 0.0          # shoulders up
				"cover": off.y += 1.0
		if clock - house_bust_at < 0.5 or twitch_t > 0.0:
			off.x = float(rng.randi_range(-2, 2) if twitch_t <= 0.0 else rng.randi_range(-1, 1))
		# the Queen's moments (and Sorrel coming back after): fading in, flinching, the mask shaking, dying
		var fade := clampf((clock - enter_at) / enter_len, 0.0, 1.0)
		if queen_gone:
			fade = 0.0
		off.y += roundf(12.0 * (1.0 - fade) * (1.0 - fade))
		var rk := (clock - recoil_at) / 0.4
		if dealer == "queen" and rk >= 0.0 and rk < 1.0:
			off.y -= roundf(4.0 * sin(rk * PI))
			off.x += float(rng.randi_range(-1, 1))
		var shk := (clock - shift_at) / SHIFT_SWAP
		if dealer == "queen" and shk >= 0.0 and shk < 1.0:
			off.x += float(rng.randi_range(-1, 1)) * roundf(1.0 + 3.0 * shk)
			off.y += float(rng.randi_range(-1, 1)) * roundf(1.0 + 2.0 * shk)
		var dk := (clock - die_at) / DIE_SHATTER
		if phase == "dying" and dk < 1.0:
			off.x += float(rng.randi_range(-1, 1)) * roundf(1.0 + 4.0 * dk)
			off.y += float(rng.randi_range(-1, 1)) * roundf(1.0 + 2.0 * dk)
		var tint := Color(1, 1, 1, fade)
		if dealer_left:
			tint.a *= 1.0 - clampf((clock - af_at - 0.32) / 1.06, 0.0, 1.0)
		_draw_qfx(true)
		var sheet := _sheet(look_id)
		if sheet != null:
			# a pack dealer: the sheet already breathes, blinks and gestures, so only the lean and the shudder move it
			var kx := felt.size.x / 466.0
			var so := Vector2(off.x if (clock - house_bust_at < 0.5 or twitch_t > 0.0) else 0.0, (2.0 if dip_t > 0.0 else 0.0) + roundf(12.0 * (1.0 - fade) * (1.0 - fade)))
			if unmask < 0:
				_draw_stage_table(felt, stage, parts["table"])
			var cell := _sheet_cell()
			var cw := float(_sheet_info().get("cell", [sheet.get_width() / 16, 128])[0])   # 128, or 192 for wings, notes and webs
			cv.draw_texture_rect_region(sheet, Rect2(felt.position + Vector2(233.0 - cw / 2.0, 21) * kx + so, Vector2(cw, 128) * kx),
				Rect2(cell.x * cw, cell.y * 128, cw, 128), tint)
			_draw_qfx(false)
			_fireflies(felt)
		else:
			if parts["wings"] != null and fade > 0.0:
				var beat := 1.0 + 0.03 * sin(clock * 4.5)        # the wings open and close a little, about the middle
				var mid_x := felt.get_center().x
				cv.draw_set_transform(Vector2(mid_x - mid_x * beat + off.x, off.y), 0.0, Vector2(beat, 1.0))
				cv.draw_texture_rect(parts["wings"], felt, false, tint)
				cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if fade > 0.0:
				cv.draw_texture_rect(parts["dealer"], Rect2(felt.position + off, felt.size), false, tint)
			var look := mood if mood_t > 0.0 else ("blink" if fposmod(clock + round_no * 1.3, 4.3) < 0.13 else "")
			if pose_t > 0.0 and pose_face != "":
				look = pose_face
			if look != "" and parts.get(look) != null and fade > 0.0:
				var kx := felt.size.x / 466.0                   # (the picture is 466 wide; the face piece sits at 217, 44 in it)
				cv.draw_texture_rect(parts[look], Rect2(felt.position.x + 217.0 * kx + off.x, felt.position.y + 44 + off.y, 33.0 * kx, 20), false, tint)
			if dealer == "queen" and look_id == "queen" and queen_phase >= 1:
				_draw_cracks(felt, off)
			if look_id == "shadow_queen" and fade > 0.0 and not look in ["blink", "laugh"]:
				# her eyes burn, one blue and one purple
				var kx := felt.size.x / 466.0
				var glow := 0.55 + 0.45 * sin(clock * 5.0)
				for e in [[-7.0, Color("#8fd0ff")], [5.0, Color("#d070ff")]]:
					var ep := Vector2(felt.position.x + (233.0 + float(e[0])) * kx + off.x, felt.position.y + 48 + off.y)
					cv.draw_rect(Rect2(ep - Vector2(2, 1), Vector2(6, 4)), Color(e[1], 0.35 * glow))
					cv.draw_rect(Rect2(ep, Vector2(2, 2)), Color(Color(e[1]).lightened(0.5), 0.6 + 0.4 * glow))
			if phase == "dying" and dealer == "queen":
				_draw_death_cracks(felt, off)
			_draw_stage_table(felt, {}, parts["table"])
			var arms = parts.get("arms_" + pose) if pose_t > 0.0 and pose != "" else null
			if arms == null:
				arms = parts.get("arms")
			if arms != null and fade > 0.0:
				cv.draw_texture_rect(arms, Rect2(felt.position + off, felt.size), false, tint)
			_draw_qfx(false)
			_fireflies(felt)
	elif scene != null:
		cv.draw_rect(felt.grow(2), Color("#0d0a18"))
		cv.draw_rect(felt.grow(1), host.EDGE)
		cv.draw_texture_rect(scene, felt, false)
		_fireflies(felt)
	else:
		host.scope(felt)
	if phase == "book" and host.touch:
		# The book owns both panes. Nothing behind it should take a tap.
		MobileGrimoire.draw(self, felt, side_at)
		return
	if phase == "dying":
		pass
	elif dealer == "queen":
		_draw_queen_bar(felt)
	else:
		var trick := _dealer_rule(dealer, house_broken)
		var tiles_y := 20.0 if host.touch else 15.0
		if boss != "":
			_draw_boss_bar(felt)                 # the Hunt's bosses: a health bar like the Queen's
			tiles_y = (31.0 if _big_bar() else 23.0) + _bar_pad()
		else:
			cv.draw_rect(Rect2(felt.position, Vector2(felt.size.x, 17 if host.touch else 12)), Color(0.04, 0.03, 0.09, 0.72))
			var who := Words.t("%s %d   %s %d OF %d   %s") % [Words.t("DEALER"), round_no, Words.t("GAME"), game_no, GAMES, Words.t(_name()).to_upper()]
			if house_broken:
				who = Words.t("FREE PLAY %d   DEAL %d   %s") % [fp_depth, game_no, Words.t(_name()).to_upper()]
			elif _hunt_table():
				who = Words.t("TABLE %d OF %d   GAME %d   %s") % [round_no, HUNT_LEN, game_no, Words.t(_name()).to_upper()]
			var stack := Words.t("HER GOLD %d") % roundi(stack_shown)
			var large: bool = host.touch and host.width(who + stack, "body") <= felt.size.x - 32
			var face := "body" if large else "micro"
			var row := felt.position.y + (-2 if large else 1)
			host.txt(Vector2(felt.position.x + 8, row), who, face, host.GOLD if trick != "" else host.SCREEN_TEXT)
			purse_label = Rect2(felt.end.x - 8 - host.width(stack, face), row, host.width(stack, face), 15 if large else 12)
			host.txt(purse_label.position, stack, face, host.GOLD)
		# her powers as tiles along the top (Zachary, 11 Dec: "patron squares ... without a bunch of text always on
		# screen"): her own trick first, then the borrowed ones; hover one to read it
		var powers: Array = []
		if trick != "":
			powers.append(dealer)
		for b in borrowed:
			powers.append(b)
		for i in powers.size():
			var id := str(powers[i])
			var lent: bool = i > 0 or trick == ""
			var short := Words.t(str(TRICK_SHORT.get(id, DEALERS[id][0])).split(" (")[0])
			if id == "sorrel":
				short = Words.t("Sorrel")
			var badge := Rect2(felt.position + Vector2(6, tiles_y) + _tile_step(i), Vector2(25, 25))
			if i == 0:
				first_badge = badge
			_trick_tile(badge, id,
				short + (Words.t("  (borrowed from %s)") % Words.t(DEALERS[id][0]) if lent else ""), _dealer_rule(id, house_broken), Color("#e889b8") if lent else host.GOLD)
	if phase in ["bet", "deal", "insure", "turn", "dealer", "result", "farewell"]:
		_draw_mountain()  # Bet labels and cards stay in front of the stacks.
	var dy := _play_y(true)
	var ds := _play_size(true)
	var shown_cards: int = theirs.size()
	var dx := _hand_x0(shown_cards, true)
	var dstep := _card_step(shown_cards, true)
	var preview_swap := CardReadout.showing_switch(self)
	rivals.draw(self, felt, preview_swap, Words.t("Hit"), Words.t("Hers"))
	var h_cards: int = host.hits.size()
	for i in theirs.size():
		if i == 0 and hidden and not glam_extra.is_empty():
			# the Glamourer's two options, both face up, one above the other (in the order they were dealt)
			var pair: Array = [theirs[0], glam_extra[0]]
			if int(pair[0]["id"]) > int(pair[1]["id"]):
				pair.reverse()
			var reveal := 26 if host.touch else 22
			for q in 2:
				var anchor := Vector2(dx, dy - reveal + reveal * q)
				var at := _slide(pair[q], anchor)
				_draw_play_card(pair[q], at, true)
				var pick := "glam/%d" % (0 if pair[q] == theirs[0] else 1)
				var cr := Rect2(anchor, ds)
				if q == 0:
					cr.size.y = reveal  # Only the top card's exposed portion is selectable.
				if preview_swap:
					var lit: bool = not host.hover.begins_with("glam/") or host.hover == pick
					CardReadout.outline(self, cr, lit)
					var where := Vector2(cr.position.x - 6, cr.get_center().y)
					CardReadout.result(self, where, str(_my_total()), CardReadout.projected(self, pair[q], false), "", true, lit)
				if switch_pick:
					host.hits.append([pick, cr, true])
			continue
		var turn := (clock - flip_at) / TURN_OVER
		if i == 1 and turn >= 0.0 and turn < 1.0:
			# her hidden card turns over: it narrows to its edge, back up, then widens, face up
			var wide := maxf(0.06, absf(1.0 - 2.0 * turn))
			_draw_play_card(theirs[i], Vector2(dx + i * dstep, dy - 6.0 * sin(turn * PI)), true, turn < 0.5, wide)
			continue
		var their_at := _slide(theirs[i], Vector2(dx + i * dstep, dy)) + _pop(theirs[i])
		if clock - house_bust_at < 0.45:
			their_at += Vector2(rng.randi_range(-2, 2), rng.randi_range(-1, 1))
		_draw_play_card(theirs[i], their_at, true, _face_down(i))
		if i == 0 and preview_swap:
			CardReadout.outline(self, Rect2(their_at, ds))
		if not _face_down(i) and _card_tip(theirs[i]) != "":
			host.hits.append(["look/t%d" % i, Rect2(their_at, ds), true])
		if house_bust_at > 0.0 and phase == "result":
			cv.draw_colored_polygon(host.cut_rect(Rect2(their_at, ds), 3), Color(0.88, 0.2, 0.3, 0.28))
	if not theirs.is_empty():
		var shown := "?" if (hidden and not open_hand) or _shades_dark() else str(total(theirs, _dealer_limit()))
		var cap := _dealer_limit(true)
		var tag_width: float = _score_width(shown, cap, "strong" if host.touch else "micro")
		var total_x := _dealer_tag_x(dx, dx + (shown_cards - 1) * dstep + ds.x, tag_width)
		_score(Vector2(total_x, dy + ds.y * 0.5 - 7), shown, cap, host.SCREEN_TEXT, "strong" if host.touch else "micro", true)
	var say := message
	if switch_pick and phase == "turn":
		say = Words.t("Switch: %s which of her two cards to take.") % host.click_word().to_lower()
	# Let the payout numbers clear the result strip before showing the summary.
	if phase == "result" and fx.any(func(effect): return effect["kind"] == "word" and effect["life"] > 0.25):
		say = ""
	if phase == "bet":
		say = "Place your bet. Bankrupt her to win back your name." if dealer == "queen" else Words.t("Place your bet. Empty her stack before game %d for a big prize.") % GAMES
		if _hunt_table():
			say = "High pays more. Pursuit empties her purse faster."
		if _hunt_game():
			say = "The horn sounds: this game is the Hunt. Bets doubled."
		if _final_table():
			if first_guard:
				say = "First win takes at most half, even on a split or 21." if dealer == "queen" else "First win drains up to half. A double or 21 breaks through."
			elif crown_losses < CROWN_LIMIT:
				say = "Win before you lose gold on 3 deals to earn a crown."
			else:
				say = "The crown slipped away. You can still win."
		if _hunt_drain() > 0 and not (_final_table() and first_guard):
			var lead := Words.t("Bets doubled. ") if _hunt_game() else ""
			say = lead + Words.t("A net win drains %d extra from her purse.") % _hunt_drain()
		if _hunt_table() and not _riding() and game_no >= HUNT_WINDOW - 5:
			var open_for := maxi(1, HUNT_WINDOW - game_no + 1)
			say = Words.t("Gate shuts in %d deals. Net win drains %d extra.") % [open_for, _hunt_drain()]
			if open_for == 1:
				say = Words.t("Last deal! Empty her purse before the gate shuts.")
		if _hunt_table() and ride_left > 0 and game_no == 1:
			if round_no == 4: say = Words.t("Each deal brings them closer. Clear a table for +4.")
			if round_no == 6: say = Words.t("The riders wait. Beat this boss for +4 deals.")
			if round_no == 7: say = Words.t("Clear this table to escape the riders.")
		if _can_throw_trail() and held.any(func(h): return h.id == "false_trail"):
			say = Words.t("Play False Trail to gain 8 deals.")
		elif _riding() and ride_left == 1:
			say = Words.t("Last deal! Empty her purse to escape.")
		if house_broken:
			say = Words.t("Empty her purse. Losses refill it.")
			if _free_pressure():
				say = Words.t("She draws to match you. Each Flame raises her limit by 1.")
			if _free_drain() > 0:
				say = Words.t("A net win drains %d extra from her purse.") % _free_drain()
	# Bring back the hint as the nameplate clears the felt.
	var hint_alpha := smoothstep(2.85, 3.15, clock - af_at) if af_kind == "encounter" and phase == "bet" else 1.0
	if phase == "bet" and _hunt_table():
		_draw_pursuit(felt, hint_alpha)
	if preview_swap and glam_extra.is_empty():
		var before := Words.t("YOUR TOTAL %d") % _my_total()
		var after := CardReadout.projected(self, theirs[0], _face_down(0))
		CardReadout.result(self, Vector2(felt.get_center().x, _play_y() - 10 if host.touch else felt.position.y + 194), before, after, Words.t("BUST"))
	elif not first_hand.active() and say != "" and hint_alpha > 0.0:
		_table_message(felt, say, hint_alpha)
	var py := _play_y()
	var ps := _play_size()
	var px := _hand_x0(mine.size())
	var pstep := _card_step(mine.size())
	var lift_i := -1
	var lift_at := Vector2.ZERO
	for i in mine.size():
		var card_at := _slide(mine[i], Vector2(px + i * pstep, py)) + _hand_shift(i) + _pop(mine[i])
		var turn_k := (clock - float(card_turn.get(int(mine[i]["id"]), -10.0))) / 0.4
		if turn_k >= 0.0 and turn_k < 1.0:
			# a charm turns it over: it narrows to its edge, back up, and opens out changed, with a glow
			var wide := maxf(0.06, absf(cos(turn_k * PI)))
			cv.draw_colored_polygon(host.cut_rect(Rect2(card_at, ps).grow(3), 4), Color("#7fd6b4", 0.5 * (1.0 - turn_k)))
			_draw_play_card(mine[i], card_at - Vector2(0, 6.0 * sin(turn_k * PI)), false, turn_k < 0.5, wide)
			continue
		if not preview_swap and (host.hover == "look/m%d" % i or host.hover == "hand/%d" % i):
			lift_i = i                   # drawn once, lifted, after the rest (Z, 12 Dec: the card showed under it)
			lift_at = card_at
		else:
			_draw_play_card(mine[i], card_at)
			if preview_swap and i == mine.size() - 1:
				CardReadout.outline(self, Rect2(card_at, ps))
		if mine[i].get("spent","") != "ember" and not (armed >= 0 and phase == "turn") and _card_tip(mine[i]) != "":
			host.hits.append(["look/m%d" % i, Rect2(card_at, ps), true])
		if armed >= 0 and phase == "turn":
			# a charm is waiting: every card in your hand lights up to be picked
			var lit_r := Rect2(card_at, ps)
			host.hits.append(["hand/%d" % i, lit_r, true])
			var glow := 0.5 + 0.5 * sin(clock * 6.0)
			var e: PackedVector2Array = host.cut_rect(lit_r.grow(2), 3)
			e.append(e[0])
			cv.draw_polyline(e, Color("#7fd6b4", 0.5 + 0.5 * glow) if host.hover != "hand/%d" % i else Color.WHITE, 1.0 if host.hover != "hand/%d" % i else 2.0)
		if hand_fx == "bust" or hand_fx == "lose":         # a lost hand goes dim (a bust, red)
			cv.draw_colored_polygon(host.cut_rect(Rect2(card_at, ps), 3), Color(0.88, 0.2, 0.3, 0.28) if hand_fx == "bust" else Color(0.04, 0.03, 0.09, 0.35))
	if lift_i >= 0 and lift_i < mine.size():
		# the card under the pointer comes up out of the fan, on top of its neighbours
		lift_at.y -= 1 if host.touch and say != "" else 5
		_draw_play_card(mine[lift_i], lift_at)
		cv.draw_polyline(_closed(host.cut_rect(Rect2(lift_at, ps).grow(1), 3)), Color("#f0cc60", 0.8), 1.0)
	if not mine.is_empty():
		var t := _my_total()
		var label_y := py + ps.y * 0.5 - 7
		_score(Vector2(px + (mine.size() - 1) * pstep + ps.x + 4, label_y), str(t), _limit(), host.RED if t > _limit() else host.GOLD, "strong" if host.touch else "micro")
		var bet := "%s %d%s%s%s" % [Words.t("PURSUIT") if pursuit_unit > 0 else Words.t("BET"), stake, Words.t("  WARD") if warded else "", Words.t("  TITHE") if tithed else "",
			("  +" + Words.t(WAGERS[wager_on][0]).to_upper()) if wager_paid > 0 else ""]
		var bet_face := "body" if host.touch and host.width(bet, "body") <= px - felt.position.x - 16 else "micro"
		if host.touch and host.width(bet, bet_face) > px - felt.position.x - 16:
			# In a long hand, wrap wager and spell labels beside the cards.
			var space := px - felt.position.x - 16
			var lines: int = host.lines(space, bet, "micro")
			var br := Rect2(felt.position.x + 4, py + (ps.y - lines * 12) / 2, space + 8, lines * 12 + 2)
			cv.draw_rect(br, Color(0.04, 0.03, 0.09, 0.82))
			host.wrap(br.position + Vector2(4, 0), space, bet, "micro", host.SCREEN_TEXT, 12)
		elif not first_hand.active():
			_tag(Vector2(px - 12 - host.width(bet, bet_face), label_y), bet, host.SCREEN_TEXT, bet_face)
	# the other hands of a split, off to the right: those already played, then those waiting their turn
	var others: Array = []
	for i in split_done.size():
		var ct: int = total(split_done[i]["cards"], _limit(split_done[i]["cards"]))
		others.append([split_done[i]["cards"], (Words.t("FIRST HAND %d") % ct) if split_done.size() + split_wait.size() == 1 else str(ct), ct > _limit(split_done[i]["cards"])])
	for h in split_wait:
		others.append([h, Words.t("NEXT"), false])
	var ox := px + (mine.size() - 1) * pstep + ps.x + 44
	_hits_on_top(h_cards)        # (overlapping cards: the one drawn on top answers the pointer)
	for hit in host.hits.slice(h_cards):
		var hid := str(hit[0])
		if hid == str(host.hover) and hid.begins_with("look/"):
			tip = _card_tip((mine if hid[5] == "m" else theirs)[hid.substr(6).to_int()])
		elif hid == str(host.hover) and hid.begins_with("hand/") and _card_tip(mine[hid.substr(5).to_int()]) != "":
			tip = _card_tip(mine[hid.substr(5).to_int()])
	# Keep every inactive hand compact so its label clears the message strip.
	var sc := 0.7
	var slot := (felt.end.x - ox - 6 - (64 if peeked else 0)) / maxi(1, others.size())
	for o in others:
		var cards: Array = o[0]
		if cards == mine:
			continue
		for i in cards.size():
			var step := minf(20 * sc, (slot - 4 - 30 * sc) / maxi(1, cards.size() - 1)) if host.touch else 20 * sc
			var at := Vector2(ox + i * step, py + ps.y - 42.0 * sc)
			if others.size() == 1:
				at += _pop(cards[i])
			host.canvas.draw_set_transform(at, 0.0, Vector2(sc, sc))
			_draw_card(cards[i], Vector2.ZERO, false)
			host.canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var label := str(o[1])
		if host.touch and host.width(label, "micro") + 8 > slot:
			label = label.trim_prefix(Words.t("FIRST HAND "))
		_tag(Vector2(ox, py - 13 + ps.y - 42.0 * sc), label, host.RED if bool(o[2]) else host.SCREEN_TEXT)
		ox += slot if host.touch else maxf((30.0 + 20.0 * (cards.size() - 1)) * sc, host.width(str(o[1]), "micro") + 8.0) + 8.0
	var action_h := 44 if host.touch else 20
	if host.touch and phase == "bet" and not wagers.is_empty():
		action_h = 36
	var by := felt.end.y - 10 - action_h
	var bx := felt.position.x + TURN_LEFT
	if phase == "turn":
		var can_hit: bool = not doubled and _my_total() <= _limit()
		var gap := PHONE_TURN_GAP if host.touch else 3.0
		var hit := Rect2(bx, by, PHONE_HIT_W if host.touch else 40.0, action_h)
		var stand := Rect2(hit.end.x + gap, by, STAND_W, action_h)
		var twice := Rect2(stand.end.x + gap, by, DOUBLE_W, action_h)
		var split := Rect2(twice.end.x + gap, by, SPLIT_W, action_h)
		TableButtons.draw(host, clock, "hit", hit, "Hit", can_hit, can_hit)
		TableButtons.draw(host, clock, "stand", stand, "End turn", not can_hit)
		TableButtons.draw(host, clock, "double", twice, "Double", false, _can_double())
		TableButtons.draw(host, clock, "split", split, "Split", false, _can_split())
	elif phase == "insure":
		TableButtons.draw(host, clock, "insure/1", Rect2(bx, by, 96, action_h), (Words.t("Insure  %d") if host.touch else Words.t("Insure  %d   Y")) % _insure_cost(), true)
		TableButtons.draw(host, clock, "insure/0", Rect2(bx + 100, by, 86, action_h), "No thanks" if host.touch else "No thanks  N")
	elif phase == "result":
		TableButtons.draw(host, clock, "next", Rect2(bx, by, 100, action_h), "Next", true)
	elif phase == "bet":
		var bets: Array = _bets()
		var words := _bet_names()
		var widths := [56, 61, 89] if _hunt_table() else [65, 65, 65]
		var bet_x := bx
		for i in 3:
			var available := gold - _selected_wager_fee()
			var can := available > 0 and ((i == 0 and not house_broken and not _hunt()) or available >= int(bets[i]))
			var price := mini(int(bets[i]), available) if i == 0 else int(bets[i])
			var button := Rect2(bet_x, by, widths[i], action_h)
			TableButtons.draw(host, clock, "bet/%d" % i, button, "%s  %d" % [Words.t(words[i]), price], i == 1 and can, can, house_broken)
			bet_x += int(widths[i]) + 3
		# your wagers, above the bets: click one to put it on (or take it off) for this game
		for i in wagers.size():
			var w: String = wagers[i]
			var wid := "wager/" + w
			var wager_h := 30 if host.touch else 20
			var wr := Rect2(bx + i * 103, by - 4 - wager_h, 100, wager_h)
			TableButtons.draw(host, clock, wid, wr, "%s  %d" % [Words.t(WAGERS[w][0]), _wager_cost()], wager_on == w and _can_cover_wager(), _can_cover_wager())
			if host.hover == wid:
				tip = Words.t("Side bet, %s. %s %s %s to turn it %s.") % [Words.t("ON") if wager_on == w and _can_cover_wager() else Words.t("off"), Words.t(WAGERS[w][1]), _wager_pay_text(w), host.click_word(), Words.t("off" if wager_on == w else Words.t("on"))]
	_draw_table_ui(felt, area, side)


func _draw_table_ui(felt: Rect2, area: Rect2, side: float) -> void:
	var panel := Rect2(felt.end.x + 12, area.position.y, side, area.size.y)
	side_at = panel
	_draw_side(panel)
	if _rider_lesson():
		host.hits.clear()
		_draw_hunt_story(area)
		return
	match phase:
		"shop", "pack", "reward", "sweep": market.draw(self, felt)
		"pickdark":
			_dim(felt, Words.t("SHADOW SEAL"), host.click_word().to_upper() + Words.t(" ONE OF YOUR SPELLS OR PATRONS TO TURN IT DARK"))
			host.txt_c(felt.get_center().x, felt.position.y + 90, "A dark spell or patron takes up no slot.", "label", host.SCREEN_TEXT)
			host.txt_c(felt.get_center().x, felt.position.y + 106, "That leaves room for one more.", "label", host.SCREEN_TEXT)
			TableButtons.draw(host, clock, "skip", Rect2(felt.position.x + 114, felt.position.y + 258, 100, 38 if host.touch else 20), "Skip")   # (below your hand and left of the patrons: Z, 12 Dec)
		"swap": _draw_spell_choices(felt, Words.t("YOUR SPELL SLOTS ARE FULL"), Words.t("REPLACE ONE WITH %s, OR KEEP YOURS") % Words.t(SPELLS[swap_new][0]).to_upper(), "swap", Words.t("Replace"))
		"pickspell":
			_draw_spell_choices(felt, Words.t(CHARMS[pick_kind][0]).to_upper(), Words.t("WHICH SPELL?") if pick_kind != "seal_red" else Words.t("WHICH SPELL? OR SEAL A CARD"), "seal", Words.t("Seal it"))
			if pick_kind == "seal_red":
				TableButtons.draw(host, clock, "seal_card", Rect2(felt.end.x - 112, felt.position.y + 12, 100, 20), "Seal a card")   # (in the header, clear of the spells and your hand: Z, 12 Dec)
		"pick": _draw_pick(felt)
		"over", "won": _draw_over(felt)
		"book": _draw_book(felt)
	if phase in ["bet", "deal", "insure", "turn", "dealer", "result", "farewell"]:
		_draw_shoe(felt)
	if not phase in ["over", "won"]:
		_draw_seats(felt)       # (the run record holds its buttons there; its MVP stands for the patrons)
	if not market.active(self):
		_draw_peek(felt)
	_draw_unlocks(felt)
	# If extra spell rows push down the charms, fit the notice beside the bin.
	var area_record := TableHud.record_rect(panel)
	var allow_notice: bool = tip == "" and not deck_view and phase not in ["shop","over","won","decks","book","title"] and not host.dragging
	allow_notice = allow_notice and host.touch_armed == "" and not show_bin_hint()
	waymarks.notice(host, area_record, allow_notice)
	if not host.touch and tip != "" and not deck_view and not host.dragging:
		var tw := side - 26
		var th: float = 12 * host.lines(tw, tip,"label")
		var free := charm_area.end.y + 5
		var bottom := area_record.position.y - 4 if phase != "shop" else panel.end.y - 75
		var ty := bottom - th
		if ty < free:
			ty = maxf(panel.position.y + 8, held_y - th - 12)
			tw = side - 31
			th = 12 * host.lines(tw, tip,"label")
			ty = maxf(panel.position.y + 8, held_y - th - 12)
			TableHud.plate(host, Rect2(panel.position.x + 7, ty - 5, tw + 16, th + 11), host.EDGE, Color("#171126"), 4)
		host.wrap(Vector2(panel.position.x + 14, ty), tw, tip,"label", host.INK, 12.0)
	if _af_busy():
		_draw_af_farewell(felt)
		return
	_draw_fx()
	_draw_af_encounter(felt)
	_inspector(felt)
	if host.touch and not deck_view:
		if host.touch_reading and tip != "":
			_draw_touch_tip()
		elif host.touch_armed != "" and not host.touch_reading and not market.is_card(self, host.touch_armed):
			_draw_touch_choice(panel)
	if deck_view:
		_draw_deck_view(felt)
	_draw_carried()
	if not dice_wait.is_empty() and not deck_view:
		# Draw a pending value after effects. Only its controls may receive input.
		host.hits.clear()
		_draw_dice(felt)


# Keep the picked item and the other spell and charm targets uncovered.
# While a finger is held down, show the full description clear of the finger.
# The host treats this as reading even when the finger slides to another tile.
func _draw_touch_tip() -> void:
	var view: Rect2 = host.view
	var w := minf(view.size.x - 48, maxf(300, minf(540, host.width(tip, "story") + 2)))
	var h: float = host.lines(w, tip, "story") * 23 + 20
	var box := Rect2(roundf(view.get_center().x - w / 2 - 12), 29, w + 24, h)
	if host.pointer().y < view.get_center().y:
		box.position.y = view.end.y - h - 12
	if not UiFrames.nine(host.canvas, "small_frame", box):
		host.panel(box)
	host.wrap(box.position + Vector2(12, 8), w, tip, "story", host.INK, 23)


func _draw_touch_choice(panel: Rect2) -> void:
	var button := Rect2(panel.position.x + 10, panel.end.y - 44, panel.size.x - 20, 35)
	var locked: bool = host.touch_armed.begins_with("held/") and _charm_hits_reserve()
	TableButtons.draw(host, clock, "touch_confirm", button, Words.t("Locked") if locked else Words.t("Confirm ") + host.choice_label, true, not locked)
	if tip == "":
		return
	# Temporarily replace the stats, never a spell, a charm or the action buttons.
	# Widen the plate for a long seal or purchase description.
	var w := maxf(220, panel.size.x - 26)
	var wallet := Words.t("GOLD %d") % gold
	var warn := locked
	if phase == "shop" and host.touch_armed.begins_with("buy/"):
		var slot: int = host.touch_armed.substr(4).to_int()
		if slot >= 0 and slot < shop_items.size():
			var left := gold - int(shop_items[slot]["price"])
			var low := _next_low_bet()
			warn = left < low
			var bets := int(left / low)
			var reserve := Words.t("ABOUT %d LOW BET%s") % [bets, "" if bets == 1 or Words.locale != "en" else "S"]
			wallet = Words.t("%d GOLD LEFT   /   %s") % [left, Words.t("BELOW NEXT LOW BET") if warn else reserve]
	w = minf(panel.end.x - 44, maxf(w, host.width(wallet + Words.t("    OR TAP AGAIN"), "body")))
	while host.lines(w, tip, "read") > 3 and w < panel.end.x - 44:
		w = minf(w + 32, panel.end.x - 44)
	var box := Rect2(panel.end.x - w - 22, panel.position.y + 1, w + 18, 72)
	if not UiFrames.nine(host.canvas, "small_frame", box):
		host.panel(box)
	host.txt(box.position + Vector2(9, 2), wallet, "body", host.RED if warn else host.GOLD)
	if not locked:
		host.txt(Vector2(box.end.x - 9 - host.width("OR TAP AGAIN", "body"), box.position.y + 2), "OR TAP AGAIN", "body", host.TEAL)
	host.wrap(box.position + Vector2(9, 18), w, tip, "read", host.INK, 16)
	for hit in host.hits:
		if hit[0] == "deckview" and hit[1].intersects(box):
			hit[2] = false


func _spell_list() -> Array:
	var out: Array = []
	for id in spells:
		out.append("spell/" + str(id))
	return out


# The dice of a die card: they tumble, then you click one or both and confirm.
func _choice_total(r: Rect2, c: Dictionary, picked: int) -> void:
	var points := -picked if bool(c.get("neg", false)) else picked
	var total := _my_total()
	var line := Words.t("Card %d    /    Total %d    /    Limit %d") % [points, total, _limit()]
	host.txt_c(r.get_center().x, r.position.y + 94, line, "label" if host.width(line, "label") <= r.size.x - 12 else "micro", host.RED if total > _limit() else host.GOLD)


func _draw_dice(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var c: Dictionary = dice_wait[0]
	if c.has("opts"):
		_draw_numbers(felt, c)
		return
	var rolling: bool = dice_t < DICE_ROLL
	var r := Rect2(felt.get_center().x - 110, felt.position.y + 54, 220, 158 if host.touch else 138)
	cv.draw_rect(felt, Color(0.04, 0.03, 0.09, 0.45))
	if not UiFrames.nine(cv, "window_frame", r):
		host.panel(r)
	host.txt_c(r.get_center().x, r.position.y + 7, "DIE CARD", "micro", host.OCHRE)
	host.txt_c(r.get_center().x, r.position.y + 18, "The dice tumble..." if rolling else "Pick one die, or both.", "label", host.INK)
	var picked := 0
	for i in 2:
		var d := Rect2(r.position.x + 58 + i * 64, r.position.y + 38, 40, 40)
		var face: int = 1 + (int(dice_t * 18.0) + i * 3) % 6 if rolling else int(c["d%d" % (i + 1)])
		var on: bool = not rolling and bool(dice_sel[i])
		if on:
			picked += face
		var lift := Vector2(0, -3.0 * absf(sin(dice_t * 20.0 + i))) if rolling else Vector2.ZERO
		var body := Rect2(d.position + lift, d.size)
		cv.draw_colored_polygon(host.cut_rect(Rect2(d.position + Vector2(2, 3), d.size), 5), Color(0, 0, 0, 0.4))
		cv.draw_colored_polygon(host.cut_rect(body.grow(2), 6), host.GOLD if on else host.EDGE)
		cv.draw_colored_polygon(host.cut_rect(body, 5), Color("#f2efe7"))
		cv.draw_rect(Rect2(body.position.x + 4, body.end.y - 5, body.size.x - 8, 2), Color("#cbc7ba"))
		for spot in {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}[face]:
			cv.draw_rect(Rect2(body.position.x + 6 + (int(spot) % 3) * 11, body.position.y + 6 + int(int(spot) / 3.0) * 11, 6, 6), Color("#2a1c47"))
		if not rolling:
			host.hits.append(["die/%d" % i, d, true])
			if not host.touch:
				host.txt_c(d.get_center().x, d.end.y + 2, Words.t("Key %d") % (i + 1), "micro", host.MUTED)
	if picked > 0:
		c["pick"] = picked               # (shown in your total while you choose; confirmed below)
		_choice_total(r, c, picked)
	else:
		c.erase("pick")
	TableButtons.draw(host, clock, "die_ok", Rect2(r.get_center().x - 45, r.position.y + 112, 90, 38 if host.touch else 20), "Confirm", true, picked > 0)


# Even Steven or Odd Todd: its three numbers; click one and confirm.
func _draw_numbers(felt: Rect2, c: Dictionary) -> void:
	var cv: CanvasItem = host.canvas
	var nums: Array = c["opts"]
	var r := Rect2(felt.get_center().x - 110, felt.position.y + 54, 220, 158 if host.touch else 138)
	cv.draw_rect(felt, Color(0.04, 0.03, 0.09, 0.45))
	if not UiFrames.nine(cv, "window_frame", r):
		host.panel(r)
	host.txt_c(r.get_center().x, r.position.y + 7, "EVEN STEVEN" if int(nums[0]) == 2 else "ODD TODD", "micro", host.OCHRE)
	host.txt_c(r.get_center().x, r.position.y + 18, "What does it count as?", "label", host.INK)
	var picked := 0
	for i in nums.size():
		var d := Rect2(r.position.x + 38 + i * 52, r.position.y + 38, 40, 40)
		var on: bool = bool(dice_sel[i])
		if on:
			picked = int(nums[i])
		cv.draw_colored_polygon(host.cut_rect(Rect2(d.position + Vector2(2, 3), d.size), 5), Color(0, 0, 0, 0.4))
		cv.draw_colored_polygon(host.cut_rect(d.grow(2), 6), host.GOLD if on else (host.COPPER_LIT if host.hover == "die/%d" % i else host.EDGE))
		cv.draw_colored_polygon(host.cut_rect(d, 5), Color("#f2efe7"))
		host.txt_c(d.get_center().x, d.position.y + 10, ("-" if bool(c["neg"]) else "") + str(int(nums[i])), "strong", Color("#2a1c47"))
		host.hits.append(["die/%d" % i, d, true])
		if not host.touch:
			host.txt_c(d.get_center().x, d.end.y + 2, Words.t("Key %d") % (i + 1), "micro", host.MUTED)
	if picked != 0:
		c["pick"] = picked               # (shown in your total while you choose; confirmed below)
		_choice_total(r, c, picked)
	else:
		c.erase("pick")
	TableButtons.draw(host, clock, "die_ok", Rect2(r.get_center().x - 45, r.position.y + 112, 90, 38 if host.touch else 20), "Confirm", true, picked != 0)


func _tag(at: Vector2, s: String, col: Color, face: String = "micro") -> void:
	var w: float = host.width(s, face) + 8
	var extra := 0 if face == "micro" else 3
	host.canvas.draw_rect(Rect2(at.x, at.y - extra, w, 13 + extra * 2), Color(0.04, 0.03, 0.09, 0.78))
	host.txt(Vector2(at.x + 4, at.y - extra), s, face, col)


func _fireflies(felt: Rect2) -> void:
	for k in 9:
		var t := clock * (0.25 + 0.04 * k) + k * 1.7
		var p := Vector2(felt.position.x + 30 + fposmod(k * 53.0 + sin(t) * 26.0, felt.size.x - 60), felt.position.y + 34 + fposmod(k * 23.0 + cos(t * 1.3) * 14.0, 84.0))
		host.dot(p, 1.5, Color(0.75, 1.0, 0.72, 0.35 + 0.65 * absf(sin(t * 2.1))))


func _draw_play_card(c: Dictionary, at: Vector2, house_row: bool = false, face_down: bool = false, fold: float = 1.0) -> void:
	if not host.touch and fold == 1:
		_draw_card(c, at, face_down)
		return
	var cv: CanvasItem = host.canvas
	var size := _play_size(house_row)
	var origin := at + Vector2(size.x * 0.5 * (1.0 - fold), 0)
	cv.draw_set_transform(origin, 0, size / CARD_SIZE * Vector2(fold, 1))
	if host.mobile_type != null:
		host.mobile_type.zoom = size.y / CARD_SIZE.y
	_draw_card_face(c, Vector2.ZERO, face_down)
	if not face_down:
		if host.mobile_type != null and c.get("spent","") != "ember" and int(c.rank) < 11 and not c.star and not c.get("die", false) and not c.has("opts"):
			_play_rank(c)
		_card_marks(c, Vector2.ZERO)
	if host.mobile_type != null:
		host.mobile_type.zoom = 1.0
	cv.draw_set_transform(Vector2.ZERO)


# The regular cards have a tiny rank baked into their top-left corner.
# Give it a clean paper inset while retaining the suit and all enchantment art.
func _play_rank(c: Dictionary) -> void:
	var rank := int(c.rank)
	var neg := bool(c.neg)
	var text := ("-" if neg else "") + str(RANKS[rank])
	var paper := Color("#2a2238") if neg else Color("#f2efe7")
	var ink := Color(COURT_INK[int(c.suit)])
	ink = ink.lightened(0.55) if neg else ink.darkened(0.29)
	var glyphs: float = host.width(text, "rank")
	var w := maxf(13.0 if rank == 10 else 8.0, glyphs + 1)
	var r := Rect2(2, 2, w, 9)
	host.canvas.draw_rect(r, paper)
	var at := Vector2(r.get_center().x - glyphs * 0.5, r.position.y - 1.0)
	host.mobile_type.draw(host.canvas, at, text, "rank", ink, false)


func _draw_card(c: Dictionary, at: Vector2, face_down: bool = false, back: String = "") -> void:
	_draw_card_face(c, at, face_down, back)
	if not face_down:
		_card_marks(c, at)


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	pts.append(pts[0])
	return pts


# What a card's effects do, for the hover tip (Zachary, 12 Dec: "mouse over cards with effects to tell you what the
# effect does"). "" for a plain card.
func _card_tip(c: Dictionary) -> String:
	if c.has("spent"):
		return Words.t("This card was destroyed.")
	var bits: Array = []
	if bool(c.get("name", false)):
		bits.append(Words.t("Your name: a wild card. Win with it in your hand for x3."))
	elif bool(c["star"]):
		bits.append(Words.t("Wild: counts as whatever makes your best hand."))
	if bool(c.get("die", false)):
		bits.append(Words.t("Die card: rolls two dice when dealt; you pick one or both.") + (Words.t(" Counts %d.") % int(c["pick"]) if c.has("pick") else ""))
	if c.has("opts"):
		bits.append(Words.t("Counts as %s: you pick when it's dealt.") % Words.t(" or ").join(PackedStringArray(Array(c["opts"]).map(func(v): return str(v)))) + (Words.t(" Counts %d.") % int(c["pick"]) if c.has("pick") else ""))
	if bool(c["neg"]):
		bits.append(Words.t("Shadow: counts minus its value."))
	if bool(c["gilt"]):
		bits.append(Words.t("Gilded: pays 2 gold in a winning hand."))
	if bool(c.get("clover", false)):
		bits.append(Words.t("Lucky: on a win, 1 in 8 for x2, otherwise 1 in 4 for +10 gold. On a loss, 1 in 10 for a push."))
	if bool(c.get("silver", false)):
		bits.append(Words.t("Silver: lose with it in your hand and half your bet comes back."))
	var bloom := int(c.get("bloom", 0))
	if bloom > 0:
		bits.append(Words.t("Bloom: +%d gold in a winning hand, growing by 1 each time.") % bloom)
	if bool(c.get("crystal", false)):
		bits.append(Words.t("Crystal: x2 on a win. The card then has a 1 in 4 chance of being destroyed."))
	if HOUSE_KINDS.has(_hk(c)):
		bits.append("%s: %s" % [Words.t(HOUSE_KINDS[_hk(c)][0]), Words.t(HOUSE_KINDS[_hk(c)][1])])
	if bool(c.get("rainbow", false)):
		bits.append(Words.t("Rainbow seal: x1.5 in a winning hand."))
	if bool(c.get("frozen", false)):
		bits.append(Words.t("Frozen: the Cailleach brings it back as your first card every game."))
	if int(c.get("ember", 0)) > 0:
		bits.append(Words.t("Ember: x1.5 on a win. Wins left before the card is destroyed: %d.") % int(c["ember"]))
	if bits.is_empty():
		return ""
	if bool(c["gilt"]) and theirs.has(c):
		bits[bits.find(Words.t("Gilded: pays 2 gold in a winning hand."))] = Words.t("Gilded: if she wins with it, you pay 2 gold more.")
	var title := Words.t("Wild card") if bool(c["star"]) and not bool(c.get("name", false)) else (Words.t("Your name") if bool(c.get("name", false)) else _card_name(c))
	return title + ": " + " ".join(PackedStringArray(bits))


func _card_marks(c: Dictionary, at: Vector2) -> void:
	var cv: CanvasItem = host.canvas
	Finishes.draw(cv, c, at, clock)
	var hk := _hk(c)
	if HOUSE_KINDS.has(hk):                  # a house card: a band in its colour across the foot, with its name
		var col := Color(str(HOUSE_KINDS[hk][2]))
		cv.draw_rect(Rect2(at + Vector2(1, 31), Vector2(28, 9)), Color(0.05, 0.03, 0.1, 0.9))
		var word: String = {"spindle": Words.t("SPIN"), "flame": Words.t("FLAME"), "mirror": Words.t("COPY")}.get(hk, Words.t(HOUSE_KINDS[hk][0]).to_upper())
		var badge := "mark" if host.mobile_type != null and host.width(word, "micro") > 26 else "micro"
		host.txt_c(at.x + 15, at.y + (31 if badge == "mark" or host.mobile_type == null else 30), word, badge, col.lightened(0.2))
		var rim: PackedVector2Array = host.cut_rect(Rect2(at, Vector2(30, 42)).grow(-1), 3)
		rim.append(rim[0])
		cv.draw_polyline(rim, col, 1.0)


func _special_label(at: Vector2, word: String, ink: Color) -> void:
	if host.mobile_type != null:
		host.txt_c(at.x + 15, at.y, word, "micro", ink)
	else:
		host.txt(at + Vector2(4, 0), word, "micro", ink)


func _draw_card_face(c: Dictionary, at: Vector2, face_down: bool = false, back: String = "") -> void:
	var cv: CanvasItem = host.canvas
	var r := Rect2(at, Vector2(30, 42))
	var step := 0 if face_down else Burn.stage(c,clock)
	if step>0:
		Finishes.burn_shadow(cv,at,step)
		if step>=Burn.GONE: return
	else:
		cv.draw_colored_polygon(host.cut_rect(Rect2(at + Vector2(1, 2), r.size), 3), Color(0, 0, 0, 0.35))
		cv.draw_colored_polygon(host.cut_rect(r.grow(1), 3), Color("#150f24"))
	if not sheet_tried:
		sheet_tried = true
		sheet = _texture("res://art/arcade/cards.png")
	if face_down:
		# a face-down card is the dealer's, so it wears her deck's back once Z's art for it is in (art/arcade/backs)
		var own := _back_tex(back if back != "" else "dealer_" + ("queen" if _art_id() == "shadow_queen" else _art_id()))
		if own != null:
			cv.draw_texture_rect(own, r, false)
			return
	if face_down and sheet != null:
		cv.draw_texture_rect_region(sheet, r, Rect2(0, 8 * 42, 30, 42))
		return
	if face_down:
		cv.draw_colored_polygon(host.cut_rect(r, 3), Color("#4a2f7a"))
		cv.draw_rect(Rect2(at + Vector2(4, 4), Vector2(22, 34)), Color("#8f6fd0"), false, 1.0)
		_suit(1, r.get_center(), 8.0, Color("#f0cc60"))
		return
	var neg: bool = bool(c["neg"])
	var star: bool = bool(c["star"])
	# Courts have their own reversible portraits. Number cards use the original sprite sheet.
	# a die card, an Even Steven and an Odd Todd get the sheet's blank card and their words drawn on it
	var special: bool = star or bool(c.get("die", false)) or c.has("opts")
	if step>0 and sheet != null:
		if special:
			Burn.paper(cv,sheet,at,Vector2(60 if neg else 30,336),step)
			if not c.has("spent"):
				var ink := Color(str(COURT_INK[int(c.suit)]))
				Finishes.ember_trick(self,c,at,ink.lightened(0.45) if neg else ink)
			return
		elif int(c.rank)>=11:
			Burn.paper(cv,CardReadout.court_texture(c.rank,c.suit,neg),at,Vector2.ZERO,step)
			return
		else:
			var src := Vector2((int(c.rank)-1)*30,(int(c.suit)+(4 if neg else 0))*42)
			Burn.paper(cv,sheet,at,src,step)
			return
	if sheet != null and not special:
		if int(c.rank) >= 11:
			CardReadout.draw_court(cv, at, c)
		else:
			cv.draw_texture_rect_region(sheet, r, Rect2((int(c["rank"]) - 1) * 30, (int(c["suit"]) + (4 if neg else 0)) * 42, 30, 42))
		return
	var face := Color("#f2efe7")
	if star:
		face = Color("#f7ecc9")
	elif neg:
		face = Color("#2a2238")
	if sheet != null and not star:
		cv.draw_texture_rect_region(sheet, r, Rect2((2 if neg else 1) * 30, 8 * 42, 30, 42))
	else:
		cv.draw_colored_polygon(host.cut_rect(r, 3), face)
	if star:
		var edge: PackedVector2Array = host.cut_rect(r.grow(-1), 3)
		edge.append(edge[0])
		cv.draw_polyline(edge, Color("#d8aa3f"), 1.0)
	if star:
		_suit(1, r.get_center() + Vector2(0, 4), 9.0, Color("#d8aa3f"))
		var named := bool(c.get("name", false))
		_special_label(at + Vector2(0, 2), "NAME" if named else "WILD", Color("#7a3fa0") if named else Color("#a45736"))
		return
	var col := Color(str(COURT_INK[int(c["suit"])]))
	if neg:
		col = col.lightened(0.45)
	if bool(c.get("die", false)):
		_special_label(at + Vector2(0, 1), "DIE", col)
		if c.has("pick"):
			host.txt_c(r.get_center().x, at.y + 14, ("-" if neg else "") + str(int(c["pick"])), "strong", col)
		else:
			host.txt_c(r.get_center().x, at.y + 15, "?" if not c.has("d1") else "%d  %d" % [int(c["d1"]), int(c["d2"])], "label", col)
		return
	if c.has("opts"):
		var nums: Array = c["opts"]
		_special_label(at + Vector2(0, 1), "EVEN" if int(nums[0]) == 2 else "ODD", col)
		if c.has("pick"):
			host.txt_c(r.get_center().x, at.y + 14, ("-" if neg else "") + str(int(c["pick"])), "strong", col)
		else:
			var choices := ("-" if neg else "") + "%d %d %d" % [int(nums[0]), int(nums[1]), int(nums[2])]
			var face_key := "micro" if host.mobile_type != null and host.width(choices, "label") > 26 else "label"
			host.txt_c(r.get_center().x, at.y + 15, choices, face_key, col)
		return
	host.txt(at + Vector2(3, 1), ("-" if neg else "") + str(RANKS[int(c["rank"])]), "strong", col)
	_suit(int(c["suit"]), r.get_center() + Vector2(2, 7), 6.0, col)


# The four courts, all straight lines: a Spring leaf, a Summer sun, an Autumn leaf, a Winter crystal.
func _suit(s: int, c: Vector2, k: float, col: Color) -> void:
	var cv: CanvasItem = host.canvas
	match s:
		0: cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.75, 0), c + Vector2(0, k), c + Vector2(-k * 0.75, 0)]), col)
		1:
			var q := k * 0.3
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(q, -q), c + Vector2(k, 0), c + Vector2(q, q),
				c + Vector2(0, k), c + Vector2(-q, q), c + Vector2(-k, 0), c + Vector2(-q, -q)]), col)
		2: cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, k * 0.8), c + Vector2(-k, k * 0.8)]), col)
		_:
			var h := k * 0.5
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-h, -k), c + Vector2(h, -k), c + Vector2(k, 0), c + Vector2(h, k),
				c + Vector2(-h, k), c + Vector2(-k, 0)]), col)


# Each spell's own motif, in its colour: an abstract mark for what it does. c: its middle; k: half its size.
func _motif(id: String, c: Vector2, k: float, a: float) -> void:
	var cv: CanvasItem = host.canvas
	var col := Color(str(SPELLS[id][2]))
	col.a = a
	var dim := Color(col, a * 0.45)
	match id:
		"flip":                 # one shape, two halves: light and dark
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(-k, 0), c + Vector2(0, k)]), col)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k)]), dim)
		"redraw":               # two chevrons, turning back
			for s in [-1.0, 1.0]:
				cv.draw_polyline(PackedVector2Array([c + Vector2(s * k, -k * 0.7), c + Vector2(s * k * 0.2, 0), c + Vector2(s * k, k * 0.7)]), col, 2.0)
		"peek":                 # an eye
			cv.draw_polyline(PackedVector2Array([c + Vector2(-k, 0), c + Vector2(0, -k * 0.6), c + Vector2(k, 0), c + Vector2(0, k * 0.6), c + Vector2(-k, 0)]), col, 1.0)
			cv.draw_rect(Rect2(c - Vector2(k * 0.25, k * 0.25), Vector2(k * 0.5, k * 0.5)), col)
		"echo":                 # ripples
			for j in 3:
				var q := k * (0.4 + 0.3 * j)
				cv.draw_polyline(PackedVector2Array([c + Vector2(-q, 0), c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)]), Color(col, a * (1.0 - 0.3 * j)), 1.0)
		"nudge":                # a push
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k, -k * 0.3), c + Vector2(0, -k * 0.3), c + Vector2(0, -k * 0.8), c + Vector2(k, 0),
				c + Vector2(0, k * 0.8), c + Vector2(0, k * 0.3), c + Vector2(-k, k * 0.3)]), col)
		"ward":                 # a shield
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.8, -k * 0.8), c + Vector2(k * 0.8, -k * 0.8), c + Vector2(k * 0.8, k * 0.1), c + Vector2(0, k), c + Vector2(-k * 0.8, k * 0.1)]), dim)
			cv.draw_polyline(PackedVector2Array([c + Vector2(-k * 0.8, -k * 0.8), c + Vector2(k * 0.8, -k * 0.8), c + Vector2(k * 0.8, k * 0.1), c + Vector2(0, k), c + Vector2(-k * 0.8, k * 0.1), c + Vector2(-k * 0.8, -k * 0.8)]), col, 1.0)
		"trim":                 # a cut
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k, k * 0.7), c + Vector2(k * 0.7, -k), c + Vector2(k, -k * 0.7), c + Vector2(-k * 0.7, k)]), col)
		"tithe":                # a stack of coins
			for j in 3:
				cv.draw_rect(Rect2(c.x - k * 0.7, c.y + k * 0.5 - j * k * 0.55, k * 1.4, k * 0.4), Color(col, a * (0.6 + 0.2 * j)))
		"swap":                 # two arrows passing each other
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k, -k * 0.35), c + Vector2(k * 0.4, -k * 0.35), c + Vector2(k * 0.4, -k * 0.75), c + Vector2(k, -k * 0.2), c + Vector2(k * 0.4, k * 0.35), c + Vector2(k * 0.4, -k * 0.05), c + Vector2(-k, -k * 0.05)]), col)
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(k, k * 0.35), c + Vector2(-k * 0.4, k * 0.35), c + Vector2(-k * 0.4, k * 0.75), c + Vector2(-k, k * 0.2), c + Vector2(-k * 0.4, -k * 0.35 + k * 0.4), c + Vector2(-k * 0.4, k * 0.05), c + Vector2(k, k * 0.05)]), dim)
		"hush":                 # a crescent moon, all angles
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.2, -k), c + Vector2(k * 0.5, -k * 0.6), c + Vector2(k * 0.7, 0), c + Vector2(k * 0.5, k * 0.6),
				c + Vector2(-k * 0.2, k), c + Vector2(k * 0.15, k * 0.4), c + Vector2(k * 0.25, 0), c + Vector2(k * 0.15, -k * 0.4)]), col)
		"goldleaf":             # a leaf of gold, its vein lit
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.6, -k * 0.2), c + Vector2(0, k), c + Vector2(-k * 0.6, -k * 0.2)]), col)
			cv.draw_line(c + Vector2(0, -k * 0.8), c + Vector2(0, k * 0.8), Color(1, 1, 1, a * 0.8), 1.0)
		_:                      # glimpse: a beam of light
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k, 0), c + Vector2(k, -k * 0.8), c + Vector2(k, k * 0.8)]), dim)
			cv.draw_rect(Rect2(c.x - k, c.y - 1, k * 0.5, 2), col)


# Your patrons on the rail, bottom right: five joker-sized cards with their picture and name. A bargain has a red
# edge. In the market, click one to pick it for selling.
# Patrons can be dragged along the rail to change their order (Zachary, 10 Dec; the Echo Bell copies whoever sits to
# its right, so order matters). Where a carried patron would land: the seat nearest the pointer.
var seat_xs: Array = []         # the left edge of every patron's seat, as last drawn
var seat_row := Rect2()


func _seat_target(at: Vector2) -> int:
	if seat_xs.is_empty() or not seat_row.grow(24).has_point(at):
		return -1
	var best := 0
	for k in seat_xs.size():
		if absf(at.x - (float(seat_xs[k]) + PATRON_W / 2.0)) < absf(at.x - (float(seat_xs[best]) + PATRON_W / 2.0)):
			best = k
	return best


func _reorder(from: int, at: Vector2) -> void:
	var to := _seat_target(at)
	if from < 0 or from >= patrons.size() or to < 0 or to == from:
		return
	var held_at := _held_seat()
	mimic_preview = ""
	var p: String = patrons[from]
	patrons.remove_at(from)
	to = mini(to, patrons.size())
	patrons.insert(to, p)
	if held_at == from:
		hag_seat = to
	elif held_at >= 0:
		var shifted := held_at - int(from < held_at)
		hag_seat = shifted + int(to <= shifted)
	sell_what = ""
	seat_pop[p] = clock
	host.sfx("gt_flip", 1.1, -4.0)


# Match the collection's cut-corner tiles without changing any seat or drag bounds.
func _patron_socket(r: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	cv.draw_colored_polygon(host.cut_rect(r, 4), Color("#100e21", 0.72))
	UiFrames.nine(cv, "tile_frame", r, Color(0.83, 0.8, 1.0, 0.50))
	var c := r.get_center()
	var trim := Color("#665883")
	for s in [-1, 1]:
		cv.draw_rect(Rect2(c + Vector2(s*9-2,0), Vector2(5,1)), trim)
	cv.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6), c+Vector2(4,0), c+Vector2(0,6), c+Vector2(-4,0)]), trim)
	cv.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-4), c+Vector2(2,0), c+Vector2(0,4), c+Vector2(-2,0)]), Color("#211a35"))


# A single flicker on focus. Inspecting a Patron must never advance the deal RNG.
func _draw_seats(felt: Rect2) -> void:
	var focus: String = host.drag_id if host.dragging else host.hover
	if phase not in ["turn", "bet", "insure", "result"] or inspecting_patron >= patrons.size():
		inspecting_patron = -1
	if inspecting_patron >= 0 and focus == "":
		focus = "seat/%d" % inspecting_patron
	if seat_focus != focus:
		seat_focus = focus
		seat_focus_at = clock
	var cv: CanvasItem = host.canvas
	var shown: int = patrons.size() + maxi(0, seats - _seats_used())     # every patron, then the empty seats
	# More than five cards fan slightly to keep the buttons clear.
	var row := _seat_geometry(felt, shown)
	var x0 := row.x
	var step := row.y
	var y := felt.end.y - PATRON_H - 6
	var top := -1
	seat_xs.clear()
	for i in patrons.size():
		seat_xs.append(roundf(x0 + i * step))
	seat_row = Rect2(x0, y, step * maxf(0.0, shown - 1.0) + PATRON_W, PATRON_H)
	var h0: int = host.hits.size()
	for i in shown:
		var r := Rect2(roundf(x0 + i * step), y, PATRON_W, PATRON_H)
		if i >= patrons.size():
			_patron_socket(r)
			continue
		var seat_id := "seat/%d" % i
		host.hits.append([seat_id, r, true])
		if focus == seat_id:
			top = i                    # the hovered (or carried) one is drawn last, on top
			continue
		_patron_card(i, r)
		var rl := _rent_left("patron", str(patrons[i]))
		if rl > 0:
			_rent_badge(r.position + Vector2(r.size.x - 18, -4), rl)
	_hits_on_top(h0)
	if top >= 0:
		var r := Rect2(roundf(x0 + top * step), y, PATRON_W, PATRON_H)
		if host.dragging and host.drag_id == "seat/%d" % top:
			_patron_socket(r)
			var to := _seat_target(host.pointer())
			if to >= 0 and to != top:                           # where it would go: a gold bar at that seat
				var tx: float = float(seat_xs[to]) + (PATRON_W + 1.0 if to > top else -2.0)
				cv.draw_rect(Rect2(tx, y - 2, 2, PATRON_H + 4), Color("#f0cc60", 0.6 + 0.4 * sin(clock * 8.0)))
		else:
			_patron_card(top, r)


# Three equal gutters between actions and one before the first Patron.
# Reserve this space across the whole hand so the Patron row stays still.
const TURN_LEFT := 8.0
const PHONE_HIT_W := 52.0
const PHONE_TURN_GAP := 7.0
const STAND_W := 62.0
const DOUBLE_W := 54.0
const SPLIT_W := 44.0
const PHONE_SEAT_START := TURN_LEFT + PHONE_HIT_W + STAND_W + DOUBLE_W + SPLIT_W + 4 * PHONE_TURN_GAP

const PATRON_W := 40.0
const PATRON_H := 54.0


var inspecting_patron := -1
var seat_focus := ""
var seat_focus_at := -1.0


# One draw path for the table, offers, inspection, dragging and the Grimoire.
func _draw_print(id: String, pic: Rect2, accent: Color, beat: float, rim_kind: int) -> void:
	var cv: CanvasItem = host.canvas
	if id == "mimic" and mimic_meal != "" and phase != "book" and Feast.draw_meal(self, pic, beat, accent, rim_kind):
		return
	if PatronMotion.draw(cv, id, pic, accent, beat, rim_kind):
		return
	# A newly added Patron may only have a still image.
	var tex := market._texture(self, "patrons/%s_big" % id)
	cv.draw_rect(pic, Color("#100c20"))
	if tex != null:
		var size := (Vector2(60, 52) * minf(pic.size.x / 60.0, pic.size.y / 52.0)).round()
		cv.draw_texture_rect(tex, Rect2((pic.get_center() - size * 0.5).round(), size), false)


# The plate carries both the rules and the current value, leaving each
# illustration at full size. It never takes an action or covers a bet button.
func _inspector(felt: Rect2) -> void:
	if not seat_focus.begins_with("seat/") or phase not in ["bet", "turn", "insure", "result"]:
		return
	if deck_view or not dice_wait.is_empty() or host.dragging or _af_busy() or _shedding():
		return
	var idx := seat_focus.substr(5).to_int()
	if idx < 0 or idx >= patrons.size():
		return
	var id := str(patrons[idx])
	var info := _describe("patron/" + id)
	var head := str(info[1])
	var body := str(info[2])
	var meta := _patron_status(id, false, idx).strip_edges()
	if idx == _held_seat():
		meta = Words.t("Held by the dealer")
	elif id == "echo":
		var target := _echo_target(idx)
		if target == "":
			meta = Words.t("  Incompatible: nothing to its right.").strip_edges()
		elif not ECHO_OK.has(target):
			body += Words.t("  Incompatible: %s doesn't stack, so a copy does nothing.") % Words.t(PATRONS[target][0])
		elif target == "cat":
			body += Words.t("  %d%% chance to win a tie.") % roundi(100.0 * (1.0 - pow(0.5, _n("cat"))))
	elif id == "pool":
		meta = (Words.t("  READY: sell it or bin it now.") if _pool_ready() else Words.t("  Not yet: beat the next dealer first.")).strip_edges()
	if idx != _held_seat() and (id == "spider" or (id == "echo" and _echo_target(idx) == "spider")):
		var charges := Words.t("%d charges per refill") % (1 + _n("spider"))
		meta = (meta + "   /   " if meta != "" else "") + charges
	if dark.has("patron/" + id):
		body += Words.t(" (Dark: takes no seat.)")
	if meta == "":
		var hint := _offer_hint("patron/" + id)
		meta = str(info[0]) if hint.is_empty() else hint + Words.t(" in deck")
	var face := "read" if host.touch else "body"
	var width := 304.0
	var spacing := 17 if host.touch else 14
	var meta_face := "label" if host.width(meta, "body") > width else "body"
	var more: int = maxi(0, host.lines(width, meta, meta_face) - 1) * 15
	var ht := maxf(104, 52 + more + spacing * host.lines(width, body, face))
	var r := Rect2(felt.get_center().x - 205, felt.position.y + 30, 410, ht)
	var cv: CanvasItem = host.canvas
	var accent: Color = host.RED if PATRONS[id][3] else host.GOLD
	cv.draw_colored_polygon(host.cut_rect(Rect2(r.position + Vector2(0, 4), r.size), 6), Color("#08051ab5"))
	market._plate(host, r, accent, 6)
	var art_height := minf(104, ht - 20)
	var size := Vector2(roundf(art_height * 5.0 / 7.0), art_height)
	var origin := r.position + Vector2(47, ht * 0.5) - size * 0.5
	var print_box := Rect2(origin.round(), size)
	market._plate(host, print_box.grow(2), accent, 4)
	var beat := clampf((clock - seat_focus_at) / PatronMotion.SPAN, 0.0, 1.0)
	_draw_print(id, print_box, accent, beat, PatronMotion.DETAIL)
	var p := r.position + Vector2(96, 10 if ht == 104 else 4)
	host.txt(p, head, "strong", accent)
	host.wrap(p + Vector2(0, 21), width, meta, meta_face, host.TEAL, 15.0)
	host.wrap(p + Vector2(0, 39 + more), width, body, face, host.INK, spacing)


func _patron_picture(id: String, dst: Rect2, beat: float = 0.0) -> void:
	var large := dst.size.x == 60.0
	var texture: Texture2D = art_big[id] if large else art[id]
	var src := Rect2(0, floorf((texture.get_height() - dst.size.y) * 0.5), dst.size.x, dst.size.y)
	if id == "moonhare":
		var key := "moonhare_idle_big" if large else "moonhare_idle"
		if not art.has(key):
			art[key] = _texture("res://art/arcade/patrons/%s.png" % key)
		if art[key] != null:
			texture = art[key]
			var frame: int = MarketCards.HARE_FRAMES[mini(int(beat * MarketCards.HARE_FRAMES.size()), MarketCards.HARE_FRAMES.size() - 1)]
			src.position.x = frame * src.size.x
			# Fit the whole silhouette in a short shop window.
			if large and dst.size.y < 52.0:
				src.position.y = 0.0
				src.size.y = 52.0
				var width := roundf(dst.size.y * 60.0 / 52.0)
				dst.position.x += floorf((dst.size.x - width) / 2.0)
				dst.size.x = width
	host.canvas.draw_texture_rect_region(texture, dst, src)


# One patron's card. Hovered, it pops: lifted, a touch bigger, a gold glow, its picture bobbing (10 Dec, Zachary: "we
# should animate the paterons or spells when you mouse over them. just make them pop out a bit more").
func _patron_card(i: int, r: Rect2, carried: bool = false) -> void:
	var cv: CanvasItem = host.canvas
	var id: String = patrons[i]
	var seat_id := "seat/%d" % i
	var hot: bool = carried or seat_focus == seat_id
	if hot and not market.active(self):
		r = Rect2(r.position + Vector2(-2, -5), r.size + Vector2(4, 4))
	# called out in the count (Zachary, 10 Dec: "the patrons should move a little or do something when they activate"):
	# it jumps, swells and wiggles side to side, Balatro-style, with a gold glow, then settles
	var since := clock - maxf(float(seat_pop.get(id, -10.0)), float(seat_pop_i.get(i, -10.0)))
	var called := maxf(0.0, 1.0 - since / 0.5)
	var tilt := 0.0
	if called > 0.0:
		var k := 1.0 - called
		r.position.y -= roundf(10.0 * sin(minf(1.0, k * 2.2) * PI) * (1.0 if k < 0.45 else 0.5))
		var swell := 1.0 + 0.14 * called * called
		r = Rect2(r.get_center() - r.size * swell / 2.0, r.size * swell)
		tilt = 0.12 * sin(k * TAU * 2.0) * called                         # the wiggle
		cv.draw_set_transform(r.get_center(), tilt, Vector2.ONE)
		r.position -= r.get_center()
		cv.draw_colored_polygon(host.cut_rect(r.grow(3), 6), Color("#f0cc60", 0.6 * called))
	var bargain: bool = bool(PATRONS[id][3])
	var lit: bool = hot or sell_what == seat_id
	var edge: Color = host.RED if bargain else host.GOLD
	cv.draw_colored_polygon(host.cut_rect(Rect2(r.position + Vector2(1, 3 if hot else 2), r.size), 4), Color(0, 0, 0, 0.5 if hot else 0.4))
	if hot:
		var glow := 0.35 + 0.15 * sin(clock * 6.0)
		cv.draw_colored_polygon(host.cut_rect(r.grow(2), 5), Color(edge, glow))
	var taken := i == _held_seat()
	var bright := lit or called > 0.0
	var cursed := dark.has("patron/" + id)
	var rim := Color.WHITE
	if taken or bargain:
		rim = Color("#ff86a0")
	elif cursed and not bright:
		rim = Color("#ad9cca")
	if not UiFrames.nine(cv, "tile_frame_lit" if bright or bargain else "tile_frame", r, rim):
		cv.draw_colored_polygon(host.cut_rect(r, 4), edge)
		cv.draw_colored_polygon(host.cut_rect(r.grow(-1), 3), host.PANEL)
	var trim: Color = Color("#ff8496") if bargain or taken else (host.GOLD if bright else Color("#ac8adc"))
	var beat := clampf((clock - seat_focus_at) / PatronMotion.SPAN, 0.0, 1.0) if hot else 0.0
	if id in Feast.ANIMATED and since >= 0 and since < PatronMotion.SPAN:
		beat = since / PatronMotion.SPAN
	var pic := r.grow(-5)
	pic.size.y -= 2
	var edge_col := Color("#8564bb") if cursed else trim
	# Inset the print to keep the studs and corner cuts clear.
	_draw_print(id, pic, edge_col, beat, PatronMotion.SEAT)
	if prism.has(id):
		Finishes.patron(cv, pic, clock, i)
	if cursed:
		FX.marked(cv, "patron", pic, "", true, clock, i * 8)
	if taken:
		cv.draw_rect(pic, Color("#200e27a9"))
		for sign_x in [-1, 1]:
			var line := Vector2(sign_x * 6, 6)
			cv.draw_line(pic.get_center() - line, pic.get_center() + line, host.RED, 2)
	if tilt != 0.0 or called > 0.0:
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if host.hover == seat_id and phase not in ["bet", "turn", "insure", "result"]:
		var echo_note := ""
		if taken:
			echo_note = Words.t("  Held by the dealer this game.")
		elif id == "echo":
			var tgt2 := _echo_target(i)
			if tgt2 == "":
				echo_note = Words.t("  Incompatible: nothing to its right.")
			elif ECHO_OK.has(tgt2):
				echo_note = "  " + _patron_status("echo", false, i).strip_edges() + "."
				if tgt2 == "cat":
					echo_note += Words.t("  %d%% chance to win a tie.") % roundi(100.0 * (1.0 - pow(0.5, _n("cat"))))
			else:
				echo_note = Words.t("  Incompatible: %s doesn't stack, so a copy does nothing.") % Words.t(PATRONS[tgt2][0])
		var status := "" if taken or id == "echo" else _patron_status(id)
		tip = "%s%s: %s%s%s%s" % [Words.t(PATRONS[id][0]), "  /  " + status if status != "" else "", _describe("patron/" + id)[2], Words.t(" (Dark: takes no seat.)") if dark.has("patron/" + id) else "",
			(Words.t("  READY: sell it or bin it now.") if _pool_ready() else Words.t("  Not yet: beat the next dealer first.")) if id == "pool" else "",
			echo_note]


# A spell's button on the side: its colour and motif, its name, and how many casts are left this round.
func _spell_button(id: String, r: Rect2, n: int) -> void:
	var cv: CanvasItem = host.canvas
	var bid := "cast/" + id
	var can: bool = _can_cast(id) or phase in ["shop", "pack", "pickdark"]
	var lit: bool = can and (host.hover == bid or sell_what == "spell/" + id)
	host.hits.append([bid, r, true])          # (always live, so it can be dragged to the trash; casting checks can)
	if host.dragging and host.drag_id == bid:
		cv.draw_rect(r, Color(0.04, 0.03, 0.09, 0.5))
		return
	var col := Color(str(SPELLS[id][2]))
	if host.hover == bid:                     # it pops: nudged out to the left, with a glow (10 Dec)
		r = Rect2(r.position + Vector2(-3, 0), r.size + Vector2(3, 0))
		cv.draw_rect(r.grow(2), Color(col, 0.3 + 0.12 * sin(clock * 6.0)))
	cv.draw_rect(r, col if can else host.EDGE)
	cv.draw_rect(r.grow(-1), host.PANEL_HOVER if lit else (host.PANEL if can else host.BTN_OFF))
	# Keep the charge and rental together at the right. Shift the artwork
	# just enough for longer status words to leave the symbol visible.
	var seal := str(seals.get(id, ""))
	var left := "WEB" if id == tied else "SPUN" if id == spun else ("ANY" if seal == "glass" else str(int(charges.get(id, 0))))
	var counter := "body" if host.touch and (left.length() == 1 or r.size.x >= 174) else "micro"
	var count_w: float = host.width(left, counter)
	var art := r.grow(-1)
	if host.touch:
		art.size.x -= maxf(0, ceilf(count_w) - 8)
	_spell_strip(id, art, host.hover == bid, 1.0 if can else 0.45)
	if tile_art.get("bar_" + id) != null and lit:
		cv.draw_rect(r.grow(-1), Color(1, 1, 1, 0.07))
	var finished: bool = seal != "" or dark.has("spell/" + id)
	if finished:
		# a sealed or dark spell wears its finish: the art carries its own mark at the left (prism, crown, crescent, crystal)
		FX.marked(cv, "spell", r, seal, dark.has("spell/" + id), clock, n * 3, 1.0 if can else 0.45)
	else:
		cv.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(15, r.size.y - 2)), Color(col, 0.22 if can else 0.1))
		_motif(id, Vector2(r.position.x + 9, r.get_center().y), 5.0, 0.95 if can else 0.4)
	var both: bool = seal != "" and dark.has("spell/" + id)     # (two marks at the left: the words start after them)
	var caption := "%d  %s" % [n, Words.t(SPELLS[id][0])]
	var face := "label"
	var offset := 24.0 if both else 20.0
	if host.touch:
		if finished:
			offset = maxf(offset, roundf(r.size.x * 0.118) + 3)
		var room := art.size.x - offset - (51 if art.size.x < 166 else 42)
		if host.width(caption, "strong") <= room:
			face = "strong"
		elif host.width(caption, "body") <= room:
			face = "body"
		# Fade the pattern under the label, leaving the animated symbol clear.
		var a := Vector2(r.position.x + offset - 4, r.position.y + 2)
		var b := Vector2(minf(art.end.x - 19, a.x + host.width(caption, face) + 38), r.end.y - 2)
		var shade := Color(0.035, 0.02, 0.09, 0.73)
		var fade := Color(shade, 0)
		var stop := minf(b.x - 6, a.x + host.width(caption, face) + 5)
		cv.draw_rect(Rect2(a, Vector2(stop - a.x, b.y - a.y)), shade)
		cv.draw_polygon(PackedVector2Array([Vector2(stop, a.y), Vector2(b.x, a.y), b, Vector2(stop, b.y)]), PackedColorArray([shade, fade, fade, shade]))
	host.txt(Vector2(r.position.x + offset, r.get_center().y - (6.5 if face == "label" else 10.0)), caption, face, host.INK if can else host.MUTED)
	var rl := _rent_left("spell", id)
	var cy := r.get_center().y
	if rl > 0:
		if host.touch:
			cy -= 5
			_rent_badge(Vector2(r.end.x - 20, r.end.y - 13), rl)
		else:
			_rent_badge(Vector2(r.end.x - 52, r.position.y + 2), rl)
	if host.touch:
		cv.draw_rect(Rect2(r.end.x - count_w - 7, cy - 8, count_w + 5, 16), Color(0.05, 0.03, 0.1, 0.82))
	host.txt(Vector2(r.end.x - 5 - count_w, cy - (10.0 if counter == "body" else 6.5)), left, counter, host.RED if id == tied or id == spun else (host.GOLD if can else host.MUTED))
	if seal != "" and not finished:
		var s := Vector2(r.end.x - 34, r.get_center().y)
		var sc := Color("#e889b8") if seal == "red" else (Color("#ffd75a") if seal == "gold" else Color("#c8f0ff"))
		cv.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -4), s + Vector2(4, 0), s + Vector2(0, 4), s + Vector2(-4, 0)]), sc)
		if seal == "red":            # the Rainbow Seal: three colours
			cv.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -4), s + Vector2(4, 0), s + Vector2(0, 4)]), Color("#7fd6b4"))
			cv.draw_rect(Rect2(s.x - 1, s.y - 3, 2, 6), Color("#f0cc60"))
	if dark.has("spell/" + id) and not finished:
		cv.draw_rect(Rect2(r.end.x - 46, r.get_center().y - 3, 6, 6), Color("#0d0a18"))
		cv.draw_rect(Rect2(r.end.x - 46, r.get_center().y - 3, 6, 6), Color("#8f6fd0"), false, 1.0)
	if host.hover == bid:
		tip = Words.t(SPELLS[id][1]) + (Words.t(" Rainbow Seal adds one charge per refill.") if seal == "red" else (Words.t(" Glass seal: 1 in 4 to shatter.") if seal == "glass" else (Words.t(" Gold seal: each cast pays the low bet a card in hand.") if seal == "gold" else "")))
		if id == tied:
			tip = Words.t("The Weaver has blocked this spell until the next dealer.") + " " + tip
		elif id == spun:
			tip = Words.t("Habetrot has this spell for the rest of this deal.") + " " + tip


var charm_area := Rect2()
var held_y := 0.0               # where the charm slots sit in the side panel this frame


# The hit boxes added since `from` are for things that overlap, each drawn over the one before and the hovered one
# last: the pointer finds them in that order, so reverse them (the first hit in the list wins).
func _hits_on_top(from: int) -> void:
	var mine: Array = host.hits.slice(from)
	mine.reverse()
	var k := -1
	for i in mine.size():
		if str(mine[i][0]) == str(host.hover):
			k = i
	if k > 0:
		var h = mine[k]
		mine.remove_at(k)
		mine.insert(0, h)
	host.hits.resize(from)
	host.hits.append_array(mine)


func _spell_header() -> String:
	var refill := (_hunt_table() or (dealer == "queen" and not house_broken)) and not market.active(self)
	var label := Words.t("SPELLS %d/%d   REFILL EVERY 3 DEALS") if refill else Words.t("SPELLS %d/%d   REFILL NEXT DEALER")
	var counts := [_spells_used(), max_spells]
	var line := label % counts
	if host.width(line, "micro") <= side_at.size.x - 18:
		return line
	var short := Words.t("SPELLS %d/%d  EVERY 3 DEALS") if refill else Words.t("SPELLS %d/%d  PER DEALER")
	return short % counts


func _draw_side(p: Rect2) -> void:
	host.panel(p)
	# Use one grid for equipped spells and empty Market slots. Dark spells can
	# fan over the preceding rows, without pushing Charms onto the footer.
	var slots := maxi(spells.size(), max_spells if market.active(self) else 0)
	var height := 19.0
	var span := 107.0
	if host.touch:
		height = 34.0 if slots <= 4 else 27.0
		span = 144.0
		# Reserve the second row only when the visible inventory needs it.
		if CharmBar.sockets(self) > CharmBar.columns(p.size.x - 18):
			span = 116.0
			height = minf(height, 27.0) if slots >= 4 else height
	var step := minf(height + 3, (span - height) / maxf(1, slots - 1))
	var header := maxf(165.0, 74.0 + roundf(step * maxi(0, slots - 1)) + height + 4)
	held_y = p.position.y + header + 3
	TableHud.background(host, p, header)
	var x := p.position.x + 9
	var y := p.position.y + 8
	var wide := p.size.x >= 196
	var stat_x := x + floorf(p.size.x * 0.5) - 1
	var stat_face := "body" if wide else "micro"
	host.txt(Vector2(x, y - (4 if wide else 0)), (Words.t("GOLD") + " x1" + _gold_suffix(gold_power) if gold_power > 0 else Words.t("FAIRY GOLD")), stat_face if gold_power == 0 else "micro", host.MUTED)
	var cash := str(roundi(gold_shown))
	var cash_span := stat_x - x - 9.0
	var cash_face := "strong" if host.width(cash, "strong") <= cash_span else "label"
	var cash_fit := minf(1.0, cash_span / maxf(1.0, host.width(cash, cash_face)))
	host.canvas.draw_set_transform(Vector2(x, y + (9 if cash_face == "strong" else 11)), 0.0, Vector2(cash_fit, 1))
	host.txt(Vector2.ZERO, cash, cash_face, host.GOLD)
	host.canvas.draw_set_transform(Vector2.ZERO)
	host.txt(Vector2(stat_x, y - (4 if wide else 0)), "DEALERS", stat_face, host.MUTED)
	host.txt(Vector2(stat_x, y + 9), str(rounds_done), "strong", host.INK)
	var negs := 0
	var stars := 0
	var gilts := 0
	for c in deck:
		if bool(c["neg"]): negs += 1
		if bool(c["star"]) or c.has("opts") or bool(c.get("die", false)): stars += 1
		if bool(c["gilt"]): gilts += 1
	var shoe_visible := phase in ["bet","deal","insure","turn","dealer","result","farewell"]
	TableHud.modifiers(self, p, [negs, stars, gilts], shoe_visible)
	var caption := _spell_header()
	var font := "body" if wide and host.width(caption, "body") <= p.size.x - 18 else "micro"
	if host.touch_armed == "" or market.is_card(self, host.touch_armed):
		host.txt(Vector2(x, p.position.y + (57 if font == "body" else 59)), caption, font, host.MUTED)
	y = p.position.y + 74
	var h0: int = host.hits.size()
	if market.active(self) and spells.size() < max_spells:
		for slot in range(spells.size(), max_spells):
			var socket := Rect2(x, roundf(y + slot * step), p.size.x - 18, height)
			host.canvas.draw_rect(socket, Color("#4c3b6b"))
			host.canvas.draw_rect(socket.grow(-1), Color("#19132b"))
			host.txt_c(socket.get_center().x, socket.get_center().y - 7, "+", "body", Color("#8571a1"))
	var top := -1
	for i in spells.size():
		if host.hover == "cast/" + str(spells[i]):
			top = i
			continue
		_spell_button(str(spells[i]), Rect2(x, roundf(y + i * step), p.size.x - 18, height), i + 1)
	if top >= 0:
		_spell_button(str(spells[top]), Rect2(x, roundf(y + top * step), p.size.x - 18, height), top + 1)
	_hits_on_top(h0)
	_draw_held(Rect2(x, held_y, p.size.x - 18, 60))
	trash_at = Rect2()
	if host.touch_armed != "" and not market.is_card(self, host.touch_armed) and not host.dragging:
		return  # Confirm replaces both footer controls while an item is selected.
	if not deck_view and phase not in ["won", "over", "book", "decks", "title"]:
		_draw_trash(TableHud.trash_rect(p))
	if phase != "shop" or show_bin_hint() or (host.dragging and not market.is_card(self, host.drag_id)):
		TableHud.footer(self, p)


# Peek's next card, in a little window of its own on the table, right of the cards (10 Dec, Zachary: it sat in the
# side panel and covered the spells' descriptions).
func _draw_peek(felt: Rect2) -> void:
	_draw_foresight(felt)
	if not peeked or pile.is_empty():
		return
	if not phase in ["bet", "deal", "insure", "turn", "dealer", "result"]:
		return                           # only at the table: it sat over the market's tiles (Z, 12 Dec)
	var w := Rect2(felt.end.x - 60, felt.end.y - PATRON_H - 82, 48, 66)
	if not UiFrames.nine(host.canvas, "small_frame", w):
		host.panel(w)
	host.canvas.draw_rect(Rect2(w.position + Vector2(3, 2), Vector2(w.size.x - 6, 10)), Color("#8fd0ff", 0.22))
	host.txt_c(w.get_center().x, w.position.y + 2, "NEXT", "micro", host.TEAL)
	_draw_card(pile[pile.size() - 1], Vector2(w.position.x + 9, w.position.y + 17))


# Glimpse with Firefly: her next card is one of these two, until she draws.
func _draw_foresight(felt: Rect2) -> void:
	if foresight.is_empty() or not phase in ["turn", "dealer"]:
		return
	if house.is_empty() or int(house[house.size() - 1]["id"]) != foresight_id:
		return                           # she has drawn it (or the deck moved on)
	var w := Rect2(felt.position.x + 12, felt.position.y + 66, 84, 66)
	if not UiFrames.nine(host.canvas, "small_frame", w):
		host.panel(w)
	host.canvas.draw_rect(Rect2(w.position + Vector2(3, 2), Vector2(w.size.x - 6, 10)), Color("#c0ffb8", 0.22))
	host.txt_c(w.get_center().x, w.position.y + 2, "HER NEXT?", "micro", host.TEAL)
	for i in 2:
		_draw_card(foresight[i], Vector2(w.position.x + 9 + i * 36, w.position.y + 17))


# The trash (10 Dec; Zachary: "like balatro you should be able to remove paterons or spells whenever so we need a
# trash can and the ability to drag patreons and spells to the trash"): a little bin at the foot of the side panel.
# Drag a patron or a spell onto it to throw it away (no gold back: selling, for gold, is the market's).
var trash_at := Rect2()
var bin_hint_until := -1.0


func show_bin_hint() -> bool:
	return clock < bin_hint_until and trash_at.has_area() and host.touch_armed == "" and not deck_view


func _draw_trash(r: Rect2) -> void:
	trash_at = r
	host.hits.append(["trash_help", r, true])
	var over := TableHud.over_bin(r, host.pointer())
	var active: bool = host.dragging and not market.is_card(self, host.drag_id)
	TableHud.bin_icon(host, r, active or over or show_bin_hint(), active and over)
	if over and not host.dragging:
		tip = TableHud.word("Drag a Patron, spell or Charm here to discard it.")


# The colour a thing goes by on its tile: a spell's own, gold for a patron (red for a bargain), and so on.
func _kind_colour(o: String) -> Color:
	if o.begins_with("spell/"):
		return Color(str(SPELLS[o.substr(6)][2]))
	if o.begins_with("patron/"):
		return Color("#e0607a") if bool(PATRONS[o.substr(7)][3]) else Color("#f0cc60")
	if o.begins_with("pack/"):
		return Color(str({"charm": "#7fd6b4", "patron": "#f0cc60", "spell": "#b995e8"}[o.substr(5).trim_prefix("mega_")]))
	if o.begins_with("charm/") or o.begins_with("wager/"):
		return Color("#7fd6b4")
	return Color("#f0cc60")


# A specialist offer should show how often its effect could come up in the current deck.
# Keep the Grimoire's description independent of the deck used on a particular run.
func _offer_hint(o: String) -> String:
	var noun := ""
	var count := 0
	match o:
		"patron/magpie", "patron/banshee":
			noun = "shadow"
			for c in deck:
				if bool(c["neg"]):
					count += 1
		"patron/gancanagh", "patron/salamander":
			var rank := 12 if o == "patron/gancanagh" else 7
			noun = "Queen" if rank == 12 else "seven"
			for c in deck:
				if not bool(c["star"]) and int(c["rank"]) == rank:
					count += 1
		_:
			return ""
	if Words.locale == "zh":
		return "%d 张%s" % [count, Words.t(noun)]
	if Words.locale == "ko":
		return "%s %d장" % [Words.t(noun), count]
	return "%d %s%s" % [count, Words.t(noun), "" if count == 1 else "s"]


func _sample(rank: int, suit: int, neg: bool = false, gilt: bool = false) -> Dictionary:
	return {"id": -1, "rank": rank, "suit": suit, "neg": neg, "star": false, "gilt": gilt, "die": false}


# The picture on a tile, in the window a: the spell's motif, the patron's portrait, the charm at work on a card,
# the pack's cards in their band, the wager's chip, the purse's coins.
func _tile_art(o: String, a: Rect2, hint_text: String = "") -> void:
	var cv: CanvasItem = host.canvas
	var col := _kind_colour(o)
	var c := a.get_center()
	cv.draw_rect(a, Color("#0d0a18"))
	cv.draw_rect(a.grow(-1), Color("#17122a"))
	cv.draw_colored_polygon(PackedVector2Array([Vector2(a.position.x + 2, c.y), Vector2(c.x, a.position.y + 1), Vector2(a.end.x - 2, c.y), Vector2(c.x, a.end.y - 1)]), Color(col, 0.1))
	cv.draw_colored_polygon(PackedVector2Array([Vector2(c.x - a.size.x * 0.28, c.y), Vector2(c.x, a.position.y + 6), Vector2(c.x + a.size.x * 0.28, c.y), Vector2(c.x, a.end.y - 6)]), Color(col, 0.1))
	# a finished picture (118 x 58, art/arcade/tiles/) takes the code-drawn one's place; a smaller window shows its middle
	var key := o.replace("/", "_").replace("pack_mega_", "pack_")
	if not tile_art.has(key):
		tile_art[key] = _texture("res://art/arcade/tiles/%s.png" % key)
	# packs, the purse and side bets move (Z's After Dark pack, 12 Dec): 24 frames of 118 x 58, 12 a second
	var mkey := "motion_" + key
	if not tile_art.has(mkey):
		var folder := "wager_motion" if key.begins_with("wager_") else "shop_motion"
		var mp := "res://art/arcade/%s/%s.png" % [folder, key]
		tile_art[mkey] = _texture(mp) if (key.begins_with("wager_") or key.begins_with("pack_") or key == "gold") else null
	if tile_art[key] != null and not o.begins_with("patron/"):
		var tw: float = minf(118.0, a.size.x - 2)
		var th: float = minf(58.0, a.size.y - 2)
		var src_y := floorf((58.0 - th) / 2.0)
		var tex: Texture2D = tile_art[key]
		if tile_art[mkey] != null:
			tex = tile_art[mkey]
			src_y += (int(clock * 12.0) % 24) * 58
		cv.draw_texture_rect_region(tex, Rect2(roundf(c.x - tw / 2.0), roundf(c.y - th / 2.0), tw, th), Rect2(floorf((118.0 - tw) / 2.0), src_y, tw, th))
		return
	if o.begins_with("spell/"):
		_motif(o.substr(6), c, minf(a.size.y * 0.36, 20.0), 0.95)
	elif o.begins_with("patron/"):
		var id := o.substr(7)
		if not art_big.has(id):
			art_big[id] = _texture("res://art/arcade/patrons/%s_big.png" % id)
		if not art.has(id):
			art[id] = _texture("res://art/arcade/patrons/%s.png" % id)
		if hint_text != "" and art[id] != null and a.size.x < 90 and a.size.y >= 46:
			_patron_picture(id, Rect2(roundf(c.x - 15), a.position.y + 2, 30, 26))
			var face := "body" if host.touch and host.width(hint_text, "body") <= a.size.x - 4 else "micro"
			host.txt_c(c.x, a.end.y - 17, hint_text, face, host.TEAL)
		elif hint_text != "" and art[id] != null and a.size.x >= 90 and a.size.y >= 28:
			_patron_picture(id, Rect2(a.position.x + 3, roundf(c.y - 13), 30, 26))
			var space := a.size.x - 37
			var face := "body" if host.touch and host.width(hint_text, "body") <= space else "micro"
			var mid_x := c.x + 16
			host.txt_c(mid_x, c.y - 13, "IN DECK", "micro", host.MUTED)
			host.txt_c(mid_x, c.y - 3, hint_text, face, host.TEAL)
		elif art_big[id] != null and a.size.x >= 62 and a.size.y >= 24:
			# the big picture; where the window is short it shows the middle of it
			var h: float = minf(52.0, floorf(a.size.y - 2))
			_patron_picture(id, Rect2(roundf(c.x - 30), roundf(c.y - h / 2.0), 60, h))
		elif art[id] != null:
			_patron_picture(id, Rect2(roundf(c.x - 15), roundf(c.y - 13), 30, 26))
		else:
			_suit(PATRONS.keys().find(id) % 4, c, 10.0, Color(col, 0.85))
	elif o.begins_with("charm/"):
		_charm_art(o.substr(6), a)
	elif o.begins_with("pack/"):
		var id := o.substr(5)
		var count := 5 if id.begins_with("mega_") else 3
		var gap := 12.0
		var x0 := roundf(c.x - ((count - 1) * gap + 30) / 2.0)
		var top := roundf(c.y - 21)
		for i in count:
			_draw_card({}, Vector2(x0 + i * gap, top + (2 if i % 2 == 1 else 0)), true, "deck_" + deck_id)
		var band := Rect2(x0 - 3, roundf(c.y - 5), (count - 1) * gap + 36, 11)
		cv.draw_rect(band, Color("#150f24"))
		cv.draw_rect(band.grow(-1), col)
		host.txt_c(c.x, band.position.y + 1, str({"charm": "CHARMS", "patron": "PATRONS", "spell": "SPELLS"}[id.trim_prefix("mega_")]), "micro", Color("#150f24"))
	elif o.begins_with("wager/"):
		var k := minf(19.0, a.size.y * 0.42)
		for ring in [[k, Color("#150f24")], [k - 1, col], [k - 4, Color("#17122a")], [k - 5, Color(col, 0.35)]]:
			var q: float = float(ring[0])
			var e := q * 0.42
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-e, -q), c + Vector2(e, -q), c + Vector2(q, -e), c + Vector2(q, e),
				c + Vector2(e, q), c + Vector2(-e, q), c + Vector2(-q, e), c + Vector2(-q, -e)]), ring[1])
		host.txt_c(c.x, c.y - 6, "%d%%" % _wager_pct(o.substr(6)), "label", host.IVORY)
	else:
		# a purse of fairy gold: three stacks of coins
		for i in 3:
			var coins: int = [3, 5, 4][i]
			for j in coins:
				var at := Vector2(c.x - 22 + i * 15, c.y + 12 - j * 4)
				cv.draw_rect(Rect2(at.x, at.y, 14, 4), Color("#9a7424"))
				cv.draw_rect(Rect2(at.x, at.y, 14, 3), Color("#f0cc60"))
				cv.draw_rect(Rect2(at.x + 1, at.y, 5, 1), Color("#fff3c0"))


# A charm's picture: a card with the charm on it (or the seal itself).
func _charm_art(id: String, a: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var c := a.get_center()
	if id.begins_with("seal_"):
		var k := minf(16.0, a.size.y * 0.38)
		if id == "seal_shadow":
			cv.draw_rect(Rect2(c.x - k * 0.7, c.y - k * 0.7, k * 1.4, k * 1.4), Color("#8f6fd0"))
			cv.draw_rect(Rect2(c.x - k * 0.7 + 2, c.y - k * 0.7 + 2, k * 1.4 - 4, k * 1.4 - 4), Color("#0d0a18"))
			cv.draw_rect(Rect2(c.x - k * 0.7 + 4, c.y - k * 0.7 + 4, 3, 3), Color("#4a3d6b"))
			return
		if id == "seal_gold":
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k - 2), c + Vector2(k + 2, 0), c + Vector2(0, k + 2), c + Vector2(-k - 2, 0)]), Color("#150f24"))
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0)]), Color("#ffd75a"))
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k)]), Color("#c8902a"))
			for j in 3:                  # a little stack of coins pressed into it
				cv.draw_rect(Rect2(c.x - 4, c.y + 2 - j * 3, 8, 2), Color("#fff2c4") if j == 2 else Color("#f0cc60"))
			return
		pass
	if id == "drops":                    # three drops in rainbow colours
		var kk := minf(10.0, a.size.y * 0.25)
		var dc := ["#e0607a", "#f0cc60", "#7fd6b4"]
		for j in 3:
			var q := c + Vector2((j - 1) * kk * 1.3, (j % 2) * kk * 0.6 - kk * 0.2)
			cv.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -kk), q + Vector2(kk * 0.6, kk * 0.1), q + Vector2(0, kk * 0.7), q + Vector2(-kk * 0.6, kk * 0.1)]), Color(dc[j]))
			cv.draw_rect(Rect2(q + Vector2(-kk * 0.25, -kk * 0.2), Vector2(2, 2)), Color("#ffffff"))
		return
	if id.begins_with("seal_"):
		var k := minf(16.0, a.size.y * 0.38)
		if id == "seal_moon":            # a pale stone with a crescent in it
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k - 2), c + Vector2(k + 2, 0), c + Vector2(0, k + 2), c + Vector2(-k - 2, 0)]), Color("#150f24"))
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0)]), Color("#d8e4f8"))
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-2, -k * 0.55), c + Vector2(k * 0.4, -k * 0.2), c + Vector2(k * 0.4, k * 0.2), c + Vector2(-2, k * 0.55), c + Vector2(k * 0.1, 0)]), Color("#6a7fb0"))
			return
		var glass: bool = id == "seal_glass"
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k - 2), c + Vector2(k + 2, 0), c + Vector2(0, k + 2), c + Vector2(-k - 2, 0)]), Color("#150f24"))
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0)]), Color("#c8f0ff") if glass else Color("#e889b8"))
		if glass:
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k)]), Color("#8fc4dc"))
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.5, -2), c + Vector2(-2, -k * 0.5), c + Vector2(0, -k * 0.5 + 2), c + Vector2(-k * 0.5 + 2, 0)]), Color("#ffffff"))
		else:                            # the Rainbow Seal: three colours
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k)]), Color("#7fd6b4"))
			cv.draw_rect(Rect2(c.x - 2, c.y - k + 4, 4, k * 2 - 8), Color("#f0cc60"))
		return
	if not samples.has(id):
		var made: Array = []
		match id:
			"shadow": made = [_sample(7, 3, true)]
			"even":
				made = [_sample(2, 0)]
				made[0]["opts"] = [2, 4, 6]
			"odd":
				made = [_sample(3, 2)]
				made[0]["opts"] = [3, 5, 7]
			"gilt": made = [_sample(13, 1, false, true)]
			"mirror": made = [_sample(12, 0), _sample(12, 0)]
			"banish": made = [_sample(4, 2)]
			"ace": made = [_sample(1, 1)]
			"royal": made = [_sample(12, 2)]
			"clover":
				made = [_sample(8, 0)]
				made[0]["clover"] = true
			"silver":
				made = [_sample(9, 3)]
				made[0]["silver"] = true
			"bloom":
				made = [_sample(6, 0)]
				made[0]["bloom"] = 3
			"crystal":
				made = [_sample(10, 3)]
				made[0]["crystal"] = true
			"ember":
				made = [_sample(7, 1)]
				made[0]["ember"] = 3
			"die":
				made = [_sample(1, 3)]
				made[0]["die"] = true
				made[0]["d1"] = 3
				made[0]["d2"] = 5
			_: made = [_sample(5, id.substr(3).to_int())]
		samples[id] = made
	var cards: Array = samples[id]
	var small: float = 1.0 if a.size.y >= 46.0 else (a.size.y - 4.0) / 42.0      # (a short window: the card drawn smaller)
	var w := 30.0 * small + (cards.size() - 1) * 14.0 * small
	var at := Vector2(roundf(c.x - w / 2.0), roundf(c.y - 21.0 * small))
	cv.draw_set_transform(at, 0.0, Vector2(small, small))
	for i in cards.size():
		_draw_card(cards[i], Vector2(i * 14.0, 0))
	if id == "banish":                   # struck out
		cv.draw_colored_polygon(PackedVector2Array([Vector2(2, 4), Vector2(5, 4), Vector2(28, 36), Vector2(28, 39), Vector2(25, 39), Vector2(2, 7)]), Color("#e0607a"))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(28, 4), Vector2(28, 7), Vector2(5, 39), Vector2(2, 39), Vector2(2, 36), Vector2(25, 4)]), Color("#e0607a"))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _dim(felt: Rect2, title: String, sub: String) -> void:
	host.canvas.draw_rect(felt, Color(0.04, 0.03, 0.09, 0.78))
	host.canvas.draw_rect(Rect2(felt.position, Vector2(felt.size.x, 44)), Color(0.04, 0.03, 0.09))      # (over the dealer's name and trick)
	var large: bool = host.touch and host.width(title, "headline") < felt.size.x - 100
	var readable: bool = host.touch and host.width(sub, "body") < felt.size.x - 50
	host.txt_c(felt.get_center().x, felt.position.y + (3 if large else 12), title, "headline" if large else "strong", host.GOLD)
	host.txt_c(felt.get_center().x, felt.position.y + (25 if readable else 31), sub, "body" if readable else "micro", host.SCREEN_TEXT)


# The Grimoire (Zachary, 10 Dec: a collection book): every patron, spell, charm, wager and dealer you've come across,
# the rest as shadows. Opened from the deck screen. What you've seen is kept in best["cards_seen"].
const BOOK_TABS := [["PATRONS", "patron"], ["SPELLS", "spell"], ["CHARMS", "charm"], ["WAGERS", "wager"], ["DEALERS", "dealer"], ["STATS", "stats"]]


# Lifetime stats (the full version, 12 Dec), kept in the save as best["cards_stats"], shown on the Grimoire's last page.
func _stats() -> Dictionary:
	if not (host.best.get("cards_stats") is Dictionary):
		host.best["cards_stats"] = {}
	return host.best["cards_stats"]


func _stat_add(key: String, n: int = 1) -> void:
	var st := _stats()
	st[key] = int(st.get(key, 0)) + n


func _stat_max(key: String, v: int) -> void:
	var st := _stats()
	if key in ["gold", "payout"]:
		var prev := int(st.get(key, 0))
		var power := int(st.get(key + "_power", 0))
		if power == gold_power:
			if v > prev:
				st[key] = v
			return
		# Compare significant digits across denominations without overflowing.
		var left := str(v)
		var right := str(prev)
		var diff := left.length() + gold_power - right.length() - power
		var digits := maxi(left.length(), right.length())
		if v > 0 and (prev == 0 or diff > 0 or (diff == 0 and left.rpad(digits, "0") > right.rpad(digits, "0"))):
			st[key] = v
			st[key + "_power"] = gold_power
		return
	if v > int(st.get(key, 0)):
		st[key] = v


func _draw_stats(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var st := _stats()
	var hands := int(st.get("hands", 0))
	var wins := int(st.get("wins", 0))
	var record := int(host.best.get("cards", 0))
	var rows: Array = [
		["RUNS STARTED", str(st.get("runs", 0))],
		["NAMES WON BACK", str(st.get("queens", 0))],
		["DEALERS BEATEN", str(st.get("dealers", 0))],
		["BEST RUN", Words.t("%d DEALER" if record == 1 else "%d DEALERS") % record],
		["HANDS PLAYED", str(hands)],
		["HANDS WON", ("%d  (%d%%)" % [wins, roundi(100.0 * wins / hands)]) if hands > 0 else "0"],
		["BEST PAYOUT", str(st.get("payout", 0)) + _gold_suffix(int(st.get("payout_power", 0)))],
		["MOST GOLD HELD", str(st.get("gold", 0)) + _gold_suffix(int(st.get("gold_power", 0)))],
		["DEEPEST FREE PLAY", str(st.get("free_play", 0))],
		["MINUS TWENTY-ONES", str(host.best.get("minus21", 0))],
	]
	var step := 17 if host.touch else 14
	var face := "body" if host.touch else "micro"
	var l := Rect2(felt.position.x + 14, felt.position.y + (86 if host.touch else 74), 226, 178 if host.touch else 146)
	var r := Rect2(l.end.x + 8, l.position.y, felt.end.x - 14 - l.end.x - 8, l.size.y)
	for b in [l, r]:
		cv.draw_colored_polygon(host.cut_rect(b, 3), Color(0.06, 0.05, 0.12, 0.92))
	for i in rows.size():
		var y := l.position.y + (3 if host.touch else 6) + step * i
		host.txt(Vector2(l.position.x + 8, y), str(rows[i][0]), face, Color("#b995e8"))
		host.txt(Vector2(l.end.x - 8 - host.width(str(rows[i][1]), face), y), str(rows[i][1]), face, host.IVORY)
	host.txt(Vector2(r.position.x + 8, r.position.y + 6), "DECK", face, host.GOLD)
	host.txt(Vector2(r.end.x - 8 - host.width("BEST OATH", face), r.position.y + 6), "BEST OATH", face, host.GOLD)
	var ids: Array = DECKS.keys()
	for i in ids.size():
		var id := str(ids[i])
		var y := r.position.y + 22 + step * i
		var open := _deck_open(id)
		var deck_word := Words.t(DECKS[id][0]).to_upper() if open else "? ? ?"
		var won := _oath_won(id)
		var v := "-" if won < 0 else (Words.t("WON") if won == 0 else "%d  %s" % [won, Words.t(OATHS[mini(won, OATHS.size() - 1)][0]).to_upper()])
		var row_face := face if host.width(deck_word + v, face) <= r.size.x - 22 else "micro"
		host.txt(Vector2(r.position.x + 8, y), deck_word, row_face, host.IVORY if open else host.MUTED)
		host.txt(Vector2(r.end.x - 8 - host.width(v, row_face), y), v, row_face, host.TEAL if won >= 0 else host.MUTED)
	var cy := r.end.y - (19 if host.touch else 13)
	var count := str(st.get("crowns", 0))
	host.txt(Vector2(r.position.x + 8, cy), "CROWNS EARNED", face, host.GOLD)
	host.txt(Vector2(r.end.x - 8 - host.width(count, face), cy), count, face, host.GOLD)


func _saw(o: String) -> void:
	if preview_boot:
		return
	var kind := o.get_slice("/",0)
	var id := o.get_slice("/",1)
	if not _seen(o) and kind in ["patron","spell","charm","wager","dealer"] and id in _book_ids(kind):
		waymarks.found(Words.t(DEALERS[id][0]) if kind == "dealer" else _describe(o)[1])
	if not host.best.has("cards_seen") or not (host.best["cards_seen"] is Dictionary):
		host.best["cards_seen"] = {}
	host.best["cards_seen"][o] = 1


func _seen(o: String) -> bool:
	return host.best.get("cards_seen", {}) is Dictionary and (host.best.get("cards_seen", {}) as Dictionary).has(o)


func _book_ids(kind: String) -> Array:
	match kind:
		"patron": return PATRONS.keys()
		"spell": return SPELLS.keys()
		"charm": return CHARMS.keys()
		"wager": return WAGERS.keys()
		"stats": return []
	return DEALERS.keys()


func _book_total() -> int:
	var n := 0
	for t in BOOK_TABS:
		n += _book_ids(str(t[1])).size()
	return n


func _book_found() -> int:
	var n := 0
	for t in BOOK_TABS:
		for id in _book_ids(str(t[1])):
			if _seen("%s/%s" % [t[1], id]):
				n += 1
	return n


# Where the nth power tile goes: five to a row, so they never reach the dealer's picture (Zachary, 11 Dec).
func _tile_step(n: int) -> Vector2:
	return Vector2((n % 5) * 28, (n / 5) * 28)


# One of the dealer's powers as a framed symbol of the rule: gold for her own trick, rose
# for a borrowed one. Hover it for the whole rule.
func _trick_tile(r: Rect2, id: String, title: String, body: String, edge: Color) -> void:
	var cv: CanvasItem = host.canvas
	var hot := r.has_point(host.pointer())
	if hot:
		r.position.y -= 1.0
	cv.draw_colored_polygon(host.cut_rect(r.grow(1), 3), Color(0.03, 0.02, 0.07, 0.9))
	cv.draw_colored_polygon(host.cut_rect(r, 3), edge.darkened(0.55))
	var inner := r.grow(-2)
	waymarks.trick(cv,inner,"unlit" if id == "lamplighter" and rivals.lights(dealer) == 0 else id)
	var rim: PackedVector2Array = host.cut_rect(r, 3)
	rim.append(rim[0])
	cv.draw_polyline(rim, edge.lightened(0.25) if hot else edge, 1.0)
	if id == "winter_king" and _trick("winter_king") and phase in ["bet", "deal", "turn"]:
		# Frost: the actions left, on a badge
		var n := str(actions)
		var bw: float = host.width(n, "micro") + 5.0
		var br := Rect2(r.end.x - bw + 2, r.end.y - 8, bw, 10)
		cv.draw_colored_polygon(host.cut_rect(br, 2), Color("#1d3550"))
		host.txt(br.position + Vector2(3, 0), n, "micro", Color("#bfe6ff"))
	if hot:
		tip = "%s: %s" % [Words.t(title), Words.t(body)]


# A page has its own focus. Looking through the book cannot retrigger a
# Patron in the player's line-up, nor does a persistent touch loop a pose.
var album_focus := ""
var album_at := -2.0

func _album_card(id: String, r: Rect2, selected: bool) -> void:
	var cv: CanvasItem = host.canvas
	if selected and album_focus != id:
		album_focus = id
		album_at = clock
	var bargain := bool(PATRONS[id][3])
	var trim: Color = host.GOLD if selected else (Color("#ff8496") if bargain else Color("#ac8adc"))
	var rim := Color("#ff86a0") if bargain else Color.WHITE
	cv.draw_colored_polygon(host.cut_rect(Rect2(r.position + Vector2(0, 1), r.size), 4), Color("#0c0917"))
	if selected:
		cv.draw_colored_polygon(host.cut_rect(r.grow(1), 5), host.GOLD)
	if not UiFrames.nine(cv, "tile_frame_lit" if selected or bargain else "tile_frame", r, rim):
		cv.draw_colored_polygon(host.cut_rect(r, 4), trim)
		cv.draw_colored_polygon(host.cut_rect(r.grow(-1), 3), host.PANEL)
	var k := minf((r.size.x - 8) / 5.0, (r.size.y - 10) / 7.0)
	var size := (Vector2(5, 7) * k).round()
	var pic := Rect2((r.get_center() - Vector2(0, 1) - size * 0.5).round(), size)
	var pose := clampf((clock - album_at) / PatronMotion.SPAN, 0.0, 1.0) if selected else 0.0
	_draw_print(id, pic, trim, pose, PatronMotion.SEAT)


func _draw_book(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	_dim(felt, "THE GRIMOIRE", Words.t("%d OF %d FOUND") % [_book_found(), _book_total()])
	# the pages, as tabs
	var tw := 66.0
	var tx := felt.get_center().x - (tw * BOOK_TABS.size() + 4.0 * (BOOK_TABS.size() - 1)) / 2.0
	for i in BOOK_TABS.size():
		var kind := str(BOOK_TABS[i][1])
		var found := 0
		for id in _book_ids(kind):
			if _seen("%s/%s" % [kind, id]):
				found += 1
		var cap := Words.t(str(BOOK_TABS[i][0]).capitalize()) + ("" if kind == "stats" else " %d" % found)
		TableButtons.draw(host, clock, "book_tab/%d" % i, Rect2(tx + i * (tw + 4), felt.position.y + 48, tw, 18), cap, i == book_tab)
	var kind := str(BOOK_TABS[book_tab][1])
	if kind == "stats":
		_draw_stats(felt)
		TableButtons.draw(host, clock, "book_close", Rect2(felt.get_center().x - 50, felt.position.y + 227, 100, 20), "Back", true)
		return
	var ids := _book_ids(kind)
	var hover_o := ""
	if kind == "dealer":
		# dealers are a list: their names, and their tricks
		var cw := (felt.size.x - 44) / 3.0
		for i in ids.size():
			var id := str(ids[i])
			var o := "dealer/" + id
			# Eight rows leave room for two lines of rules below the last name.
			var r := Rect2(felt.position.x + 14 + (i % 3) * (cw + 8), felt.position.y + 72 + (i / 3) * 15, cw, 14)
			var known := _seen(o)
			cv.draw_colored_polygon(host.cut_rect(r, 3), Color(0.12, 0.09, 0.2, 0.95) if known else Color(0.06, 0.05, 0.1, 0.9))
			host.txt(r.position + Vector2(6, 1), Words.t(DEALERS[id][0]) if known else "? ? ?", "label", host.GOLD if known else host.MUTED)
			host.hits.append(["book/" + o, r, false])
			if r.has_point(host.pointer()):
				hover_o = o
	else:
		var cell := Vector2(36, 32)
		var per := int((felt.size.x - 28) / (cell.x + 4))
		var gx := felt.get_center().x - (per * (cell.x + 4) - 4) / 2.0
		# three rows a leaf (the full version has more patrons than fit): arrows turn the leaves
		var leaf := per * 3
		var leaves := maxi(1, ceili(ids.size() / float(leaf)))
		book_page = clampi(book_page, 0, leaves - 1)
		if leaves > 1:
			TableButtons.draw(host, clock, "book_leaf/-1", Rect2(felt.position.x + 14, felt.position.y + 227, 40, 20), "<", false, book_page > 0)
			TableButtons.draw(host, clock, "book_leaf/1", Rect2(felt.end.x - 54, felt.position.y + 227, 40, 20), ">", false, book_page < leaves - 1)
			host.txt_c(felt.end.x - 84, felt.position.y + 232, "%d/%d" % [book_page + 1, leaves], "micro", host.MUTED)
		ids = ids.slice(book_page * leaf, (book_page + 1) * leaf)
		for i in ids.size():
			var o := "%s/%s" % [kind, ids[i]]
			var r := Rect2(gx + (i % per) * (cell.x + 4), felt.position.y + 74 + (i / per) * (cell.y + 4), cell.x, cell.y)
			if _seen(o):
				_tile_art(o, r)
			else:
				cv.draw_rect(r, Color("#0d0a18"))
				cv.draw_rect(r.grow(-1), Color("#120e1f"))
				host.txt_c(r.get_center().x, r.get_center().y - 4, "?" if _unlocked(o) else "LOCKED", "strong" if _unlocked(o) else "micro", Color(0.3, 0.26, 0.4))
			if r.has_point(host.pointer()):
				hover_o = o
				cv.draw_polyline(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), Color("#f0cc60"), 1.0)
	# what's under the mouse, on a plate at the foot of the page (taller for a long one)
	var d: Array = []
	if hover_o != "" and _seen(hover_o):
		if kind == "dealer":
			var id := hover_o.substr(7)
			d = ["", Words.t(DEALERS[id][0]), Words.t(DEALERS[id][1]) if Words.t(DEALERS[id][1]) != "" else "Your first dealer. Kind to newcomers."]
		else:
			d = _describe(hover_o)
	var pw: float = felt.size.x - 28
	var ph: float = 28.0 if d.is_empty() else 16.0 + 12.0 * host.lines(pw - 16, str(d[2]), "label")
	var plate := Rect2(felt.position.x + 14, felt.position.y + (233 if kind == "dealer" else 223) - ph, pw, ph)
	cv.draw_colored_polygon(host.cut_rect(plate, 3), Color(0.04, 0.03, 0.09, 0.94))
	if hover_o == "":
		host.txt_c(plate.get_center().x, plate.position.y + 10, "POINT AT A PAGE", "micro", host.MUTED)
	elif d.is_empty() and not _unlocked(hover_o):
		host.txt(plate.position + Vector2(8, 3), "LOCKED", "micro", host.MUTED)
		host.wrap(plate.position + Vector2(8, 13), pw - 16, Words.t("To unlock: ") + str(UNLOCKS[hover_o]), "label", host.SCREEN_TEXT, 12.0)
	elif d.is_empty():
		host.txt_c(plate.get_center().x, plate.position.y + 10, "NOT YET FOUND", "micro", host.MUTED)
	else:
		host.txt(plate.position + Vector2(8, 3), str(d[1]).to_upper(), "micro", host.GOLD)
		host.wrap(plate.position + Vector2(8, 13), pw - 16, str(d[2]), "label", host.SCREEN_TEXT, 12.0)
	TableButtons.draw(host, clock, "book_close", Rect2(felt.get_center().x - 50, felt.position.y + (237 if kind == "dealer" else 227), 100, 20), "Back", true)


# A bargain, the Reflecting Pool or anything from a mega pack: it gets a little extra shine as it turns over.
func _rare(o: String) -> bool:
	if o.begins_with("patron/"):
		return bool(PATRONS[o.substr(7)][3]) or o == "patron/pool"
	return o.begins_with("charm/seal")


# Sealing and replacing target existing spells, including dark spells above the slot cap.
func _draw_spell_choices(felt: Rect2, title: String, sub: String, prefix: String, btn: String) -> void:
	_dim(felt, title, sub)
	var list := _spell_list()
	var n := maxi(1, list.size())
	var w := minf(125, floorf((felt.size.x - 20.0 - 4.0 * (n - 1)) / n))
	var x0 := felt.get_center().x - (w * n + 4 * (n - 1)) / 2.0
	for i in list.size():
		var o: String = list[i]
		var d := _describe(o)
		var r := Rect2(x0 + i * (w + 4), felt.position.y + 66, w, 148)
		var id := "%s/%d" % [prefix, i]
		var hot: bool = host.hover == id or r.has_point(host.pointer())
		UiFrames.nine(host.canvas, "tile_frame_lit" if hot else "tile_frame", r)
		var art_rect := Rect2(r.position + Vector2(5, 11), Vector2(w - 10, 60))
		market.art_window(self, o, art_rect, _kind_colour(o), 0.0)
		host.txt_c(r.get_center().x, r.position.y + 79, d[1], "body" if host.width(d[1], "body") < w else "micro", host.INK)
		if hot:
			tip = "%s: %s" % [d[1],d[2]]
		var height := 36 if host.touch else 20
		TableButtons.draw(host, clock, id, Rect2(r.position.x + 5, r.end.y - 8 - height, w - 10, height), btn, hot)
	TableButtons.draw(host, clock, "skip", Rect2(felt.position.x + 80, felt.position.y + 256, 100, 36 if host.touch else 20), "Keep mine" if prefix == "swap" else "Skip")


# The pack itself before it bursts: it shakes harder and glows brighter, then a white burst.
var pack_tex := {}


func _pack_part(id: String) -> Texture2D:
	if not pack_tex.has(id):
		pack_tex[id] = _texture("res://art/arcade/flourish/%s.png" % id)
	return pack_tex[id]


# The pack before it opens (Z's After Dark pack, 12 Dec): it rises into the light, the wax seal splits in two and
# flies apart, the flap lifts, and the pack falls away as the cards come out.
func _draw_pack_burst(mid: Vector2, t: float) -> void:
	var cv: CanvasItem = host.canvas
	var tint := Color(str({"charm": "#7fd6b4", "patron": "#f0cc60", "spell": "#b995e8"}[pack_kind.trim_prefix("mega_")]))
	var pack := _pack_part("pack")
	if pack == null:
		return
	var rise := 1.0 - clampf(t / 0.51, 0.0, 1.0)
	rise = rise * rise
	var split := clampf((t - PACK_BURST) / 0.8, 0.0, 1.0)
	var life := 1.0 - clampf((t - PACK_BURST - 0.35) / 0.45, 0.0, 1.0)
	var c := mid + Vector2(0, 104.0 * rise + roundf(3.0 * sin(t * 3.0)) + 70.0 * (1.0 - life))
	# the light behind it, swelling as the seal goes
	var glow := 0.25 + 0.5 * sin(split * PI)
	cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -100), c + Vector2(110, 0), c + Vector2(0, 100), c + Vector2(-110, 0)]), Color(tint, 0.18 * glow * life))
	var k := 1.0 + 0.055 * sin(PI * split)
	var size := Vector2(112, 138) * k
	cv.draw_texture_rect(pack, Rect2((c - size / 2.0).round(), size.round()), false, Color(1, 1, 1, life))
	var flap := _pack_part("flap")
	var h := 1.0 - 2.0 * clampf(split / 0.79, 0.0, 1.0)
	if flap != null and h > 0.01:
		cv.draw_texture_rect(flap, Rect2(roundf(c.x - 56), roundf(c.y - 69 + 59.0 * (1.0 - h) * 0.0), 112, roundf(138 * h)), false, Color(1, 1, 1, life))
	if split <= 0.0:
		var seal := _pack_part("seal")
		if seal != null:
			cv.draw_texture(seal, (c - Vector2(20, 19)).round())
	else:
		for side in [-1, 1]:
			var wax := _pack_part("wax0" if side == -1 else "wax1")
			if wax == null:
				continue
			var at := c + Vector2(side * 66.0 * split, 1.0 - 31.0 * sin(PI * split) + 61.0 * split * split)
			cv.draw_set_transform(at.round(), side * split * 2.0, Vector2.ONE)
			cv.draw_texture(wax, Vector2(-20, -20), Color(1, 1, 1, 1.0 - split))
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	host.txt_c(mid.x, mid.y + 110, Words.t("BREAK THE SEAL") if t < PACK_BURST else Words.t(pack_kind.trim_prefix("mega_").capitalize() + " pack").to_upper(), "label", Color(host.IVORY, life))


# The shoe on the table: how many cards are left and how many of each special kind, and the shuffle when she cuts.
func _shoe_kinds(cards: Array) -> Array:
	var counts := {"shadow": 0, "gilt": 0, "trick": 0, "lucky": 0, "silver": 0, "bloom": 0, "crystal": 0, "ember": 0, "rainbow": 0}
	for c in cards:
		if bool(c["neg"]): counts["shadow"] += 1
		if bool(c["gilt"]): counts["gilt"] += 1
		if bool(c["star"]) or bool(c.get("die", false)) or c.has("opts"): counts["trick"] += 1
		if bool(c.get("clover", false)): counts["lucky"] += 1
		if bool(c.get("silver", false)): counts["silver"] += 1
		if int(c.get("bloom", 0)) > 0: counts["bloom"] += 1
		if bool(c.get("crystal", false)): counts["crystal"] += 1
		if int(c.get("ember", 0)) > 0: counts["ember"] += 1
		if bool(c.get("rainbow", false)): counts["rainbow"] += 1
	var out: Array = []
	for k in counts:
		if int(counts[k]) > 0:
			out.append([k, int(counts[k])])
	return out


const KIND_COL := {"shadow": "#b995e8", "gilt": "#ffd75a", "trick": "#8fd0ff", "lucky": "#5fd06a", "silver": "#d8e4f8", "bloom": "#ff8ac8", "crystal": "#9fe0ff", "ember": "#ff8a3a", "rainbow": "#f1bbff"}


func _draw_shoe(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var t := clock - shuffle_at
	if t < 1.3:
		# she riffles the two halves together, then cuts: backs falling in from both sides, then the stack splits and swaps
		var c := Vector2(felt.get_center().x, felt.position.y + 150)
		var n := 10
		for k in n:
			var side := -1.0 if k % 2 == 0 else 1.0
			var land := clampf((t - 0.05 * k) / 0.25, 0.0, 1.0)
			var e := 1.0 - (1.0 - land) * (1.0 - land)
			var at := c + Vector2(side * 40.0 * (1.0 - e), -k * 0.8 - 20.0 * sin(e * PI) * (1.0 - e))
			_draw_back(Rect2(at - Vector2(15, 21), Vector2(30, 42)), Color(1, 1, 1, clampf(t * 4.0, 0.0, 1.0)), "deck_" + deck_id)
		if t > 0.8:
			var cut := clampf((t - 0.8) / 0.4, 0.0, 1.0)
			var lift := Vector2(36.0 * sin(cut * PI), -10.0 * sin(cut * PI))
			_draw_back(Rect2(c + lift - Vector2(15, 29), Vector2(30, 42)), Color("#ffe0a0"))
		return
	var s := _shoe_at()
	# Leave the count clear of the tall crests. The hit box follows the shoe.
	s.y -= roundf(15.0 * smoothstep(0.0, 0.42, clock - af_at) * _intro_alpha())
	# twelve levels, full to nearly empty, by how much of your deck is left in it
	var lvl := clampi(roundi(11.0 * (1.0 - float(pile.size()) / maxi(1, deck.size()))), 0, 11)
	cv.draw_texture_rect_region(SHOE_LEVELS, Rect2(s - Vector2(34, 22), Vector2(68, 44)), Rect2(0, lvl * 44, 68, 44))
	# Only the player's pile counts toward the cut. Retain the full special-card breakdown on hover.
	var num := Words.t("%d LEFT") % pile.size()
	var ink: Color = host.RED if pile.size() < _cut_at() else host.SCREEN_TEXT
	var r := TableHud.shoe(self, s, num, ink)
	if r.has_point(host.pointer()):
		var words: Array = []
		for kv in _shoe_kinds(pile):
			words.append("%d %s" % [kv[1], Words.t(str(kv[0]))])
		tip = Words.t("Your shoe: %d cards left%s. Played cards stay out until the next dealer shuffles, or the cut card comes up.") % [pile.size(), (" (" + ", ".join(PackedStringArray(words)) + ")") if not words.is_empty() else ""]


# Keep the upper edge below the table message and the lower edge clear of wagers.
func _draw_mountain() -> void:
	# Compact house rack. The player's stack retains the full two-row layout.
	var reserve := maxi(0, roundi(stack_shown))
	var level := FeltFX.rank_for(maxi(1, ceili(float(reserve) / 20.0)))
	var qty := mini(18, ceili(float(reserve) / float(FeltFX.VALUES[level])))
	for col in 3:
		var height := clampi(qty - [7, 0, 13][col], 0, [6, 7, 5][col])
		for j in height:
			FeltFX.draw_chip(host.canvas, felt_at.position + Vector2(_rack_x() + (col - 1) * 16, 168 - j * 3), level, j > 0)
	var shown := roundi(gold_shown)
	if shown <= 0:
		return
	var m := _mountain_at()
	var chip_area := Rect2(m - Vector2(40, 58), Vector2(84, 64))
	if phase == "bet" and _hunt_table():
		# Use one row for the short space under the Pursuit explanation.
		var piles := FeltFX.stacks(shown)
		var x := maxf(felt_at.position.x + 22, m.x - 8 * (piles.size() - 1))
		chip_area = Rect2(x - 8, m.y - 22, piles.size() * 16, 28)
		for pile: Vector4i in piles:
			for j in pile.w:
				FeltFX.draw_chip(host.canvas, Vector2(x, m.y - j * 2), pile.z, j > 0)
			x += 16
	else:
		FeltFX.draw_stack(host.canvas, m, shown)
	if chip_area.has_point(host.pointer()):
		tip = Words.t("Your chips: %d gold.") % gold


# Your whole deck, laid out by court and rank (not which are still in the shoe: count those yourself).
func _draw_deck_view(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	# Keep Menu ahead of the full-screen dismissal target.
	for i in range(host.hits.size() - 1, -1, -1):
		if host.hits[i][0] != "touch_pause":
			host.hits.remove_at(i)
	host.hits.append(["deckview_close", host.view, true])
	cv.draw_rect(felt.grow(2), Color(0.04, 0.03, 0.09, 0.94))
	host.txt_c(felt.get_center().x, felt.position.y + 6, Words.t("YOUR DECK  %d CARDS") % deck.size(), "strong", host.GOLD)
	var sorted: Array = deck.duplicate()
	sorted.sort_custom(func(a, b): return [int(a["suit"]), int(a["rank"])] < [int(b["suit"]), int(b["rank"])])
	var rows := {}
	for c in sorted:
		var key := int(c["suit"])
		if not rows.has(key):
			rows[key] = []
		rows[key].append(c)
	var area := Rect2(felt.position + Vector2(12, 30), felt.size - Vector2(24, 97))
	var height := 53
	var y := roundf(area.get_center().y - 0.5 * (height * (rows.size()-1) + 42))
	for key in rows:
		var row: Array = rows[key]
		var step := minf(33.0, (area.size.x - 30) / maxf(1.0, row.size() - 1))
		var x0 := area.get_center().x - (30 + (row.size() - 1) * step) * 0.5
		for i in row.size():
			_draw_card(row[i], Vector2(roundf(x0 + i * step), y))
		y += height
	var key_items: Array = []
	for kv in _shoe_kinds(deck):
		var key := str(kv[0])
		var label := "%s %d" % [TableHud.word(key.to_upper()), kv[1]]
		key_items.append(["clover" if key=="lucky" else key, label, Color(str(KIND_COL[key]))])
	Finishes.deck_key(host, Rect2(area.position.x, felt.end.y-64, area.size.x, 35), key_items)
	var back: String = host.click_word().to_upper() + Words.t(" ANYWHERE TO GO BACK")
	host.txt_c(felt.get_center().x, felt.end.y - 24, back,"label", host.MUTED)


# The cracks in the Gilded Queen's face: gold seams, more of them as her purse falls, and bits gone. In the
# picture's pixels from her face's middle (233, 50). Two at the first crack; all of them, and the chips, at the second.
const CRACKS := [
	[[-4, -14], [-2, -9], [-5, -5], [-3, 0], [-5, 3]],
	[[6, -2], [9, 2], [7, 6], [11, 10]],
	[[-12, -6], [-8, -3], [-10, 2], [-6, 6], [-8, 12]],
	[[0, 10], [2, 14], [-1, 18], [1, 24]],
	[[-14, 22], [-10, 26], [-12, 32], [-9, 38]],
	[[3, -16], [5, -12], [3, -8]],
]
const CHIPS := [[[10, -6], [14, -4], [12, 0], [9, -2]], [[-13, 4], [-10, 6], [-12, 9]], [[-2, 12], [2, 13], [0, 16]]]


func _draw_cracks(felt: Rect2, off: Vector2) -> void:
	var cv: CanvasItem = host.canvas
	var kx := felt.size.x / 466.0
	var at := func(p: Array) -> Vector2: return felt.position + Vector2((233.0 + float(p[0])) * kx + off.x, 50.0 + float(p[1]) + off.y)
	var n := 2 if queen_phase == 1 else CRACKS.size()
	var fresh := clampf((clock - crack_at) / 0.6, 0.0, 1.0)         # a new crack runs out from its start
	var shine := 0.6 + 0.4 * sin(clock * 3.0)
	if queen_phase >= 2:
		for ch in CHIPS:                                            # bits fallen away: dark, edged in gold
			var pts := PackedVector2Array()
			for q in ch:
				pts.append(at.call(q))
			cv.draw_colored_polygon(pts, Color("#1a1024"))
			pts.append(pts[0])
			cv.draw_polyline(pts, Color(0.94, 0.8, 0.38, 0.9), 1.0)
	for k in n:
		var line: Array = CRACKS[k]
		var new_one := (queen_phase == 1) or k >= 2
		var segs := line.size() - 1
		if new_one:
			segs = maxi(1, int(ceilf(segs * fresh)))
		for q in segs:
			var a: Vector2 = at.call(line[q])
			var b: Vector2 = at.call(line[q + 1])
			cv.draw_line(a, b, Color(1.0, 0.9, 0.55, 0.3 * shine), 3.0)               # light leaking through
			cv.draw_line(a + Vector2(1, 1), b + Vector2(1, 1), Color("#2a1408"), 1.0)  # the seam's shadow
			cv.draw_line(a, b, Color("#ffd75a"), 1.0)


# Leave space for the phone font above each boss bar.
func _bar_pad() -> int:
	return 7 if host.touch else 1


# Keep the crown objective visible without taking space from a dealer's power tiles.
func _draw_final_header(felt: Rect2, ink: Color, rv: Array) -> void:
	var y := felt.position.y - (1 if host.touch else 0)
	var who := Words.t(_name()).to_upper() if boss == "final" else (Words.t("SHADOW QUEEN") if _shadow() else Words.t("GILDED QUEEN"))
	who += Words.t("   GAME %d") % (queen_games + 1)
	var stack := Words.t("HER GOLD %d") % roundi(stack_shown * float(rv[0]))
	var mark := Words.t("CROWN   %d/%d LOSSES") % [crown_losses, CROWN_LIMIT]
	if crown_losses >= CROWN_LIMIT:
		mark = "CROWN MISSED"
	elif dealer_stack <= 0 and (boss == "final" or _shadow()):
		mark = "CROWN EARNED"
	var left := felt.position.x + 8
	var face := "micro"
	if host.touch:
		face = "body" if host.width(who + mark + stack, "body") <= felt.size.x - 38 else "label"
	var right: float = felt.end.x - 8 - host.width(stack, face)
	var start: float = left + host.width(who, face)
	if host.width(mark, face) + 10 > right - start:
		mark = Words.t("CROWN %d/%d") % [crown_losses, CROWN_LIMIT]
	var alpha := float(rv[1])
	host.txt(Vector2(left, y), who, face, Color(ink, alpha))
	host.txt_c((start + right) * 0.5, y, mark, face, Color(host.MUTED if crown_losses >= CROWN_LIMIT else host.TEAL, alpha))
	host.txt(Vector2(right, y), stack, face, Color(host.GOLD, alpha))


# A boss purse in the Hunt is violet for a mini boss and red for the final boss.
func _draw_boss_bar(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var final_: bool = boss == "final"
	var ink := Color("#ff7280") if final_ else Color("#cb84ff")
	var big := _big_bar()
	cv.draw_rect(Rect2(felt.position, Vector2(felt.size.x, (30 if big else 22) + _bar_pad())), Color(0.04, 0.03, 0.09, 0.8))
	var who := Words.t("%s   TABLE %d OF %d   GAME %d   %s") % [Words.t("FINAL BOSS") if final_ else Words.t("BOSS"), round_no, HUNT_LEN, game_no, Words.t(_name()).to_upper()]
	var rv := _bar_reveal()
	if final_:
		_draw_final_header(felt, ink, rv)
	else:
		var stack := Words.t("HER GOLD %d") % roundi(stack_shown * float(rv[0]))
		var face := "body" if host.touch and host.width(who + stack, "body") <= felt.size.x - 32 else "micro"
		var row := felt.position.y - (1 if face == "body" else 0)
		host.txt(Vector2(felt.position.x + 8, row), who, face, Color(ink, float(rv[1])))
		host.txt(Vector2(felt.end.x - 8 - host.width(stack, face), row), stack, face, Color(host.GOLD, float(rv[1])))
	var bar := Rect2(felt.position.x + 8, felt.position.y + 11 + _bar_pad(), felt.size.x - 16, 15 if big else 7)
	cv.draw_rect(bar.grow(2 if big else 1), Color("#ff3048" if big else "#150f24", 0.5 + 0.25 * sin(clock * 3.0)) if big else Color("#150f24"))
	cv.draw_rect(bar.grow(1), Color("#150f24"))
	cv.draw_rect(bar, Color("#2a1c47"))
	var full := maxf(1.0, float(queen_full))
	var f := clampf(stack_shown / full, 0.0, 1.0) * float(rv[0])
	var g := clampf(bar_ghost / full, 0.0, 1.0) * float(rv[0])
	if g > f:
		cv.draw_rect(Rect2(bar.position.x + bar.size.x * f, bar.position.y, bar.size.x * (g - f), bar.size.y), Color(1.0, 0.95, 0.85, 0.85))
	if float(rv[2]) > 0.0:
		cv.draw_rect(bar.grow(1), Color(1, 1, 1, 0.6 * float(rv[2])))
	var body := Color("#b0303e") if final_ else Color("#8f5fd0")
	var top := Color("#ff9aa0") if final_ else Color("#e0c4ff")
	if big:
		body = Color("#6a0e22")          # the Morrigan: a long, dark blood-red bar, marked in thirds
		top = Color("#e0303a")
	cv.draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), body)
	cv.draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, 2)), top)
	var gx := fposmod(clock * 0.35, 1.4) - 0.2
	if gx > 0.0 and gx < f:
		cv.draw_rect(Rect2(bar.position.x + bar.size.x * gx, bar.position.y + 2, 3, bar.size.y - 4), Color(1, 1, 1, 0.4))
	if big:
		for q in [1, 2]:
			cv.draw_rect(Rect2(bar.position.x + bar.size.x * q / 3.0, bar.position.y, 1, bar.size.y), Color(0.05, 0.02, 0.06, 0.8))


# The final bosses with the bigger, deeper bar (the Morrigan).
func _big_bar() -> bool:
	return boss == "final" and FINAL_PURSE.has(final_boss)


# The Queen's purse as a great gold bar across the top of the table, chipping away (Zachary: "a giant gold health bar
# that chips away as you steal her gold"), marked at each quarter where her face cracks.
func _draw_queen_bar(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var shadow := _shadow()
	cv.draw_rect(Rect2(felt.position, Vector2(felt.size.x, 31 + _bar_pad())), Color(0.04, 0.03, 0.09, 0.8))
	var rv := _bar_reveal()
	_draw_final_header(felt, Color("#ff6070") if shadow else host.GOLD, rv)
	var bar := Rect2(felt.position.x + 8, felt.position.y + 11 + _bar_pad(), felt.size.x - 16, 8)
	cv.draw_rect(bar.grow(1), Color("#150f24"))
	cv.draw_rect(bar, Color("#2a1c47"))
	if float(rv[2]) > 0.0:
		cv.draw_rect(bar.grow(1), Color(1, 1, 1, 0.6 * float(rv[2])))
	var full := maxf(1.0, float(queen_full))
	var f := clampf(stack_shown / full, 0.0, 1.0) * float(rv[0])
	var g := clampf(bar_ghost / full, 0.0, 1.0) * float(rv[0])
	if g > f:
		cv.draw_rect(Rect2(bar.position.x + bar.size.x * f, bar.position.y, bar.size.x * (g - f), bar.size.y), Color(1.0, 0.95, 0.85, 0.85))
	var body := Color("#8a1e3a") if shadow else Color("#d8aa3f")
	var top := Color("#e0303a") if shadow else Color("#fff2c4")
	var low := Color("#4a0a1e") if shadow else Color("#a45736")
	cv.draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), body)
	cv.draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, 2)), top)
	cv.draw_rect(Rect2(bar.position.x, bar.end.y - 2, bar.size.x * f, 2), low)
	var gx := fposmod(clock * 0.35, 1.4) - 0.2                     # a glint running along it
	if gx > 0.0 and gx < f:
		cv.draw_rect(Rect2(bar.position.x + bar.size.x * gx, bar.position.y + 2, 3, bar.size.y - 4), Color(1, 1, 1, 0.45))
	for q in [0.25, 0.5, 0.75]:
		var x: float = bar.position.x + bar.size.x * q
		cv.draw_rect(Rect2(x, bar.position.y, 1, bar.size.y), Color("#150f24"))
		_suit(1, Vector2(x + 0.5, bar.position.y - 1), 2.5, Color("#f0cc60") if f > q else Color("#e0303a"))
	if queen_phase == 0:
		host.txt(Vector2(felt.position.x + 8, felt.position.y + 20 + _bar_pad()), "YOUR NAME IS IN BOTH DECKS. STAKES RISE. SPELLS RETURN EVERY 3 GAMES.", "micro", host.SCREEN_TEXT)
		return
	# her powers as tiles under the bar (hover one to read it); in her shadow form she still keeps the gilded ones
	var n := 0
	for k in range(1, queen_phase + 1):
		var pic := "royal_glamour" if k == 2 else str(QUEEN_TRICKS.get(k, "shadow_queen" if k == SHADOW_AT else "queen"))
		var gilded := k < SHADOW_AT
		_trick_tile(Rect2(felt.position + Vector2(6, 23 + _bar_pad()) + _tile_step(n), Vector2(25, 25)), pic, Words.t(str(QUEEN_TAGS[k])).capitalize(),
			Words.t(QUEEN_POWERS[k]), host.GOLD if gilded else Color("#d070ff"))
		n += 1


# Z's own card backs (art/arcade/backs, 30 x 42; Z, 12 Dec: "update the decks to be more unique to each other, and
# maybe give the dealers' decks their own look as well"): deck_<deck id> for each of your decks, dealer_<dealer id>
# for each dealer's. Until one is there, the old back is drawn (tinted with the deck's colour on the deck screen).
var back_texs := {}
func _back_tex(key: String) -> Texture2D:
	if not back_texs.has(key):
		var path := "res://art/arcade/backs/%s.png" % key
		back_texs[key] = _texture(path) if ResourceLoader.exists(path) else null
	return back_texs[key]


# A card's back, any size, tinted (the deck screen). With its own art (key), only a locked deck's grey tint applies.
func _draw_back(r: Rect2, tint: Color, key: String = "") -> void:
	var cv: CanvasItem = host.canvas
	cv.draw_colored_polygon(host.cut_rect(Rect2(r.position + Vector2(1, 2), r.size), 3), Color(0, 0, 0, 0.35))
	cv.draw_colored_polygon(host.cut_rect(r.grow(1), 3), Color("#150f24"))
	var own := _back_tex(key) if key != "" else null
	if own != null:
		cv.draw_texture_rect(own, r, false, tint)
		return
	if not sheet_tried:
		sheet_tried = true
		sheet = _texture("res://art/arcade/cards.png")
	if sheet != null:
		cv.draw_texture_rect_region(sheet, r, Rect2(0, 8 * 42, 30, 42), tint)
	else:
		cv.draw_colored_polygon(host.cut_rect(r, 3), Color("#4a2f7a") * tint)
		_suit(1, r.get_center(), r.size.x * 0.27, Color("#f0cc60"))


func _draw_pick(felt: Rect2) -> void:
	_dim(felt, Words.t(CHARMS[pick_kind][0]).to_upper(), "")
	var cv: CanvasItem = host.canvas
	cv.draw_rect(Rect2(felt.position+Vector2(0,33),Vector2(felt.size.x,38)),Color(0.04,0.03,0.09))
	Finishes.draw_description(host, Rect2(felt.position+Vector2(10,32),Vector2(felt.size.x-20,36)), Words.t(CHARMS[pick_kind][1]))
	var step := minf(86.0, floorf((felt.size.x - 14) / 5.0))
	var x0 := roundf(felt.get_center().x - (pick_cards.size()-1)*step*0.5)
	for i in pick_cards.size():
		var c: Dictionary = pick_cards[i]
		var id := "pick/%d" % i
		var x := x0 + i * step
		var top := felt.position.y + 81
		var over: bool = host.hover == id
		var art := Vector2(x-30,top - (4 if over else 0))
		cv.draw_set_transform(art,0,Vector2(2,2))
		_draw_card(c,Vector2.ZERO)
		cv.draw_set_transform(Vector2.ZERO)
		if not bool(c["star"]):
			Finishes.caption(host,Vector2(x,top+87),step-3,Words.t(COURTS[int(c.suit)]).to_upper(),"micro",host.SCREEN_TEXT)
		var kind := Effects.finish(c)
		var sealed := bool(c.get("rainbow",false))
		if kind!="" or sealed:
			var label := _finish_label(c) if kind!="" else Words.t("Rainbow")
			var key := "rainbow" if kind=="" else ("lucky" if kind=="clover" else kind)
			var mark := 11 if sealed and kind!="" else 0
			if mark:
				var text_width := minf(step-4-mark, host.width(label,"label"))
				Finishes.stamp(cv,Vector2(roundf(x-(text_width+mark)*0.5),top+104),"rainbow")
			Finishes.caption(host,Vector2(x+mark*0.5,top+101),step-4-mark,label,"label", Color(str(KIND_COL[key])))
		var button := Rect2(x-32,top+121,64,36 if host.touch else 34)
		TableButtons.draw(host,clock,id,button,"%d" % (i+1),over)
		# The art and numbered button form one focus target on every input device.
		host.hits.back()[1] = button.merge(Rect2(x-32,top-5,64,89))
	TableButtons.draw(host,clock,"skip",Rect2(felt.position.x+114,felt.position.y+258,100,38 if host.touch else 20),"Skip")


# The market can see the next dealer. Random borrowed powers come later, so this is an estimate.
func _next_low_bet() -> int:
	var table := round_no + 1
	var piper := next_dealer == "piper" or market_tricks.has("piper")
	if _hunt_table() and table >= HUNT_LEN:
		piper = FINAL_BOSSES[final_boss][3].has("piper")
	var low := table * (2 if piper else 1)
	if _hunt_table():
		return ceili(low * pow(HUNT_BET_GROWTH, table - 1))
	if house_broken:
		return _free_low(_next_free_unit(), piper)
	return low


func _draw_over(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var won: bool = phase == "won"
	var t := clock - over_at
	var tone: Color = host.GOLD if won else Color("#8fd0ff")
	cv.draw_rect(felt, Color(0.03, 0.02, 0.07, 0.9))
	var grove := _pack_part("grove")
	if grove != null:
		cv.draw_texture_rect_region(grove, felt, Rect2(320 - felt.size.x / 2.0, 180 - felt.size.y / 2.0, felt.size.x, felt.size.y), Color(1, 1, 1, 0.68))
	var h := roundf(12.0 * (1.0 - clampf(t / 0.5, 0.0, 1.0)))
	# the left: the crown or the purse, the word, what it means
	var lx := felt.position.x + 112
	var ly := felt.position.y + (108 if won else 101)
	# Z's Bankrupt UI and Victory art packs (12 Dec): the moonlit frame behind the purse, the victory frame behind the crown
	var result_frame = _pack_part("victory_frame" if won else "bankrupt_frame")
	if result_frame != null:
		cv.draw_texture(result_frame, Vector2(lx - 110, ly - 97), Color(1, 1, 1, 0.93 + 0.07 * sin(t * 2.0)))
	else:
		cv.draw_colored_polygon(PackedVector2Array([Vector2(lx, ly - 90), Vector2(lx + 100, ly), Vector2(lx, ly + 90), Vector2(lx - 100, ly)]), Color(tone, 0.08 + 0.03 * sin(t * 2.0)))
	var pic := _pack_part("crown" if won else "purse")
	var lift := h + (roundf(3.0 * sin(t * 2.0)) if won else 0.0)
	if pic != null:
		cv.draw_texture(pic, Vector2(roundf(lx - 85), roundf(ly - 58 + lift)))
	if won:
		for j in 5:
			var pt: Vector2 = [Vector2(-65, -3), Vector2(0, -31), Vector2(33, -18), Vector2(-4, 7), Vector2(-34, 10)][j]
			_af_spark(Vector2(lx, ly + lift) + pt, 4.0 * (0.5 + 0.5 * sin((t + j * 0.44) * TAU / 2.42)), Color.WHITE, 1.0)
	else:
		for i in 7:
			var a := fmod(0.19 * i + t * 0.29, 1.0)
			_af_mote(12, Vector2(lx + 59 - 140 * a, ly - 51 + 113 * a + 9 * sin(i + a * 7)), float(i), 0.7, sin(PI * a), i + a * 5)
	for j in 26:
		var a := fmod(t * 0.35 + 0.617 * j, 1.0)
		var px := felt.position.x + 10 + (j * 73) % 210
		if won:
			_af_spark(Vector2(px, felt.position.y + 220 - 140 * a), 2.0 * sin(PI * a), host.GOLD, sin(PI * a))
		else:
			cv.draw_line(Vector2(px, felt.position.y + 70 + 180 * a), Vector2(px - 3, felt.position.y + 79 + 180 * a), Color("#8fd0ff", 0.42 * sin(PI * a)), 1.0)
	cv.draw_set_transform(Vector2(lx, ly + 70), 0.0, Vector2(2, 2))
	host.txt_c(0, 0, "VICTORY" if won else (Words.t("FREE PLAY") if house_broken else "BANKRUPT"), "strong", tone)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if won:
		host.txt_c(lx, ly + 104, "THE HUNT IS YOURS." if oath >= 1 else "YOUR NAME IS YOURS AGAIN.", "micro", host.IVORY)
		if flirt_line != "":
			host.wrap(Vector2(lx - 100, ly + 117), 200, Words.t("\"%s\"  - Sorrel") % flirt_line, "label", Color("#8fe8c4"), 11.0)
		else:
			host.txt_c(lx, ly + 125, "Free Play", "strong", host.TEAL)
			host.txt_c(lx, ly + 144, Words.t("Empty each purse. No deal limit."), "body", host.IVORY)
	else:
		run_record.defeat(self, felt, tone, t)
	if unlock_note > 0:
		host.txt_c(lx, felt.end.y - 22, Words.t("%d new card%s unlocked this run!") % [unlock_note, "" if unlock_note == 1 or Words.locale != "en" else "s"], "label", host.GOLD)
	# the right: the run record
	var r := Rect2(felt.position.x + 236, felt.position.y + 24 + h, 206, 238)
	_af_frame(r, tone, true)
	var bonus_crown := won and crown_losses < CROWN_LIMIT
	host.txt_c(r.get_center().x, r.position.y + (3 if bonus_crown else 12), "RUN RECORD", "strong", tone)
	if bonus_crown:
		host.txt_c(r.get_center().x, r.position.y + 20, "BONUS CROWN EARNED", "label", host.TEAL)
	# (Z, 12 Dec: "text still hard to read") the bigger label font throughout, in lighter colours
	var soft := Color("#e2d6fa")
	var rows: Array = [["Hands played", games_played], ["Hands won", games_won], ["Best payout", best_win], ["Peak gold" if won else "Fairy gold", gold if not won else maxi(gold, peak_gold)]]
	for i in rows.size():
		var y := r.position.y + 38 + 17 * i
		var k := clampf((t - 0.45 - i * 0.12) / 0.78, 0.0, 1.0)
		var v := str(roundi(float(rows[i][1]) * k))
		host.txt(Vector2(r.position.x + 14, y - 2), str(rows[i][0]), "label", soft)
		host.txt(Vector2(r.end.x - 14 - host.width(v, "label"), y - 2), v, "label", host.IVORY)
	var record := int(host.best.get("cards", 0))
	var label := Words.t("A new best!") if new_best else Words.t("Best: %d dealer" if record == 1 else "Best: %d dealers") % record
	if oath > 0:
		label += Words.t("   Oath %d") % oath
	host.txt_c(r.get_center().x, r.position.y + 106, label, "label", host.TEAL)
	cv.draw_rect(Rect2(r.position.x + 12, r.position.y + 122, r.size.x - 24, 1), Color(tone, 0.6))
	# the most valuable patron: the one whose multipliers and adds brought in the most gold this run
	var mvp := ""
	var most := 0
	for id in mvp_gold:
		if int(mvp_gold[id]) > most and PATRONS.has(str(id)):
			most = int(mvp_gold[id])
			mvp = str(id)
	if mvp != "":
		host.txt(Vector2(r.position.x + 82, r.position.y + 130), "Best patron", "label", tone)
		if not art_big.has(mvp):
			art_big[mvp] = _texture("res://art/arcade/patrons/%s_big.png" % mvp)
		var pr := Rect2(r.position.x + 14, r.position.y + 130, 60, 52)
		cv.draw_rect(pr.grow(1), Color(tone, 0.6))
		if art_big[mvp] != null:
			_patron_picture(mvp, pr)
		if not UiFrames.nine(cv, "portrait_frame", pr.grow(4)):
			FX.marked(cv, "portrait", pr, "gilded" if won else "glass", false, clock, 0)
		host.wrap(Vector2(r.position.x + 82, r.position.y + 145), r.size.x - 92, Words.t(PATRONS[mvp][0]), "label", host.IVORY, 11.0)
		host.txt(Vector2(r.position.x + 82, r.position.y + 170), Words.t("+%d gold") % most, "label", Color("#7fd6b4"))
	else:
		host.txt_c(r.get_center().x, r.position.y + 136, "Best patron", "label", tone)
		host.txt_c(r.get_center().x, r.position.y + 152, "None this run", "label", soft)
	run_record.summary(self, r, tone)
	cv.draw_rect(felt, Color(0.03, 0.02, 0.07, 1.0 - clampf(t / 0.42, 0.0, 1.0)))
	var br := Rect2(felt.position.x + 236, felt.end.y - (44 if host.touch else 34), 206, 36 if host.touch else 20)
	if won:
		TableButtons.draw(host, clock, "keep", Rect2(br.position.x, br.position.y, 100, br.size.y), "Free Play", true)
	else:
		TableButtons.draw(host, clock, "again", Rect2(br.position.x, br.position.y, 100, br.size.y), "Play Again", true)
	TableButtons.draw(host, clock, "leave", Rect2(br.end.x - 100, br.position.y, 100, br.size.y), "Leave")
	if record_all:
		run_record.draw(self, felt, tone)

# Single-use Hunt reward. This is a normal held charm, never a card modifier.
func _trail_possible() -> bool:
	return _hunt_table() and round_no == 3 and boss == "mid" and not trail_spent

func _can_throw_trail() -> bool:
	return phase in ["turn", "bet"] and _riding() and not trail_spent and ride_left > 0 and ride_left <= RIDE_WARN and dealer_stack > 0

func _throw_trail(i:int) -> void:
	if not _can_throw_trail():
		message = Words.t("Wait for the horn. Use at 6 deals or fewer.")
		host.sfx("deny")
		return
	if not _spend_held(i): return
	trail_spent = true
	said_t = 0.0
	ride_time = clock
	ride_from = ride_left
	ride_left += TRAIL_DEALS
	ride_gain = TRAIL_DEALS
	message = Words.t("False Trail! The riders fall back one tile. +8 deals.")
	if phase == "bet": hand_save = _snapshot("bet")
	host.sfx("gt_sparkle", 0.90, -4.0)
	_unlock_count("charms", 10, "patron/knocker")
