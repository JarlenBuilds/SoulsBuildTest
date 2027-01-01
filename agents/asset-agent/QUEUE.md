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

### 1. [SETUP] DONE (2026-12-25) — Blender 4.3.2 → Godot 4.8 uncompressed GLB verified: dimensions, ground pivot, material and rendered orientation.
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

### 3. [TERRAIN] Realistic deep-forest flooring — BASE UNDERLAY **APPROVED** (Jarlen, Dec 25); forest integration awaiting gate review
- Jarlen's brightness verdict APPLIED and the base is now APPROVED: the
  corrected-after brightness lives as a dedicated production material,
  shaders/terrain_moss_underlay.gdshader (variant 2 extracted verbatim;
  header records the DESIGN.md rule: dark mood = external layers stacked
  on top, never crush the base shader).
- Jarlen's approval was the "looks much better / right kind of mixed
  terrain" verdict on the corrected comparison; the base_*.png probes
  are pixel-identical to that approved reference.
- RE-PRIORITIZED per Jarlen (Dec 25): the moss underlay is NOT the
  unblocker for the forest build — the terrain OBSTACLES are (trees,
  bushes, brambles, boulders as path-blocking walls). The forest-map
  integration and mood layers stay queued, but the immediate priority
  shifts to items 4/5 + brambles (see below) so Hephestus has real
  blocking geometry to design against and players can't just walk a
  straight line through the level.
- DONE (Dec 29 integration pass) — displaced moss banks, matching top collision and worn path in forest_map. READY FOR GATE REVIEW.
- DONE (Dec 30 texture pass) — forest litter, silt and grit variation. READY FOR GATE REVIEW: `/data/concepts/terrain/variance/review.png`.
- MANAGER-REVIEW: Zeus + Hephestus check x=112 route clarity and shimmer in motion; assess lane edges and crossing approach; playtest slopes and check Forward+ before the
  EXTERNAL mood layers (lighting control, fog, canopy shadows, detail
  overlays). Emission knob if it reads glowy: the 0.35 factor in
  terrain_moss_underlay.gdshader.
- Boards still live outside the repo (no-PNG-commit rule):
  /data/concepts/terrain/ (re-renderable via the two probes).
- Original brief: muddy, dirty, UNEVEN, rocky and dangerous ground —
  untouched by humans for generations. Current floor is flat slabs
  (ground_mud shader).

### 4. [TREES + OBSTACLE VEGETATION] Dark, tall pines + bushes + brambles — NOW THE PRIORITY (unblocks the forest build + Hephestus's design pipeline)
- **DONE Dec 27 — A/B/C mesh pass:** seeded spire, vault and snag in `agents/assets/forest_trees.gd`; four variants rendered and trunk clearance sampled. A–G mesh set complete, not integrated.
- **DONE Dec 26 — obstacle blocking mesh pass D/E/F/G** in `agents/assets/forest_obstacles.gd`; E/F/G amendments passed Zeus + Hephestus review, cleared for route placement.
- **MANAGER-REVIEW:** Zeus + Hephestus to assess B's broad crown for pine identity and C's night contrast. Check traversal, Forward+ E/F fog at 40 m and dense-stand performance before final placement. Next open art item: 5, boulder concepts.
- **APPROVED BY JARLEN (Dec 26).** A–G silhouette set approved in full.
  Aphrodite clears to **start MESHING on her next scheduled activation**
  (no early fire requested).
- Concept sheet A–F: `/data/concepts/vegetation/forest_review.png`
  (commit a0fe74d); amendments A–G + fog: `/data/concepts/vegetation/
  r2{,_fog}_review.png` (commit 2dc9725).
- Build order on mesh: **obstacle blocking set first** (F thorn brake, E
  holly, G bracken, D windfall — the routing walls), then the tree array
  (A spire pines irregularly spaced, B vault pines, C snag landmark).
  Reusable GLB/procedural variants, natural variety, scaled so the
  traveller feels small and alone.
- Mesh-build requirements carried over from the gate: F thorn sealed
  (NEVER a gap) and visibly spikier+darker than E at range; E holly in
  broken runs; G passable-but-hiding ~1.3m; A spacing irregular; lane
  edges defined by the ground layer, not trunk count.
- Confirm E-vs-F legibility under ACTUAL map fog as a production gate
  (the 9/40m sheet simulates it).
- This unblocks Hephestus's item 2 (Dark Forest layout sketches).

