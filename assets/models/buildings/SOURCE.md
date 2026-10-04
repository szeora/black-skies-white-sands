# Building models — sources and licences

Placeholders for Roberto's own meshes. Every file here is **CC0 1.0** (public domain): no
attribution is required, and they may be changed and shipped freely.

## `kaykit/` — Kay Lousberg, *KayKit: Dungeon Remastered* (1.0)

- Source: <https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0>, fetched in
  October 2026; also on <https://kaylousberg.itch.io/kaykit-dungeon-remastered>.
- Licence: CC0 1.0 (the pack's `LICENSE.txt`).
- Taken as they came (glTF binaries, one shared texture each), on the kit's 4 m module.
- What is used for what: `TowerBuilding` (`world/tower/tower_building.gd`) builds the Tower from
  `wall`, `wall_window_open`, `wall_archedwindow_open` and `wall_doorway` (its door leaf left out)
  for the walls, `pillar` at the corners, `floor_tile_large` for every floor, `stairs` (stretched to
  a 34° slope) for the staircases, `barrier` for the rails, `barrier_column` for the parapet, and
  `torch_mounted` and `banner_patternA_blue` on the walls; `TowerLift` stands on a
  `floor_tile_large`. The rest of what was taken (beds, tables, chairs, shelves, barrels, crates,
  candles, other walls, stairs and floors) is not used yet: it is there for furnishing the floors,
  which is Roberto's to lay out (roadmap §1.3).
