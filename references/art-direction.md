# Rylm art direction (from Jarlen's three reference shots, Dec 2026)

## The three references
- **Rylm1** = title screen. **Rylm3** = pause/character screen (UI language).
- **Rylm2** = the Realm Tear look (world visual language).

## Palette
- Stone charcoal `#201A14` (panel bg), warmer `#1F1811` center.
- Gold linework `#C9A959` / bright gold `#ECD28F` / dim gold `#7A6138`.
- Teal-cyan accent `#70D6E0` (selection streak, mana numbers).
- Pale chalk text `#EBE6D1`, neutral grey `#8C8573`.
- Galaxy tones for tears/magik: indigo `#1A0B4D`, magenta `#8C33B8`,
  cyan `#2A6BD9`, white-gold core `#FFEBAA`.

## UI language (menus: title/pause/inventory)
- Panels: charcoal-stone grain, thin double gold border, tiny gold
  four-point star studs at corners, constellation dots across the top
  band (implemented in `shaders/ui_panel.gdshader` + `UIStyle.backdrop()`).
- Text: gold serif ALL-CAPS with wide letter-spacing (UIStyle.header
  inserts hair spaces). Values right-aligned white; mana values cyan.
- Selected entry: bright gold + `»` arrow + **teal underline streak**
  (`shaders/ui_streak.gdshader`, shimmering).
- Footer: control hints (▲▼/✕/⭕ style) bottom-left, version bottom-left.
- Logotype idea: cracked gold letters with a lightning strike through
  them + astrolabe emblem (future title screen).

## World visuals (build on this)
- Gothic ruins, misty valleys, distant floating spires, starfield +
  nebula skies, lone knight silhouettes, campfire embers.
- Realm Tear = tall jagged shard/starburst; molten orange-gold rim
  throwing embers; interior = swirling spiral galaxy (indigo/magenta/
  cyan + white-gold core); ribbon of light pours from the lower point
  into a glowing galaxy-tinted pool on the floor with pulse rings.
  Implemented: `shaders/tear.gdshader`, `shaders/tear_pool.gdshader`,
  `reality_tear.gd` (pool + violet light + ember particles).

## Choices made
- Everything is shader-drawn (no texture packs) to keep the repo light
  and consistent with the procedural aesthetic; asset packs optional.
- Effigies reuse the tear shader at small scale (small shards).
