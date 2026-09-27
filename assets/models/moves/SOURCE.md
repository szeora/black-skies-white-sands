# Shared animations — Quaternius, *Universal Animation Library* 1 and 2

Placeholder motion for every humanoid the game dresses (the Mixamo mannequins today, Roberto's own
models later), until his own animation arrives.

| File | What it is | Where it came from |
| --- | --- | --- |
| `universal_animation_library.glb` | The first library's free Standard edition: 46 clips (walks, jog, sprint, jump start, loop and landing, swim and treading water, roll, crouch, sit, talk, sword, spell, pistol, hits, death…) on its Rigify rig | <https://quaternius.com/packs/universalanimationlibrary.html>, downloaded from OpenGameArt (<https://opengameart.org/content/universal-animation-library>) in September 2026, its `Godot/AnimationLibrary_Godot_Standard.glb` |
| `universal_animation_library_2.glb` | The second library's free Standard edition: 43 clips (slide start, loop and exit, ninja jump, climb up, fold-arms idle, yes and no, sword combos, farming…) on the Unreal mannequin's rig | <https://quaternius.com/packs/universalanimationlibrary2.html>, from OpenGameArt (<https://opengameart.org/content/universal-animation-library-2>), its `Unreal-Godot/UAL2_Standard.glb` |
| `rigify_bones.tres` | How the first library's Rigify bone names map onto Godot's humanoid skeleton | Written for this project |
| `unreal_bones.tres` | How the second library's Unreal bone names map onto Godot's humanoid skeleton | Written for this project |

**Licence.** CC0 1.0 (each pack's `License.txt`): no attribution required, free to change and ship.

**How they are used.** Both files are imported with their bone map on their Skeleton3D
(`retarget/bone_map` in the `.import`), which renames the skeleton `GeneralSkeleton` and its bones
to Godot's humanoid names, exactly as the Mixamo mannequin is, so every clip plays on every model.
`Avatar` borrows every clip of both under its own name and asks for them by the game's names
(`Avatar.CLIPS`): `jump_start`, `jump`, `jump_land`, `slide_start`, `slide`, `slide_end`, `swim`,
`tread`, `talk`, `wait`, `strike`, `cast` and `fall`. A clip dropped into
`assets/models/mixamo/moves/` under one of those names still replaces it. Godot strips the `_Loop`
from a clip's name on import and loops it.

The mesh each file carries (Quaternius's mannequin) is not used.
