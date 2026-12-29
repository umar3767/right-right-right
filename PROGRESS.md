# Refinement progress — 0.3.0
- Branch: refinement/0.3.0
- Baseline: 99c1c63b5526297dc4080a00615d6eb0eda88a6a (0.2.0, post-RC1 verification documentation); release source ff61e56a69295161cc9825fb19691c2d2f9889c4.
- Current stage: 01 IN_PROGRESS, 02?04 LOCKED. Base 24f9490 and before renders under docs/screens/refinement/stage01/before.
- Checkpoint: shared v3 handling, substep contacts and matching trunk/bank/rail geometry, local ws://127.0.0.1:9080 only. Vehicle 37, core 75623, extended 191530 passed. Long 72000 ticks, 12024 m. Pushed 690f70b. First CI failed on malformed grep after tests.
- Car, camera and windshield complete. Local glass 2365, client offline/online, rematch, local Android/Windows exports and project paths passed. Fixed CI log parsing. Next: verify CI, device, rendering and candidate hashes.
- Existing release and production WSS remain unchanged. Do not use production for incompatible candidate protocol.
- Owner acceptance: pending all stages. After each candidate record exact source SHA, tag/artifact, SHA-256, CI and tested scope, limitations, and WAITING_FOR_OWNER. A plain resume while waiting is not approval; explicit approval opens exactly the next stage. If user reports a bug, reopen active stage.
- Before stage 03, remind owner they wanted to review the settings and show what to retain; use stage 03 defaults if they explicitly authorize proceeding without more choices.
- Keep rolling checkpoint entries short: actual completed work, tests, latest commit, blockers, next action. Do not rewrite unrelated history.
