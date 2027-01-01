> **Current roadmap (2027-01-01):** existing 22 skills remain installed; no bulk reinstall. New active stages: 01 performance-optimization, systematic-debugging, Godot GDScript/headless testing/multiplayer, camera/input, export and verification; 02 3D/shaders/animation/assets/visuals; 03 physics/input/audio; 04 procedural-gen/multiplayer/UI; 05 UI Control/impeccable/ui-ux-pro-max; 06 verification/export/license audit. Open only needed manifests. Six adapted Codex subagent templates and MIT source notice are in `.agents/third-party/voltagent/`; see [setup](v0.4.0/roadmap/START.md). Earlier stage numbering below is historical.

# Project-local development skills

Codex can discover skill manifests under `.agents/skills/<name>/SKILL.md`. Use skills on demand; load only the manifest and specific references needed for the current task. Do not run a bulk installer or scan all 82 upstream skills. The project requirements in AGENTS.md override any generic advice, including no paid services and mandatory owner approval between 0.3.0 stages. Read a helper script before executing it; use it only on this project. Network/backend examples use different transports: for this game retain the explicit WSS architecture and server authority from AGENTS.md and REFINEMENT.md. Compatibility renderer constraints take priority. Cross-references to uninstalled optional skills (if any) are not dependencies; skip unavailable optional checks or implement equivalent project-local checks. The formerly optional godot-nodes-scenes checker is now included; use it when checking resource references. Example image filenames are illustrative, not included assets.

| Skill | Load when |
|---|---|
| godot-3d-essentials | Cameras, scene, environment and light |
| godot-shaders | Restrained PS2-era materials, windshield effects, compile check |
| godot-physics | Vehicle bodies, collision layers and crash checks |
| godot-multiplayer | Authoritative rooms, RPC, sync and reconnect |
| godot-ui-control | Touch controls, layout, safe area |
| godot-gdscript | Typed scripts and compile errors |
| godot-export | Android build and signing |
| godot-gdscript-headless-testing | Automated tests/CI |
| procedural-gen | Seeded, continuous, bounded road generation |
| game-visuals | Device-appropriate art direction and lighting |
| create-game-assets | Original 3D assets, textures, QA and provenance |
| performance-optimization | Frame budget, profiling, draw calls, memory and long-run tests |
| godot-nodes-scenes | Scene/resource paths, autoloads, UID and project validation |
| input-systems | Input actions, touch lifecycle, deadzones and mapping |
| camera-systems | Driver/passenger viewpoints, interpolation and camera shake |
| godot-animation | Rigs, steering and animation states |
| godot-audio | Engine, road noise, audio buses and mixing |

Source pinned: https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/07bce98d05ba2a91b191a1e5fc543d9ea53dc6d1 ; Apache-2.0. See THIRD_PARTY.md for attribution. Existing Godot skill files are copied verbatim; no wholesale installer, unrelated engines, generated artwork or paid dependencies have been included. Skill examples are advice, not proof of game functionality. Update PROGRESS.md after genuine checkpoints and resume from it rather than rereading old logs.

## 0.3.0: five focused additions

| Skill | Load when |
|---|---|
| impeccable | Real screenshot audit, preserving design and polish; primarily stage 03 |
| ui-ux-pro-max | Native-game UI hierarchy, touch, settings, layout; stage 03 |
| systematic-debugging | Reproducible bugs, collision/network/UI failures; all stages as needed |
| test-driven-development | New logic/regression tests; all stages as needed |
| verification-before-completion | Candidate gate at each stage |

Adapted manifests reference pinned original source documents with licenses in .agents/third-party. See THIRD_PARTY.md for exact revisions/blobs. Only open the necessary skill(s): stage 01 car/physics/input/camera, stage 02 3D/procedural/assets/performance, stage 03 Impeccable/UI UX Pro Max/UI Control, stage 04 performance/debugging/verification. No bulk install, browser frameworks, scripts from new third parties, third-party backgrounds/fonts/music, or forced subagents. Mandatory owner acceptance between stages overrides all upstream workflows.
