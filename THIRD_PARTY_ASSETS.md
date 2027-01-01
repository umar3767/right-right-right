> **Current status (2027-01-01):** The old exact-model selection is superseded. V1 JUST remains unverified and excluded; no incorporation or reproduction. Sh1 Elena FF remains in the temporary baseline and its CC BY-SA obligations remain in force for any distribution of that material. Stage 02 replaces both with original humanoid robotic hands; record their provenance and audit every runtime/baked path. Historical inspection below is retained.

# Stage 01 hand models

The owner downloaded both Sketchfab originals on 2026-12-31. The published
metadata matched the two UIDs below. Only the navigator model is integrated.

| Role | Original and creator | Sketchfab UID | License | Listed triangles |
| --- | --- | --- | --- | ---: |
| Driver | [Hand With Gloves](https://sketchfab.com/3d-models/hand-with-gloves-5a6a434b8ec943ffacc581358781eecb) by JUST (@teenjust500) | [5a6a434b8ec943ffacc581358781eecb](https://api.sketchfab.com/v3/models/5a6a434b8ec943ffacc581358781eecb) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 20,538 |
| Navigator | [Rigged hand](https://sketchfab.com/3d-models/rigged-hand-eae97cc2a742413cb5338ab942b12c1e) by Elena FF (@elenaferfor) | [eae97cc2a742413cb5338ab942b12c1e](https://api.sketchfab.com/v3/models/eae97cc2a742413cb5338ab942b12c1e) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | 28,994 |

Both licenses permit adaptation and redistribution in source and binary form.
Retain the authors' notices, credit each creator, link the original and license,
and identify changes in the repository and bundled credits. Distribute adaptations
of Elena FF's mesh, rig and associated licensed textures under CC BY-SA 4.0,
separately from unrelated game assets and code. Provide an accessible copy of
the adapted files without additional restrictions.

Neither public tag list showed NoAI. Neither ZIP included a separate license
file. Blender 5.3.1 inspected both originals with automatic scripts disabled.

## Navigator

[Source, attribution, file hashes, changes and regeneration](assets/navigator/README.md).
Players can read the credits under Settings → Model credits.

## Driver — pending provenance

Local inspection only. SHA-256 of `hand-with-gloves.zip` was
`ebbf3b13d379504724143e8d6069198d6b4e7b56b8bd2994bc4032d71483d529`.
Its `source/HandWithGloves.blend` had SHA-256
`fc40fe1e1e622dc6f2e80fcc817b38d48028a7191ab86694e0ded8df6699b630`.
It contains the rigged meshes `hardknuckle` and `sleeve`, UV maps and materials
`glove_hardknuckle` and `sleeve_st6_generalist`. The ZIP has matching color and
normal textures. Both material identifiers also occur in the
[historical CS:GO file list](https://github.com/SteamDatabase/GameTracking-CS2/blob/64b7772ba263a87083c3979c769c5919aae78337/csgo/pak01_dir.txt)
under `materials/models/weapons/v_models/arms/`. The matching identifiers alone
do not establish copying. JUST permits game use in public Sketchfab comments,
but the listing and archive do not explain these matches. Before integration,
resolve authorship or permission for the mesh, rig and textures including
public source redistribution under the [RC3 requirements](docs/v0.4.0/01-hands-rc3.md).
No V1 files are distributed here.
