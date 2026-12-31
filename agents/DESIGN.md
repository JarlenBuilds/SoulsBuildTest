# RYLM — DESIGN DECISIONS (canonical; updated as Jarlen answers)

## UI DIRECTION (Jarlen, Dec 25 2026)
- Round 1: **Concept A (Astrolabe Court) approved as base** (D = HUD
  baseline). Round 2 delivered stylized variants A1-A4.
- **Round 2 PICK: A4 (Void Astrolabe)** — star-map void + constellation,
  giant orrery behind the logotype, bare gold menu rows. **A4 is the
  general layout** for menu screens.
- **A3's BORDER is approved for in-game UI surfaces** (pause, inventory,
  and anywhere in-game UI appears instead of a menu screen) — EXCEPT:
  the corner winged figures, the curved corner edges, and the icon
  between them are OUT (they look out of place). The rest of the frame
  (scrollwork ribbons, gilded banding) is loved and should extend.
- **ANIMATION CHALLENGE (not a demand):** animating A4's rings so the
  flat 2D shader reads as a rotating 3D astrolabe in 2D space would be
  amazing — worth attempting.
- **FONT: serif approved in principle** — pointed edges, Greek-mythos
  inspiration. Manager delivered research in
  `references/fonts-research.md` (+ specimen board
  `references/font_specimens.png`, TTFs + OFL licenses in
  `references/fonts/`). Recommendation: Cinzel for caps/menus, Cinzel
  Decorative for the logotype, GFS Didot for real Greek inscriptions,
  Cormorant for body text.

## THE PREMISE (from Jarlen, Dec 25 2026)
The player was born a **Rylmwalker** and is caught in the **Rylmhunt** —
a gruesome royal decree under which royal hunters patrol cities and
towns to seize anyone presenting as a Rylmwalker and drag them away,
never to be seen again. Nobody knows the fate of the captured.

## STARTING CLASSES (all represent the same character pre-capture)
Starting classes begin at **level 5** (+4 points over the base level-1
spread) — except the Wretched.
- **The Fugitive** — all-rounder, no great strengths. +1 Health,
  +1 Dexterity, +1 Might, +1 Stamina.
- **The Apprentice** — apprentice to a swarthy blacksmith. +2 Health,
  +1 Stamina, +1 Dexterity. **Costume APPROVED: C Furnace Smock**
  (Dec 28) — oil-darkened quilted smock, riveted leather shoulder
  yoke, twin-buckle belt, half-chaps.
  +1 Stamina, +1 Dexterity.
- **The Squire** — squire to a wandering knight. +2 Dexterity,
  +2 Might.
- **The Bard** — minstrel of little renown. +1 to each of the four Rylm
  stats (Life/Death/Matter/Spirit).
- **The Wretched** — pitiable wretch, abandoned at birth. **Level 1**,
  no bonus points.

## STARTING TRINKETS (choose one at character creation; ~10 options)
Most are one-time use:
1. **Bandage/Herb pouch?** — consumable granting 5 s of health regen.
2. **A tiny Mote** — grants 100 Motes.
3. **5 bullets** — musket pellets + black powder; guns consume
   ammunition from the bag (gun = weapon type, planned).
4. **A relic** — relics are accessed from Reality Tears, grant specific
   abilities, max 2 equipped at once. This one: makes the holder less
   likely to be seen (reduces enemy aggro range).
5. **An empty vial** — used to create reusable healing flasks (later
   implementation).
6. **A scrap of leather** — improves bag space (later implementation).
7-10. TBD — Jarlen is open to proposals (Manager drafting candidates:
   e.g. a hunter's whistle that confuses nearby enemies once, a spent
   Rylm candle granting brief Spirit-sight, a pawned ring granting
   bonus Motes on kill for the first rest, a stolen guard ration = one
   full stamina refill, a torn map fragment revealing one optional area
   on the map).

## TERRAIN DIRECTION (Jarlen, via Aphrodite, Dec 25 2026)
- Forest-floor concept pick: **C — Moss Carpet** (not the proposed
  A/C/B blend — the single treatment won).
- **Brightness verdict (Jarlen, Dec 25):** everything is still TOO dark.
  The CORRECTED after-shader brightness (corrected_after_*.png) is
  approved as the **BASE underlay**: terrain base should sit at that
  lighter level, with the dark mood coming from EXTERNAL layers — scene
  lighting control, fog, shadows, and texture/detail overlays stacked on
  top — not from crushing the ground shader itself.
- Cart-ruts: DISCARDED (Jarlen, Dec 25). Replace with **HOOF PRINTS**
  baked into the high-poly mud texture (at that stage) to tease the
  Huntsman's mounted size before he is ever seen.

