"""shader_gl_check.py 판정 시험 (Godot 없이): python -m unittest tools/test/test_shader_gl_check.py"""
import os, sys, tempfile, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shader_gl_check as sgc

FILES = ["res://shaders/a.gdshader", "res://shaders/b.gdshader"]
CLEAN = "\n".join([
    "[shader-gl] drawn res://shaders/a.gdshader mode=canvas_item",
    "[shader-gl] drawn res://shaders/b.gdshader mode=spatial",
    "[shader-gl] count=2",
    "[shader-gl] done frames=12",
])
# 0.4.2 enemy_live 사고 때 실제 GL 창 출력 모양
BROKEN_LINE = "SHADER ERROR: Unknown identifier in expression: 'flash_v'."


class Judge(unittest.TestCase):
    def test_clean_run_passes(self):
        self.assertEqual(sgc.judge(CLEAN, FILES), (True, []))

    def test_shader_error_fails(self):
        ok, why = sgc.judge(CLEAN + "\nE  33->  flash_v = 1.0;\n" + BROKEN_LINE, FILES)
        self.assertFalse(ok)
        self.assertTrue(any("flash_v" in r for r in why))

    def test_missing_done_fails(self):
        ok, why = sgc.judge(CLEAN.replace("[shader-gl] done frames=12", ""), FILES)
        self.assertFalse(ok)

    def test_shader_not_drawn_fails(self):
        ok, why = sgc.judge(CLEAN, FILES + ["res://shaders/c.gdshader"])
        self.assertFalse(ok)
        self.assertTrue(any("c.gdshader" in r for r in why))

    def test_script_error_and_load_fail_fail(self):
        for bad in ("SCRIPT ERROR: Parse Error", "[shader-gl] LOAD FAIL res://shaders/a.gdshader",
                    "[shader-gl] NOT DRAWN (mode particles) res://shaders/a.gdshader"):
            self.assertFalse(sgc.judge(CLEAN + "\n" + bad, FILES)[0], bad)

    def test_selftest_needs_the_error(self):
        st = CLEAN + "\n[shader-gl] drawn <selftest broken varying> mode=canvas_item"
        self.assertFalse(sgc.judge(st, FILES, selftest=True)[0])  # 오류를 못 잡으면 실패
        self.assertTrue(sgc.judge(st + "\n" + BROKEN_LINE, FILES, selftest=True)[0])


class Files(unittest.TestCase):
    def test_walk_skips_addons_godot_android_build(self):
        with tempfile.TemporaryDirectory() as d:
            for rel in ["shaders/x.gdshader", "tools/bake/y.gdshader", "addons/z.gdshader",
                        ".godot/q.gdshader", "android/build/w.gdshader", "build/v.gdshader", "shaders/n.txt"]:
                p = os.path.join(d, *rel.split("/"))
                os.makedirs(os.path.dirname(p), exist_ok=True)
                open(p, "w").close()
            self.assertEqual(sgc.shader_files(d), ["res://shaders/x.gdshader", "res://tools/bake/y.gdshader"])

    def test_repo_has_shaders(self):
        self.assertIn("res://shaders/enemy_live.gdshader", sgc.shader_files())


if __name__ == "__main__":
    unittest.main()
