# Font research — Greek/Roman mythos serif for the Rylm UI (Manager, Dec 25 2026)

Brief from Jarlen: serif font, "a lot of pointed edges", Greek mythology
inspiration. All candidates are **SIL OFL 1.1** — safe to bundle in the
game (ship the .ttf + OFL.txt in `fonts/`, credit in a LICENSE/FONTS note).
Specimen board: `references/font_specimens.png` (rendered in our palette —
charcoal bg, gold caps, letter-spaced; Greek line in teal). TTFs on
Google Fonts; direct raw links below.

## Recommendation

1. **CINZEL (primary pick — titles, menus, buttons).** First-century
   Roman inscription letterforms (the Trajan style) — this IS the
   classical Greek/Roman carved-stone look. Thin sharp serifs, pointed
   apexes on A/M/N/W/V, letter-spaced caps are gorgeous in gold.
   Variable font, weights 400–900 (400/700/900 static instances also on
   Google Fonts). English/Latin only — no Greek glyphs.
   https://fonts.google.com/specimen/Cinzel
2. **CINZEL DECORATIVE (sparingly — the logotype / one-off headers).**
   Same skeleton as Cinzel but with added pointed/spurred flourishes —
   literally the "lots of pointed edges" ask. Bold + Black only; too
   ornate for menu rows, ideal for the RYLM logotype over A4's void.
   https://fonts.google.com/specimen/Cinzel+Decorative
3. **GFS DIDOT (if we want REAL Greek text in-game).** By the Greek Font
   Society (Didot's 1805 Greek typeface, the standard of Greek
   publishing). The ONLY candidate that renders actual Greek glyphs —
   our specimen test confirmed the others produce tofu boxes. If we ever
   carve Greek inscriptions into relics/tears/menu flavor, this is the
   one. Latin matches Palatino. Single Regular weight.
   https://fonts.google.com/specimen/GFS+Didot
4. **Cormorant (body text / item descriptions, if needed).** Sharp,
   delicate high-contrast serifs, weights 300–700, reads well small.
   Not inscription-style — a utility companion to Cinzel, not a rival.
5. Runners-up (fine but beaten): **Marcellus** (flared Trajan-style, one
   weight, softer than Cinzel), **Forum** (Roman inscription, one
   weight, sparser), **EB Garamond** (bookish, not pointed).

## Proposed usage in the game
- Logotype "RYLM" + subtitle: Cinzel Decorative Bold.
- Menu rows / headers / class names: Cinzel 400/700, letter-spaced caps,
  gold #C9A959, selected row bright gold #ECD28F.
- In-world Greek inscriptions (relics, Reality Tear shrines, the tower):
  GFS Didot — real Greek, and its Didot sharpness matches the frame.
- Body/description text (item tooltips, trinket text): Cormorant 500 or
  default font until readability is playtested.

Note for implementation: Godot 4.8 bundles fonts via a `FontFile`
resource; keep the OFL.txt next to the .ttf in `fonts/` in the repo.
