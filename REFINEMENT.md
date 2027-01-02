# Right! Right! Right! — 0.4.0 development roadmap

**Owner decision, 2027-01-01:** previous two-stage plan is superseded, not accepted as finished. Historical RC3 hand correction is paused permanently under this plan. V1 is not cleared and must not be integrated; Sh1 stays as temporary baseline until original robotic hands replace both roles in stage 02. Audit baseline `51b3ccd52f396f95fa8910c62b8bc4a79706334e`; accepted v0.3.0-rc4 source `1f3c8d2ca86e4038899fbc01323a8be97ab5b7bb` remains untouched.

| Stage | Scope | Owner gate |
|---|---|---|
| 01 | [Technical foundation: performance, stability, networking](docs/v0.4.0/roadmap/01-technical.md) | **WAITING_FOR_OWNER** · [candidate report](docs/screens/v0.4.0/roadmap/stage01/README.md) |
| 02 | [Graphics, robotic hands, cabin, world, windshield, light](docs/v0.4.0/roadmap/02-graphics.md) | LOCKED · [prepared start](docs/v0.4.0/roadmap/stage02/START.md) |
| 03 | [Semi-simulator physics, controls and sound](docs/v0.4.0/roadmap/03-driving-audio.md) | LOCKED |
| 04 | [Cooperative gameplay, GPS, solo and endless road](docs/v0.4.0/roadmap/04-gameplay.md) | LOCKED |
| 05 | [Cinematic UX/UI, garage, HUD and settings](docs/v0.4.0/roadmap/05-ux.md) | LOCKED |
| 06 | [Final polish, device/network validation and release readiness](docs/v0.4.0/roadmap/06-release.md) | LOCKED |

## Product direction
- Original optimized semi-realistic style, detailed functional cockpit and recognizable blue hatchback. Realistic human-proportioned robotic hands, not bulky sci-fi claws. Near-camera detail first, distant scenery economical.
- Physical windshield with dried dirt limiting cooperative driver; wipers remove transient rain, not dried dirt. Solo driver has sufficient clear view. GPS readable only to navigator. Classic asymmetric cooperation; no new campaign, missions, economy, modes or needless settings. Main goal: drive as far as possible.
- Six distinct biomes, varied road/scenery, smooth transitions, cinematic dawn/dusk/night/weather and headlights without unreadable overexposure. Compatibility-safe effects.
- Semi-simulator handling with mass, grip, grades, suspension and progressive contact damage; no arcade extremes or full simulator complexity.
- Realistic vehicle/environment sound; no constant dynamic soundtrack, radio optional and varied, original/authorized audio only.
- Adaptive quality: stable 30 FPS floor target for weak devices; 60 target on mid-range (especially Redmi Note 13 4G), up to 120 on capable supported devices if measured stable. Prefer stable frame pacing, thermal behavior and input response over settings labels or theoretical FPS.
- Cinematic minimal interface, 3D garage and coherent HUD; owner will supply settings screenshots in stage 05 to select which settings stay. Avoid adding new settings before that approval.

[Common acceptance gates](docs/v0.4.0/roadmap/ACCEPTANCE.md) · [Audit-to-stage matrix](docs/v0.4.0/roadmap/AUDIT-MATRIX.md) · [Start/resume](docs/v0.4.0/roadmap/START.md).
