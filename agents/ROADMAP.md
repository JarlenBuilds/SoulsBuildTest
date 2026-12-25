# RYLM — PRODUCTION ROADMAP (Team-Lead view)

Owner: Manager agent (team lead). Reports to Jarlen.
Team: Manager (systems/gameplay/UI code, integration, git) +
Lead 3D Assets Agent (art, concept-first, via agents/asset-agent).

## GOAL
A compiled, publishable build of Rylm: Echoes of the Planes — starting
with a polished vertical slice: title → character creation → dark forest
map → Huntsman scripted-death intro → hub awakening.

## MILESTONES

### M1 — Opening menu, polished
- [ ] Title screen art pass to reference quality (artist concept first)
- [ ] Menu features: Continue/New Game/Options/Exit equivalents,
      version + build stamp, controller prompts, settings persistence
      (FOV/brightness/volumes/controls saved to user://)
- [ ] Save-slot groundwork (Load Game greys out until saves exist)

### M2 — Character selector
- [ ] 5 starting classes (stats/prestige/starting kit — needs Jarlen's
      naming + vision)
- [ ] Starting trinket selection (keepsakes list — needs Jarlen's items)
- [ ] Concept art for classes/trinkets via asset agent → Jarlen picks
- [ ] Live preview window (SubViewport) shows the chosen class silhouette

### M3 — Into the forest
- [ ] Teleport flow: accept → cutscene placeholder → spawn in map
- [ ] Forest map laid out as a real LEVEL: critical path with loops,
      optional side pockets, 3-4 minor combat zones, 2-3 traversal
      challenges, item-teaching moments (first talisman, first
      consumable), natural-scenery gating (thorn walls, cliffs, rock
      ridges)
- [ ] Terrain/trees/boulders/water art from the asset agent queue

### M4 — Consumables & hotbar
- [ ] Consumable items (heal/mana/buff) consumed on R
- [ ] Hotbar UI (new items add to it; quick-slot cycling)

### M5 — The Huntsman encounter
- [ ] Cliff-edge arena art finalization
- [ ] Boss fight AI: mounted Huntsman (spear throws + pistol), tune so
      the intro death is nearly certain but the fight is readable
- [ ] SCRIPTED DEATH SEQUENCE: at a trigger (or on death), spear shot →
      character falls over the ledge (placeholder cutscene A); Huntsman
      trots over, peers — sees nothing (placeholder cutscene B)
- [ ] DESIGN QUESTION: forced death vs death-on-lose (see open questions)

### M6 — The hub
- [ ] Hub area art + layout (nature/function TBD by Jarlen)
- [ ] Wake-up sequence: character wakes in the hub; first gameplay
      anchor (Rylmwalk point = hub's Reality Tear)

### M7 — Publishable vertical slice
- [ ] Export presets (Windows/Linux), icon, splash
- [ ] Steam/itch build checklist, versioning, credits
- [ ] Playtest pass + fixes

## ANSWERED (Dec 25 2026 — see DESIGN.md for full detail)
1. Classes: Fugitive / Apprentice / Squire / Bard / Wretched — level 5
   (+4 pts) except Wretched (level 1). Premise: the Rylmhunt.
2. Trinkets: ~10, mostly one-time; 5 specified, 5 to draft for approval.
3. Huntsman: REAL combat kill, never scripted; beatable → unique
   cutscene; design intent = kills most players; no Rylmshift in forest
   at release.
4. Hub: floating rock platforms in an endless starlit void, carved stone
   bridges, gardens, and a massive crumbling tower = the hub.
5. Saves: autosave on Reality Tear rest + autosave icon + quit warning.
6. Publishing: Steam, quality bar high, no timeframe.
7. Story: Jarlen walks the Manager through beats next → lore doc.

## NEW OPEN QUESTIONS (blocking nothing yet)
- Trinkets 7-10: Manager drafts candidates for Jarlen's approval.
- Rylmhunt intel: what do the captured Rylmwalkers become? (drives
  later-act enemies and the story doc)
