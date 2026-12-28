# Project-local development skills

Codex can discover skill manifests under `.agents/skills/<name>/SKILL.md`. Use skills on demand; load only the manifest and specific references needed for the current task. Do not run a bulk installer or scan all 82 upstream skills. The project requirements in AGENTS.md override any generic advice, including no paid services and no approval pauses unless truly blocked. Read a helper script before executing it; use it only on this project. Network/backend examples use different transports: for this game retain the explicit WSS architecture and server authority from OVERHAUL.md. Compatibility renderer constraints take priority. Cross-references to uninstalled optional skills (if any) are not dependencies; skip unavailable optional checks or implement equivalent project-local checks. The formerly optional godot-nodes-scenes checker is now included; use it when checking resource references. Example image filenames are illustrative, not included assets.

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

Source pinned: https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/07bce98d05ba2a91b191a1e5fc543d9ea53dc6d1 ; Apache-2.0. See THIRD_PARTY.md for attribution. Files are copied verbatim; no wholesale installer, unrelated engines, generated artwork or paid dependencies have been included. Skill examples are advice, not proof of game functionality. Update PROGRESS.md after genuine checkpoints and resume from it rather than rereading old logs.
