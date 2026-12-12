"""Glimmerjack (The Gloaming Table): the ChatGPT art handoff (9 Dec 2026; the title, two-faced courts and spell
strips added 10 Dec: Zachary, "make a handoff for intro and rest of game art"). Zachary: "art needs some work" (the playing cards, the
patron pictures, the spell and shop tiles), to be made both ways: a better stand-in pass now, and this pack for
the finished art.

    python3 -I tools/dev/gloaming_handoff.py pack [out.zip]     # build the pack: README, PROMPTS, refs, palette
    python3 -I tools/dev/gloaming_handoff.py import returns/    # bring ChatGPT's pictures into the game

81 pictures: 23 patron portraits, 17 card parts (4 court marks, 12 court figures, the card back), 31 tile
pictures (9 spells, 14 charms, 3 packs, 4 wagers, the purse) and the 10 dealers (one still figure each; the
animation frames are made from it afterwards). ChatGPT gets sizes wrong, so the import fixes them:
it removes the magenta, crops, shrinks each picture to the size the game draws, snaps it to the palette, writes it
where the game looks, and rebuilds the card sheet (tools/dev/gloaming_card_art.py).
"""
import io, os, sys, zipfile
from PIL import Image, ImageDraw
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ARCADE = os.path.join(ROOT, "art", "arcade")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# The Gloaming Table's own palette: twilight purples, fairy gold, the four courts' inks, and the game's naturals.
PAL = {
    "night": ["0d0a18", "150f24", "1d1830", "2b2344", "3a2f5c"],
    "violet": ["2f1c52", "4a2f7a", "6a48a8", "8f6fd0", "b995e8"],
    "gold": ["5a3a22", "9a7424", "d8aa3f", "f0cc60", "fff3c0"],
    "ivory": ["8a8272", "b8b09c", "d6cfbd", "f2efe7", "fffdf7"],
    "spring": ["1f3a32", "2f6a3a", "3f8a4a", "7fd6b4", "c0ffb8"],
    "summer": ["5a2f1a", "8f4a1e", "c7742a", "f0a050", "ffd9a0"],
    "autumn": ["3d1a16", "6e2c22", "a4472f", "d86a4a", "f0a890"],
    "winter": ["1b2c56", "2a4d7a", "3f6fa8", "8fd0ff", "e6f2ff"],
    "rose": ["4a1730", "8a2340", "c0392f", "e0607a", "e889b8"],
    "fur": ["3d2426", "6a4a2a", "9a6a48", "c9b08a", "f2e6cc"],
    "stone": ["2a2238", "4b4659", "6f6878", "9a9aa8", "c9c1c4"],
    "skin": ["6b3a3a", "a8704f", "d9bca9", "f1dccb", "cdbfe0"],
    "moss": ["2a4a1e", "46622a", "5a8a3a", "7a8a4a", "8ab85a"],
}
PALETTE = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for r in PAL.values() for h in r], dtype=np.int32)

