# Launch / resume the new roadmap

Run from the existing Windows checkout (`C:\Users\umarb\right-right-right`), not a new clone. If the working tree contains audit evidence or changes, preserve it first; inspect conflicts and do not reset, clean, stash blindly or remove existing local profiles.

```powershell
git branch --show-current
git status --short
git pull --ff-only origin refinement/0.4.0
python scripts/setup_codex_agents.py
```

Run pull only on refinement/0.4.0. If Python command is unavailable use `py -3 scripts/setup_codex_agents.py` (Python 3.11+). Installer checks all six templates, copies only missing files into .codex/agents, never overwrites installed profiles; check output for differing/custom or invalid files. Start a **new** Codex session in this trusted repo after setup; use a normal writable project sandbox for implementation, not the old read-only audit invocation. No need to reinstall Godot, SDK, agents or skills. Do not change global config or bypass approvals. Existing agents were verified discoverable with CLI 0.180.0 on the owner's machine during audit; this preparation does not verify the owner's current CLI/session. If a configured model/profile is unavailable, report it and continue with the parent rather than silently changing owner-selected models or spending unnecessary quota.

## Stage 02 prepared entrypoint

Stage 01 candidate is now awaiting owner acceptance. For the next stage use the [Stage 02 PC start and explicit-authorization prompt](stage02/START.md), not the historical Stage 01 prompt below. Stage 02 remains locked until that owner decision.

## Historical Stage 01 launch prompt (do not reuse to open Stage 02)

```text
Continue Right! Right! Right! on refinement/0.4.0 using the NEW owner-approved six-stage roadmap. Read AGENTS.md, PROGRESS.md, REFINEMENT.md, docs/v0.4.0/roadmap/ACCEPTANCE.md and ONLY the active stage spec. Check branch and actual working tree, preserve audit/owner files and confirm current head. Begin stage 01 Technical foundation now, independently within its scope. Measure baseline first, fix proven issues one by one, use focused existing skills/subagents if useful, test actual Godot builds and network locally, and keep PROGRESS.md current. Do not finish old RC3 hands or use JUST V1; both robotic hands are stage 02. Do not change live services, main, stable release or later-stage scope. At the end produce verified test APK/EXE, report evidence/differences/open device checks and stop WAITING_FOR_OWNER. Do not start stage 02 without my explicit approval. If quota expires, commit/push safe work and checkpoint precise next steps.
```

For any future stage open a new session only after explicit owner acceptance; tell it to resume from PROGRESS.md. If the stage is locked, do not open it based on this prompt alone.
