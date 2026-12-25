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

## OPEN QUESTIONS FOR JARLEN (M1-M6 unblockers)
1. The five starting classes — names + fantasy (or want proposals?)
2. The keepsake/trinket list — items, effects, how many to offer?
3. Huntsman intro death: fully scripted (fires at a story trigger
   regardless) or does the player fight until they die?
4. The hub: what is this place (ruined chapel? hidden hollow?), and what
   functions live there (level-up, merchant, Rylmwalk anchor)?
5. Save system scope: single autosave, or 3+ manual slots (reference
   menu shows Load Game)?
6. Publish target: Steam first? itch demo first? — affects export +
   achievements/Steamworks work.
7. Narrative: does a script exist (acts, characters), or are we
   co-writing from placeholders?
