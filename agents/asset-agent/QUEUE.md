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

### 2. [UI ART] Menus, title screen, and HUD elements — RE-OPENED
- Concept phase 1 DONE (see journal): 4 boards delivered. **JARLEN'S
  PICK (Dec 25, recorded in agents/DESIGN.md): Concept A (Astrolabe
  Court) approved as the base** — but he wants us to go **MORE
  STYLIZED**: more astral styles, more out of the 3D rendering.
  Current boards are the floor, not the ceiling.
- NEXT TASK: re-run the concept sketches **with A as the base**:
    1. Cross-reference against the actual reference shots, now in the
       repo: `references/rylm1.webp` (title), `rylm2.webp` (world visual
       language), `rylm3.webp` (pause/character UI). Use vision on them
       directly — don't rely on the palette notes alone.
    2. Produce a NEW set of stylized UI concept boards (several variants
       on A — vary how far you push the astral/3D stylization) for
       Jarlen's review.
    3. Deliver via the inbox thread as usual.
- DELIVERY RULE from Jarlen (standing, effective now): **ATTACH THE
  IMAGES to your inbox messages.** Anything you want Jarlen to review —
  concept boards, renders, diffs — must be attached/present in the
  message itself, not only described in text. A text description without
  the image is an incomplete delivery.
- After the stylized round is picked: apply the picked direction to
  title/menu framing, gauges, slots, inventory panels (UIStyle +
  ui_panel.gdshader hooks).

### MANAGER-REVIEW follow-ups noticed this run
- RESOLVED by Manager: the three reference shots are now in the repo at
  references/rylm1.webp (title), rylm2.webp (Realm Tear/world),
  rylm3.webp (pause/character). Diff future passes against them.
- Vision tooling on the asset box was broken (auxiliary.vision.model was
  empty) — fixed via config (provider openrouter, model z-ai/glm-4.6v).
  Worth confirming the fix sticks for future asset-agent runs.
- Serif font: current UI uses Godot's default font; bundling an OFL serif
  (e.g. Cinzel) would carry the reference's gold letter-spaced caps.
  Needs Jarlen/Manager decision before the UI implementation pass.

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
