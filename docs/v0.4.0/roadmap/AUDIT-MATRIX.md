# Audit-to-work matrix — baseline 51b3ccd, 2026-12-31

Independent six-specialist audit of refinement/0.4.0: 24 findings, five P1, no observed P0. These are historical observations, not proof that every issue persists. Full report `full-product-audit.md` and evidence were generated on owner's Windows checkout; not tracked in remote baseline. Use existing local evidence if available (do not delete, invent or publish private raw logs). This compact mapping records each finding and current owner sequencing; verify against current code and runtime.

| # | Priority | Finding / evidence boundary | Stage and verification |
|---|---|---|---|
| 1 | P1 | Driver practice starts mostly dirt-obscured; actual start observed | 04: readable solo, co-op asymmetry; 02 visual prep |
| 2 | P1 | Practice autopilot ignored STOP; traveled +13.29 m, ~10 m/s | 04: measured safe stop and responsive training |
| 3 | P1 | Rare instrumented stalls; capped Auto nav p95 16.81 ms/max 638.86 ms; uncapped max 1895.13 ms; normal EXE unknown | 01: trace cold/warm normal builds, fix dominant cause |
| 4 | P1 | RC2 driver glove rejected; JUST V1 origin ambiguous, not distributed | 02: original robotic hands both roles; never use V1 |
| 5 | P1 | Physical Android NOT RUN; PC not phone | 01/06: real device coverage separately |
| 6 | P2 | Four transient visual commands, little GPS context, no warning audio/feedback | 04: route severity/distance, feedback and audible signals |
| 7 | P2 | Single shared-distance record; solo practice lacks own goal | 04: solo/co-op distance/replay; no new modes/campaign |
| 8 | P2 | Repeat disconnect before restore reply can lose seat; server model reproduced, normal pair recovery passed | 01: token-safe recovery and paired regressions |
| 9 | P2 | Internet response unmeasured; 96 ms one local action, delay tests outgoing only | 01/06: bidirectional latency/jitter plus real WAN if available |
| 10 | P2 | +9.21%/-8.10% slopes gave identical coasting delta | 03: grade-correct longitudinal response |
| 11 | P2 | Requested force differs from actual grip-limited lateral force used by rollover logic; actual crash not reproduced | 03: actual force/contact tests |
| 12 | P2 | Absolute yaw bound ±1.32 rad by code; recovery issue requires runtime reproduction | 03: test and fix without breaking route projection |
| 13 | P2 | Mirrors identical 112×32 procedural image, updated ~0.12s; tunnel mismatch | 02: direction-specific useful mirrors and costs |
| 14 | P2 | Repeated rocky shapes, stretched cliff UVs, bright snow/sand observed; exposure cause unmeasured | 02: materials and variety/road legibility |
| 15 | P3 | Rain strokes independent of wipers by code; frame-level wipe not tested | 02: temporary rain sweep, dried dirt stays |
| 16 | P2 | Dynamic fallback retains high detail Sh1; fresh Low differs by 37,116 hand triangles | 01: actual resource swap; 02 new hand LOD |
| 17 | P2 | Bench variance, suspected stream wait/commit, not causal proof | 01: alternating 3+ trials and tracing |
| 18 | P2 | Generic touch guidance on keyboard, limited pause/settings access/reduced motion | 05: role/platform hints and approved settings; 04 practice |
| 19 | P2 | Fixed impact level and limited tunnel acoustics in code; listening NOT RUN | 03: force/material audio, actual listen separately |
| 20 | P2 | Original radio loops ~18.46/21.57/15.87s; radio balance limited | 03: varied original radio; 05 owner settings |
| 21 | P2 | Sh1 attribution present, bundled engine notices unconfirmed, source pages unavailable at audit | 01: verify actual packages; 02/06 provenance/notice rerun |
| 22 | P2 | Windows packaging relies on exit codes; Godot diagnostic may pass | 01: markers and diagnostics, robust build verification |
| 23 | P3 | ConfigFile.save result ignored; filesystem failure not reproduced | 01: safe error handling, failure regression; 05 feedback |
| 24 | P3 | Bad room code shown as no connection; digits reset | 05: correct error/retry flow |

## Claude's earlier 22 code/screenshot concerns — verify, not blanket findings
Older source may differ; actual latest code already has some mipmaps, different shaders, quality tiers and AA options. Treat each at inspection as confirmed, outdated, hypothesis or not tested. Do not reapply already solved changes.

| Earlier # | Concern | Stage |
|---|---|---|
| 1 | FPS default 30 | 01: verify cap/tier and adaptive display behavior |
| 2 | Solo 60 Hz physics without interpolation | 01: validate real render pacing |
| 3 | world.gd main-thread commit/worker wait and synchronous neighbor | 01: trace, only optimize proven hot paths |
| 4 | CULL_DISABLED on all 3D meshes | 01: verify per actual material and winding |
| 5 | No LOD | 01 existing LOD/fallback; 02 assets |
| 6 | Entire HUD/map redrawn every frame | 01 profile/caching |
| 7 | Driver has no prediction | 01 measure, safe bounded client interpolation/prediction if justified |
| 8 | Shared material for car/cabin/world | 02 verify existing variants and refine |
| 9 | 32×32 nearest noise without mips | 02 verify filters/mips and improve textures; 01 budget |
| 10 | 114×62 full-screen dirt | 02 physical glass visual effect; 04 visibility rules |
| 11 | Default 0.8 3D scale | 01 verify adaptive scale, measure visual cost |
| 12 | MSAA disabled | 01 verify existing 0/2/4x by tier and actual support, no unconditional enable |
| 13 | Shadows only high | 02 review tier lighting/cost |
| 14 | Primitive vehicle/hand/scenery shapes | 02 quality, original humanlike robotic hands |
| 15 | Mirrors same drawn road | 02 |
| 16 | Corkboard-looking dirt | 02 |
| 17 | Flat cabin/merged pillars | 02 |
| 18 | Repetitive bushes/sharp road edges | 02 |
| 19 | Flat blue garage surface | 02: geometry; 05 garage UX |
| 20 | Left window allows solo driving in co-op | 04 rule/visibility; 02 visual isolation |
| 21 | Pedals obscure tablet/hand, labels unclear | 05 |
| 22 | Simple commands lack curvature/distance | 04 |

## Evidence limits and metrics
Audit Windows: Godot 4.8 Compatibility, RTX 2050, i5-13420H, 1152×540, 60 warmup/900 sampled instrumented frames, forest seed 502. Auto capped driver p95 16.80/max 57.94 ms, navigator 16.81/max 638.86 ms; Medium nav 113,383 primitives, High nav 219,915. Prior suite 631,265 counted assertions in ten scripts, 0 failures; separate shutdown/client/long/rematch; 72,000 ticks/12,021 m/max seven chunks. Standard packaged EXE cold start, actual current APK/EXE, physical device and actual WAN pair not checked. Audio digital capture RMS −26.54 dBFS peak −12.22 dBFS, no listening. These establish baseline questions, not new passes. Source screenshots and current remote source are not interchangeable.
