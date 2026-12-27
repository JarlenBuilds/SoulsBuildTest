# TO FIX BOARD (internal)

Cross-agent ledger of concerns to resolve during deep code/mesh work.
Entries here are NOT bugs for immediate action — they're design
questions and feel issues we debate and settle before locking in the
relevant system. Add, debate, resolve; mark RESOLVED with what was done.

---

## 1. Knockback / damage-response feel (from Q1, Dionysus)
- **Source:** Q1 — player melee cannot land on aura enemies; damage
  knockback flings the player ~5m (1.77m -> 6.5m), out of strike reach.
- **Context (Jarlen, Dec 26):** the proper game will NOT use damage
  auras — damage comes through attack hitboxes on weapon swings and
  attack patterns. Knockback STAYS as a useful tool; the aura was a
  sandbox stand-in.
- **Jarlen's suggested fix (Elden Ring inspired):** add a "Damage"
  player animation that does not knock back so hard, instead CANCELS the
  player's current animation; if the player was airborne or mid-attack,
  cancel that too and play a separate "falling over" animation.
- **Status: OPEN — internal debate on best approach.**

## 2. Non-ground attacks (jump + plunging) (from Q3, Dionysus)
- **Source:** Q3 — the first attack click after spawn/jump is swallowed
  by the `is_on_floor()` gate; airborne attacks are rejected with no
  feedback.
- **Scope (Jarlen, Dec 26):** work on the CODE, ANIMATION and STYLE of
  non-ground-based attacks — jump attacks and plunging attacks — as a
  proper system, not just an input-queue patch.
- **Status: OPEN.**

## 3. (placeholder — add future fix-group items here)