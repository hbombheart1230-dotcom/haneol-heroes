"""모든 .gdshader를 실제 GL 렌더러(창)로 컴파일해 SHADER ERROR가 0인지 본다 (출시 후보 점검).

  python tools/test/shader_gl_check.py --godot <Godot 콘솔 exe>             # 점검: 오류 0이면 종료 코드 0
  python tools/test/shader_gl_check.py --godot <exe> --self-test            # 도구 점검: 깨진 셰이더를 잡아내는지

- 왜: gdUnit(headless)은 가짜 렌더러라 셰이더를 컴파일하지 않는다. 0.4.2는 enemy_live.gdshader의 varying 선언이
  vertex() 뒤에 있어 폰(Adreno, GLES3)에서 한산 우두머리가 셰이더 없이 그려졌는데 시험은 모두 통과했다.
- 어떻게: Godot를 창으로 띄워(gl_compatibility + opengl3 = 폰과 같은 렌더러 길) tools/test/shader_gl_check.gd가
  셰이더마다 스프라이트(canvas_item)나 사각형(spatial)에 입혀 몇 프레임 그린다. 출력의 "SHADER ERROR"를 센다.
- 화면(창)이 필요하다: 원격·CI처럼 창을 못 띄우는 곳에서는 못 돌린다. 시험 잠금(build/gdunit.lock)은 쓰지 않는다
  (APPDATA·LOCALAPPDATA를 임시 폴더로 돌려 user:// 파일을 건드리지 않고, 몇 초면 끝난다).
- 판정: SHADER ERROR·SCRIPT ERROR·LOAD FAIL·NOT DRAWN이 하나라도 있거나, 그린 수가 디스크의 .gdshader 수와 다르거나,
  끝 줄(done)이 없으면 실패.
"""
import argparse, os, re, subprocess, sys, tempfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SKIP_DIRS = {"addons", ".godot", "android", "build"}  # shader_gl_check.gd의 SKIP_DIRS와 같게
SELFTEST_NAME = "<selftest broken varying>"


def shader_files(root: str = ROOT) -> list:
    """디스크의 .gdshader (res:// 경로), 건너뛰는 폴더 빼고."""
    out = []
    for d, subs, files in os.walk(root):
        rel = os.path.relpath(d, root).replace(os.sep, "/")
        if rel == ".":
            subs[:] = [s for s in subs if s not in SKIP_DIRS and not s.startswith(".")]
        else:
            subs[:] = [s for s in subs if not s.startswith(".")]
        for f in files:
            if f.endswith(".gdshader"):
                p = f if rel == "." else f"{rel}/{f}"
                out.append("res://" + p)
    return sorted(out)


def judge(output: str, expected: list, selftest: bool = False) -> tuple:
    """(통과 여부, 이유 목록). selftest면 깨진 셰이더의 오류를 잡아야 통과."""
    reasons = []
    errors = [l for l in output.splitlines() if "SHADER ERROR" in l]
    drawn = re.findall(r"^\[shader-gl\] drawn (\S+)", output, re.M)
    drawn_files = sorted(p for p in drawn if p.startswith("res://"))
    for bad in ("SCRIPT ERROR", "[shader-gl] LOAD FAIL", "[shader-gl] NOT DRAWN"):
        for l in output.splitlines():
            if bad in l:
                reasons.append(l.strip())
    if "[shader-gl] done" not in output:
        reasons.append("끝 줄(done) 없음: Godot가 중간에 멈췄거나 창을 못 띄움")
    missing = sorted(set(expected) - set(drawn_files))
    extra = sorted(set(drawn_files) - set(expected))
    if missing:
        reasons.append("안 그린 셰이더: " + ", ".join(missing))
    if extra:
        reasons.append("디스크 목록에 없는 셰이더: " + ", ".join(extra))
    if selftest:
        if SELFTEST_NAME not in output:
            reasons.append("깨진 셰이더를 그리지 않음")
        if not errors:
            reasons.append("깨진 셰이더의 SHADER ERROR를 못 잡음 (도구가 오류를 못 본다)")
    else:
        reasons.extend(errors)
    return (not reasons, reasons)


def run(godot: str, selftest: bool, timeout: float) -> str:
    cmd = [godot, "--path", ROOT, "--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3",
           "--windowed", "--resolution", "64x64", "-s", "res://tools/test/shader_gl_check.gd"]
    if selftest:
        cmd += ["--", "--selftest"]
    with tempfile.TemporaryDirectory(prefix="hh_shader_gl_") as tmp:  # user:// 설정·로그를 진짜 사용자 폴더에 남기지 않게
        env = dict(os.environ, APPDATA=os.path.join(tmp, "roaming"), LOCALAPPDATA=os.path.join(tmp, "local"))
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                           timeout=timeout, env=env)
    return (r.stdout or "") + "\n" + (r.stderr or "")


def main() -> int:
    for st in (sys.stdout, sys.stderr):  # Windows 콘솔(cp949)에서도 한글·기호를 그대로
        if hasattr(st, "reconfigure"):
            st.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", default=os.environ.get("GODOT_BIN"), help="Godot 콘솔 exe (또는 GODOT_BIN)")
    ap.add_argument("--self-test", action="store_true", help="깨진 셰이더 하나를 더 그려 도구가 잡는지 본다")
    ap.add_argument("--timeout", type=float, default=180.0)
    ap.add_argument("--log", help="Godot 출력을 이 파일에 남긴다")
    a = ap.parse_args()
    if not a.godot:
        ap.error("--godot (또는 GODOT_BIN)이 필요하다")
    expected = shader_files()
    out = run(a.godot, a.self_test, a.timeout)
    if a.log:
        with open(a.log, "w", encoding="utf-8") as f:
            f.write(out)
    ok, reasons = judge(out, expected, a.self_test)
    label = "도구 점검" if a.self_test else "셰이더 GL 컴파일"
    print(f"[shader-gl] {label}: 셰이더 {len(expected)}개 — {'통과' if ok else '실패'}")
    for r in reasons:
        print("  " + r)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
