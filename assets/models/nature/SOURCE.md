# Nature models — sources and licences

Placeholders for Roberto's own meshes. Every file here is **CC0 1.0** (public domain): no
attribution is required, and they may be changed and shipped freely. Replacing one is replacing its
file, or pointing the `Outcrops` or `Scatter` entry that names it at another.

## `kit/` — Quaternius, *Stylized Nature MegaKit* (free edition)

- Source: <https://quaternius.com/packs/stylizednaturemegakit.html>, downloaded from
  OpenGameArt (<https://opengameart.org/content/stylized-nature-megakit>) in September 2026.
- Licence: CC0 1.0 (the pack's `License.txt`).
- Taken as they came (glTF, one `.bin` each), with every texture scaled down to 512 px on its
  longest side to keep the repository small. The leaves' own colours are not used: the foliage
  shader reads only their shape and shading and tints each species itself.
- What is used for what: `CommonTree_1` and `_3` as holm oaks, `TwistedTree_1` and `_2` as stone
  pines and `_3` and `_4` (scaled down) as olives, `Pine_2` and `_4` (stretched tall and narrow) as
  cypresses, `Bush_Common*` as the maquis and, small and grey, as rosemary with `Clover_1`,
  `Flower_*`, `Grass_Wispy_*` and `Mushroom_Common` on the forest floor, and `Rock_Medium_*` as
  the forest's white stones. The kit's other models (its dead trees, ferns, broad-leaved plants,
  pebbles, path stones and the other tree variants) were taken out in September 2026 as nothing
  used them; the free edition still has them.

## `scans/` — Poly Haven photoscans

- Source: <https://polyhaven.com/models>, fetched through their public API
  (`https://api.polyhaven.com/files/<id>`) at 1k in September 2026.
- Licence: CC0 1.0 (every Poly Haven asset).
- Decimated for the game with gltfpack 1.3 (`-si <ratio> -sa -noq`), after scaling each texture
  down to 512 px with `sips -Z 512`:

| File | From | Triangles | Used as |
| --- | --- | --- | --- |
| `mountainside.glb` | 287,755 | 10,743 | Mountain blocks and desert buttes |
| `namaqualand_cliff_01.glb` | 176,938 | 7,549 | Short cliffs |
| `namaqualand_cliff_02.glb` | 363,896 | 9,703 | Long cliffs |
| `rock_face_01.glb` | 20,174 | 10,086 | Tall crags |
| `rock_face_02.glb` | 29,566 | 11,826 | Wide crags |
| `coast_rocks_05.glb` | 1,446,981 | 6,032 | Rocks at a cliff's foot |
| `coastal_cliff_01.glb` | 865,917 | 6,927 | Sea cliffs |
| `boulder_01.glb` | 123,976 | 1,571 | Boulders |
| `namaqualand_boulder_05.glb` | 117,622 | 2,230 | Flat boulders |
| `root_cluster_01.glb` | 225,261 | 4,373 | Roots on the forest floor |
| `root_cluster_02.glb` | 339,641 | 4,041 | Roots on the forest floor |
| `pine_roots.glb` | 162,693 | 3,997 | Roots at a tree's foot |
| `dead_tree_trunk_02.glb` | 155,864 | 1,618 | Fallen trunks |
| `dry_branches_medium_01.glb` | 16,803 | 3,360 | Fallen branches |

Rock meshes wear the project's own stone (`assets/shaders/rock.gdshader`, violet in the desert and
the mountains, pale limestone in the forest) rather than their scanned colours, and keep only their
normal maps' detail.
