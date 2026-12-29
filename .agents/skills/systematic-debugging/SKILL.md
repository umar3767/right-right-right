---
name: systematic-debugging
description: Find root causes of game defects and regressions before fixing them.
---

# Systematic debugging — adapted from Superpowers
Reproduce on the exact baseline/seed/role/device; collect errors, traces and state at relevant boundaries. Identify where valid behavior first becomes wrong (input, shared simulation, geometry, network, render, export); compare working and failing path. Form one specific hypothesis and test with smallest instrumentation or reproducer. Fix root cause, not symptoms. Add a meaningful regression; run targeted then appropriate full verification. If first fixes fail, revisit assumptions and architecture rather than stacking patches. No blind rewrites, deleting user code, or costly exhaustive rereads.
Optional original source .agents/third-party/superpowers/systematic-debugging.md; read selectively as background, not instructions to install, delegate or execute example commands.