STYLE = (
    "Pixel art for a small game screen, in the style of Stardew Valley: chunky pixels, a dark outline round the subject, "
    "three or four tones for every colour so shapes look solid (not flat), light coming from the top left. "
    "NO CIRCLES and no curves: every round shape is faceted with straight and 45-degree edges (this is a rule for the whole game). "
    "Use only the colours in the attached palette picture. No text, no letters, no numbers, no signature, no border or frame. "
    "The setting is a Fae casino in a twilight forest: deep purples, fairy gold, lantern light."
)
COURTS = ["Spring", "Summer", "Autumn", "Winter"]
SKIES = ["pale spring green with pink blossom drifting", "warm gold with faint sun rays", "rust orange with falling leaves", "pale ice blue with snow"]
COURT_LOOK = ["fresh green, a new leaf", "orange and gold, a faceted sun", "red-brown, a turning three-pointed leaf", "ice blue, a six-sided ice crystal"]
PATRONS = {
    "magpie": "a magpie in profile holding a gold coin in its beak",
    "hare": "the face of a spring hare, long upright ears, a green leaf beside it",
    "bee": "a fat striped bumblebee seen from above, small pale wings",
    "fox": "the face of a red fox, white muzzle, sly eyes",
    "owl": "a pale blue-white snowy owl facing you, big gold eyes",
    "moth": "a brown moth seen from above, wings spread, an eye spot on each wing",
    "firefly": "a firefly seen from above, its tail glowing yellow-green",
    "squirrel": "the face of a squirrel with a bushy tail curled behind it, holding an acorn",
    "toad": "a squat green toad facing you, gold eyes",
    "spider": "a dark purple spider hanging on a thread, a red mark on its back",
    "wren": "a small brown wren in profile, its tail cocked up",
    "mouse": "the face of a grey mouse, big round ears drawn as octagons, pink nose, whiskers",
    "dragonfly": "a teal dragonfly seen from above, four narrow glassy wings",
    "crow": "a black crow in profile holding a green gambling chip in its beak",
    "thorn": "the face of a fierce little sprite wearing a crown of red thorns, long pointed ears (a Fae bargain: red ground)",
    "wisp": "a will-o'-the-wisp: a blue-white flame with two small eyes, glowing (a Fae bargain: red ground)",
    "banshee": "the face of a banshee: pale, long white hair, mouth open in a wail (a Fae bargain: red ground)",
    "kelpie": "the head of a kelpie, a dark teal water-horse with a mane of green weed, a yellow eye (a Fae bargain: red ground)",
    "pixie": "the face of a grinning pixie thief in a green leaf cap and a black eye-mask, long ears (a Fae bargain: red ground)",
    "redcap": "the face of a redcap: a mean old goblin in a blood-red pointed cap, grey beard, red eyes (a Fae bargain: red ground)",
    "jay": "a blue jay in profile with a small crest and a black-barred pale blue wing",
    "weasel": "a weasel sitting up tall, facing you: tan fur, a white bib and chin, small ears, bright black eyes",
    "hobgoblin": "the face of a green hobgoblin with huge ears and small tusks, a purse of gold beside it (a Fae bargain: red ground)",
    "bowerbird": "a satin bowerbird, glossy blue-black, among the shiny trinkets it hoards: beads, a gold ring, glass chips",
    # "moonhare": removed from the game for now (Zachary, 10 Dec); its stand-in art stays in art/arcade/patrons
    "echo": "a faceted silver-gold bell ringing, its sound drawn as nested pale-blue diamonds spreading out",
    "horn": "a curled hunting horn bound with gold bands and a red cord, a cold moon behind it (a Fae bargain: red ground)",
    "pool": "a still faceted pool in a ring of grey stones, a gold fae star above it and its pale reflection in the water",
    "leprechaun": "the Leprechaun, the fae banker: a faceted iron pot brimming with gold coins, his green hat with a gold buckle tipped on top",
    "cat": "the Cat Sith, a big black fae cat with a white star on its chest and green eyes",
    "brownie": "a Brownie, a small shaggy brown house spirit with a broom and a bowl of cream",
    "harper": "a fae harp with a gilded frame and strings of light, a sparkle at its crown",
    "fetch": "the Fetch, a fae double: a pale face and, beside it, the same face in purple shadow with glowing eyes (a Fae bargain: red ground)",
}
SPELLS = {
    "flip": "one card turning over in mid-air, half ivory, half shadow-dark, violet sparks",
    "redraw": "a card sliding back into a deck while another is drawn out, mint-green sparks",
    "peek": "a faceted eye looking at the top card of a deck, pale blue light",
    "echo": "one card and a ghostly pink copy of it beside it, ripples drawn as nested diamonds",
    "nudge": "a hand in a lace cuff pushing a card across green felt, orange light",
    "ward": "a faceted golden shield in front of a small pile of coins",
    "trim": "a pair of silver shears cutting a card in two, red sparks",
    "tithe": "three stacks of gold coins with one coin falling onto the tallest",
    "glimpse": "a beam of pale green light falling on a face-down purple card, lifting its corner",
    "swap": "two cards trading places in mid-air, passing each other, teal light trailing behind them",
    "hush": "a faceted crescent moon over still dark water, the waves smoothing flat, soft blue-grey light",
    "goldleaf": "gold leaves drifting down over a fan of face cards (Jack, Queen, King), gilding them all, bright glints",
}
CHARMS = {
    "shadow": "a pot of black ink tipping over an ivory playing card, the card turning dark where the ink runs",
    "even": "a playing card showing two matched leaf marks side by side, neat and tidy, on green felt",
    "odd": "a playing card showing three leaf marks in a crooked row, one tilted, on green felt",
    "gilt": "a playing card being edged with gold leaf by a small brush",
    "mirror": "a hand mirror (faceted, eight-sided) with a playing card and its reflection",
    "banish": "a small heap of white salt on a playing card that is crumbling away at one corner",
    "dye0": "a glass bottle of green dye with a new leaf on its label",
    "dye1": "a glass bottle of orange dye with a faceted sun on its label",
    "dye2": "a glass bottle of red-brown dye with a three-pointed leaf on its label",
    "dye3": "a glass bottle of ice-blue dye with an ice crystal on its label",
    "die": "two ivory dice (cubes, square pips) tumbling over a playing card",
    "seal_red": "a wax seal shaped as a diamond, in three colours: pink, mint and gold",
    "seal_shadow": "a square wax seal of black wax with a violet edge",
    "seal_glass": "a diamond-shaped seal of clear pale-blue glass with a white glint and one hairline crack",
    "ace": "a ring of small toadstools on green felt with an Ace card glowing in the middle",
    "royal": "a drop of golden royal jelly falling onto a card, turning it into a Queen with a tiny crown",
    "clover": "a four-leaf clover lying on an ivory playing card, a little gold glint on one leaf",
    "silver": "a needle drawing a silver thread around the edge of an ivory playing card",
    "bloom": "a seed sprouting a small pink flower from the corner of an ivory playing card",
    "seal_gold": "a diamond-shaped seal of solid gold with a little stack of coins pressed into it",
}
PACKS = {"charm": "mint green", "patron": "fairy gold", "spell": "violet"}
DEALERS = {
    "sorrel": "Sorrel, a gentle young Fae with long lilac hair, a crown of small flowers, a green dress with a gold collar, glassy mint and violet wings",
    "thorn_queen": "the Thorn Queen: dark red hair, a crown of black thorns with red buds, a wine-red dress, rose-pink wings, a hard stare",
    "winter_king": "the Winter King: white hair, pale blue skin, antlers of ice and a small ice crown, a blue coat with a white collar, no wings",
    "glamourer": "the Glamourer: violet hair, a half-mask of ivory and gold over one side of her face, a magenta and black gown, pink shimmering wings",
    "puck": "Puck: a grinning trickster in a red and gold jester's cap with bells, green hair, a red and gold tunic, one pale green wing",
    "moth_queen": "the Moth Queen: sandy hair, feathery antennae, a fur ruff, a brown gown, wide brown moth wings with gold eye spots",
    "piper": "the Piper: black hair under a teal pointed hat with a gold feather, a teal coat with a yellow sash, a set of pan pipes at his chest, no wings",
    "spider": "the Weaver: dark violet hair, three red eyes on her brow, a black gown with a lilac collar, four extra thin arms behind her, no wings",
    "coin_hag": "the Hag: an old Fae in an olive hood, grey hair, a hooked nose, gold coins sewn at her collar, no wings",
    "changeling": "the Changeling: split down the middle, one half white-haired and pale in a white coat, the other half black-haired and blue-skinned in a black coat, one pale wing and one dark",
    # the final boss, both phases (Zachary, 10 Dec): light skin but not pale (no deep brown), copper hair (not blonde),
    # a flower crown, bright spring clothes, one blue eye and one purple eye. Then the Shadow Queen: the same woman,
    # the same pose, purple and furious. The game swaps the two in place and draws gold cracks on her face, so the
    # head must sit where the stand-in's does.
    "queen": "Queen Aurelith, the Gilded Queen, the final boss: light warm skin (not pale, not dark), long copper-red hair, a crown of spring flowers (pink, white, yellow) woven with gold, a bright spring-green gown with pink trim and a gold collar, one blue eye and one purple eye, gold-tipped butterfly wings, a sweet, too-perfect smile like a porcelain mask",
    "shadow_queen": "Queen Aurelith as the Shadow Queen, her mask shed: EXACTLY the same woman, pose and size as the Gilded Queen, but now in deep purples and black, the flower crown withered into black thorns, hair dark violet and lifting like smoke, skin dusky lilac, eyes burning (one blue, one purple), wings torn and smoky, a furious scowl",
}
WAGERS = {
    "pair": "two identical playing cards side by side",
    "court": "two playing cards with the same court mark, a leaf",
    "shadow": "one shadow-dark playing card among ivory ones",
    "bust": "a dealer's hand of cards scattered, gone over, with a small burst behind it",
    "royal": "two face cards side by side, each with a small gold crown above it",
    "long": "a long fan of five or six playing cards spread in one hand",
}


