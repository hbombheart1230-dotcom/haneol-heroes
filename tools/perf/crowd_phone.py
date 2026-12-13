"""(측정 가지 전용) 한산 3D 무리 a/b/c를 S20에서 (tools/perf/crowd_bench.gd).
  python tools/perf/crowd_phone.py build --godot <godot>     측정용 APK (bench_phone.build, main_loop = CrowdBench)
  python tools/perf/crowd_phone.py run "a 1 1" "b 1 1" ...   (mode rs every) 하나씩 켜고 crowd.json 꺼내기
측정용 앱 이름은 com.haneol.heroes.bench (게임·저장 안 건드림). uninstall 안 함."""
import json, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bench"))
import bench_phone as bp

if sys.argv[1] == "build":
    bp.patch_project = lambda t: t.replace('run/main_scene=', 'run/main_loop_type="CrowdBench"\nrun/main_scene=', 1)
    class A: godot = sys.argv[sys.argv.index("--godot") + 1]
    bp.build(A)
    sys.exit()
adb = bp.Adb(bp.find_adb(None))
if not adb.devices():
    sys.exit("폰 없음")
print(adb.run("install", "-r", str(bp.APK)).strip())
act = adb.run("shell", "cmd", "package", "resolve-activity", "--brief", bp.BENCH_PKG).split()[-1]
for cfg in sys.argv[2:]:
    m, rs, ev = cfg.split()
    adb.run("shell", "am", "force-stop", bp.BENCH_PKG)
    time.sleep(3)
    adb.run("shell", f"run-as {bp.BENCH_PKG} sh -c 'rm -rf files/bench && mkdir -p files/bench && cat > files/bench.cfg'",
            data=f"mode={m}\nrs={rs}\nevery={ev}\n".encode())
    adb.run("shell", "input", "keyevent", "KEYCODE_WAKEUP", check=False)
    adb.run("shell", "am", "start", "-n", act)
    t0 = time.time()
    res = None
    while time.time() - t0 < 300:
        time.sleep(20)
        if "done" in adb.run("exec-out", "run-as", bp.BENCH_PKG, "ls", "files/bench", check=False).split():
            res = adb.run("exec-out", "run-as", bp.BENCH_PKG, "cat", "files/bench/crowd.json")
            break
    heat = bp.sample_heat(adb)
    print("PHONE", cfg, res, json.dumps(heat), flush=True)
adb.run("shell", "am", "force-stop", bp.BENCH_PKG)
