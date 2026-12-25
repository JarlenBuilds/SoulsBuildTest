# QUEUE — 3D Assets (prioritized by the Manager; agent works top-down)

## OPEN

### 1. [SETUP] Verify/establish the asset toolchain
- Check for Blender (`which blender`; if missing, `apt-get install -y blender`
  — headless is fine). Confirm GLB export from a tiny test mesh imports
  into Godot 4.8 (`--headless --import` or scene load) without errors.
- If Blender is unusable on this box, fall back to: enhanced procedural
  GDScript mesh builders + Poly Haven CC0 textures, and record the
  decision in JOURNAL.md.
- Deliverable: a one-paragraph capability note in JOURNAL.md.

### 2. [TREE] Realistic pine, one hero asset
- Replace the flat procedural pines (forest_map.gd `_pine`) with a
  believable dark conifer: slightly bent trunk (segmented), bark texture
  (procedural shader or CC0), irregular foliage tiers (offset cone
  clusters with jitter, 3-5 per tree, 2 size variants).
- Integrate: keep the `_pine(parent, pos, height, trunk_r)` call
  signature so the forest build code swaps cleanly.
- Verify via screenshot of the forest road view (teleport player to
  ~(92, 1, road_z(92)), see scripts/screenshot_probe.gd pattern).

### 3. [ROCK] Mossy boulder set
- 3 rock variants (flat-top, round, shard) with moss/wet shading;
  replace/augment `_rock` visuals. Same call signature.

### 4. [BRAMBLE] Thorn bush upgrade
- Spiky irregular clusters with dark thorn accents; replace the current
  cone-cluster `_shrub` visuals; same call signature.

### 5. [BOSS] Huntmaster warband mesh upgrade (feedback pending user)
- Current staging meshes are boxes: give the stallion real mass/legs/
  neck curve, the rider a cloak + hat silhouette, wolves a hunched
  quadruped shape. Static meshes first; animation is a later queue item.

## WAITING ON MANAGER
- (none)

## DONE
- (none yet)
