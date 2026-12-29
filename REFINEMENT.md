# Right! Right! Right! — 0.3.0 staged refinement

**Goal:** polish the existing 0.2.0 RC1 into a convincing, responsive 2000s-inspired cooperative semi-simulator for Android and PC. Preserve its successful gameplay, identity and blue car; do not rebuild the game. Premium craft, restrained PS2-era art, detailed believable shapes/materials, not crude boxes, not photorealistic at the expense of phone performance. Real in-engine captures, not illustrated mock-ups or promises. This branch is isolated from main and the published RC1. Existing game code is the baseline.

| Stage | Scope | Spec |
|---|---|---|
| 01 | Car detailing, windshield dirt, camera, handling and realistic collision response | [01](docs/refinement/01-vehicle.md) |
| 02 | Roads, terrain, six biomes, authored assets and procedural streaming | [02](docs/refinement/02-world.md) |
| 03 | Garage/menu, settings, all UI/UX and simple military GPS | [03](docs/refinement/03-ui-gps.md) |
| 04 | Final audit, optimization, multiplayer robustness, device acceptance and release | [04](docs/refinement/04-final.md) |

Stage boundaries are strict; only minimal necessary integration changes across components, tracked in PROGRESS. Keep sound/radio content and mix the owner already likes; fix demonstrable synchronization bugs only, no added music. Keep two humans, driver relies on navigator, no automatic assistance undermining this. Retain endless deterministic shared world, room codes, roles, reconnect, practice and existing useful controls. No monetization/new modes/features, no settings bloat, no copying external intellectual property.

**Workflow:** inspect actual current behavior and tests; capture before; select the smallest coherent implementation meeting full stage spec; use reproducible original assets; run targeted regression tests then full gate; inspect actual gameplay at phone and PC aspect ratios, refine visually; build a candidate, verify hash, publish only that stage candidate, give user real APK and test instructions. STOP after each candidate. User feedback reopens same stage. The next stage needs explicit approval of current one. Do not auto-approve. If a manual test is unavailable, report it separately; never mark owner acceptance as passed. If quota ends, checkpoint source and current state so a new Codex chat needs only AGENTS and PROGRESS.

Use docs/refinement/ACCEPTANCE.md for evidence, release and resource safety. The prior 0.2.0 reports are historical.