## THE HUNTSMAN (first boss, forest map cliff edge)
- Kills the player **through real combat, never scripted**. The fight
  CAN be beaten → unique reward cutscene (and later, the Huntsman
  simply won't appear on revisit/NG+). Design intent: a challenging
  boss that kills most players — in the full release players do NOT
  have Rylmshift in the dark forest level.
- **Intro-map behavior (Jarlen, Dec 25):** the Huntsman hounds the
  player from beyond reach as scripted ambient events — a single musket
  shot then vanishing, a hunting horn that summons extra hounds — before
  the final ALONE confrontation.
- **Bear traps** tease his kit: traps damage/ensnare the player briefly;
  later he casts the same traps in his arena, and a trap-tripping player
  is "grazed" by a thrown spear. Develop with the enemies later in
  production.

## FOREST / LEVEL DESIGN (Jarlen verdict, Dec 25 2026)
- Obstacles (trees/bushes/brambles/boulders) build routing BEFORE space
  design — Hephestus correctly identified this.
- Lead-up: minor hunter + wolf encounters scatter the map; the Huntsman
  fight is ALONE. "Safe not peaceful" — intro sets pace/style; lead-up
  fights are challenging but not impossible (average player arrives at
  the Huntsman damaged, not killed). Lead-up enemies are EASIER: hounds
  and non-mounted hunters with basic combat logic.
- The Dark Forest is VAST and self-contained: no Verdant Maw aspects or
  vistas in the prologue (skull + Bloodfalls = the later Verdant Maw
  arrival).

### DARK FOREST MAP LAYOUT (Jarlen, Dec 28 2026 — BINDING, supersedes Hephestus proposals)
Hand-drawn by Jarlen. Hephestus: size and sketch against THIS layout
using the approved A–G vegetation vocabulary + A–C boulders. Route
vocabulary (see vegetation approval):
- **GREEN (critical path + 5 combat clearings):** main route network
  from spawn (left). Clearings host normal enemy encounters and
  scripted Huntsman ambush events. Path edges are walled with natural
  barriers (trees, thorn, holly, boulders) — the player CANNOT leave.
- **ORANGE (optional harder routes → challenge clearing):** branch from
  green clearings, require traversal skill (jump gaps, narrow thorn
  passes). Lead to an optional challenge clearing with a tougher fight
  and rewards.
- **PURPLE (hidden path → secret clearing):** hidden off the main
  route, revealed by attacking a bush blocking the path. Leads to a
  secret clearing with NO enemies, only consumable items on corpses.
- **BLACK (hoof prints):** bisect the route the player follows, barely
  visible past the traversable area — wide search pattern suggesting
  the Huntsman's mounted scale without showing him.
- **BLUE (river — C WHITEWATER APPROVED Dec 28):** cuts vertically through the map, bisecting green
  and orange paths. Player must traverse it via NATURAL CROSSINGS:
  flat rocky surfaces and fallen logs positioned at the bisection
  points. Not wadeable — a route obstacle that feels organic.
- **DESTINATION (right side):** past the river, the red rectangle = the
  cliff-edge Huntsman boss arena.

### Terrain detail layer (deferred)
- Ground base layer APPROVED with surface variation.
- FUTURE: 3D detail layer in 3 radius zones around the player (closest =
  highest poly leaves/grass/moss; furthest = lowest poly). Zeus writes the
  controlling LOD-zone code; Aphrodite produces the 3D ground textures.
  Deferred — not immediate.

### Map blockout pipeline (Jarlen, Dec 28 2026)
- **Hephestus POSITIONS the terrain assets** (D–G blocking, A–C trees,
  A–C boulders, whitewater river) inside the Godot project per Jarlen's
  binding layout diagram — duplicates, moves, adjusts to produce the
  general Dark Forest map layout. He needs project access with all assets
  in-tree.
- **Aphrodite** follows with visual clean-up and decorative additions.
- **Zeus** does final touches and coding.
- Hephestus's charter updated: he may now edit Godot scenes for layout
  blockout in addition to his existing research/docs role.

## VERDANT MAW VISTA (Jarlen, Dec 28 2026 — DEFERRED)
- Pick: C "The Overgrown Hollow" — tilted cranium, heavy moss/vines,
  dwarfed pines, stepped Bloodfalls. Needs LATER significant improvement
  in size, scope, scale, and style. Pushed down priority — not for
  current production cycle.

## THE HUB
Waking up on a **platform of rock floating in an endless starlit void**
spanning forever in all directions. Small platforms connected by
**elegant carved stone bridges**; some large enough for small gardens
of trees and plants; the largest carries a **massive crumbling tower**
— the tower is the hub.

## SAVE SYSTEM
**Autosave every time the player rests at a Reality Tear.** Needs: an
autosave icon, a warning when starting the game not to quit during
autosave, and the script for that purpose.

## PUBLISHING
**Steam page ideally.** Quality bar: a Steam-standard game. No
timeframe — the game takes as long as it takes.

## SCOPE NOTE (Jarlen)
M1-M7 is not a published game — it is a possible **Demo** after
cleanup of testing-era leftovers once the outlined slice is confirmed
working.

## STORY
Story beats: Jarlen will walk the Manager through them next; then a
physical lore/story document for the world gets written together.
