import io
import unittest

import _path  # noqa: F401
from mapgen import Entity, FACES, MapGenError, box, hollow_room, validate, write_map


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def normal(face):
    return cross(sub(face.p0, face.p1), sub(face.p2, face.p1))


class BoxTests(unittest.TestCase):
    def test_normals_point_outward_on_every_axis(self):
        faces = box((0, 0, 0), (10, 20, 30), "tf_a")
        self.assertEqual(len(faces), 6)
        expected = [(-1, 0, 0), (1, 0, 0), (0, -1, 0), (0, 1, 0), (0, 0, -1), (0, 0, 1)]
        for face, want in zip(faces, expected):
            n = normal(face)
            axis = [i for i, v in enumerate(want) if v][0]
            self.assertGreater(n[axis] * want[axis], 0)
            self.assertEqual([v for i, v in enumerate(n) if i != axis], [0, 0])

    def test_per_face_textures_and_null_default(self):
        faces = box((0, 0, 0), (1, 1, 1), {"+z": "tf_top", "-z": "tf_bot"})
        self.assertEqual({f.texture for f in faces}, {"tf_top", "tf_bot", "null"})
        self.assertEqual(faces[FACES.index("+z")].texture, "tf_top")

    def test_degenerate_box_raises(self):
        for mins, maxs in (((0, 0, 0), (0, 1, 1)), ((0, 0, 0), (1, 0, 1)), ((0, 0, 5), (1, 1, 5))):
            with self.assertRaises(MapGenError):
                box(mins, maxs, "tf_a")

    def test_texture_name_rules(self):
        with self.assertRaises(MapGenError):
            box((0, 0, 0), (1, 1, 1), "a" * 16)
        with self.assertRaises(MapGenError):
            box((0, 0, 0), (1, 1, 1), "Tf_A")
        with self.assertRaises(MapGenError):
            box((0, 0, 0), (1, 1, 1), "tf-a")
        with self.assertRaises(MapGenError):
            box((0, 0, 0), (1, 1, 1), "")
        box((0, 0, 0), (1, 1, 1), "a" * 15)  # exactly 15 is fine


class ValidateTests(unittest.TestCase):
    def world(self):
        return Entity("worldspawn", {"mapversion": "220"}, [box((0, 0, 0), (8, 8, 8), "tf_a")])

    def test_worldspawn_first(self):
        with self.assertRaises(MapGenError):
            validate([Entity("info_player_start"), self.world()])
        with self.assertRaises(MapGenError):
            validate([])

    def test_brush_entity_needs_brushes(self):
        with self.assertRaises(MapGenError):
            validate([self.world(), Entity("func_button")])

    def test_physbox_needs_origin_brush(self):
        crate = box((0, 0, 0), (8, 8, 8), "tf_a")
        with self.assertRaises(MapGenError):
            validate([self.world(), Entity("func_physbox", brushes=[crate])])
        validate([self.world(), Entity("func_physbox", brushes=[crate, box((2, 2, 2), (4, 4, 4), "origin")])])

    def test_point_entity_is_fine(self):
        validate([self.world(), Entity("light", {"origin": "0 0 0"})])


class WriteTests(unittest.TestCase):
    def render(self):
        buf = io.StringIO()
        write_map([Entity("worldspawn", {"mapversion": "220"}, [box((0, 0, 0), (8, 8, 8), "tf_a")]),
                   Entity("light", {"origin": "1 2 3"})], buf)
        return buf.getvalue()

    def test_deterministic(self):
        self.assertEqual(self.render(), self.render())

    def test_format(self):
        text = self.render()
        self.assertIn('"mapversion" "220"', text)
        self.assertIn("[ 0 1 0 0 ] [ 0 0 -1 0 ] 0 0.5 0.5", text)
        self.assertIn('"origin" "1 2 3"', text)
        self.assertTrue(text.startswith("//"))
        self.assertNotIn("\r", text)


class HollowRoomTests(unittest.TestCase):
    def test_brushes_overlap_at_every_edge(self):
        room = hollow_room((0, 0, 0), (100, 100, 100), 16, {"floor": "tf_f", "ceiling": "tf_c", "walls": "tf_w"})
        self.assertEqual(len(room), 6)

        def aabb(brush):
            pts = [p for f in brush for p in (f.p0, f.p1, f.p2)]
            return [min(p[i] for p in pts) for i in range(3)], [max(p[i] for p in pts) for i in range(3)]

        def overlap(a, b):
            (a0, a1), (b0, b1) = aabb(a), aabb(b)
            return all(min(a1[i], b1[i]) > max(a0[i], b0[i]) for i in range(3))

        floor, ceil, wx1, wx2, wy1, wy2 = room
        edges = [(floor, wx1), (floor, wx2), (floor, wy1), (floor, wy2),
                 (ceil, wx1), (ceil, wx2), (ceil, wy1), (ceil, wy2),
                 (wx1, wy1), (wx1, wy2), (wx2, wy1), (wx2, wy2)]
        for a, b in edges:
            self.assertTrue(overlap(a, b))


if __name__ == "__main__":
    unittest.main()
