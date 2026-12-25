# QUEUE — Dionysus, Head Tester & Marketer (prioritized by the Manager)

## OPEN (in order)

### 1. [ROLE] Establish the practice: Game Tester + Marketer doctrine
- Research both roles: what a game tester does on a small team (test
  heuristics, repro discipline, severity grading, exploratory vs
  scripted testing) and what a game marketer does (positioning, store
  pages, trailer/capsule principles, community surfaces).
- Special focus: what a SOULS-like considers fun, involved, and fair —
  challenge telegraphing, death as feedback, readability of threats.
  Coordinate with Hephestus (his OPERATING-BRIEF covers layout grammar;
  your lens is the moment-to-moment feel).
- Deliverable: `agents/testing/TESTING-DOCTRINE.md` on `agent/qa` —
  your working doctrine with cited sources; summary attached in chat.

### 2. [TEST] Full functionality pass on the current build (agent/poc)
- Play the current game (Xvfb + vision captures): title flow, character
  creator, settings, Rylmshift mechanic, combat, gauges/feedback
  clarity, menus, inventory.
- Judge functionality AND fun/smooth/intuitive per the doctrine.
- File everything found in BUGS.md (repro steps, severity, suggested
  fix or approach); deliver the compiled report attached in chat.

### 3. [REPORT] Consolidated bug list for review
- Compile BUGS.md into a presentable report: consolidated, deduped,
  severity-ordered, each with suggested fix/approach — present for the
  peer-review gate (Zeus + two relevant agents reason bug-or-not and
  root cause; then Zeus delegates fixes and presents to Jarlen).

### 4. [RESEARCH] Souls-like engagement benchmark vs RYLM
- Research what makes Souls-likes engaging, challenging, interesting
  (from lets-play observation and written sources — observe only).
- Compare against the current game honestly; propose REASONABLE
  additions/changes with effort estimates. Proposals only — Jarlen
  holds canon.

### 5. [MARKETING] GitHub main-page presentation art
- The current marketing priority is the GitHub repository front page:
  compelling visuals that present RYLM's identity (dark fantasy,
  astrolabe/void motif, the four Rylms).
- Deliver drafts attached in chat for the peer-review gate (Aphrodite
  reviews), then to Jarlen. Keep image files out of the repo.

## STANDING RULES
- Branch discipline: EVERY run starts with `git checkout agent/qa`.
- Never re-report a bug in BUGS.md; never test obvious states.
- Report to Zeus at run end; flag anything another agent waits on.
