# Stage 01 capture and timing

Run from the repository root on the same PC with a separate APPDATA for test settings. Use a copy of the complete, baked RC4 game folder for the baseline and the current baked game for the candidate. Use an absolute script path for both. The capture folder must be writable and distinct for each run.

```powershell
$env:RRR_REVIEW="$PWD/build/after"
$engine="$HOME/GameDev/Godot/Godot_v4.8-stable_win64_console.exe"
& $engine --path game --script "$PWD/tests/visual_review.gd" --resolution 1152x540 --disable-vsync --audio-driver Dummy
```

Append `-- --off` for the no-MSAA capture. Append `-- --bench` for the uncapped drive or `-- --bench --auto --capped` for the normal Auto cap. The isolated MSAA comparison uses `-- --bench --compare --native` followed by one of `--off`, `--2x`, `--4x`. The benchmark records the two roles separately. Do not run video encoding, device simulation or other GPU workloads during measurement.

Compare the stills and both sequences at full size. The frame000–071 sequence is the steering sweep, frame072–143 is the passenger with map and warning interactions. Encoding uses 20 fps. See [stage evidence](../docs/screens/v0.4.0/stage01/README.md).
