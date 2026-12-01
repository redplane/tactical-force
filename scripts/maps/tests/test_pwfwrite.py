import struct
import unittest

import _path  # noqa: F401
import pwfwrite as pw


def read_back(data: bytes):
    """A reader that mirrors game_shared/nav/tf_nav_pwf.cpp (offsets of the C++ parser)."""
    assert data[:7] == b"PODWAY!"
    version, count = struct.unpack_from("<ii", data, 8)
    name = data[16:48].split(b"\x00")[0].decode()
    author = data[48:80].split(b"\x00")[0].decode()
    assert len(data) == 80 + 204 * count
    nodes = []
    for i in range(count):
        r = 80 + 204 * i
        index, flags = struct.unpack_from("<iI", data, r)
        origin = struct.unpack_from("<3f", data, r + 8)
        radius = struct.unpack_from("<f", data, r + 20)[0]
        to = struct.unpack_from("<8h", data, r + 40)
        lflags = struct.unpack_from("<8H", data, r + 56)
        vel = [struct.unpack_from("<3f", data, r + 72 + 12 * s) for s in range(8)]
        dist = struct.unpack_from("<8i", data, r + 168)
        nodes.append((index, flags, origin, radius, to, lflags, vel, dist))
    return version, count, name, author, nodes


class PackTests(unittest.TestCase):
    def two_nodes(self):
        a = pw.Node(origin=(1.0, 2.0, 36.0), flags=4, radius=8.0, links=[pw.Link(to=1, flags=1, distance=100, velocity=(1.0, 2.0, 3.0))])
        b = pw.Node(origin=(101.0, 2.0, 36.0), links=[pw.Link(to=0, distance=100)])
        return [a, b]

    def test_header_and_size(self):
        data = pw.pack("tf_breaktest", "me", self.two_nodes())
        self.assertEqual(len(data), pw.HEADER_SIZE + 2 * pw.RECORD_SIZE)
        self.assertEqual((pw.HEADER_SIZE, pw.RECORD_SIZE), (80, 204))
        version, count, name, author, _ = read_back(data)
        self.assertEqual((version, count, name, author), (7, 2, "tf_breaktest", "me"))

    def test_records_round_trip(self):
        _, _, _, _, nodes = read_back(pw.pack("m", "a", self.two_nodes()))
        index, flags, origin, radius, to, lflags, vel, dist = nodes[0]
        self.assertEqual((index, flags, origin, radius), (0, 4, (1.0, 2.0, 36.0), 8.0))
        self.assertEqual(to, (1, -1, -1, -1, -1, -1, -1, -1))
        self.assertEqual(lflags[0], 1)
        self.assertEqual(vel[0], (1.0, 2.0, 3.0))
        self.assertEqual(dist[0], 100)
        self.assertEqual(nodes[1][4][0], 0)
        self.assertEqual(nodes[1][0], 1)

    def test_unused_slots_are_none(self):
        _, _, _, _, nodes = read_back(pw.pack("m", "a", self.two_nodes()))
        self.assertEqual(nodes[1][4][1:], (-1,) * 7)
        self.assertEqual(nodes[1][5], (0,) * 8)

    def test_deterministic(self):
        self.assertEqual(pw.pack("m", "a", self.two_nodes()), pw.pack("m", "a", self.two_nodes()))

    def test_too_many_links(self):
        nodes = [pw.Node(origin=(0.0, 0.0, 0.0)) for _ in range(10)]
        nodes[0].links = [pw.Link(to=i) for i in range(1, 10)]
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "a", nodes)

    def test_eight_links_are_fine(self):
        nodes = [pw.Node(origin=(float(i), 0.0, 0.0)) for i in range(9)]
        nodes[0].links = [pw.Link(to=i) for i in range(1, 9)]
        _, _, _, _, back = read_back(pw.pack("m", "a", nodes))
        self.assertEqual(back[0][4], (1, 2, 3, 4, 5, 6, 7, 8))

    def test_link_to_missing_node_or_itself(self):
        a = pw.Node(origin=(0.0, 0.0, 0.0), links=[pw.Link(to=5)])
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "a", [a])
        b = pw.Node(origin=(0.0, 0.0, 0.0), links=[pw.Link(to=0)])
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "a", [b])
        c = pw.Node(origin=(0.0, 0.0, 0.0), links=[pw.Link(to=-1)])
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "a", [c])

    def test_node_count_limits(self):
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "a", [])
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "a", [pw.Node(origin=(0.0, 0.0, 0.0)) for _ in range(pw.MAX_NODES + 1)])
        pw.pack("m", "a", [pw.Node(origin=(0.0, 0.0, 0.0)) for _ in range(pw.MAX_NODES)])

    def test_names_longer_than_31_characters(self):
        with self.assertRaises(pw.PwfError):
            pw.pack("x" * 32, "a", self.two_nodes())
        with self.assertRaises(pw.PwfError):
            pw.pack("m", "y" * 32, self.two_nodes())
        pw.pack("x" * 31, "y" * 31, self.two_nodes())

    def test_write_pwf_to_file_object(self):
        import io
        buf = io.BytesIO()
        pw.write_pwf(buf, "m", "a", self.two_nodes())
        self.assertEqual(buf.getvalue(), pw.pack("m", "a", self.two_nodes()))


if __name__ == "__main__":
    unittest.main()