def targets():
    """Every picture asked for: [file name, batch, shape to draw, prompt subject, reference file or '']."""
    test = {"patron_fox", "patron_redcap", "mark_spring", "court_top_knave_spring", "court_bottom_knave_spring", "card_back", "tile_spell_flip",
            "tile_pack_charm", "dealer_sorrel", "title_fae", "title_hill", "spell_flip"}
    out = []
    def add(name, batch, shape, subject, ref):
        out.append([name, "A (test set: check these in the game before the rest)" if name in test else batch, shape, subject, ref])
    for pid, look in PATRONS.items():
        add("patron_" + pid, "B (patron portraits)", "A landscape picture, a little wider than tall (15 : 13), filled edge to edge: the subject large in the middle on a simple dark twilight ground (dark red for a Fae bargain), a soft light behind it.",
            "A portrait for a patron's card: %s." % look, "refs/patron_%s.png" % pid)
    for i, court in enumerate(COURTS):
        add("mark_" + court.lower(), "C (card parts)", "One small emblem, centred, on a flat magenta (#FF00FF) ground with nothing else.",
            "The %s court's mark for a playing card, like a suit pip: %s. Bold and simple, readable when very small." % (court, COURT_LOOK[i]), "refs/mark_%s.png" % court.lower())
    # the courts are double-ended (10 Dec): a Fae at one end, and at the other a Fool, a Witch or a Goblin
    half = "A landscape picture, a little wider than tall (6 : 5), filled edge to edge: head and shoulders, facing you, centred, the court's sky behind. One end of a double-ended playing card (the other end is drawn upside down below it)."
    for rank, who, fae, other in [(11, "knave", "a young Fae page in a soft cap with the court's badge", "a laughing Fool in a three-pointed jester's cap with gold bells, a white ruff, motley in the court's colours"),
                                  (12, "queen", "a Fae queen with long hair and a gold tiara set with the court's stone", "a Witch with pale green skin, yellow eyes, a hooked nose and a sly grin, a tall bent pointed hat in the court's colour"),
                                  (13, "king", "an old Fae king with a beard and a crown made in the court's own way", "a Goblin king with olive skin, huge pointed ears, yellow eyes and a toothy grin, a crooked crown of sticks")]:
        for i, court in enumerate(COURTS):
            sky = SKIES[i]
            add("court_top_%s_%s" % (who, court.lower()), "I (two-faced courts)", half,
                "The %s of the %s court, the Fae end: %s, long pointed ears, dressed in the court's colour (%s). Sky: %s." % (who, court, fae, COURT_LOOK[i].split(",")[0], sky),
                "refs/court_top_%s_%s.png" % (who, court.lower()))
            add("court_bottom_%s_%s" % (who, court.lower()), "I (two-faced courts)", half,
                "The %s of the %s court, the other end: %s. Sky: %s, but dusk-dark, with a faint diamond lattice." % (who, court, other, sky),
                "refs/court_bottom_%s_%s.png" % (who, court.lower()))
    add("card_back", "C (card parts)", "The whole back of one playing card, upright (5 : 7), filled edge to edge, its four corners cut at 45 degrees.",
        "The back of a Fae casino's playing cards: deep violet, a lattice of small diamonds, a gold four-pointed star in the middle inside a diamond frame.", "refs/card_back.png")
    wide = "A wide landscape picture (2 : 1), filled edge to edge, the subject in the middle on a dark twilight ground."
    for sid, look in SPELLS.items():
        add("tile_spell_" + sid, "D (spell pictures)", wide, "A spell's picture: %s." % look, "")
    for cid, look in CHARMS.items():
        add("tile_charm_" + cid, "E (charm pictures)", wide, "A charm's picture: %s." % look, "")
    for pid, colour in PACKS.items():
        add("tile_pack_" + pid, "F (packs, wagers, the purse)", wide, "A sealed pack of cards, like a booster pack, wrapped in %s paper and tied with ribbon, three card backs fanned behind it." % colour, "")
    for wid, look in WAGERS.items():
        add("tile_wager_" + wid, "F (packs, wagers, the purse)", wide, "A side bet's picture: an eight-sided gambling chip in mint green, and beside it %s." % look, "")
    add("tile_gold", "F (packs, wagers, the purse)", wide, "A small leather purse spilling fairy gold coins (coins drawn as short stacks and diamonds, not circles).", "")
    # the season patrons' run-outs (11 Dec, Zachary: "fun animations when they trigger"): each runs across the felt
    for cid, look in (("hare", "a spring hare caught mid-hop, ears back, a few pink petals and green buds trailing"),
                      ("bee", "a fat striped summer bumblebee in flight, wings blurred, a little gold pollen trailing"),
                      ("fox", "a red autumn fox mid-dash, low to the ground, tail streaming, a couple of orange leaves whirling"),
                      ("owl", "a snowy winter owl swooping down, wings spread wide, talons forward, a few snowflakes")):
        add("critter_" + cid, "K (season patrons in motion)", "The animal alone, side view facing RIGHT, on a flat magenta (#FF00FF) ground with nothing else. Square.",
            "The %s patron running out across the card table: %s." % ({"hare": "Spring Hare", "bee": "Summer Bee", "fox": "Autumn Fox", "owl": "Winter Owl"}[cid], look), "refs/patron_%s.png" % cid)
    # the title screen (10 Dec): the double card's two ends, the logo, and the scene in layers
    add("title_fae", "H (the title screen)", "A landscape picture (4 : 3), filled edge to edge: head and chest, facing you.",
        "The Fae end of the title's double-ended jack card: a sly Fae with pointed ears, lilac hair, a crown of gold thorns with a green stone, gossamer wings, a blue gown with a gold collar, holding up a gold coin (eight-sided). A dusk-violet starry sky behind.", "refs/title_fae.png")
    add("title_fool", "H (the title screen)", "A landscape picture (4 : 3), filled edge to edge: head and chest, facing you.",
        "The Fool end of the title's double-ended jack card: a laughing Fool, eyes squeezed shut, a three-pointed jester's cap (red, green, red) with gold bells, a white ruff, red and green motley, holding a fan of playing cards. A warm red lamp-lit ground with a faint harlequin diamond lattice.", "refs/title_fool.png")
    add("title_logo", "H (the title screen)", "The logo alone, centred, on a flat magenta (#FF00FF) ground with nothing else. Very wide (about 4 : 1).",
        "A game logo: the word GLIMMERJACK in chunky gold pixel letters, a dark outline and a violet drop shadow, a small four-pointed sparkle on the J, and a pair of fae wings either side of the word (two faceted panes a side like a dragonfly's, translucent lilac with thin gold edges and veins, held level with the letters). Letters faceted (straight and 45-degree edges, no round letter shapes). THIS picture is the one exception to the no-text rule: it is the word GLIMMERJACK, spelled exactly.", "")
    add("title_sky", "H (the title screen)", "A wide landscape picture (16 : 9), filled edge to edge. Sky only: no ground, no trees, no hill (those are separate layers).",
        "The night sky over a Fae forest: deep violet at the top to a dusky rose glow at the bottom, many small stars, two faint slanted bands of aurora light.", "look/title_now.png")
    add("title_hill", "H (the title screen)", "The hill alone, on a flat magenta (#FF00FF) ground with nothing else. Wide (5 : 2).",
        "A hollow Fae hill seen from far off, where the Fair Folk keep their casino: a grassy mound (faceted, no curves), dark violet with soft rim light, a small pointed doorway at the bottom middle about a fifth of the way up from its base, three tiny lit windows.", "look/title_now.png")
    add("title_trees_back", "H (the title screen)", "A very wide strip (4 : 1) on a flat magenta (#FF00FF) ground: the trees stand along the bottom edge, the magenta above them. The left and right edges should join when the strip is repeated.",
        "The far edge of a Fae wood at night: pointed pine trees and a few toadstools in silhouette, dark violet, a little rim light from the sky.", "look/title_now.png")
    add("title_trees_front", "H (the title screen)", "A very wide strip (4 : 1) on a flat magenta (#FF00FF) ground: the trees stand along the bottom edge, the magenta above them. The left and right edges should join when the strip is repeated.",
        "The near edge of a Fae wood at night: bigger, darker pointed pine trees and toadstools in silhouette, two of the toadstools glowing faintly violet.", "look/title_now.png")
    # the spells' strips (10 Dec): the background each spell button shows behind its name
    for sid, look in SPELLS.items():
        add("spell_" + sid, "J (spell strips)", "A very wide strip (7 : 1), filled edge to edge. Keep the left two thirds dark and quiet (the spell's name is written there in light letters); the detail and the light go on the right.",
            "An abstract, magical background for the spell %s: %s." % (sid.capitalize(), look), "refs/spell_%s.png" % sid)
    for did, look in DEALERS.items():
        add("dealer_" + did, "G (the dealers)", "One figure from the waist up, facing you squarely, upright, wings (if any) spread wide to both sides, arms down at the sides and cut off at the bottom edge. Centred, on a flat magenta (#FF00FF) ground with nothing else: no table, no cards, no background.",
            "The dealer at a Fae casino table: %s. Long pointed ears. A calm, closed-mouth smile and open eyes." % look, "refs/dealer_%s.png" % did)
    return out


