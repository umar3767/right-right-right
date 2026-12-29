# Refinement progress — 0.3.0
- Branch: refinement/0.3.0. Baseline 99c1c63b5526297dc4080a00615d6eb0eda88a6a. Main and production RC1 unchanged.
- Current stage: 02 WAITING_FOR_OWNER. Stage 01 accepted on a physical phone. Stages 03–04 LOCKED. Feedback reopens 02. A resume is not approval.
- [Stage 01 report](docs/screens/refinement/stage01/README.md) · v0.3.0-rc1 · d9841510997f0fc2876bbabc510c9fb72f28f62f.
- [Stage 02 report, renders, logs and owner checks](docs/screens/refinement/stage02/README.md) · [v0.3.0-rc2 APK](https://github.com/umar3767/right-right-right/releases/download/v0.3.0-rc2/RightRightRight.apk) · source and tag 449b00a990908d3bc49f6d3491f10ccdc42bfef0 · [CI 52562228419](https://github.com/umar3767/right-right-right/actions/runs/52562228419) build and publish passed.
- Downloaded APK SHA-256 73edc98cdbe2798018bce7735587413f66cbdf9fc82657e379929f5e32a3b62d matches SHA256SUMS. Verified signature v2/v3, CI certificate, games.rrr.right.preview02 code 4, ARM64, API 24/36, INTERNET and VIBRATE. Local APK and tested Windows EXE in build/v0.3.0-rc2/.
- Shared road mesh, six biomes and sustained rail wear implemented. 444706 checks, visibility 12×2 and networking passed. 72000 ticks / 12021 m. Soak 30 min / 17959.69 m, max 7 chunks, 8 frames over 50 ms including 7576.543 ms at start. Android API 35 emulator passed driver practice and navigator disconnect/resume.
- Protocol 4 only on local ws://127.0.0.1:9080/. Physical Android and Internet play pending. No changes to production. Wait for explicit acceptance of this candidate.
- Before stage 03, remind owner they wanted to review settings and show what to retain. Use stage 03 defaults only if explicitly authorized to proceed without more choices.
