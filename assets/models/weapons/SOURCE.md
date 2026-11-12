# Weapons — KayKit, *Adventurers Character Pack* 1.0

A placeholder sword for the leader's hand, until Roberto's own arrives.

| File | What it is | Where it came from |
| --- | --- | --- |
| `sword_1handed.gltf`, `sword_1handed.bin`, `knight_texture.png` | The pack's one-handed sword and the texture sheet it is painted from | Kay Lousberg, <https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0>, `addons/kaykit_character_pack_adventures/Assets/gltf/`, downloaded in November 2026 |
| `KAYKIT_LICENSE.txt` | The pack's licence, as it ships | The same repository's `LICENSE.txt` |

**Licence.** CC0 1.0 (the pack's `LICENSE.txt`): no attribution required, free to change and ship.

**How it is used.** `items/library/iron_sword.tres` (a `Weapon`) names the model; the leader's
`Avatar` holds it on the right hand's bone (`Avatar.hold()`), at the size and turn the Weapon
gives. The pack's figures are stockier than the mannequins, so the sword is held at 0.6 of its
size.
