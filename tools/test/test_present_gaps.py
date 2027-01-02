"""화면에 나간 간격 재기 시험 (40): 층 고르기, 기록 읽기, 간격 세기. python -m unittest tools/test/test_present_gaps.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "bench"))
import present_gaps as pg  # noqa: E402

T = 8_333_333


class PresentGaps(unittest.TestCase):
    def test_picks_the_game_surface(self):
        listing = ("com.haneol.heroes.bench/com.godot.game.GodotApp#10\n"
                   "Background for SurfaceView[com.haneol.heroes.bench/com.godot.game.GodotApp]#11\n"
                   "SurfaceView[com.haneol.heroes.bench/com.godot.game.GodotApp]#12\n"
                   "RequestedLayerState{SurfaceView[com.haneol.heroes.bench/com.godot.game.GodotApp](BLAST)#13 parentId=12}\n"
                   "SurfaceView[com.other/app](BLAST)#14\n")
        self.assertEqual(pg.pick_layer(listing, "com.haneol.heroes.bench"),
                         "SurfaceView[com.haneol.heroes.bench/com.godot.game.GodotApp](BLAST)#13")
        with self.assertRaises(SystemExit):
            pg.pick_layer(listing, "com.haneol.heroes")

    def test_reads_rows_and_drops_pending(self):
        period, rows = pg.parse_latency(f"{T}\n0\t0\t0\n1\t100\t90\n2\t{pg.PENDING}\t95\n\n")
        self.assertEqual((period, rows), (T, [(100, 90)]))

    def test_counts_uneven_frames(self):
        at, rows = 1_000_000_000, []
        for g in [2, 2, 3, 1, 2, 2, 2, 2]:
            at += g * T
            rows.append((at, at - 7_000_000))
        rows.append((at + 5_000_000_000, at + 4_990_000_000))  # 멈췄다 돌아옴: 간격으로 세지 않음
        r = pg.summarize(T, rows + rows[:3])  # 겹쳐 읽은 줄은 한 번만
        self.assertEqual(r["frames"], 9)
        self.assertEqual(r["hist"], {1: 1, 2: 5, 3: 1})
        self.assertAlmostEqual(r["odd"], 2 / 7)
        self.assertEqual(pg.summarize(16_666_667, rows)["per"], 1)


if __name__ == "__main__":
    unittest.main()