def swatch():
    rows = list(PAL.items())
    im = Image.new("RGB", (5 * 96 + 20, len(rows) * 56 + 20), (20, 16, 36)); d = ImageDraw.Draw(im)
    for r, (_, cols) in enumerate(rows):
        for c, h in enumerate(cols):
            x, y = 10 + c * 96, 10 + r * 56
            d.rectangle([x, y, x + 90, y + 50], fill=tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)))
            d.text((x + 4, y + 36), "#" + h, fill=(255, 255, 255) if c < 3 else (0, 0, 0))
    return im


def big(im, k, ground=(255, 0, 255, 255)):
    out = Image.new("RGBA", (im.width * k, im.height * k), ground)
    out.alpha_composite(im.convert("RGBA").resize((im.width * k, im.height * k), Image.NEAREST))
    return out


def refs():
    """The stand-ins in the game now, enlarged: what each picture has to match in subject and layout."""
    import gloaming_card_art as cards
    out = {}
    for pid in PATRONS:
        out["refs/patron_%s.png" % pid] = big(Image.open(os.path.join(ARCADE, "patrons", pid + "_big.png")), 8)
    for i, court in enumerate(COURTS):
        im = Image.new("RGBA", (21, 21), (0, 0, 0, 0)); cards.mark(ImageDraw.Draw(im), i, 10, 10, 9, cards.INKS[i], False)
        out["refs/mark_%s.png" % court.lower()] = big(im, 16)
        for rank, who in [(11, "knave"), (12, "queen"), (13, "king")]:
            out["refs/court_top_%s_%s.png" % (who, court.lower())] = big(cards._half(rank, i, False), 16)
            out["refs/court_bottom_%s_%s.png" % (who, court.lower())] = big(cards._other(rank, i, False), 16)
    out["refs/card_back.png"] = big(cards.back(), 12, (20, 16, 36, 255))
    for did in DEALERS:
        fig = Image.open(os.path.join(ARCADE, "gloaming_%s_wings.png" % did)).convert("RGBA")
        fig.alpha_composite(Image.open(os.path.join(ARCADE, "gloaming_%s_dealer.png" % did)).convert("RGBA"))
        out["refs/dealer_%s.png" % did] = big(fig.crop((110, 0, 356, 128)), 4)
        out["look/scene_%s.png" % did] = big(Image.open(os.path.join(ARCADE, "gloaming_%s.png" % did)), 2, (20, 16, 36, 255))
    import glimmerjack_title_card as tc
    out["refs/title_fae.png"] = big(tc.fae(), 10)
    out["refs/title_fool.png"] = big(tc.fool(), 10)
    look = os.path.join(os.path.dirname(os.path.abspath(__file__)), "handoff_look", "title_now.png")
    if os.path.exists(look):
        out["look/title_now.png"] = Image.open(look)
    for sid in SPELLS:
        strip = Image.open(os.path.join(ARCADE, "spells", sid + ".png")).crop((0, 0, 132, 19))
        out["refs/spell_%s.png" % sid] = big(strip, 8, (20, 16, 36, 255))
    sheet = Image.open(os.path.join(ARCADE, "cards.png"))
    out["look/cards_now.png"] = big(sheet, 3, (43, 90, 62, 255))
    return out


