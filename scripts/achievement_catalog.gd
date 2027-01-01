extends RefCounted
## Ordered as in Steamworks. IDs are permanent. Names, rules and art are shared
## with the Grimoire, the Steam CSV exporter and the badge renderer.
const SECRET := "GJ_TABLE_TURNS"
const GOALS := {
	"GJ_FIRST_GOLD": ["First Taste of Gold","Win your first hand.","tiles/gold"],
	"GJ_BACK_UNDER": ["Back Under","Go over your limit, rescue the hand with Flip and win.","tiles/spell_flip"],
	"GJ_TABLE_TURNS": ["The Table Turns","Finish a hand at exactly −21.","tiles/charm_shadow"],
	"GJ_DOUBLE_TROUBLE": ["Double Trouble","Split a pair and win both hands.","tiles/wager_pair"],
	"GJ_BETTER_TOGETHER": ["Better Together","Earn a bonus from a Patron copied by Echo Bell.","patrons/echo_big"],
	"GJ_NAME_RECLAIMED": ["Name Reclaimed","Defeat Queen Aurelith in Classic.","tiles/charm_royal"],
	"GJ_WRONG_WAY": ["Wrong Way!","Use False Trail when the riders are one deal away.","tiles/charm_false_trail"],
	"GJ_OUTRUN_HUNT": ["Outrun the Hunt","Escape the Wild Hunt.","patrons/horn_big"],
	"GJ_AFTER_HOURS": ["After Hours","Clear four dealers in one Free Play run.","tiles/charm_seal_moon"],
	"GJ_HOUSE_FOLDS": ["The House Folds","Clear eight dealers in one Free Play run.","patrons/lonelyking_big"],
	"GJ_HOLD_NERVE": ["Hold Your Nerve","Win a hand with a total of 14 or less.","patrons/heron_big"],
	"GJ_STEAL_SEVEN": ["Steal Her Seven","Use Switch to take the dealer’s 7, make 21 and win.","tiles/wager_seven"],
	"GJ_FULL_SPELLBOOK": ["Full Spellbook","Cast four different spells in one hand and win it.","tiles/pack_spell"],
	"GJ_ROYAL_MATCH": ["A Royal Match","Let the Matchmaker turn an opening King and Queen into a natural 21.","patrons/matchmaker_big"],
	"GJ_TABLE_FOR_ONE_LESS": ["Table for One Less","Feed the Hungry Mimic a Patron and its slot.","patrons/mimic_big"],
	"GJ_HARE_RAISING": ["Hare-Raising","Win with Moon Hare paying at least ×3.","patrons/moonhare_big"],
	"GJ_POT_OF_GOLD": ["Pot of Gold","Win with a Gilded card bearing a Rainbow Seal.","tiles/charm_seal_red"],
	"GJ_GRAND_GESTURE": ["A Grand Gesture","Earn at least 1,000 gold in a single deal.","tiles/spell_tithe"],
	"GJ_THREE_OF_A_KIND": ["Three of a Kind","Win a run with each of three different starting decks.","tiles/wager_trio"],
	"GJ_OATHKEEPER": ["Oathkeeper","Escape the Hunt on Oath 6, The Boss’s Due.","tiles/wager_royal"],
}
