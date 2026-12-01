import json
import math
import os
import tempfile
import unittest
from collections import deque

import _path  # noqa: F401
import gen_breaktest_map as g
import mapgen

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_breaktest.map")
RECIPE = os.path.join(ROOT, "content", "tactical-force-src", "texgen", "tf_dev.json")


def of(ents, cls):
    return [e for e in ents if e.classname == cls]


def by_target(ents):
    return {e.keys["targetname"]: e for e in of(ents, "func_breakable")}


def reachable(nodes, start, blocked_links=()):
    """Nodes reachable from start without the directed links in blocked_links ((a, b) pairs)."""
    seen = {start}
    queue = deque([start])
    while queue:
        a = queue.popleft()
        for link in nodes[a].links:
            if (a, link.to) in blocked_links or link.to in seen:
                continue
            seen.add(link.to)
            queue.append(link.to)
    return seen


def segment_hits_box(p, q, mins, maxs):
    """Does the 2D segment p-q cross the box's x/y rectangle (sampled every unit)?"""
    n = max(1, int(math.dist(p[:2], q[:2])))
    for i in range(n + 1):
        t = i / n
        x, y = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
        if mins[0] <= x <= maxs[0] and mins[1] <= y <= maxs[1]:
            return True
    return False


class MapContentTests(unittest.TestCase):
    def setUp(self):
        self.ents = g.generate()
        self.crates = by_target(self.ents)

    def test_spawns_and_lights(self):
        self.assertEqual(len(of(self.ents, "info_player_start")), 1)
        self.assertEqual(len(of(self.ents, "info_player_deathmatch")), 2)
        self.assertEqual(len(of(self.ents, "light_environment")), 1)
        self.assertGreaterEqual(len(of(self.ents, "env_cubemap")), 1)

    def test_the_five_obstacles_and_their_keys(self):
        self.assertEqual(set(self.crates), {"tf_crate_short", "tf_glass", "tf_crate_explosive", "tf_crate_trigger", "tf_crate_strong"})
        self.assertEqual((self.crates["tf_crate_short"].keys["health"], self.crates["tf_crate_short"].keys["material"]), ("60", "1"))
        self.assertEqual((self.crates["tf_glass"].keys["health"], self.crates["tf_glass"].keys["material"]), ("20", "0"))
        explosive = self.crates["tf_crate_explosive"].keys
        self.assertEqual((explosive["health"], explosive["explodemagnitude"]), ("40", "60"))
        self.assertEqual(self.crates["tf_crate_trigger"].keys["spawnflags"], "1")
        self.assertEqual(self.crates["tf_crate_strong"].keys["health"], "5000")
        for name in ("tf_crate_short", "tf_glass", "tf_crate_explosive"):
            self.assertNotIn("spawnflags", self.crates[name].keys)
            self.assertLessEqual(int(self.crates[name].keys["health"]), 300)
        self.assertEqual(len(self.crates), len(of(self.ents, "func_breakable")))

    def test_spawns_are_in_the_right_rooms(self):
        def inside(origin, room):
            x, y, _ = (int(v) for v in origin.split())
            x1, y1, x2, y2 = g.ROOMS[room]
            return x1 < x < x2 and y1 < y < y2
        self.assertTrue(inside(of(self.ents, "info_player_start")[0].keys["origin"], "B"))
        for e in of(self.ents, "info_player_deathmatch"):
            self.assertTrue(inside(e.keys["origin"], "A"))

    def test_no_wad_key_and_textures_are_known(self):
        self.assertNotIn("wad", self.ents[0].keys)
        with open(RECIPE, encoding="utf-8") as fp:
            data = json.load(fp)
        known = {t["name"] for t in data["textures"]} | set(data["specials"])
        used = {f.texture for e in self.ents for b in e.brushes for f in b}
        self.assertTrue(used <= known, used - known)

    def test_validates_and_is_deterministic(self):
        mapgen.validate(self.ents)
        self.assertEqual(g.render(), g.render())
        self.assertEqual(g.render_pwf(), g.render_pwf())

    def test_obstacles_fill_their_corridor(self):
        # every breakable closes the whole width of the open volume it stands in, so a hull cannot pass beside it
        def corridor_of(mins, maxs):
            for rect in list(g.CORRIDORS.values()):
                x1, y1, x2, y2 = rect
                if x1 <= mins[0] and maxs[0] <= x2 and y1 <= mins[1] and maxs[1] <= y2:
                    return rect
            return None
        spans = {
            "crate_short": "y", "glass": "x", "crate_explosive": "x", "crate_trigger": "y", "crate_strong": "y",
        }
        for name, axis in spans.items():
            mins, maxs, _ = g.OBSTACLES[name]
            rect = corridor_of(mins, maxs)
            self.assertIsNotNone(rect, name)
            if axis == "y":
                self.assertEqual((mins[1], maxs[1]), (rect[1], rect[3]), name)
            else:
                self.assertEqual((mins[0], maxs[0]), (rect[0], rect[2]), name)
            self.assertEqual((mins[2], maxs[2]), (0, g.HEIGHT))


