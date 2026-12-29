---
name: test-driven-development
description: Build focused regression tests for new behavior and fixes in the existing Godot project.
---

# Test-driven development — adapted from Superpowers
For a new defect/behavior, write a small observable test against intended outcomes. Run it and confirm it fails for the correct reason on baseline when feasible. Implement minimum coherent fix, run test again, then refactor and verify regressions. Do not change expected values to hide failures or remove existing tests. For visuals/device/network behavior use actual capture, scripted/manual acceptance and explicit limitations as appropriate. Never delete existing working code to force red-green; tests may be added around legacy code. Preserve authoritatively shared simulation.
Optional source .agents/third-party/superpowers/test-driven-development.md; destructive “delete code” language and example tool commands do not apply.
