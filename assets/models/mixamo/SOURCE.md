# Placeholder characters — Mixamo

Stand-ins until Roberto's own models, laid out so they can be replaced one file at a time.

| File | What it is | Where it came from |
| --- | --- | --- |
| `xbot.glb` | Mixamo's **X Bot** mannequin, with seven clips: `idle`, `walk`, `run`, `agree` (a nod), `headShake`, `sad_pose`, `sneak_pose` | The three.js examples, `examples/models/gltf/Xbot.glb`, credited there "model from mixamo.com" |
| `ybot.fbx` | Mixamo's **Y Bot** mannequin — **not here yet** | Download it from mixamo.com with an Adobe account (see below) |
| `mixamo_bones.tres` | How Mixamo's bone names map onto Godot's humanoid skeleton | Written for this project |

**Terms.** Mixamo characters and animations are free to use in games, royalty-free, under Adobe's
terms, but may not be passed on as raw files on their own. Keep the repository private, and prefer
copies downloaded from mixamo.com under Roberto's own account over the three.js copy.

**How they are used.** Female Characters wear X Bot and male Characters wear Y Bot
(`Character.gender`); until `ybot.fbx` is here, everyone wears X Bot. A Character's own `model`,
once it has one, overrides both. Every model is imported through `mixamo_bones.tres` onto Godot's
humanoid skeleton (`retarget/bone_map` on its Skeleton3D in the import settings), which renames the
skeleton `GeneralSkeleton` and its bones to the humanoid names, so any clip made for any humanoid
plays on any model.

## Adding Y Bot, or more animations

1. On mixamo.com, choose **Y Bot**, and download it as **FBX Binary, T-pose, With Skin**. Save it as
   `assets/models/mixamo/ybot.fbx`.
2. Open the Godot editor. In the import dock for `ybot.fbx`, select its Skeleton3D (Advanced...),
   set **Retarget → Bone Map** to `mixamo_bones.tres`, and reimport. The male Characters wear it
   from then on; X Bot's clips play on it with nothing else to do.
3. For animations, download each one from Mixamo as **FBX Binary, Without Skin** (tick **In
   Place** for walks and runs), put it in `assets/models/mixamo/moves/`, and import it the same way
   with the same bone map (and **Loop** on for anything that repeats). Every model then plays it
   under the file's name. The game asks for `strike` (a weapon attack), `cast` (a spell), `fall`
   (knocked out), `cheer` (a victory), `agree` and `headShake` (conversation), `swim` and `tread`
   (swimming under way and at rest; tick **In Place**), `jump_start`, `jump`, `jump_land`,
   `slide_start`, `slide`, `slide_end`, `talk`, `wait`, and `idle`, `walk` and `run`; a file named
   for one of those replaces the motion the game plays today (most of them from Quaternius's
   libraries, `assets/models/moves/`). Anything else is kept for later.
