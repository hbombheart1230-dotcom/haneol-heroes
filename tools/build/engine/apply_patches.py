#!/usr/bin/env python3
"""patches/*.patch를 Godot 소스에 넣는다 (build_templates.ps1이 부른다). 이미 들어 있으면 건너뛴다.

  python tools/build/engine/apply_patches.py <Godot 소스 폴더> [--undo]
--undo는 거꾸로 빼서 공식 소스로 되돌린다. 안 맞으면 아무것도 바꾸지 않고 멈춘다.
"""
import argparse
import subprocess
import sys
from pathlib import Path

PATCHES = Path(__file__).resolve().parent / "patches"


def git_apply(src: Path, patch: bytes, *flags: str) -> bool:
    # --git-dir을 비워 두지 않는다: 소스가 깃 폴더가 아니어도(압축본) 된다. 줄 끝은 소스를 따른다.
    r = subprocess.run(["git", "apply", "--ignore-whitespace", *flags, "-"], input=patch, cwd=src, capture_output=True)
    return r.returncode == 0


def run(src: Path, undo: bool = False, patches: Path = PATCHES) -> list:
    """넣은(뺀) 패치 이름들. 안 맞는 것이 있으면 SystemExit."""
    done = []
    files = sorted(patches.glob("*.patch"), reverse=undo)
    for f in files:
        data = f.read_bytes().replace(b"\r\n", b"\n")
        go, back = (["-R"], []) if undo else ([], ["-R"])
        if git_apply(src, data, "--check", *go):
            if not git_apply(src, data, *go):
                raise SystemExit(f"{f.name}: 넣다가 실패")
            done.append(f.name)
            print(f"{f.name}: {'뺌' if undo else '넣음'}")
        elif git_apply(src, data, "--check", *back):
            print(f"{f.name}: 이미 {'빠져' if undo else '들어'} 있음")
        else:
            raise SystemExit(f"{f.name}: 소스와 안 맞음 (Godot 4.7.2-stable인지 확인): {src}")
    return done


if __name__ == "__main__":
    for s in (sys.stdout, sys.stderr):
        s.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("src", type=Path)
    ap.add_argument("--undo", action="store_true")
    o = ap.parse_args()
    if not (o.src / "SConstruct").is_file():
        raise SystemExit(f"Godot 소스가 아님: {o.src}")
    run(o.src, o.undo)
