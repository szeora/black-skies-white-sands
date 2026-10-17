# Tree LOD captures

Generated from the project's CC0 Quaternius trees in `assets/models/nature/kit/` using
`world/terrain/authoring/bake_trees.gd`. The source and licence are documented in
`assets/models/nature/SOURCE.md`. Each JSON records the exact model, bounds and capture size.

Each colour and object-normal atlas contains eight 256 × 256 azimuths of the original mesh,
with its current foliage textures and tints. ShaderMaterial resources register their bounds.
The normal atlases are captured and sampled as sRGB so decoding recovers the original linear
normal encoding. Alpha-coverage mipmaps keep distant foliage from disappearing.

Rebake after changing the source models or tree tints, then reimport the generated images.
