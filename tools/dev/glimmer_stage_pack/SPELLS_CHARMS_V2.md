# Animated spell bars for Glimmerjack

Copy art/arcade/spell_motion/ as a unit into the Godot 4 project. Use spell_bar.tscn for the background underneath each existing spell label. Position its origin at the top left of the bar. Leave the lettering and input handling on the original UI. Disable any previous background or shimmer for that bar, since these frames include the right-hand illustration and its effects.

Pick the spell in the inspector or call set_spell("echo") on the instance. Both switch and swap select Switch. Set playing to false to freeze. For a still version, set frame to 0 while paused.

To draw a bar directly, each PNG has a single column of 24 frames. The source rectangle is Rect2i(0, 19 * frame, 132, 19). Advance at 12 fps and wrap every two seconds. Use nearest filtering and integer placement. All backgrounds are opaque and text-free.

The static handoff importer cannot carry these frames. Use the supplied sheets or scene for the animation. The separate standalone test covered all 288 frames in Godot 4.7.2. Integration into the full game remains untested.
