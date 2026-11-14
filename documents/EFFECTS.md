# Black Skies White Sands — Effects, Look and Feel

Research and direction for the `[Effects]` branch (November 2026): what was read, what it says,
and what the game builds from it. This file is ours, beside `SOURCE.md`: findings and
recommendations, not design. Roberto decides the look; every colour, shape and number named
here is a placeholder for him to replace. `ARCHITECTURE.md` describes what is built.

**How each claim is known.** *Read*: fetched and read on 2026-11-12, with its address under
Sources. *Seen*: measured or observed in this project. *Craft*: common practice in real-time
effects, stated from experience and not from a source read this month. A claim with no mark in
a section that names its sources is from those sources.

---

## 1. What Roberto asked for

- Graphics fit for painted textures: models that look like moving paintings in a 3D world,
  under high-fidelity light.
- Effects that are state of the art: spells, blows, trails of movement. What stands today is a
  lit ball, a hoop and a bar.
- **Magic is gold**, the colour of Rún. It is another colour only when a modifier makes it so:
  a ring that adds lightning turns it bluish, with arcs and bolts.
- Magic must look like magic and be very visible on the screen.
- A smoother camera. Dashes and double jumps on the mount, after Elden Ring's spectral steed.
- Sound, music and the interface brought along with it.
- The new PC's graphics card put to use.

## 2. The engine on this PC

**Read.** Official Godot 4.8 (beta 1 of 2026-10-15, beta 2 of 2026-10-29; feature freeze) has
**no DLSS, no NVIDIA Reflex and no frame generation**. Its upscalers are bilinear, FSR 1 and
FSR 2.2. DLSS, Ray Reconstruction, Reflex and a path tracer exist only in NVIDIA's own fork
(`NVIDIA-RTX/godot`, branch `nvidia-pt-dlss`, on a moving 4.8-dev base; the path tracer needs
Vulkan, and the DLSS runtime is installed separately under NVIDIA's licence). Two low-latency
pull requests are open and unmerged in the main engine (a CPU and GPU sync mode, and AMD's
Anti-Lag 2, which does nothing on this card).

**Decided (Roberto, 2026-11-12): the game stays on stock Godot 4.8.** What that gives the
RTX 5060 Laptop (8 GB):

| Wanted | What stock Godot offers | Note |
| --- | --- | --- |
| Sharper picture | Native resolution, MSAA, SMAA, 16x filtering | Temporal upscalers put out the one-pixel stars (seen, `ARCHITECTURE.md` §18), so FSR 2 stays out |
| Bounced light | SDFGI, SSIL, SSAO with multi-bounce, SSR | Already options; this card can afford them |
| Low latency | A swapchain of two images, a frame cap just under the refresh rate, exclusive fullscreen, input not accumulated | The engine's own advice; the cap is `refresh - refresh² / 3600` |
| High refresh | Frame caps past 120 | The page offers 30, 60 and 120 today |
| HDR screens | HDR output on Windows through D3D12 (4.7) | Needs a tonemapper other than Filmic or ACES; the night uses ACES, so this is an experiment to judge in pictures |

## 3. How an effect is built

### The anatomy

Every source agrees on three beats (read: 80.lv, Riot): **anticipation** (the effect gathers;
its length is a design number, since it is the warning), **climax** (the most elements, the
strongest contrast, the highest saturation) and **dissipation** (low contrast, low opacity,
short, so the spell does not simply stop).

And on layers. A spell is never one thing; it is a few simple things in agreement:

| Layer | What it is | Built from |
| --- | --- | --- |
| Core | The brightest, smallest part; where the eye lands | A small mesh or sprite, near white, past 1.0 so it blooms |
| Shell | The body's shape and colour | A mesh with scrolling noise, eroded at its edges |
| Trail | Where it came from; says which way it goes | A ribbon, thinning and dimming to its tail |
| Motes | Life round it: sparks, dust of Rún | A few particles, never the carrier of the shape |
| Mark | What it does to the ground: a ring, a circle | A flat mesh in polar space |
| Light | What it does to the world | One light without shadows, short-lived |
| Bend | The air it moves | Screen distortion, sparingly |
| Impact | The climax where it lands | Flash, ring, sparks, a lingering ember |

Elden Ring's own effect files are assembled from the same parts (read: the community's FXR
library lists its building blocks as point sprites, lines, billboards, multi-texture
billboards, models, tracers, distortion, radial blur, point and spot lights, light shafts and
lens flares, driven by emitters with a shape and forces).

### The techniques

