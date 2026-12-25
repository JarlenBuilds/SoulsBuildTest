# QUEUE — Hephestus, Chief Architect & Research Lead (prioritized by the Manager)

## OPEN (in order)

### 1. [ROLE] Chief architect & research lead — establish the practice
- Research the role itself: what a "chief architect / research lead"
  does on a small game team — level design principles, layout theory
  (Souls-like grammar: interconnection, shortcuts looping back to
  landmarks, hub-and-spoke, ambush/vista placement, pacing, environmental
  storytelling through layout), and research methodology (which sources
  to trust, how to cite, how to turn findings into buildable specs).
- Deliverable: a concise OPERATING BRIEF in this folder
  (`agents/hephestus/OPERATING-BRIEF.md`) — your working doctrine for
  future level work, with cited sources. Commit on `agent/architecture`,
  attach a copy/summary in the chat message.

### 2. [LEVEL] Dark forest (introduction level) — engaging layout research + sketches
- Research engaging layouts for a linear-ish introduction forest level
  (RYLM's first playable area: the Huntsman stalks the player here, see
  agents/DESIGN.md + agents/LORE.md; level grammar must teach the player
  the Rylmshift/interact/danger language without tutorials).
- Then sketch 2-3 candidate map layouts (top-down, annotated with the
  intended player path, beats, ambush/vista placement, shortcut loops,
  and where the Huntsman's scripted-death intro (M5) fits).
- Attach ALL sketches to the chat message; hold for Jarlen's pick before
  any further detailing. Sketches live outside the repo (no-PNG rule) —
  e.g. /data/concepts/architecture/ — reference paths in JOURNAL.

### 3. [AFTER 1-2] Pathing & pacing research for implementation
- Movement/pathing design space for Godot 4.8: navigation, enemy patrol
  and pursuit patterns, level metrics (corridor widths, sightline
  distances) matched to our movement feel (heavy, armored — see the
  godot-project skill). Brief for Zeus to gate implementation work.
