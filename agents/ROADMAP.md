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