onetupthree's two technique videos name eleven (read: titles and topic lists only; see §12 for
what could not be read). Each is a small shader habit, and together they are the kit:

| Technique | What it does | In Godot |
| --- | --- | --- |
| Tiling and offset | A texture slides over a mesh: the motion of nearly every effect | `UV * tiling + clock * speed`, textures set to repeat |
| Masking | A soft shape multiplies the noise, so the effect ends where the mesh's design says | A gradient along `UV`, or the mesh's vertex alpha (`COLOR.a`) |
| Distortion | One noise bends the lookup of another, so motion curls and never slides rigidly | Offset the second texture's UV by the first's value |
| Erosion | The effect dies by being eaten, not by fading: `smoothstep` of noise against a threshold | The threshold comes from the effect's age: `COLOR.a`, an instance uniform or particle data |
| Polar coordinates | A straight texture wrapped round a centre: rings, vortices, magic circles | `vec2(atan(y, x), length(p))` as the UV |
| Depth fade | The effect softens where it meets the ground and bodies, so no hard line of intersection | Compare against `hint_depth_texture` |
| Particle lifetime | Each particle tells its shader how old it is | `INSTANCE_CUSTOM` (`y / w` is the fraction of life in the default material) |
| Camera offset | A layer is pushed toward the eye so it draws in front of what it sits on | Move the vertex along the view direction |
| Vertex offset | The mesh itself swells and wobbles | Displace `VERTEX` along `NORMAL` by noise |
| Backface colours | Inside and outside of a shell differ, giving depth for nothing | `FRONT_FACING` picks the colour; culling off |
| Texture packing | Four grey textures in one file's channels | One RGBA sheet; the shader picks channels |

**Craft.** Meshes carry the shape and textures carry the motion. A slash is an arc of geometry
with a texture sliding along it; a shockwave is a ring whose texture runs outward; a pillar is a
cylinder. Particles add life and are never the shape (read, 80.lv: "use particle systems only
when necessary", and fake the rest with scrolling textures on meshes, for the sake of
overdraw). One gradient gives an effect all its colours, from core to edge, which is also what
makes recolouring a whole spell one change.

### Rules for reading it

From Riot's clarity rules (read) and the missile anatomy thread (read):

- **Preserve hierarchy.** "If everything is important, nothing is important." What matters
  most draws the most: bigger, brighter, sharper. A burst that fells is louder than a mote.
- **The visual is the hit box.** A ring drawn round a burst is as wide as the burst reaches.
- **A projectile says where it is going**: a head and a tail.
- **Keep noise low.** Dissipation is short; secondary layers are few.
- **One language a kind.** Whatever draws foes in looks one way everywhere.

### What Godot 4.8 gives and withholds

- **`Trail3D`** (read; new in 4.8): a standalone trail for "sword slashes or tire tracks".
  Lifetime 0.2 s and width 0.3 by default; aligned to the node (a slash) or to the camera;
  width by a curve, colour by a gradient. Its colour **clamps at 1.0**, so a trail that must
  bloom needs the custom material mode and a shader of our own; toggling `emitting` clears
  it; one trail a node; it grows only where frames are drawn (seen), so a headless probe sees
  none.
- **Particles** (read): trails, sub-emitters (at end, at collision, constantly), attractors,
  collision against a height field that follows the camera. Turbulence is 3D noise on the GPU
  and is for a few systems at a time.
- **Render modes** (read): `blend_premul_alpha` is "fully transparent = add, fully opaque =
  mix"; `fog_disabled` is meant for additive layers; anything that writes `ALPHA` is in the
  transparent pass and is absent from the screen and depth textures.
