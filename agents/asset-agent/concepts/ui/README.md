# UI concept round — 4 directions (for Jarlen's pick)

All boards are **buildable by construction**: each PNG was rendered as a live
Godot 4.8 Control layout at 1600x900 via `scripts/probe_ui_boards.gd`
(Xvfb + llvmpipe harness) using our real shaders. Nothing is painted fantasy.
Current-UI reference captures (what exists today): see the journal entry;
they were shot the same run via `scripts/probe_ui_current.gd`.

Palette locked from `references/art-direction.md` (stone charcoal #201A14,
gold #C9A959/#ECD28F/#7A6138, teal #70D6E0, pale chalk #EBE6D1).

---

## Board A — ASTROLABE COURT  (ornate full-illustrated frame)
`conceptA_astrolabe_court.png`
**Rationale.** The Rylm1 reference vibe pushed to its ceiling: the astrolabe
is the identity. A large gold astrolabe emblem (rings, 8 spokes, star studs,
slowly sweeping arc) sits *behind* the logotype, and the menu lives in a
heavy arched stone frame with a constellation band across its top, corner
flourishes, and a stepped double gold border. Regal, ritual, "menu as relic".
**Implementation.** Two new drop-in canvas shaders (in
`concepts/ui/shaders/`): `ui_concept_astrolabe.gdshader` (one ColorRect
behind the logo — same pattern as `UIStyle.backdrop()`) and
`ui_concept_frame.gdshader` (drop-in replacement for `ui_panel.gdshader`
inside `UIStyle.backdrop()`; adds `arch` and `constellation` uniforms so the
same shader covers title/pause/inventory with tuned knobs). Menu rows,
streak, footer reuse existing `UIStyle` + `ui_streak.gdshader` unchanged.
**Cost.** Two extra small shaders; both within the llvmpipe budget (no fbm,
≤2 small loops).

## Board B — ETCHED STONE  (minimal, type-driven)
`conceptB_etched_stone.png`
**Rationale.** The opposite pole: the world *is* the frame. Background dimmed
to 45%, giant gold logotype center, a bare menu with no box — gold rows on
dark air, hairline rule, and the selected row gets a thin outlined slot +
teal streak. Reads fastest, ages best, cheapest to ship, and lets future
painted backdrops carry the mood.
**Implementation.** Zero new shaders: `title_bg.gdshader` at modulate 0.45,
`StyleBoxFlat` (1px gold border, 2px radius) for the selected-row slot,
`ui_streak.gdshader` unchanged. The current `title_screen.gd` layout only
needs the panel removed and the menu re-anchored center.
**Cost.** Lowest of the four.

## Board C — CELESTIAL CARDS  (character-creator direction)
`conceptC_celestial_cards.png`
**Rationale.** The creator as a "reading of the heavens": three floating
stone cards (APPEARANCE / PREVIEW / STATS) linked by a constellation dot
row, each card carrying faint tilted orbit lines, a star-speck field, and a
teal comet that circles it. The center preview card holds the existing 3D
SubViewport turntable under a small astrolabe. Most game-agnostic: the card
shader scales down to inventory panels and trinket/relic selection cards.
**Implementation.** One new canvas shader, `ui_concept_orbit.gdshader`
(card-shaped `ui_panel.gdshader` sibling; comet uses TIME for life at
runtime). Constellation connector row = 8 four-point-star Labels (or fold
into the shader). Everything else = existing UIStyle slots/swatches.
**Cost.** One new shader; comet + specks are cheap (2 hash cells).

## Board D — HUD + HOTBAR  (gameplay surfaces)
`conceptD_hud.png`
**Rationale.** Shows the family applied in combat: the **existing
`hud_gauge.gdshader`** rendered as-shipped in a mid-combat state (health
55%, one bolstered mana bar crackling, Rylm-tinted stamina), stone
equipment slots with our icon shaders, a blue-keyed spell slot, a
gold-framed boss bar with serif name plate top-center, the 3-slot consumable
hotbar bottom-center (R to consume), and the Rylm-status vignette (Life =
green edge glow) via `rylm_vignette.gdshader`.
**Implementation.** Everything on this board already exists except the boss
bar and hotbar, which are plain `Panel` + `StyleBoxFlat` + the gauge/icon
shaders we already run — no new shaders at all. This board is direction-
agnostic: A/B/C all inherit it as their HUD layer.

---

## Recommendation (Art Lead)
Pick **one menu language** from A/B/C — they are deliberately opposite ends
of the ornament spectrum (B < C < A). D is the HUD baseline and is not
mutually exclusive. My pick: **A for title/pause** (the astrolabe is the
franchise mark) with **C's card shader for inventory/creator** — they share
the constellation motif, so the family stays coherent — but B is the safest
if we want world backdrops to carry the mood.

## Open questions for Jarlen
1. Serif type: boards use the default Godot font. Do we ship a bundled serif
   (e.g. a free Cinzel/EB Garamond OFL)? Strongly recommended — the gold
   letter-spaced caps are half the reference's identity.
2. Menu layout: reference has the menu left of the logotype; boards center
   it. Preference?
3. Hotbar: 3 slots shown; how many consumable types are planned for M4?