### 5. [BOULDERS] Ancient mossy + cleaner boulder set — CONCEPT APPROVED Dec 27 (Jarlen)
- DONE (mesh pass Dec 28) — resizable A/C + exposed B, matching collision and review probe in `agents/assets/old_stones*` and `probe_old_stones.gd`. READY FOR GATE REVIEW; no placement.
- MANAGER-REVIEW: Zeus + Hephestus check ridge joins, B silhouette and C climb cue; show renders to Jarlen before placement. Test player traversal and Snag Gap sightline on eventual layout.
- DESIGN INSTRUCTION: build as WIDE RESIZABLE 3D MODULES — overlapping
  composable terrain pieces (Elden Ring style), not one—off boulder props.
— Routing constraints: A gapless varied ridges ≥1.6m; B exposed at
  turns; C moss sides + exposed treads ≤0.8m, decorative C behind A
  outside Snag Gap sightline.
- PRODUCTION GATE: Jarlen wants rendered views of 3D meshes before
  any map placement.

### 6. [WATER] Realistic 3D river
- DONE (asset pass Dec 28) — Jarlen picked C. Animated `agents/assets/whitewater.gd` and shader READY FOR GATE REVIEW; no map placement.
- DONE (Dec 29 visual revision) — log spans dry banks; five individually sized, angled and shaded stones as alternate. READY FOR GATE REVIEW.
- MANAGER-REVIEW: Zeus + Hephestus check route clarity against foam in `/data/concepts/river/r2_{log,clearance,stones,approach}.png`. Retain hazard, fit flat walk collider and test traversal after approval. Terrain texture variation addressed under item 3.
- Concept options first (dark fast water, foam lines, depth tint,
  reflections). Then upgrade the river water plane (currently a flat
  translucent box) into a proper animated 3D water surface. Mind the
  compat/llvmpipe shader traps in the godot-project skill.

### 7. [PLAYER] The hooded scoundrel — real character model (+ ALL 5 starting classes)
- DONE (concept pass Dec 28) — A Hedge Runner / B Rust Mantle / C Ash Pilgrim in `/data/concepts/scoundrel/studies.png`.
- DONE (static mesh pass Dec 29) — Jarlen approved concept B Rust Mantle (Dec 28 via Zeus); C reserved.
- **DONE (r5 natural-face & deep-shadow hood rework Dec 31) — READY FOR GATE REVIEW:** Addressed Jarlen's r4 uncanny-recessed-face feedback in `agents/assets/rust_mantle.py` → `agents/assets/rust_mantle.glb` (46,160 tris, **28-bone humanoid + cloth `Skeleton3D`**), preserving approved r3/r4 adult head/hood proportions, fluid rig deformation, and wrist/boot clipping fixes: (1) **normal human head/face geometry** — smooth 44-ring continuous neck→jaw→face→cranium loft (fixed r4 neck/chin pinch), subtle natural facial contours (removed 2 cm orbital craters, skeletal cheek hollows, and floating sclera/eyelid lumps); (2) **deeper, smooth 3D shadow concealment** — replaced blotchy painted AO/catchlights with a continuous hood-depth shadow falloff (lower-face median lum 47.0 → 34.0 vs r4, real 3D depth without flat 2D black) + slightly deeper brow overhang and inner wool cavity; (3) **piercing Rylmwalker eyes** (`Emission Strength = 1.15`) cleanly set in the shadowed orbital plane. Renders at `/data/concepts/scoundrel/r5_{mantle,hood,details,rig_pose}.png` (chat-delivered, not committed).
- **SCOPE (Jarlen via Zeus, `c6ca911`):** Item 7 is NOT COMPLETE until renders exist for ALL 5 starting classes (see `agents/DESIGN.md`):
  1. **Fugitive (Rust Mantle)** — r5 natural-face & deep-shadow rework READY FOR GATE REVIEW.
  2. **Apprentice (C / Furnace Smock)** — **DONE (rigged 3D mesh pass Jan 1) — READY FOR GATE REVIEW:** `agents/assets/furnace_smock.py` → `agents/assets/furnace_smock.glb` (57,678 tris, **28-bone humanoid + smock `Skeleton3D`** sharing all 23 core humanoid bones with `rust_mantle.glb`, 8 PBR materials: quilted canvas, boiled leather, forged iron, oilcloth hood, hood lining, shadow skin, cyan/gold emissive Rylmwalker eyes). Built directly from Jarlen's approved Concept C: knee-length oil-darkened quilted forge smock with deep 3D vertical channels & front walking slit, stiff riveted boiled-leather shoulder yoke, broad twin-buckle studded belt + hanging iron utility rings + rear-right pouch, weathered leather forearm bracers, buckled half-chaps, iron-toe forge boots, and structured peaked oilcloth hood with r5 natural-face deep 3D shadow cavity. Renders at `/data/concepts/apprentice/mesh_{turnaround,hood,details,rig_pose}.png` (chat-delivered, not committed).
  3. **Squire** (squire to a wandering knight) — concept pass OPEN (NEXT on next activation).
  4. **Bard** (minstrel of little renown) — concept pass OPEN.
  5. **Wretched** (pitiable wretch, abandoned at birth) — concept pass OPEN.