class WaypointTests(unittest.TestCase):
    def setUp(self):
        self.nodes = g.waypoints()

    def test_counts_and_limits(self):
        self.assertGreater(len(self.nodes), 10)
        self.assertLess(len(self.nodes), 1024)
        for n in self.nodes:
            self.assertLessEqual(len(n.links), 8)
            self.assertEqual(n.origin[2], 36.0)

    def test_links_are_two_way_and_short(self):
        for a, n in enumerate(self.nodes):
            for link in n.links:
                self.assertTrue(any(l.to == a for l in self.nodes[link.to].links), (a, link.to))
                self.assertLessEqual(link.distance, g.MAX_STEP + 1)

    def test_node_distances_match(self):
        for n in self.nodes:
            for link in n.links:
                self.assertEqual(link.distance, int(round(math.dist(n.origin, self.nodes[link.to].origin))))

    def test_every_node_is_in_an_open_volume_clear_of_the_crates(self):
        rects = g._open_rects()
        for n in self.nodes:
            self.assertTrue(g._inside(rects, n.origin[0], n.origin[1]), n.origin)
            for name, (mins, maxs, _) in g.OBSTACLES.items():
                clear = (n.origin[0] < mins[0] - 20 or n.origin[0] > maxs[0] + 20 or n.origin[1] < mins[1] - 20 or n.origin[1] > maxs[1] + 20)
                self.assertTrue(clear, (name, n.origin))

    def links_through(self, name):
        mins, maxs, _ = g.OBSTACLES[name]
        found = []
        for a, n in enumerate(self.nodes):
            for link in n.links:
                if segment_hits_box(n.origin, self.nodes[link.to].origin, mins, maxs):
                    found.append((a, link.to))
        return found

    def test_a_link_crosses_each_obstacle(self):
        for name in g.OBSTACLES:
            links = self.links_through(name)
            self.assertEqual(len(links), 2, name)           # one link, both directions
            self.assertEqual(links[0], links[1][::-1], name)

    def test_the_glass_is_the_only_way_to_C(self):
        c_node = max(range(len(self.nodes)), key=lambda i: -self.nodes[i].origin[1])
        self.assertLess(self.nodes[c_node].origin[1], g.ROOMS["C"][3])
        start = min(range(len(self.nodes)), key=lambda i: math.dist(self.nodes[i].origin[:2], (-512, 0)))
        glass = set(self.links_through("glass"))
        self.assertIn(c_node, reachable(self.nodes, start))
        self.assertNotIn(c_node, reachable(self.nodes, start, glass))

    def test_the_wood_crate_is_a_shortcut_not_the_only_way(self):
        start = min(range(len(self.nodes)), key=lambda i: math.dist(self.nodes[i].origin[:2], (-512, 0)))
        goal = min(range(len(self.nodes)), key=lambda i: math.dist(self.nodes[i].origin[:2], (512, 0)))
        crate = set(self.links_through("crate_short"))
        self.assertIn(goal, reachable(self.nodes, start, crate))        # the detour reaches B

    def path_length(self, start, goal, blocked):
        import heapq
        best = {start: 0.0}
        heap = [(0.0, start)]
        while heap:
            d, a = heapq.heappop(heap)
            if a == goal:
                return d
            if d > best.get(a, 1e18):
                continue
            for link in self.nodes[a].links:
                if (a, link.to) in blocked:
                    continue
                nd = d + link.distance
                if nd < best.get(link.to, 1e18):
                    best[link.to] = nd
                    heapq.heappush(heap, (nd, link.to))
        return None

    def test_the_detour_is_about_three_times_longer(self):
        start = min(range(len(self.nodes)), key=lambda i: math.dist(self.nodes[i].origin[:2], (-512, 0)))
        goal = min(range(len(self.nodes)), key=lambda i: math.dist(self.nodes[i].origin[:2], (512, 0)))
        short = self.path_length(start, goal, set())
        detour = self.path_length(start, goal, set(self.links_through("crate_short")))
        self.assertGreater(detour / short, 2.5)
        self.assertLess(detour / short, 4.0)


class CheckModeTests(unittest.TestCase):
    def test_committed_files_are_current(self):
        self.assertEqual(g.main(["--check", "--out", COMMITTED]), 0)

    def test_missing_files_differ(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(g.main(["--check", "--out", os.path.join(tmp, "nope.map")]), 1)

    def test_a_changed_pwf_differs(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "m.map")
            self.assertEqual(g.main(["--out", path]), 0)
            with open(g.pwf_path(path), "ab") as fp:
                fp.write(b"x")
            self.assertEqual(g.main(["--check", "--out", path]), 1)

    def test_write_then_check(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "sub", "m.map")
            self.assertEqual(g.main(["--out", path]), 0)
            self.assertTrue(os.path.exists(g.pwf_path(path)))
            self.assertEqual(g.main(["--check", "--out", path]), 0)


if __name__ == "__main__":
    unittest.main()
