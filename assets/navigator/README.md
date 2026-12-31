# Rigged hand by Elena FF (@elenaferfor)

[Original on Sketchfab](https://sketchfab.com/3d-models/rigged-hand-eae97cc2a742413cb5338ab942b12c1e) · [CC Attribution-ShareAlike 4.0 International](https://creativecommons.org/licenses/by-sa/4.0/)

The original hand, rig, textures, adapted hand geometry, derived texture data
and source renders in this project are available under CC BY-SA 4.0. Retain
credit, the source and license links and identify your changes. Share adaptations
under that same license without adding restrictions. This notice covers the hand
assets only. Elena FF does not endorse the game.

## Files

Original Sketchfab download on 2026-12-31. The FBX is preserved byte for byte
[here](handRig_02.fbx). The [three original maps](../../game/navigator/) used
in game retain their upstream filenames. The unused specular map stays out of
the repository. No additional terms or logos were found in this archive.

| Upstream file | SHA-256 |
| --- | --- |
| rigged-hand.zip | `9328778681013cd31bd5304169e4855b250802b0e72a9ad8cb2ccb5e923b95b2` |
| source/handRig_02.fbx | `55b5c5ba6eaa9d81109a0e54b325b6ecb673665539fe2c5ead2bb93e73a5a1a1` |
| textures/hand_Co.jpeg | `1b3bf176f04b6b2b96c537059b52b653d2363227bb93487c9ef57bb7576de6f6` |
| textures/hand_No.png | `2bb9994b034dfff05412aea3a3d632b0bbaa8ddbdc63abbf9b2720233e865d90` |
| textures/hand_Ro.jpeg | `287afa7ab42d7ed6ca8e3b09cbea96011d1a3b0b3a5cad55f5a78eba43b6ab99` |

## Adaptation

The project uses the original 14,499 vertices of handSmooth.001, its UVs
and deform groups. [Blender script](../../scripts/navigator_hand.py) applies
normalized skin weights, poses the finger chains around the 71 mm device,
rotates the thumb, seats the finger pads and fits the wrist into the cuff.
Both hands share one mesh per tier. The left instance reflects the posed
right hand across X. Both follow the GPS transform, including roll and sway.
The pose is baked, with no per-frame finger simulation.

* [Full mesh](../../game/palm1.res) has 28,994 triangles and 15,309 vertices after UV splits.
* [Low and other-seat mesh](../../game/palm0.res) has 10,436 triangles after decimation.
* Godot imports the color map as sRGB and samples the normal and roughness maps
  as data on detailed hands. Import settings cap maps at 1024 with mipmaps and
  platform compression. The shader adjusts skin tone, highlights and ambient fill.

## Reproduce

Run from the repository root with Blender 5.3.1 and Godot 4.8 stable.
The first command records the original bind pose and deform bones in build/.
Only the first three commands are needed to re-author the hand resources.
Normal builds use the checked-in resources and run the import and bake steps.

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/navigator_hand.py -- --source-views
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/navigator_hand.py
godot --headless --path game --script ../scripts/import_navigator.gd
godot --headless --path game --import
godot --headless --path game --script ../scripts/bake.gd
godot --headless --path game --import
godot --headless --path game --script ../tests/rendering.gd
```
