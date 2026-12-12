# Glimmerjack • Enchanted frame and seals

Copy the art/arcade/enchant folder into the Godot project's matching location. The art is independent of dealer choice. Use nearest filtering, lossless import, no mipmaps and normal alpha blending. The helper draws from a CanvasItem draw callback and does not change any gameplay state.

## Frame and sidebar

- frame.png is a transparent 640 × 360 overlay. Draw it after the outer panel and before the title, shortcuts and table. The table preview begins at (8, 28) with a 466 × 319 scene. The center rail runs at x = 479. Use the 640 × 360 logical viewport before window scaling.
- sidebar.png is a 150 × 323 background with two inset stat boxes, a recessed deck readout, fine purple brocade and a winged diamond. Preview origin is (484, 26). Call FX.sidebar(host.canvas, p) after host.panel(p) in _draw_side and before its text. This preserves the header and footer at nearby heights. Omit the existing horizontal rule at offset 66 to keep the gold inset visible.
- The script includes a 640 × 360 frame texture constant. Use host.canvas.draw_texture(FX.FRAME, Vector2.ZERO) at the canvas origin, or use the arcade viewport's local offset.

## Drawing an active finish

Each transparent atlas has 8 columns and 6 rows. It loops every two seconds at 24 frames per second, left to right, top to bottom. Use the clock in seconds. A short frame offset lets adjacent glints move independently. Pausing at frame zero keeps the identifying marks visible.

| Kind | Native frame | Placement |
| --- | --- | --- |
| spell | 132 × 19 | Full spell button, after the strip and before the label and charges |
| patron | 30 × 26 | Exact patron picture, inside the seat |
| portrait | 60 × 52 | Large patron artwork in a reward, shop or collection |
| tile | 118 × 58 | Large spell illustration |

Every size has rainbow, gilded, shadow and glass. A prism, crown, crescent and crystal distinguish them. Pass an empty seal and false for dark to leave an ordinary item untouched. The shadow flag can coexist with a colored seal. Draw the price, multiplier, hover tooltip and other text last. Leave the leftmost 18 pixels of a spell free for the seal. Use the original motif for a plain spell.

~~~gdscript
const FX := preload("res://art/arcade/enchant/enchant.gd")

# In _spell_button after drawing the bar art and before text.
FX.marked(cv, "spell", r, str(seals.get(id, "")), dark.has("spell/" + id), clock, n * 3, 1.0 if can else 0.45)

# In _patron_card after the picture, still inside the active transform.
var portrait_rect := Rect2(roundf(pic.position.x + 3), roundf(pic.position.y + 2 + bob), 30, 26)
FX.marked(cv, "patron", portrait_rect, "", dark.has("patron/" + id), clock, i * 8)
~~~

For a colored patron finish, replace the empty string in the second example with the actual patron finish. The reference logic supplies a dark flag for patrons and a separate seal dictionary for spells. The demo assigns sample finishes to both kinds of item. No new inventory, earning rules or save fields are assumed.

The helper accepts red or rainbow, gold or gilt or gilded, dark or shadow, and glass. It crops a shortened shop window around the center. Use the same destination rectangle as the art. The bitmaps include the markers, so skip duplicated legacy markers for affected items.

For exports with a restricted resource list, explicitly include the PNGs under art/arcade/enchant since the helper loads atlases by name.