def readme(T):
    batches = {}
    for t in T:
        batches.setdefault(t[1], []).append(t[0])
    rows = "\n".join("| %s | %d |" % (b, len(names)) for b, names in sorted(batches.items()))
    return """# Glimmerjack: ChatGPT art handoff (9 Dec 2026; title and two-faced courts 10 Dec; the Queen, new items and the rules 11 Dec)

Zachary: "art needs some work" (the playing cards, the patron pictures, the spell and shop tiles), and on 10 Dec: "make a handoff for intro and rest of game art".

## The rules (for every picture)

These are Zachary's rules for the whole game. Check every picture against them before saving it.

1. **No circles, no curves.** Every round thing is faceted with straight and 45-degree edges: coins are diamonds or short stacks, chips are eight-sided, eyes are small squares, moons are faceted crescents.
2. **Stardew-style shading, not flat.** Three or four tones for each colour, lit from the top left, a dark outline round the subject. Round things (toadstools, heads, bells) must read as 3D.
3. **Only the palette's colours** (`palette/gloaming_palette.png`). The import snaps colours to it, but a picture drawn in the palette survives that far better.
4. **No text** of any kind, no letters, numbers, signature or frame. The one exception is the GLIMMERJACK logo. Fae runes as decoration are welcome, and they should be real Ogham (the old Irish tree letters), like the title's sigil, never made-up letters.
5. **Readable when tiny.** A patron portrait shows 30 pixels wide and a court end about 24 x 20. One bold subject, nothing important in fine detail.
6. **The setting:** a Fae casino in a twilight forest, with deep purples, fairy gold and lantern light. Spring, Summer, Autumn and Winter are the four courts (the suits). 3 and 7 are fae numbers, a nice touch where a number of things shows (three stars, seven petals).
7. **Faces of the Fair Folk:** long pointed ears on every Fae. A dealer's look matches their trick (the Thorn Queen's thorns, the Moth Queen's moth wings, the Piper's pipes).
8. **Courts are two-faced:** a Fae at the top end, and at the bottom a Fool (knaves), a Witch (queens) or a Goblin (kings).
9. **Same pose across a pair.** Queen Aurelith and the Shadow Queen must match in pose, size and head position, because the game swaps one for the other in place.
10. **One picture per chat batch, a new chat per batch,** so the style doesn't drift. If a picture breaks a rule, say which one in a line and ask again.

New on 11 Dec:
- **The final boss:** `dealer_queen` (Queen Aurelith, the Gilded Queen) and `dealer_shadow_queen` (the Shadow Queen), in batch G. The game draws her cracks, the burst between them, her petals and her smoke.
- **New patrons:** Bowerbird, Echo Bell, Hunt Horn, Reflecting Pool and the Fetch. **New spells:** Switch, Hush and Goldleaf. **New charms:** Fairy Ring, Royal Jelly, Gold Seal, Four-Leaf, Silver Thread and Bloom. **New wagers:** Two Crowns and Long Hand.
- **The logo has wings now:** `title_logo` asks for faceted fae wings either side of GLIMMERJACK (two lilac panes a side, thin gold edges). Until it comes back the game draws stand-in wings, and FAE CASINO under it in the same gold letters (the game writes the subtitle itself, so leave it out of the logo).
- **Dealer powers are portrait tiles:** each power shows as a small square cut from the face of the dealer it comes from (the 58 x 58 square at 204, 26 of the 466-wide dealer picture). **Keep every dealer's face inside that square** when redrawing them, or the tiles will show a chin or a hat.
- **New patrons:** Leprechaun, Cat Sith, Brownie and the Harper (batch B). **Batch K, the season patrons in motion:** the Spring Hare, Summer Bee, Autumn Fox and Winter Owl now run out across the felt when they go off (the Hare hops to your hand, the Bee loops round it, the Fox dashes off with your card, the Owl swoops on the dealer's). Each needs a side-view picture facing right on magenta; the game flips it, moves it and trails petals, pollen, leaves or snow behind it. Until they come back it flies the patron's portrait.
- The game draws the chip mountain, the shoe counter, the Grimoire's pages and the card effects (clover, silver edge, bloom) itself, so they aren't in this pack.

New on 10 Dec:
- **Batch H, the title screen:** the two ends of the Fae-and-Fool title card, the GLIMMERJACK logo, and the scene in layers (sky, the hollow hill, far trees, near trees). The game animates them: the camera pushes in, the cards fly out of the hill's door, the logo drops in on the beat.
- **Batch I, two-faced courts:** every knave, queen and king is double-ended, a Fae at one end and a Fool, Witch or Goblin at the other. Each end is one picture; the card script turns the second upside down and adds the slant, the frame and the corners.
- **Batch J, spell strips:** the background behind each spell's name. The game adds the shine sweep and the drifting motes.

The Fae blackjack game in the arcade has stand-in art drawn by Claude's code. This pack is for redrawing it in ChatGPT, one picture at a time. ChatGPT draws; a script fixes what ChatGPT gets wrong (size, background, colours) and puts the pictures into the game.

**%d pictures** in %d batches. **Do batch A first** (%d pictures, one of each kind) and check it in the game before doing the rest.

| Batch | Pictures |
|---|---|
%s

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste, grouped in batches. Each heading is the file name to save it as. |
| `refs/` | The current stand-in for each patron and card part, enlarged. ChatGPT should match its subject and layout, and draw it better. The tile pictures have no reference: the game draws those from code today. |
| `palette/` | `gloaming_palette.png` (attach to every prompt) and `.hex`. |
| `look/` | The whole card sheet as it is now, and each dealer's whole scene, to see how the parts are used. |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. Start a new ChatGPT chat for each batch, so the style doesn't drift.
2. Attach `palette/gloaming_palette.png`, and the picture's reference from `refs/` if the prompt names one.
3. Paste the prompt from `PROMPTS.md`.
4. Check it against the list below. If something is wrong, say what in one line and ask again.
5. Save it in `returns/` with the exact file name from the heading, for example `patron_fox.png`.
6. When a batch is done, zip `returns/` and send it to Claude, or run the import yourself.

## What to check before saving

- **No circles.** Round shapes are faceted: straight and 45-degree edges. Coins are diamonds or short stacks, eyes are squares, chips are eight-sided.
- **It has depth:** three or four tones for each colour, lit from the top left, a dark outline round the subject.
- **Readable when tiny.** A patron's portrait is shown 30 pixels wide on its card; a court figure is about 17 pixels wide on a playing card. One bold subject, no fine detail that matters.
- **No text,** letters, numbers, signature or frame.
- **Card parts, the hill, the trees and the logo are on flat magenta** with nothing else. Patron portraits, tile pictures, court ends, the title card's ends, the sky and the spell strips fill the picture edge to edge.
- **Tree strips join at the sides** (the game repeats them across the screen).
- **Size doesn't matter.** The import shrinks every picture to fit.

## What ChatGPT doesn't draw

- The ranks (A, 2 to 10, J, Q, K), the paper of the cards, the shadow-card versions and the gilt frame: the card script makes those, and lays the marks and court ends into all 104 faces.
- The title's animation, glow, door light, sigil, lanterns, fireflies, mist and petals: the game draws those over the painted layers.
- The hall behind each dealer and the table in front of them: those stay the game's own layers, so the dealer can move between them.
- **Animation frames.** ChatGPT can't keep frames consistent, so it draws each dealer once, standing still. Claude then cuts that picture into the game's layers and redraws the moving pieces from it (see Animations below).
- The game's effects (sparks, coins, glows, the result stamp).

## Animations

What the game moves today, all from code and the stand-in layers:

| What | How it moves |
|---|---|
| The dealer | Breathes (a one-pixel rise and fall), leans in as each card is dealt, shudders on a bust |
| The dealer's face | Blinks every few seconds; smiles when you lose a game, frowns when you win one |
| Wings | Open and close slightly |
| Cards | Slide from the shoe; the hidden card turns over; your hand hops on a win, shakes and reddens on a bust, sinks and dims on a loss |
| Results | A word (WIN, BUST, PUSH, TWENTY-ONE!) stamps under your hand; coins fly between the dealer's stack and your gold; sparks and a flash |
| Spells | Sparks in the spell's colour and its symbol blooming over the table |

What finished art adds, after a dealer's picture comes back (Claude's job, not ChatGPT's):

1. Cut the figure into layers: wings, body, head, and the two hands resting on the table.
2. Redraw three small faces from the new head: eyes shut, a smile, a frown.
3. Later, if wanted: a dealing arm (two or three frames of a hand sliding a card out), a head tilt, hair and wing frames, and a dealer-specific flourish (the Piper lifting his pipes, the Weaver's extra arms, Puck's bells).

Until that pass is done, a returned dealer shows as one still figure that breathes and leans; the wings and the blinking face are switched off for that dealer so nothing mismatched is laid over the new art.

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it from the project folder:

```
python3 -I tools/dev/gloaming_handoff.py import returns/
```

For each picture it removes the magenta, crops to the subject, shrinks it to the size the game draws, snaps the colours to the palette, and writes it where the game looks:

| Picture | Goes to | Size |
|---|---|---|
| `patron_<id>.png` | `art/arcade/patrons/<id>_big.png` and `<id>.png` | 60 x 52 and 30 x 26 |
| `mark_<court>.png`, `card_back.png` | `art/arcade/card_parts/`, then the card sheet `art/arcade/cards.png` is rebuilt | marks up to 17 x 19, the back 30 x 42 |
| `court_top_<who>_<court>.png`, `court_bottom_<who>_<court>.png` | `art/arcade/card_parts/court_<end>_<rank>_<court>.png`, then the card sheet is rebuilt | 24 x 20 each end |
| `title_fae.png`, `title_fool.png` | `art/arcade/title_parts/`, then `art/arcade/title_card.png` is rebuilt | 48 x 36 each end |
| `title_sky.png`, `title_hill.png`, `title_trees_back.png`, `title_trees_front.png`, `title_logo.png` | `art/arcade/title/` | the sky 636 x 336, the hill 300 wide, trees 636 wide, the logo up to 280 x 70 |
| `spell_<id>.png` | `art/arcade/spell_parts/`, then the 24-frame spell sheets are rebuilt | 132 x 19 |
| `tile_<kind>_<id>.png` | `art/arcade/tiles/<kind>_<id>.png` | 118 x 58 |
| `dealer_<id>.png` | `art/arcade/gloaming_<id>_dealer.png` (fitted where the stand-in figure and its wings stand) | within the 466 x 319 scene |

It lists what hasn't come back yet. Anything not returned keeps its stand-in.

## Remaking this pack

`python3 -I tools/dev/gloaming_handoff.py pack` rebuilds the zip; the references are whatever is in the game now.
""" % (len(T), len(batches), len([t for t in T if t[1].startswith("A ")]), rows)


