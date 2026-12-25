# UI concept round 2 — STYLIZED variants on Concept A (Astrolabe Court)

Jarlen approved A as the base and asked for MORE astral style and richer 3D
rendering — "the current boards are the floor, not the ceiling." These four
boards re-run A with the stylization dialed up in different directions, each
diffed against the actual reference shots (`references/rylm1-3.webp`).

All boards are **buildable by construction**: each PNG was rendered as a live
Godot 4.8 Control layout at 1600x900 via `scripts/probe_ui_boards_r2.gd`
(Xvfb + llvmpipe harness). Four new drop-in canvas shaders in
`../shaders/` (r2_orrery, r2_galaxy, r2_courtframe, r2_starmap), all within
the llvmpipe budget (≤3 loops, ≤2 noise octaves). Palette unchanged
(art-direction.md). Vision-verified per board; headless gate clean.

---

## A1 — GILDED ORRERY  `stylizedA1_gilded_orrery.png`
**Push: emblem depth.** The flat astrolabe becomes a tilted 3D orrery:
perspective-squashed elliptical rings with strong near/far depth grading
(near arcs bright + thick, far arcs faint + thin), planet beads orbiting
each ring, haloed studs on the outer carrying ring, a teal comet with a
long tail sweeping an elliptical orbit, nebula core glow.
**Reference diff:** rylm1's astrolabe had materiality; ours was flat ink.
**Implementation.** One new shader (`r2_orrery.gdshader`) behind the
logotype — same drop-in pattern as `ui_concept_astrolabe.gdshader`.
Everything else (menu panel/frame/streak) unchanged from round-1 A.

## A2 — GALAXY CAGE  `stylizedA2_galaxy_cage.png`
**Push: astral interior.** The astrolabe cages the Realm Tear itself: a
swirling spiral galaxy (indigo/magenta/cyan arms, white-gold core,
twinkling disk stars — the exact rylm2 portal language) inside glowing gold
cage rings, one tilted in perspective. Reads as "the menu frames a living
window into the planes."
**Implementation.** One new shader (`r2_galaxy.gdshader`), same slot as
the astrolabe. Cheap (arm math is sin-based, no fbm).

## A3 — COURT OF WINGS  `stylizedA3_court_of_wings.png`
**Push: full-illustrated ornament, closest to rylm1.** The whole screen
gets gilded furniture: a heavy carved frame band with flowing interlaced
scrollwork ribbons, WINGED hooded figures seated at the top corners
(fanned feather arcs + halos), a central celestial emblem on the top band
with sparkle studs. Menu moved LEFT of the logotype per the reference
layout (logotype + astrolabe right-of-center).
**Implementation.** One new full-screen overlay shader
(`r2_courtframe.gdshader`, transparent center window — sits over any
world backdrop; also reusable as pause/inventory furniture).

## A4 — VOID ASTROLABE  `stylizedA4_void_astrolabe.png`
**Push: maximum stylization.** The world drops away entirely: near-black
void with a faint nebula wash, dense twinkling star field, gold-dust
motes, and a mapped CONSTELLATION with hairline connectors. The giant
gilded orrery (r2_orrery at 660px) sweeps behind the logotype; the menu
is bare gold rows on the void with a hairline slot on the selected row.
The most "astral chart" of the four — the UI itself becomes the sky.
**Implementation.** One new background shader (`r2_starmap.gdshader`,
replaces `title_bg.gdshader` for this variant) + r2_orrery. No new widgets.

---

## Art Lead notes
- A1 and A2 are emblem-swap upgrades: minimal integration risk, they can
  even be combined (orrery rings AROUND a galaxy core — say the word).
- A3 is the biggest lift but the only one that answers rylm1's FULL-bleed
  gilded illustration directly; its frame shader would also elevate the
  pause/inventory screens as a family.
- A4 is the boldest tone shift — least "Souls menu", most "Rylm identity".
- These share the round-1 open questions: bundled serif font (the single
  highest-impact upgrade remaining — gold letter-spaced caps), and the
  3D background scene behind the frame (currently title_bg's painted
  ruins; a real SubViewport vista could slot behind A3's window later).
