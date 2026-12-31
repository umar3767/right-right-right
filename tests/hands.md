# Stage 01 · wrist and grip regression

Use the same Godot 4.8 Compatibility binary for the saved RC1 game and RC2.
The committed glove and palm resources are inputs for both exported and fallback scenes.
To edit the original models, run Blender 5.3 in background factory mode with
`--python-exit-code 1 --python scripts/hands.py` at the repo root, then
`godot --headless --path game --script ../scripts/import_hands.gd`.
Regenerate car packs with `godot --headless --path game --script ../scripts/bake.gd`.
The Blender axes match game space in millimetres. The importer converts positions
to metres and stores the nail mask in vertex alpha. Each hand uses one indexed surface.

* Run `godot --headless --path game --script ../tests/rendering.gd` after bake.
  The cuff check follows the new wrist centre plus the actual per-hand shader bend.
  Its tolerance stays 0.1 mm. Check continuity on reversals, impacts and both motion
  preferences, rim and GPS clearance, material isolation, five plates and both LODs.
* Set `RRR_REVIEW` to a fresh absolute output directory. Run
  `godot --path game --script ../tests/visual_review.gd --resolution 1152x540 --disable-vsync --audio-driver Dummy -- --hands`.
  Inspect the normal cameras first, including the other player's hands in the periphery.
  The detail and study views hide the HUD and move the diagnostic camera. The black
  GPS face there is expected. Check the real overlay on navigator2 and map.
  Compare the 144 numbered frames in order with the original run at 20 fps.
* Replace `--hands` with `--bench` for uncapped tier comparisons, then
  `--bench --auto --capped` for the normal Auto frame limit.
  Run performance series sequentially, without capture or an emulator in parallel.
* Run `tests/visibility.gd` at 1152×540 and 1280×720. Use the packaged
  EXE and ARM64 APK separately for launch and role checks. The RRR35 setup for
  `node tests/android-pair.mjs --resume` starts on the empty join keypad.
