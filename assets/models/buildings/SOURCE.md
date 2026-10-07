# Building models — sources and licences

Placeholders for Roberto's own meshes. Every file here is **CC0 1.0** (public domain): no
attribution is required, and they may be changed and shipped freely.

The Tower itself is not made of files: `TowerBuilding` (`world/tower/tower_building.gd`) generates
its round walls, floors, stairs, stepped base and fluted Doric columns in code, CC0 by
construction. No free Greek architecture kit with a CC0 licence was found in October 2026 (the
Greek columns on Poly Pizza and Sketchfab are CC-BY, and the CC0 ones there are square pillars),
so generating them was the cleaner placeholder.

## `kaykit/` — Kay Lousberg, *KayKit: Dungeon Remastered* (1.0)

- Source: <https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0>, fetched in
  October 2026; also on <https://kaylousberg.itch.io/kaykit-dungeon-remastered>.
- Licence: CC0 1.0 (the pack's `LICENSE.txt`).
- Taken as they came (glTF binaries, one shared texture each).
- What is used for what: `TowerBuilding` hangs `torch_mounted` on the halls' walls by their
  lamps and `banner_patternA_blue` in the ground floor's hall between its doorways. The rest
  (beds, tables, chairs, shelves, barrels, crates, candles, a chest) is not used yet: it is there
  for furnishing the floors, which is Roberto's to lay out (roadmap §1.3). The kit's walls, floors,
  stairs and pillars that built the first, square Tower were taken out when it became round.