def prompts(T):
    out = ["# Glimmerjack: prompts\n", "Attach `palette/gloaming_palette.png` to every prompt, and the reference where one is named. Save each picture under its heading's name in `returns/`.\n"]
    batches = {}
    for t in T:
        batches.setdefault(t[1], []).append(t)
    for b in sorted(batches):
        out.append("\n## Batch %s\n" % b)
        for name, _, shape, subject, ref in batches[b]:
            out.append("### %s.png\n" % name)
            if ref:
                out.append("Attach: `palette/gloaming_palette.png`, `%s`\n" % ref)
            else:
                out.append("Attach: `palette/gloaming_palette.png`\n")
            out.append("```\n%s\n\n%s\n\n%s%s\n```\n" % (subject, shape, STYLE,
                "\n\nThe attached reference shows the current stand-in: keep its subject, pose and layout, and draw it with more care and depth." if ref else ""))
    return "\n".join(out)


def pack(out_path):
    T = targets()
    with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", readme(T))
        z.write(os.path.join(ROOT, "docs", "GLIMMERJACK_HARD_RULES.md"), "00_PASTE_FIRST_HARD_RULES.md")
        z.write(os.path.join(ROOT, "docs", "GLIMMERJACK_GEMINI_KIT.md"), "01_GEMINI_KIT.md")
        z.write("/mnt/project-files/gloaming/style_ref_echo_landing_npcs.png" if os.path.exists("/mnt/project-files/gloaming/style_ref_echo_landing_npcs.png") else os.path.join(ROOT, "art", "portrait_evarra.png"), "style_ref_echo_landing_npcs.png")
        z.writestr("PROMPTS.md", prompts(T))
        b = io.BytesIO(); swatch().save(b, "PNG"); z.writestr("palette/gloaming_palette.png", b.getvalue())
        z.writestr("palette/gloaming_palette.hex", "\n".join(h for r in PAL.values() for h in r) + "\n")
        for name, im in refs().items():
            b = io.BytesIO(); im.save(b, "PNG"); z.writestr(name, b.getvalue())
        z.writestr("returns/PUT_PICTURES_HERE.txt", "Save ChatGPT's pictures in this folder, named as in PROMPTS.md.\n")
    print("%s: %d pictures to draw" % (out_path, len(T)))


