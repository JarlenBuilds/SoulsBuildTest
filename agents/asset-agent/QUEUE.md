# QUEUE — 3D Assets (prioritized by the Manager; agent works top-down)

Working style: tasks may span MULTIPLE runs — record progress in
JOURNAL.md and resume cleanly. Concept art precedes meshing on new asset
types (see CHARTER).

## OPEN (in order)

> ITEM 2 STATUS (Dec 25, Assets Agent, round 3): Jarlen's two review fixes
> DONE — creator text/padding professionalized (bigger fonts, 34/24px
> panel margins, no clipping) and HUD gauge restyled in the A4
> void-astrolabe family (gilded studded ring, gold hairlines, starlight
> in drained regions; uniform API unchanged). Committed 4ab1063 on
> agent/assets. Screenshots r3_creator / r3_hud_full / r3_hud_drained in
> agents/asset-agent/concepts/ui/final/. Title screen untouched
> (approved). Awaiting Jarlen's verdict on gauge ornament density at
> gameplay distance. Details in JOURNAL.md.
>
> PRIOR STATUS (Dec 25, Assets Agent): REAL-UI PASS DONE — A4 title
> (void + constellation + TIME-animated rotating orrery behind the
> logotype), trimmed A3 gilt border on settings/creator/pause/inventory,
> fonts live on every surface incl. HUD. Committed 9a9fce4 on
> agent/assets. Screenshots: agents/asset-agent/concepts/ui/final/
> (7 PNGs). Needs Jarlen's in-editor look at title layout + frame weight.
> Details in JOURNAL.md; remaining open items below are unchanged.

### 1. [SETUP] Verify/establish the asset toolchain (Manager-approved plan)
- Blender 4.3.2 is installed (/usr/bin/blender). Verify headless GLB
  export + Godot 4.8 import round-trip with a tiny test mesh.
- If Blender proves unusable here, fall back to enhanced procedural
  GDScript builders + CC0 textures and record the decision.
- Deliverable: capability note in JOURNAL.md. NO concept art needed for
  this one.

### 2. [UI ART] Menus, title screen, and HUD elements — NEXT PASS: REAL UI
- ROUND-2 PICK LOCKED (Jarlen, Dec 25, recorded in agents/DESIGN.md):
    - **A4 (Void Astrolabe) = the general menu layout.**
    - **A3's gilded border extends to ALL in-game UI surfaces** (pause,
      inventory, settings, anywhere in-game UI appears) — but DROP the
      corner winged figures, the curved corner edges, and the icon
      between them (Jarlen: they look out of place). The rest of the
      scrollwork/frame is loved.
    - **Fonts chosen** — see `references/fonts-research.md` (Manager's
      research; specimen board `references/font_specimens.png`; TTFs +
      OFL licenses ready in `references/fonts/`): **Cinzel** (caps/menus),
      **Cinzel Decorative** (logotype), **GFS Didot** (real Greek
      inscriptions — the only font with Greek glyphs), **Cormorant**
      (body text). Bundle via Godot FontFile resources, keep the OFL.txt
      next to the .ttf.
- NEXT TASK — Jarlen's review feedback on the real-UI pass (Dec 25):
    1. **Title screen: APPROVED AS-IS** ("looks perfect" — well done).
    2. **Character creator: loved, but text needs work** — larger text,
       and more padding/margin from the container edges; text is
       clipping into the sides of the boxes and looks untidy. Small
       movement, just enough to look professional.
    3. **Health / Stamina / Mana gauges: too basic** — restyle them
       flashier, using our current art direction (A4 void-astrolabe
       family: gilded rings, haloed studs, starlight) as the style
       reference. This is the ArtLead's UI language applied to the
       resource gauges.
    4. Deliver as before: live screenshots, attached in the chat
       message.
- BACKLOG (BOTTOM of the whole queue — after items 3-7 terrain/trees/
  boulders/water/player; next development cycle. The UI art style is
  otherwise DONE): title-screen background star polish — stars more
  SPHERICAL, a twinkle effect, and nebula clouds around them for color
  contrast against the stars.
- Historical: round-1 boards and round-2 stylized variants live in
  agents/asset-agent/concepts/ui/ (+ round2/), rationale in their
  READMEs.
- DELIVERY RULE from Jarlen (standing, effective now): **ATTACH THE
  IMAGES to your messages.** Anything you want Jarlen to review —
  concept boards, renders, diffs — must be attached/present in the
  message itself, not only described in text. A text description without
  the image is an incomplete delivery.
- WORKSPACE RULE from Jarlen (Dec 25): **do NOT commit review PNGs /
  concept-board images into the repo** — all round-1/2/final board PNGs
  were purged to reclaim workspace (git history keeps them). Deliver
  images via the chat message; the repo keeps code, shaders, harnesses,
  and READMEs only.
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

### 3. [TERRAIN] Realistic deep-forest flooring — C MOSS CARPET APPROVED; VERIFICATION PASS DONE (Dec 25, commit 7a33583)
- Boards live outside the repo (no-PNG-commit rule):
  /data/concepts/terrain/terrain_{a_mire_litter,b_rock_root,c_moss_carpet,d_cart_ruts,d_tracklevel}.png
  — re-renderable via scripts/probe_terrain_concepts.gd.
- VERIFICATION PASS DONE (Dec 25, awaiting Jarlen's verdict — gate for
  production): the board's black areas were diagnosed as CRUSHED SHADING,
  not missing coverage (moss albedo floor 0.055 vs ground_mud's readable
  0.21; ~11 m damp-hollow patches driven to 0.03 albedo; gameplay ambient
  0.10@1.0 crushes any pure-lit albedo — old ground hit max RGB 17-23
  under real gameplay lighting). Fix is all shader-side in
  terrain_concept.gdshader variant 2: readable-band albedo, fewer/
  sheened hollows, dim EMISSION readability floor (col*0.35) — scene
  lighting untouched. Verified via scripts/probe_terrain_moss_verify.gd
  at true gameplay lighting + camera angles; after shots reach max RGB
  102-104 with moss texture/relief/hue readable in deep shade, night
  mood intact. BEFORE/AFTER screenshots for Jarlen:
  /data/concepts/terrain/vc_{gameplay,deepshade,closeup}.png and
  vc_after_{gameplay,deepshade,closeup}.png.
- NEXT (on Jarlen's approval of the verification pass): implement C
  (Moss Carpet) across the forest floor. Replace forest_map.gd floor
  slabs with displaced ground and the fixed moss material.
- Original brief: muddy, dirty, UNEVEN, rocky and dangerous ground —
  untouched by humans for generations. Current floor is flat slabs
  (ground_mud shader).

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