- MANAGER-REVIEW:
  - Fugitive r5: Zeus + Hephestus review `/data/concepts/scoundrel/r5_{mantle,hood,details,rig_pose}.png` (verify deeper shadow concealment, normal natural human face silhouette with no uncanny recesses, piercing cyan/gold eyes, and preserved r3/r4 proportions/rig/details) and relay renders to Jarlen.
  - Apprentice (Furnace Smock): Zeus + Hephestus review `/data/concepts/apprentice/mesh_{turnaround,hood,details,rig_pose}.png` (verify Concept C fidelity, silhouette distinction vs Fugitive, quilting/rivet/ring readability, peaked oilcloth hood + deep 3D shadow concealment, zero clipping, and 28-bone rig deformation) and relay renders to Jarlen. Next run: Squire concept studies.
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
  - **CONCEPT C (Overgrown Hollow) PICKED & DEFERRED (Jarlen via Zeus):** pushed down priority (not for current cycle; needs significant later expansion in size, scope, scale, and style). Concept probe `agents/assets/probe_verdant_maw.gd` + `verdant_maw_bone.gdshader` archived on `agent/assets`.
- [RIVAL] The Huntsman rematch staging: narrow Cinderlean city streets,
  mounted, pistol + spear (see LORE.md).
- [CHARACTER] The First Rylmwalker: aged man, tattered filthy robes,
  ancient quirky wizard; optional Rylmwalker-duel boss (see LORE.md).
- [ZONE] The sunless, unchanging Capitol (late-game; environmental
  storytelling: the gaunt attendants).
- [HUB] The space between worlds: floating rock platforms, carved stone
  bridges, gardens, the massive crumbling tower; starfield void sky.

### (BACKLOG, post-Dark-Forest-demo) Rylmshift visual UI/VFX art directions
- AFTER the first Dark Forest demo is done and the mechanic is ready to
  show off, produce visually distinctive art directions for each of the
  four Rylmshift effects (Life / Death / Substance / Spirit) plus the
  artistic flourishes each realm adds to the game world — so the shift
  reads as a SPECTACLE for players.
- PREREQUISITE: wait for Zeus to hand over Hephestus's 'Legend of Kane'
  spectral-shift VFX research (QUEUE item 6 on the architecture side):
  the real-world/spirit-world transition treatment is the reference
  language. Do NOT start this until that handoff + the demo milestone.
- Deliver as concept boards/options for Jarlen's pick per the standard
  concept-art-first gate.

### (BACKLOG, DIONYSUS Q2) HUD reflects the active Rylm (Jarlen verified, Dec 26)
- Grouped here with the other Rylm-based tasks (can wait until later).
- Adjust the HUD elements to carry VARIABLES per Rylm, alongside the
  edged-HUD changes and the world changes from shifting Rylm: a per-Rylm
  indicator (color band / sigil / tint on the health ring or beside it)
  so the player can SEE which Rylm is active — plus a brief flash on
  shift.
- Source: Dionysus Q2 — `current_rylm` changes but the HUD is
  pixel-identical; new players can't tell they shifted.
- Coordinate with the Rylmshift visual directions above.

### (TERRAIN FOLLOW-UP) Hoof prints — high-poly mud texture (Jarlen, Dec 25)
- Cart-ruts DISCARDED. At the high-poly texture stage, bake HOOF PRINTS
  into the mud to tease the Huntsman's mounted scale before the player
  ever sees him (environmental storytelling). See agents/DESIGN.md
  "FOREST / LEVEL DESIGN" and the Huntsman section.
