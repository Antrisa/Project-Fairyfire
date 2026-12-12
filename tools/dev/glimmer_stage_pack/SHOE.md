# Glimmerjack • Front-facing shoe

Only the player's cards leave this shoe. Dealer cards start beneath the dealer's free hand. The demo uses a scripted opening, with 52, 51, 51, 50 and 50 cards shown before and after each draw.

## Art

- Use shoe.png as the static full sprite, or shoe_levels.png as 12 frames stacked vertically, full to nearly empty. Each frame is 68 × 44 with transparent padding. Keep nearest sampling and whole-pixel positions.
- The mouth is centered at (34, 39) from the top left, or (0, 17) from center. This replaces the angled release offset. The preview centers the sprite at (394, 174) in a 640 × 360 viewport.
- For the dynamic atlas, use frame = clampi(roundi(11.0 * (1.0 - float(remaining) / maxi(1, capacity))), 0, 11). The preview refreshes at the cut before the shoe runs empty.

## Deal motion

Use deal_route.gd for the two paths. It has no dependencies. The demo enumerates the opening draws in first_deal.gd. In a live hand, get player ownership from the deal event for each card, including hits and splits. Dealer draws and hole-card reveals leave the player pile unchanged. Read the true remaining count from the player pile so replaying an animation cannot subtract another card.

~~~gdscript
const Route := preload("res://art/arcade/felt_fx/deal_route.gd")

# Inside the animation draw callback, age is in seconds.
var p := Route.pose(is_player_draw, age, landing_center, shoe_center, dealer_fingers)
if p.w > 0 and p.w < 42:
    canvas.draw_set_transform(Vector2(p.x, p.y), p.z)
    canvas.draw_texture_rect_region(cards, Rect2(-15, -p.w / 2, 30, p.w), Rect2(0, 378 - p.w, 30, p.w))
    canvas.draw_set_transform(Vector2.ZERO)
~~~

When p.w reaches 42, use the full card renderer centered at (p.x, p.y) with rotation p.z in radians. The sample turns face-up cards between 0.19 and 0.415 seconds and lands at 0.43 seconds. The hidden dealer card stays face down until reveal. Draw the dealer sprite over her emerging cards. The illustrated card back uses row 8 of the 30 × 42 card atlas.

For the preview cast order, Route.release_point(index, anchor) returns the resting fingertip position. For a different animation or cast order, pass the appropriate fingertip position directly. The preview keeps the Piper's instrument hand occupied.

The full standalone demo also includes the matching Felt.SLOT constant and the updated showcase. If retaining an older felt.gd, set its SLOT to Vector2(0, 17) wherever that constant is used.
