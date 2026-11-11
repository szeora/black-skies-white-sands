#!/usr/bin/env python3
"""Check compositing continuity, registration, colour space, and exported height precision."""

import copy
import importlib.util
from pathlib import Path
import tempfile
import unittest

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location('terrain_bake', ROOT / 'world/terrain/authoring/bake.py')
BAKE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BAKE)


class TerrainBakeTests(unittest.TestCase):
    """Exercise joins with independent surfaces rather than copying the production equations."""

    def setUp(self):
        """Make a small coast with two differently elevated and coloured source terrains."""
        first = dict(name='first', centre=[-8, 0], size=[48, 48], rotation=0,
                     height_scale=1, height_zero=0, height_offset=0, region=1, life=0,
                     edge_blend=0.5, shape=3, edge_warp=0)
        second = dict(first, name='second', centre=[8, 0], region=0, life=0.75)
        self.layout = dict(version=1, pixel_size=1, corner=[-40, -40], size=[80, 80],
                           sea_level=-11, seabed=-32, shore_weight=0.25, seam_smoothing=0,
                           pieces=[first, second])
        self.red = np.broadcast_to(np.array([1, 0, 0], np.float32), (33, 33, 3)).copy()
        self.blue = np.broadcast_to(np.array([0, 0, 1], np.float32), (33, 33, 3)).copy()
        self.sources = [(first, np.full((33, 33), 8, np.float32), self.red, None),
                        (second, np.full((33, 33), 16, np.float32), self.blue, None)]

    def test_overlap_is_continuous_and_bounded(self):
        """A join between mismatched heights has no step or out-of-range colour."""
        height, colour, ground, _, _ = BAKE.compose(self.layout, self.sources)
        self.assertAlmostEqual(float(height[40, 40]), 12)
        self.assertLess(float(np.max(abs(np.diff(height[40, 32:49])))), 1)
        np.testing.assert_allclose(colour[40, 40], [0.5, 0, 0.5])
        self.assertAlmostEqual(float(ground[40, 40, 3]), 0.5)
        self.assertTrue(np.isfinite(height).all())
        self.assertTrue(((colour >= 0) & (colour <= 1)).all())

    def test_native_interior_is_preserved(self):
        """An unshared source interior retains its actual elevation and colour."""
        self.layout['pieces'] = self.layout['pieces'][:1]
        height, colour, _, _, dominance = BAKE.compose(self.layout, self.sources[:1])
        self.assertEqual(float(height[40, 32]), 8)
        np.testing.assert_array_equal(colour[40, 32], [1, 0, 0])
        self.assertEqual(float(dominance[40, 32]), 1)

    def test_rotation_keeps_height_and_colour_registered(self):
        """A 90-degree rotation moves a source's height and colour features together."""
        piece = self.layout['pieces'][0]
        piece.update(centre=[0, 0], rotation=90)
        self.layout['pieces'] = [piece]
        ramp = np.broadcast_to(np.linspace(0, 1, 33, dtype=np.float32), (33, 33)).copy()
        height, colour, _, _, _ = BAKE.compose(
            self.layout, [(piece, ramp, np.repeat(ramp[:, :, None], 3, axis=2), None)])
        self.assertGreater(float(height[48, 40]), float(height[32, 40]))
        np.testing.assert_allclose(height[32:49, 40], colour[32:49, 40, 0])

    def test_plaza_and_seabed(self):
        """The protected plaza is flat and the file's boundary stays below open water."""
        self.layout['plaza'] = dict(centre=[0, 0], radius=4, blend=8, height=0)
        height, _, _, _, _ = BAKE.compose(self.layout, self.sources)
        np.testing.assert_array_equal(height[38:43, 38:43], 0)
        for edge in [height[0], height[-1], height[:, 0], height[:, -1]]:
            np.testing.assert_array_equal(edge, -32)

    def test_colour_space(self):
        """A half blend of black and white encodes near 188 rather than a dark 128."""
        encoded = BAKE.to_srgb(np.array([0.5], np.float32))
        self.assertAlmostEqual(float(encoded[0]) * 255, 187.516, places=2)
        values = np.linspace(0, 1, 100, dtype=np.float32)
        np.testing.assert_allclose(BAKE.to_linear(BAKE.to_srgb(values)), values, atol=1e-6)

    def test_repeatability_and_float_export(self):
        """The same layout bakes identically and EXR preserves signed fractional metres."""
        first = BAKE.compose(self.layout, self.sources)
        second = BAKE.compose(self.layout, self.sources)
        for one, two in zip(first, second):
            np.testing.assert_array_equal(one, two)
        first[0][40, 40] = -3.1415927
        with tempfile.TemporaryDirectory() as folder:
            BAKE.write_outputs(self.layout, first, Path(folder), {}, self.sources)
            np.testing.assert_array_equal(BAKE.read_height(Path(folder) / 'height.exr'), first[0])

    def test_invalid_layouts_are_rejected(self):
        """Invalid cell sizes and duplicate sources fail before creating any outputs."""
        for change in [dict(pixel_size=0), dict(size=[80.5, 80]), dict(shore_weight=0)]:
            with self.subTest(change=change), self.assertRaises(ValueError):
                BAKE.validate(dict(self.layout, **change))
        duplicate = copy.deepcopy(self.layout)
        duplicate['pieces'][1]['name'] = 'first'
        with self.assertRaises(ValueError):
            BAKE.validate(duplicate)

    def test_warped_footprint_fades_at_source_edges(self):
        """Irregular footprints cannot expose a square cut through a source's outer pixels."""
        piece = dict(self.layout['pieces'][0], edge_warp=0.4)
        edge = np.linspace(0, 1, 100, dtype=np.float32)
        for u, v in [(edge, np.zeros(100)), (edge, np.ones(100)),
                     (np.zeros(100), edge), (np.ones(100), edge)]:
            np.testing.assert_array_equal(BAKE.weight_of(piece, u, v), 0)

    def test_directional_fade_preserves_inland_terrain(self):
        """A coastal overlay stops before the protected mountain interior."""
        piece = dict(self.layout['pieces'][0], centre=[0, 0], size=[48, 48],
                     fades=[dict(axis='x', **{'from': -12, 'to': 0})])
        u = np.array([0.25, 0.5, 0.75])
        weight = BAKE.weight_of(piece, u, np.full(3, 0.5))
        self.assertGreater(float(weight[0]), 0)
        np.testing.assert_array_equal(weight[1:], 0)

    def test_southern_beaches_are_golden_and_keep_the_waterline(self):
        """Beach grading preserves land/water membership and changes only eligible coast."""
        self.layout['coastal_sand'] = dict(texture='first', texture_size=32,
                                         tint_srgb=[0.9, 0.76, 0.5], regions_below=0.25,
                                         region_blend=0.2, width=4, blend=4, shelf=4, rise=1)
        rows, columns = np.mgrid[:81, :81]
        height = (columns - 40).astype(np.float32) - 11
        original = height.copy()
        colour = np.ones((81, 81, 3), np.float32)
        region = np.where(rows < 40, 1, 0).astype(np.float32)
        sources = [(self.sources[0][0], self.sources[0][1], colour[:33, :33], None)]
        graded, tinted, beach, damp = BAKE.coastal_sand(
            self.layout, height, colour, region, sources)
        np.testing.assert_array_equal(graded > -11, original > -11)
        np.testing.assert_array_equal(graded[:40], original[:40])
        np.testing.assert_allclose(BAKE.to_srgb(tinted[60, 42]), [0.9, 0.76, 0.5], atol=1e-6)
        self.assertEqual(float(beach[60, 42]), 1)
        self.assertGreater(float(damp[60, 41]), 0)
        self.assertLess(float(graded[60, 44] - graded[60, 41]), 1)

    def test_continent_outline_is_independent_of_source_edges(self):
        """The continent can extend a connecting shore beyond a source's cropped footprint."""
        self.layout['pieces'] = [self.layout['pieces'][0]]
        self.layout['landmass'] = dict(shore_blend=8, shelf=8,
                                      outline=[[-28, -24], [24, -24], [28, 24], [-24, 24]])
        height, _, _, _, _ = BAKE.compose(self.layout, self.sources[:1])
        self.assertGreater(float(height[40, 63]), -11)
        self.assertLess(float(height[0, 0]), -28)
        self.assertTrue(np.isfinite(height).all())

    def test_closed_outline_has_no_corner_at_its_seam(self):
        """A free-form outline closes continuously and retains its authored proportions."""
        curve = BAKE.smooth_curve([[0, -16], [8, 0], [0, 16], [-8, 0]], step=1, closed=True)
        np.testing.assert_allclose(curve[0], curve[-1], atol=1e-6)
        self.assertGreater(float(np.ptp(curve[:, 1])), float(np.ptp(curve[:, 0])) * 1.9)

    def test_tiny_coverage_does_not_darken_source_edges(self):
        """Normalizing a tiny feather keeps its source colour and biome instead of black rims."""
        self.layout['pieces'] = self.layout['pieces'][:1]
        self.layout['landmass'] = dict(shore_blend=8, shelf=8,
                                      outline=[[-32, -32], [32, -32], [32, 32], [-32, 32]])
        piece, height, tint, _ = self.sources[0]
        result = BAKE.compose(self.layout, [(piece, height, tint,
                                            np.full((33, 33), 1e-12, np.float32))])
        np.testing.assert_allclose(result[1][40, 32], [1, 0, 0], atol=1e-6)
        self.assertAlmostEqual(float(result[2][40, 32, 3]), 1)

    def test_rocky_growth_follows_sparse_erosion_depressions(self):
        """Golden growth occupies a small fraction of hollows, leaving rocky ground dominant."""
        piece = dict(self.layout['pieces'][0], life=0.12,
                     life_patches=dict(size=8, fraction=0.08, peak=0.72))
        y, x = np.mgrid[:129, :129]
        height = (20 - 10 * np.exp(-((x - 64)**2 + (y - 64)**2) / 100)).astype(np.float32)
        life = BAKE.life_of(piece, height)
        self.assertGreater(float(life[64, 64]), 0.7)
        self.assertLess(np.mean(life > 0.35), 0.08)
        np.testing.assert_allclose(BAKE.life_of(piece, np.zeros_like(height)), 0.12)
        for change in [dict(size=0), dict(fraction=0), dict(peak=1.1)]:
            layout = copy.deepcopy(self.layout)
            layout['pieces'][0] = dict(piece, life_patches=dict(piece['life_patches'], **change))
            with self.assertRaises(ValueError):
                BAKE.validate(layout)

    def test_draft_cannot_be_a_source(self):
        """The assembly example is refused even if someone adds it to the source list."""
        self.layout['pieces'][0]['name'] = 'combination_draft'
        with self.assertRaises(ValueError):
            BAKE.load_sources(self.layout, Path('/does-not-exist'))


if __name__ == '__main__':
    unittest.main()
