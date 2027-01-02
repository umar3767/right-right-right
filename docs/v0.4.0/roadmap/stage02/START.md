# Stage 02 — start / resume on the owner's PC

Status at preparation (2027-01-02): **LOCKED** pending explicit Stage 01 acceptance and Stage 02 authorization. This document does not change that state. No source or build changed in this preparation.

1. From the existing checkout verify branch `refinement/0.4.0`, status, and current remote HEAD. Fast-forward only; never overwrite local audit files or edits. Read AGENTS.md, PROGRESS.md, REFINEMENT.md, the common acceptance gate, [02 specification](../02-graphics.md), and all documents in this directory. Read the existing [Stage 01 report](../../../screens/v0.4.0/roadmap/stage01/README.md) and asset/toolchain documentation as applicable.
2. Use [the existing agent installer](../../../../scripts/setup_codex_agents.py) only if needed (it preserves the local six profiles). No extra external repositories, assets or installers are required. Inspect Godot 4.8, Blender, FFmpeg, Java/SDK, Python and current tests; reuse existing tools. If unavailable, report missing capability instead of claiming a render/test.
3. Start a new writable Codex session in the project. Recommended owner selection: GPT-6.2 Sol, High; use focused existing project profiles only when useful. Parent integrates, reviews and tests. No broad repeat audit.
4. On explicit authorization, record accepted Stage 01 scope honestly. Do not turn a subjective owner smoke check into quantified performance or real-WAN PASS. Public Railway 502 and compatible-server authorization remain unresolved. Do not publish or deploy.
5. Capture matching **RC4** baseline first, then complete **HANDS DESIGN**. Stop with WAITING_FOR_HANDS_APPROVAL at actual 3D concept renders and motion. A reference image alone, a generated picture, a headless mesh check or quota reset is not owner approval. After explicit approval, integrate hands and execute all remaining visual work autonomously in the documented order; do not ask at every subsystem.
6. At each checkpoint update PROGRESS with status, source SHA, assets, test/evidence paths and exact next task; keep prototype sources and safe scoped changes committed/pushed on this branch. Resume the same checkpoint after quota interruption. Neither an interrupted run nor the hand approval authorizes Stage 03.
7. At end provide verified local next-unused RC Android ARM64 APK / standalone Windows x64 EXE, report, matched evidence and explicit open checks. Stop WAITING_FOR_OWNER. Candidate publication, live server and Stage 03 require separate owner decisions.

## Paste into a new session

> I accept Stage 01 for proceeding to development, based on its existing test report and my own subjective device review. Keep physical Android quantitative performance/thermals and real WAN/public cooperative play pending wherever not measured; no production deployment or release is authorized. Explicitly open Stage 02 only. Read AGENTS.md, PROGRESS.md, REFINEMENT.md, roadmap/ACCEPTANCE.md, roadmap/02-graphics.md and all stage02 instructions. Follow the locked scope, reference direction, hand-design approval gate, real baseline/testing and ordered visual work. Work independently within Stage 02, with safe checkpoints and existing tools/agents. First stop at WAITING_FOR_HANDS_APPROVAL with actual 3D models, cabin render comparisons and motion evidence. After I explicitly approve the robotic hand design, integrate and finish all remaining Stage 02 graphics tasks, then deliver verified local APK/EXE and evidence and stop WAITING_FOR_OWNER. Never open Stage 03, overwrite user changes, use disputed JUST V1, or modify live services.

## Resume rules

- WAITING_FOR_HANDS_APPROVAL: present existing evidence; on explicit approval of the identified design/version record it, then continue. Do not regenerate an accepted design unnecessarily.
- If review requests corrections, correct the hand prototype first, re-render and re-request approval.
- If already integrated, continue the next incomplete checklist task and rerun impacted gates.
- BLOCKED: specify actual blocker, what was tried and independently completed permissible work. No fake status.
