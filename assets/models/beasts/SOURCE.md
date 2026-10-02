# Beasts — sources and licences

Placeholders for the creatures the archetypes bring (GAME.md, Archetypes): a Knight's mount, a
Hunter's companion, a Druid's shape. **Each Character is to have their own** — Aeron his griffin,
Elinor her lioness — with models and animations of Roberto's; these three stand in for all of
them until then. Every file here is **CC0 1.0** (public domain): no attribution is required, and
they may be changed and shipped.

| File | Stands in for | What it is | Where it came from |
| --- | --- | --- | --- |
| `horse.glb` | Every Knight's mount (`characters/beasts/horse.tres`) | A horse with idle, walk, gallop, gallop-jump, headbutt, kick, flinch and death clips | Quaternius, *Ultimate Animated Animal Pack*: <https://poly.pizza/m/qvTrSG9pZF> |
| `wolf.glb` | Every Hunter's companion (`characters/beasts/lion.tres`), **tinted tawny as a lion** | A wolf with idle, walk, gallop, gallop-jump, attack, flinch and death clips | The same pack: <https://poly.pizza/m/P1gU3Qkr9r> |
| `stag.glb` | Every Druid's shape (`characters/beasts/stag.tres`) | A stag with the horse's clips | The same pack: <https://poly.pizza/m/tQdzbZ1Cmw> |

Downloaded as GLB from Poly Pizza (no login) in October 2026, and used as they came. **No free
animated lion could be had**: Poly Pizza's lions are static meshes (CC-BY), Sketchfab's need an
account to download, and the animated ones on itch.io are paid. The wolf is the nearest
four-legged hunter with the right clips in the same style; a lion dropped in at
`characters/beasts/lion.tres` (its model, its length and its clips' names) replaces it everywhere.

Each model faces +z and stands about 5 units long, so its `Beast` turns it half round and fits it
to a length in metres. Every clip is in the file twice, once under the armature's name
(`AnimalArmature|Gallop`); the game asks for the plain one. The pack also has a bull, a cow, a
deer, a fox, a husky, an alpaca and a white horse, for when a second mount or shape is wanted.

Riding has no clip of its own: the rider plays the animation library's `Driving` loop (seated,
hands held out, as on reins) and `RideModifier` turns the legs astride over whatever plays.
