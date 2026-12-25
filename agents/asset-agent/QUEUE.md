# QUEUE — 3D Assets (prioritized by the Manager; agent works top-down)

Working style: tasks may span MULTIPLE runs — record progress in
JOURNAL.md and resume cleanly. Concept art precedes meshing on new asset
types (see CHARTER).

## OPEN (in order)

### 1. [SETUP] Verify/establish the asset toolchain (Manager-approved plan)
- Blender 4.3.2 is installed (/usr/bin/blender). Verify headless GLB
  export + Godot 4.8 import round-trip with a tiny test mesh.
- If Blender proves unusable here, fall back to enhanced procedural
  GDScript builders + CC0 textures and record the decision.
- Deliverable: capability note in JOURNAL.md. NO concept art needed for
  this one.

### 2. [UI ART] Menus, title screen, and HUD elements  << CURRENT WORK ORDER (concept phase) >>
- FIRST produce concept-art options per the handed-out references
  (Rylm1 title / Rylm3 pause): ornate gold framing, stone panels,
  constellation motifs, astrolabe emblem. Present palette/layout options
  for Jarlen to pick.
- THEN apply to: title/menu backdrops and framing, health/mana/stamina
  gauges (hud_gauge.gdshader), equipped-item slots, inventory panels
  (UIStyle + ui_panel.gdshader are the current hooks — improve them).

### 3. [TERRAIN] Realistic deep-forest flooring
- Muddy, dirty, UNEVEN, rocky and dangerous ground — untouched by
  humans for generations. Current floor is flat slabs (ground_mud
  shader): propose concept options (mud + leaf litter + rock outcrops +
  rut variation), then build displacement/noise-based uneven terrain
  patches or a triplanar ground material set for the first major map.
- Concept art to Jarlen first.

### 4. [TREES] Dark, tall, ominous pine array
- Concept options first (silhouette sheet: towering pines, wide canopy
  giants for the sandbox overhead, stumps of self-felled trees, fallen
  dead trunks, standing withered trees). Then build the array as reusable
  GLB/procedural variants — natural variety, correctly scaled to make
  the player feel small and alone. These also feed the boss-reveal
  vista and later maps.

### 5. [BOULDERS] Ancient mossy + cleaner boulder set
- Concept options first. 3+ variants each, resizable, for ridge-building
  and obstacles across the terrain.

### 6. [WATER] Realistic 3D river
- Concept options first (dark fast water, foam lines, depth tint,
  reflections). Then upgrade the river water plane (currently a flat
  translucent box) into a proper animated 3D water surface. Mind the
  compat/llvmpipe shader traps in the godot-project skill.

### 7. [PLAYER] The hooded scoundrel — real character model
- Concept options FIRST and this one is lore-critical: a ragged, hooded
  outcast/wastrel escaped from royal hunters; hard-lived, lean; hood up;
  and the signature detail — eyes that glow pale multicolored (the
  Rylmwalker mark). Present silhouette/costume/palette options, let
  Jarlen pick, then build the model (Blender GLB) to replace the current
  procedural knight (player_model.gd). Coordinate with the Manager
  before touching any player scripts — swap may need Manager-side glue.

## BELOW THE ORIGINAL CHECKLIST (Manager additions — do after 1-7)
- [VISTA] The Verdant Maw arrival shot: gargantuan moss-grown skull
  (mountain-sized), trees dwarfed on it, jaw drooling blood = Bloodfalls
  (see LORE.md).
- [RIVAL] The Huntsman rematch staging: narrow Cinderlean city streets,
  mounted, pistol + spear (see LORE.md).
- [CHARACTER] The First Rylmwalker: aged man, tattered filthy robes,
  ancient quirky wizard; optional Rylmwalker-duel boss (see LORE.md).
- [ZONE] The sunless, unchanging Capitol (late-game; environmental
  storytelling: the gaunt attendants).
- [HUB] The space between worlds: floating rock platforms, carved stone
  bridges, gardens, the massive crumbling tower; starfield void sky.
