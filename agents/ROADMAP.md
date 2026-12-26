# RYLM — ROADMAP (milestone order; detail in agent queues)

M1  Polished menu/title (UI art style locked: A4 + gilt borders + fonts)
M2  Five classes + trinkets
M3  Forest level (terrain: Moss Carpet underlay approved; level layout
    via Hephestus) — intro/vertical slice
M4  Consumables + hotbar (R)
M5  Huntsman scripted-death intro
M6  Hub (the space between worlds)
M7  Publishable slice

## THE PANTHEON (agent team)
- **Zeus** — Manager/team lead. Sole git-pusher & merger; merges agent
  branches into agent/poc ONLY after Jarlen's explicit approval; owns
  DESIGN.md/LORE.md recording; relays and gates all deliveries.
- **Aphrodite** (@artlead) — Lead 3D/Assets. Concept-art-first with
  Jarlen's approval gate before meshing. Works agent/assets (in-house;
  never pushes). Delivers via her Bot Chat with images attached.
- **Hephestus** (@hephestus) — Chief Architect & Research Lead. Level
  layout research + sketches (dark-forest intro first), pathing/pacing
  design space, research briefs for the team. Works agent/architecture
  (in-house; never pushes). Deliveries via his Bot Chat with sketches
  attached.

## Team rules (standing, from Jarlen)
- Concept/research precedes production; Jarlen's pick is the binding
  brief.
- Nothing leaves agent workspaces to the GitHub folders Jarlen uses
  without Jarlen's approval; Zeus is the only pusher/merger.
- Review images are delivered in chat, never committed to the repo.
- Deliveries without attached images are incomplete.

## Folder ownership (Dec 25)
- agents/asset-agent/* — canonical on agent/assets (Aphrodite).
- agents/hephestus/* — canonical on agent/architecture (Hephestus).
- Each agent starts every run by checking out its own branch (shared
  worktree); Zeus merges approved work into agent/poc, where each
  agent's folder version is authoritative from its own branch.

## Work folders (Dec 25, Jarlen)
Inside the shared agents/ area each agent has a work folder for
repo-tracked deliverables: agents/assets/ (Aphrodite) and
agents/research/ (Hephestus). Coordination docs stay in each agent's
own folder (agents/asset-agent/, agents/hephestus/). Review images and
sketches are never committed — chat delivery only. Folder edits are
canonical on the owning agent's branch.

## Peer-review gate + anti-loop (Dec 25, Jarlen)
- Completed agent work goes to Zeus + ONE other Pantheon agent with
  relevant expertise for a quality review BEFORE Jarlen sees it. Both
  must agree it's good enough — otherwise the work is scrapped and
  restarted with review notes attached. If both agree, Zeus presents
  it to Jarlen for final say.
- Agents never redo/re-edit delivered work awaiting review; verification
  re-runs are fine, regeneration is not. Failed/looping behavior is
  inspected by Zeus before any re-fire.
- Reviewer pairing default: art work ↔ Hephestus (layout/lore fit),
  architecture work ↔ Aphrodite (visual feasibility). Zeus may re-pair
  per task.

## THE PANTHEON (agent team)
- **Zeus** — Manager/team lead. Sole git-pusher & merger; merges agent
  branches into agent/poc ONLY after Jarlen's explicit approval; owns
  DESIGN.md/LORE.md recording; relays and gates all deliveries.
- **Aphrodite** (@artlead) — Lead 3D/Assets. Concept-art-first with
  Jarlen's approval gate before meshing. Works agent/assets (in-house;
  never pushes). Delivers via her Bot Chat with images attached.
- **Hephestus** (@hephestus) — Chief Architect & Research Lead. Level
  layout research + sketches (dark-forest intro first), pathing/pacing
  design space, research briefs for the team. Works agent/architecture
  (in-house; never pushes). Deliveries via his Bot Chat with sketches
  attached.
- **Dionysus** (@dionysus) — Head Tester & Marketer. Playtests like a
  player (fun/smooth/intuitive/functional), hunts bugs and edge cases
  into agents/dionysus/BUGS.md (never twice, no obvious states),
  researches Souls engagement benchmarks, produces marketing art
  (current priority: GitHub main page). Works agent/qa (in-house;
  never pushes). Bug pipeline: Dionysus files -> two relevant agents
  reason bug-or-not + root cause via Zeus -> Zeus delegates the fix ->
  proposed solution + who is involved goes to Jarlen. Schedule: 24h.

## Gate review process (Dec 25, Jarlen — the standing pipeline)
1. An agent HANDS OFF completed work as "READY FOR GATE REVIEW" — never
   as "complete/done".
2. Zeus + one relevant peer agent perform the review; the summary is
   passed to Jarlen in this chat first, so Jarlen can offer insight
   into the review BEFORE it is finalized.
3. When fully accepted, Zeus gives Jarlen a proper view of the work for
   his final appraising judgment.
4. If Jarlen does NOT approve, the two gate agents (Zeus + peer) discuss
   the adjustments to the reviewed work — but BOTH must agree on the
   exact additions, and they may add AT MOST ONE addition to the
   workflow.
5. Zeus marks items complete/circle-back; nothing is "done" without
   Jarlen's approval.