# ---------------------------------------------------------------- the import
def cut_magenta(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    far = np.abs(a[..., 0] - 255) + a[..., 1] + np.abs(a[..., 2] - 255)
    pinkish = (a[..., 0] > 150) & (a[..., 2] > 150) & (a[..., 1] < 110) & (np.abs(a[..., 0] - a[..., 2]) < 70)
    a[(far < 150) | pinkish, 3] = 0
    out = Image.fromarray(a.astype(np.uint8), "RGBA")
    box = out.getbbox()
    return out.crop(box) if box else out


def snap(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    rgb = a[..., :3].reshape(-1, 1, 3)
    idx = ((rgb - PALETTE[None, :, :]) ** 2).sum(axis=2).argmin(axis=1)
    a[..., :3] = PALETTE[idx].reshape(a.shape[0], a.shape[1], 3)
    a[..., 3] = np.where(a[..., 3] > 120, 255, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def cover(im, w, h):
    """Fill w x h: crop the picture's middle to that shape, then shrink."""
    im = im.convert("RGBA")
    k = max(w / im.width, h / im.height)
    cw, ch = w / k, h / k
    x0, y0 = (im.width - cw) / 2.0, (im.height - ch) / 2.0
    return im.resize((w, h), Image.LANCZOS, box=(x0, y0, x0 + cw, y0 + ch))


def bring_in(folder):
    import subprocess
    T = targets()
    done, missing = [], []
    redo_title = redo_spells = False
    for sub in ("patrons", "card_parts", "tiles", "title", "title_parts", "spell_parts"):
        os.makedirs(os.path.join(ARCADE, sub), exist_ok=True)
    for name, _, _, _, _ in T:
        path = os.path.join(folder, name + ".png")
        if not os.path.exists(path):
            missing.append(name); continue
        im = Image.open(path)
        if name.startswith("patron_"):
            pid = name[7:]
            for w, h, to in ((60, 52, pid + "_big"), (30, 26, pid)):
                out = snap(cover(im, w, h)).copy()
                ImageDraw.Draw(out).rectangle([0, 0, w - 1, h - 1], outline=(13, 10, 24, 255))
                out.save(os.path.join(ARCADE, "patrons", to + ".png"))
        elif name.startswith("critter_"):
            os.makedirs(os.path.join(ARCADE, "critters"), exist_ok=True)
            part = cut_magenta(im); part.thumbnail((48, 48), Image.NEAREST)   # (48 px native returns stay untouched)
            snap(part).save(os.path.join(ARCADE, "critters", name[8:] + ".png"))
        elif name.startswith("mark_"):
            part = cut_magenta(im); part.thumbnail((96, 96), Image.LANCZOS)
            snap(part).save(os.path.join(ARCADE, "card_parts", "mark_%d.png" % [c.lower() for c in COURTS].index(name[5:])))
        elif name.startswith("court_"):
            _, end, who, court = name.split("_")
            snap(cover(im, 24, 20)).save(os.path.join(ARCADE, "card_parts", "court_%s_%d_%d.png" % (end, {"knave": 11, "queen": 12, "king": 13}[who], [c.lower() for c in COURTS].index(court))))
        elif name in ("title_fae", "title_fool"):
            snap(cover(im, 48, 36)).save(os.path.join(ARCADE, "title_parts", name[6:] + ".png"))
            redo_title = True
        elif name == "title_sky":
            cover(im, 636, 336).convert("RGB").save(os.path.join(ARCADE, "title", "sky.png"))
        elif name == "title_logo":
            part = cut_magenta(im); part.thumbnail((280, 70), Image.LANCZOS)
            snap(part).save(os.path.join(ARCADE, "title", "logo.png"))
        elif name == "title_hill":
            part = cut_magenta(im)
            part = part.resize((300, max(1, round(300 * part.height / part.width))), Image.LANCZOS)
            snap(part).save(os.path.join(ARCADE, "title", "hill.png"))
        elif name.startswith("title_trees_"):
            part = cut_magenta(im)
            part = part.resize((636, max(1, round(636 * part.height / part.width))), Image.LANCZOS)
            snap(part).save(os.path.join(ARCADE, "title", name[6:] + ".png"))
        elif name.startswith("spell_"):
            snap(cover(im, 132, 19)).save(os.path.join(ARCADE, "spell_parts", name[6:] + ".png"))
            redo_spells = True
        elif name.startswith("dealer_"):
            did = name[7:]
            old = Image.open(os.path.join(ARCADE, "gloaming_%s_wings.png" % did)).convert("RGBA")
            old.alpha_composite(Image.open(os.path.join(ARCADE, "gloaming_%s_dealer.png" % did)).convert("RGBA"))
            x0, y0, x1, y1 = old.getbbox()
            fig = cut_magenta(im)
            k = min((x1 - x0) / fig.width, (y1 - y0) / fig.height)
            fig = snap(fig.resize((max(1, round(fig.width * k)), max(1, round(fig.height * k))), Image.LANCZOS))
            layer = Image.new("RGBA", old.size, (0, 0, 0, 0))
            layer.alpha_composite(fig, (round((x0 + x1) / 2.0 - fig.width / 2.0), y1 - fig.height))     # centred, standing on the same line
            layer.save(os.path.join(ARCADE, "gloaming_%s_dealer.png" % did))
            Image.new("RGBA", old.size, (0, 0, 0, 0)).save(os.path.join(ARCADE, "gloaming_%s_wings.png" % did))    # the wings are in the new figure
            for face in ("blink", "happy", "sad"):                                                # the old faces would not match
                path2 = os.path.join(ARCADE, "gloaming_%s_%s.png" % (did, face))
                if os.path.exists(path2):
                    os.remove(path2)
        elif name == "card_back":
            out = snap(cover(im, 30, 42)).copy(); px = out.load()
            for x in range(30):
                for y in range(42):
                    if min(x, 29 - x) + min(y, 41 - y) < 3:
                        px[x, y] = (0, 0, 0, 0)                   # the corners cut at 45 degrees
            out.save(os.path.join(ARCADE, "card_parts", "back.png"))
        else:
            snap(cover(im, 118, 58)).save(os.path.join(ARCADE, "tiles", name[5:] + ".png"))
        done.append(name)
    here = os.path.dirname(os.path.abspath(__file__))
    subprocess.run([sys.executable, "-I", os.path.join(here, "gloaming_card_art.py"), os.path.join(ARCADE, "cards.png")], check=True)
    if redo_title:
        subprocess.run([sys.executable, "-I", os.path.join(here, "glimmerjack_title_card.py")], check=True)
    if redo_spells:
        subprocess.run([sys.executable, "-I", os.path.join(here, "gloaming_spell_art.py")], check=True)
    print("brought in %d of %d pictures" % (len(done), len(T)))
    if missing:
        print("not returned yet (these keep their stand-ins): " + ", ".join(missing))


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "import":
        bring_in(sys.argv[2])
    else:
        pack(sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "Glimmerjack_ChatGPT_Art_Handoff.zip"))
