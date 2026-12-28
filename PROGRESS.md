# Overhaul 0.2.0
Preparation only; no gameplay changes yet. Baseline v0.1.0-dev1 published; see STATUS.md for original evidence and limitations. User reports successful play test, not a substitute for measured device QA. Branch overhaul/0.2.0; preserve main and old release.
Next: read AGENTS.md, OVERHAUL.md, DESIGN_GUIDE.md, QUALITY_GATES.md, TEST_PLAN.md; inspect current implementation and run baseline. Update this file at meaningful checkpoints with commit, verified results, blockers and next action. No lengthy logs.

## c53bc3a baseline, Windows
Godot 4.8, package.ps1, local APK v2/v3 verified. core 75622/0, long 72000 ticks / 12035 m / 7 chunks / +2151748 B. client offline and production WSS plus Node online passed. Restricted process could not read Windows CAs, reran WSS with system access. RTX 2050 bench 1152×540 medium 80% 360 frames median 1.449 ms p95 2.108 worst 4.04 draws 35. ADB empty, RRR35 available.
Audit found stationary off-road timeout, single biome per seed, masking aliasing, speed-only fatal impacts, local-only pause and no authenticated warnings. Next build shared generator, simulation and protocol v2 on isolated service.

## Simulation checkpoint
Shared zone boundaries, grip, suspension, shifts, progressive damage and protocol v2. Replaced fatal second tap and stationary timer assertions with progressive and severe impact and shoulder recovery checks. core 75623/0, long 12021 m / 7 chunks / +2140372 B. Separate trial Railway service road-rc2 for v2, production v1 unchanged. Next test remote and integrate rendering and controls.

## Rendering and controls
Server 19ab029 on isolated trial road-rc2, v2 WSS Node and Godot clients passed. Local git user has no push permission. Publishing equivalent trees through connected owner GitHub. Rendered garage, settings, seats, six biomes at 1152×540. World long +2556120 B. Initial sustained run paused on focus loss, second exited early, repeat in isolated process. Next verify CI, audio, mobile, layout and network matrix.

## Integration
b33a8e0 CI passed. Found native AudioTrack crash during first long WAV loop on AVD. Moved synthesis and masks to scripts/bake.gd, radio to Vorbis. Retest on RRR35 Android 15 with Node peer passed WSS motion, practice, Home and hot return paused. Client now validates decoded snapshots, with regression for JSON number conversion. Extended 189693/0, WSS Godot passed, long 12021 m / 7 chunks / +4263056 B. Local 50/150/300 ms command lag with jitter and malformed frames passed separately. Longer render session in progress. Next final visual checks, build, APK acceptance and RC.

## Acceptance candidate
a680396 clean CI 52322299262 passed. Explicit audio cleanup and frame drain for shutdown, 1800 sampled starting drives and fixed-step replay at 30/60/144 added. Extended 191494/0. Final local arm64 APK SHA256 12962df7bff1751998e3b6c43d40719cade9bffd0eca8c38cc96d6cae1cc7ad2. Clean install RRR35 read-only copy and Android WSS passed. core 75623/0, long 12021 m, client local/WSS and Node passed. 29 Godot views per aspect, 1200×540 saved under docs/rc2. Next complete sustained run, repeat isolated profile and release only as RC without physical device acceptance.

## Acceptance fixes after e6a53e0
CI 52323992430 passed. Found paused captures, rejected resumes during stale connections and zero traction at low speed on loose shoulders. Fixed these and the practice garage, added landmarks and removed degenerate triangles. Updated captures on all three aspects. First soak completed 18,021 m in 1,800 s with spikes up to 1,557 ms during concurrent work. Repeating with stall counters. Local core 75,623/0, extended 191,530/0 including 24 damaged shoulder recoveries, long 12,021 m / 7 chunks / +3,078,068 B. Local Godot rematch and Node latency, jitter and rejection matrix passed. Next verify the updated trial server, APK and release commit.

## 4fd4d10 and settings regression
Clean CI 52369162935 passed. Deployed only road-rc2 from 4fd4d10. Real WSS two-peer result at 497 m, swap, restart and movement passed. Android uncovered a settings command prefix collision. Corrected it, now exercising menu targets in client and view tests. Local build a0b87a03… passed RRR35 settings, simulated tilt, restart persistence and WSS with Home for 12.5 s, frozen simulation, reconnect and explicit resume. Core 75,623/0, extended 191,530/0, long 12,021 m, offline and online Godot clients passed. Next check the clean runner and sustained profile before the gated prerelease.

## b6e28b0 test coverage
Validated the actual server timeout on loopback. The room was still frozen after 28.5 s, closed at 30.019 s and rejected the old token. Added this test to CI. The first clean runner spent over seven minutes in Engine and tests. Monitor both runs before publishing. No gameplay changes.

## 52ce7e2 release gate
Both CI runs passed, including 52371878929 with room expiry. Sustained run 1,800 s / 18,057 m / 7 chunks / 5 frames >50 ms. Six uncapped runs passed after allowing the audio mixer 250 ms to drain on benchmark exit. See docs/soak-rc1.txt and STATUS.md. Server and client code unchanged. Publish only v0.2.0-rc1 with signature and device limitations. Check the download, signature, hash, install and WSS after publication.

## ff61e56 published
v0.2.0-rc1, Actions 52373212419 passed. Verified public download 28,355,827 bytes, SHA256 272a12fc3419a4921aa1a6e955196939f558cafa2caff37b7108b87b3cf37361. Verified v2/v3, manifest, clean install, cold launch, WSS join and motion, warning, Home, reconnect and resume, settings and practice throttle on RRR35. STATUS.md includes Android captures. Physical Redmi, thermal, haptic, call and separate-network checks remain open before a stable release. No changes to main or the v0.1 tag.