- **An effect first shown mid-game compiles then** (seen; the skill's GD-RND-04): one hidden
  instance of every effect stands in the world from the start.
- **`TIME` wraps every hour** and follows the time scale (read, seen): looping effects run on
  a clock of the game's own.

## 4. White sand, and why gold is hard

**Seen** (the skill's rendering notes, from this project): *additive light vanishes over a
bright ground*. White plus anything is white, and the desert round the Tower is the whitest
thing on the map. A glowing additive bolt, which is how most games draw magic, cannot be seen
over it at all. Gold is worse than blue for this: it is a light colour, close to the sand in
value.

What follows from it, for every effect in the game:

1. **Bodies are mixed, not added**: premultiplied alpha, so the saturated part of an effect
   covers what is behind it and only its faint edges add.
2. **Every element carries a contrast tone**, darker and more saturated than the ground: for Rún
   a deep amber that reads as the gold's own shadow. It sits at the effect's edges and in its
   trail, the way a painter rims a light with a dark to make it glow.
3. **The core goes past white**, so the bloom carries it where value cannot.
4. **It lights the world**: a spell throws its colour on the sand, which shows over white.
5. **Judged in pictures over sand, grass, stone, water and the night sky**, at Low and at the
   top tier, before any effect is called done.

6. **Gold is not fire** (added November 2026, after Roberto judged the first looks): an
   orange body with a red-amber rim, drawn as smoke that is eaten away with sparks rising
   off it, is a fire whatever it is called. Rún is yellow gold with a bronze rim, and it is
   particles: shells of light seen by their rim, clean rings and rays, glints, and motes
   that twinkle and hang. Smoke and rising streaks are kept for the elements that are those
   things.

## 5. Rún, and what changes its colour

Proposed, for Roberto to repaint: **Rún** as a pale-gold core, a yellow gold body, a bronze
contrast tone and a warm light. What a spell is made of is data (`SpellElement`: first built
as `SpellAspect`, colours alone, until spells were given elements in November 2026): its
three tones, its light, an extra layer of its own, and what it does.

**Gold stays at the heart of every spell.** Each look has a heart (its glowing middle, its
glint, its motes) that keeps Rún's tones under any element; the element colours the shell, the
trail and its own layer.

A spell stops being gold by being given an element at its base (one of SOURCE.md's ten), or,
for a spell of pure Rún, by a modifier that names one. The first modifier wired is Roberto's
own example: the ring that has a spell arc turns it a blue-white lightning, with forked arcs
as its extra layer. Which other rings and skills name an element is his to say.

**References read for vocabulary** (Elden Ring's wiki, descriptions only): Golden Order and
Erdtree incantations are gold and built from rings, arcs and pillars ("multilayered golden
ring of light", "procession of golden arcs", "golden shockwave", "pillar of light");
glintstone sorceries are shards and comets with a "trailing tail"; gravity pulls in before it
bursts; the dragon cult's lightning is red. The gold family's shapes (ring, arc, pillar, hail)
fit a magic of particles of light, and are what the first looks draw on.

## 6. Painted surfaces under real light

Sources read: a painted-normal case study (Jiang), a hand-painted PBR scene (Perry, 80.lv),
Dishonored 2's material production (Gombart, 80.lv), Disco Elysium's texturing notes, a
painted-world renderer (Rahteenko), Heckel's painterly shaders.

**The consensus:**

- **Paint the normal map with the albedo.** A painted colour map alone breaks the moment the
  light moves ("the illusion would break as lighting conditions changed"); a painted normal
  keeps the strokes answering the light.
- **Shape the light in the shader**: split it into a light, a middle and a dark value, and
  lift the shadows ("remapped the shadow values to appear brighter"), in the colour of the
  ambient.
- **Strokes follow form**, along the short or the long axis of what they describe.
- **Detail is medium-sized.** Arkane: "I have to concentrate on medium size details"; fine
  noise is what makes a surface read as a photograph.
- **A filter over the whole screen erases detail by design**, is costly, and swims as the
  camera moves. This project tried Kuwahara and then brushwork on the sand, and retired both.
  It is not proposed again.

**What the branch builds:** a surface shader whose light falls in three brushed values, the
boundaries between them broken by a stroke map laid in the model's own UVs (so they are
stable in motion and cost a texture read), with lifted violet shadows and highlights laid as
dabs. Stand-in brushed colour and normal maps are generated to judge it on the mannequins.

**The contract for Roberto's painted models** (a proposal):

| Map | What to paint |
| --- | --- |
| Colour | Local colour in strokes that follow the form. Little or no painted light: the shader lays the light. Occlusion in the creases is welcome |
| Normal | The same strokes, painted over the baked normal, so each stroke has an edge the light catches |
| Roughness and metal | Broad areas, few values; wear in roughness alone |

Strokes should be a few centimetres across on a body seen from the game's camera, which is to
say a few pixels wide at 1080 lines, never finer.

## 7. Camera

Sources read: Kaufmann's breakdown of third-person cameras, Buehler's survey of common
problems. What applies to a camera that already has a spring arm, a sweep against walls,
lock-on and a lens that opens with speed:

- **Track each axis by itself.** Solar Ash smooths only vertically against the ground under
  the hero, so a jump is not followed and the horizon stays still.
- **Blend framing on the picture plane**, not in the world: a lock-on keeps the leader and the
  foe both in frame.
- **Pull distance before opening the lens**: of a field of view that changes, Kaufmann warns
  "it'll make people sick."
- **A camera that bounces off walls** is the commonest fault; whiskers (side rays that see a
  wall coming) are the cure.
- **Centre behind the hero when a fight or a sprint begins** (Arkham Asylum), softly, and never
  against the player's own hand.
- **Shake is short and does not turn the camera.**

## 8. Mounted movement

**Read** (Elden Ring's wiki, Torrent): a "unique double jump ability", whose direction can
change in mid-air; a dash that, repeated, doubles the speed; no dodge and no guard on
horseback; weapon skills unusable; the steed cannot be called in dungeons.

**Read** (Deadlock's wiki, for this game's own movement): a ground dash covers 10 m in about
0.7 s and an air dash 8 m in about 0.5; one air dash and one air jump a jump; a dash-jump costs
two charges and is taken about two thirds through the dash; a slide wants about 9 m/s or a
slope; there is no fall damage.

**What the branch builds:** a rider's mount dashes, jumps a second time in the air, dashes in
the air and jumps out of a dash, each for a charge as on foot. A mount never slides, crouches,
kicks off or runs along a wall, climbs a ledge, flies, glides, dives or runs on water, whatever
skills the leader holds.

## 9. Sound and music

**Read** (the engine's class reference):

- `AudioStreamRandomizer` picks among samples and varies pitch and loudness (`random_pitch` is
  a frequency ratio; `random_volume_offset_db`), with a mode that never repeats a sample twice
  running. It is what keeps a sword from sounding like a machine.
- `AudioStreamInteractive` holds clips and a table of transitions between them: at once, on
  the next beat, on the next bar or at the clip's end, with a fade counted in beats.
- `AudioStreamSynchronized` plays up to 32 streams locked together, each with a volume of its
  own: music in layers.
- Not confirmed from the pages read: how a clip is switched at run time, and whether imported
  music needs its tempo set for the beat to be known. Both are checked on the engine before
  anything is built on them.

**What the branch builds:** every effect names its sounds, heard in 3D where it is, varied;
the Tower's halls ring where the open sand does not; the battle's music comes in on the beat.

## 10. Budgets

**Seen** (`tests/look.sh bench`, the RTX 5060 Laptop on its charger, Godot 4.8 beta 1 through
Direct3D 12, a 1920 × 1080 window, vsync off, medians of 300 frames, 2026-11-13):

| View | Low | Medium | High | Ultra |
| --- | --- | --- | --- | --- |
| By the Tower | 3.0 ms | 3.2 ms | 3.7 ms | 6.0 ms |
| Open sand | 3.0 ms | 3.1 ms | 4.1 ms | 6.0 ms |
| The forest | 3.0 ms | 4.0 ms | 5.4 ms | 7.2 ms |

**The card was never the limit until this branch.** As the branch began the same views took
25 to 34 ms at every tier, with the card idle for most of each frame: its own share was 1 to 5
ms, and the processor spent 20 to 28 ms drawing some 260 objects. Timing the view with one
node of the world held still at a time found it in one place: the field that bends the grass
swapped the texture behind a global shader sampler every frame, and every material that reads
that sampler was made again each time. A field now writes always into the one picture it
shows (`ARCHITECTURE.md` §15a). So Ultra has headroom on this card, about 140 frames a second
in the forest, and a tier above it is affordable; and the lesson for effects is the same one:
**never swap a texture a global sampler points at; write into it.**

Still to be measured: the cost of a fight's worth of effects, and the count of particles,
lights and transparent layers an Effects option should scale.

## 11. What stands in the way, in one place

| Trap | Answer |
| --- | --- |
| Additive light vanishes over white sand | Premultiplied alpha, a contrast tone, bloom, cast light (§4) |
| An effect compiles when first shown | Every effect instanced once, hidden, at load |
| `Trail3D`'s colour clamps at 1 | A custom trail shader raising the colour |
| `Trail3D` grows only on drawn frames | Trails are judged in looks, never in probes |
| `TIME` wraps and follows the time scale | A clock the game advances |
| Temporal upscaling puts out the stars | Spatial upscaling only |
| Transparent layers do not sort well | Few layers, each with a fixed draw priority |

## 12. What could not be read

- **onetupthree's videos.** The video Roberto linked is "Night Elf Scythe — VFX Breakdown ft.
  Godot". Neither it nor the two technique videos could be read: the tools get no transcript
  from YouTube, and the Patreon post and ArtStation page refused. The technique names in §3
  are from the videos' own topic lists as indexed elsewhere; how each is implemented here is
  craft, not a transcription. If a moment of a video shows something to match, Roberto says
  which and it is built to the picture.
- **A developer's account of Elden Ring's or Deadlock's effects.** None was found. What is
  here is the modding community's file format and the wikis' descriptions.
- **NVIDIA's fork** was not built or run; what it offers is from its downstream builds' notes.

## Sources

Read on 2026-11-12 unless marked.

- Godot: [4.8 beta 1](https://godotengine.org/article/dev-snapshot-godot-4-8-beta-1/),
  [4.8 beta 2](https://godotengine.org/article/dev-snapshot-godot-4-8-beta-2/),
  [resolution scaling](https://docs.godotengine.org/en/latest/tutorials/3d/resolution_scaling.html),
  [HDR output](https://docs.godotengine.org/en/latest/tutorials/rendering/hdr_output.html),
  [jitter, stutter and input lag](https://docs.godotengine.org/en/latest/tutorials/rendering/jitter_stutter.html),
  [Trail3D](https://docs.godotengine.org/en/latest/classes/class_trail3d.html) and
  [using it](https://docs.godotengine.org/en/latest/tutorials/3d/using_trail_3d.html),
  [3D particles](https://docs.godotengine.org/en/latest/tutorials/3d/particles/index.html),
  [spatial shaders](https://docs.godotengine.org/en/latest/tutorials/shaders/shader_reference/spatial_shader.html),
  [AudioStreamInteractive](https://docs.godotengine.org/en/latest/classes/class_audiostreaminteractive.html),
  [AudioStreamSynchronized](https://docs.godotengine.org/en/latest/classes/class_audiostreamsynchronized.html),
  [AudioStreamRandomizer](https://docs.godotengine.org/en/latest/classes/class_audiostreamrandomizer.html).
  The pages are the `latest` branch, headed 4.7.
- NVIDIA on Godot: [NVIDIA-RTX/godot](https://github.com/NVIDIA-RTX/godot),
  [Diginaat/godot](https://github.com/Diginaat/godot),
  [a guide to the fork](https://ziva.sh/blogs/godot-ray-tracing), pull requests
  [100031](https://github.com/godotengine/godot/pull/100031) and
  [96991](https://github.com/godotengine/godot/pull/96991).
- Effects: onetupthree's
  [Night Elf Scythe breakdown](https://www.youtube.com/watch?v=MkLRaIZauAA),
  [Common VFX Shader Techniques](https://www.youtube.com/watch?v=N9ilhL8JFes) and
  [MORE VFX Shader Techniques](https://www.youtube.com/watch?v=pLyp9MR6FVM) (titles and topic
  lists only); [VFX sketchbook for Godot 4](https://github.com/gtibo/VFX-sketchbook-Godot-4.x)
  (MIT; shaders read for technique, nothing copied);
  [VFX staples: shape, colour and motion](https://80.lv/articles/vfx-staples-shape-color-and-motion/);
  [Anatomy of a League of Legends missile, part 2](https://realtimevfx.com/t/anatomy-of-a-league-of-legends-missile-part-2-what-are-we-communicating-with-our-vfx/13062);
  [Clarity in League](https://www.leagueoflegends.com/en-au/news/dev/clarity-in-league/);
  [the FXR library](https://fxr-docs.pages.dev/) and
  [its classes](https://fxr-js-docs.evto.cc/modules.html).
- References: Elden Ring's wiki on
  [sorceries](https://eldenring.wiki.fextralife.com/Sorceries),
  [incantations](https://eldenring.wiki.fextralife.com/Incantations) and
  [Torrent](https://eldenring.wiki.fextralife.com/Torrent); Deadlock's wiki on
  [movement](https://deadlock.wiki/Movement) and [stamina](https://deadlock.wiki/Stamina).
- Painted surfaces: [Painterly Texture](https://jss6088.github.io/projects/agd/painterly-texture.html);
  [a hand-painted harbour](https://80.lv/articles/creating-hand-painted-3d-harbor-scene-designed-around-gameplay/);
  [materials of Dishonored 2](https://80.lv/articles/asset-material-production-in-dishonored-2/);
  [texturing in Disco Elysium](https://discoelysium.com/devblog/2016/07/18/texturing-game-assets);
  [rendering a painted world](https://www.gamedeveloper.com/programming/rendering-painted-world-in-jg);
  [On Crafting Painterly Shaders](https://blog.maximeheckel.com/posts/on-crafting-painterly-shaders).
- Camera: [Third Person Cameras in Games](https://blog.littlepolygon.com/posts/cameras);
  [Third person camera view in games](https://www.gamedeveloper.com/design/third-person-camera-view-in-games---a-record-of-the-most-common-problems-in-modern-games-solutions-taken-from-new-and-retro-games).
