"""lane(gdunit.yml) 보내기 전 시험 목록 검사 — 준비 단계에서 거절될 이름을 미리 잡는다.

쓰는 법 (깨끗하면 보낼 gh 명령을 그대로 찍는다, 문제가 있으면 고칠 목록 + 종료 1):
  python tools/test/check_lane.py --ref <가지|SHA> --only test_a,test_b [--sims none|test_x_sim,...]

검사 (gdunit.yml '돌릴 목록' 단계와 같은 규칙, 그 SHA의 git 트리로):
  - only·sims 둘 다 비어 시험이 0개인지 (scripts는 이 도구가 보지 않는다)
  - 이름 꼴: test_[A-Za-z0-9_]+ (tests/·res://·.gd 붙임은 떼라고 알림)
  - 그 SHA에 tests/<이름>.gd가 있는지 (없으면 비슷한 이름 제안)
  - 시험 아닌 도우미 파일(tests/의 *_sim·*_drive·*_rig 등, test_로 시작 안 함)인지
  - only에 sim 층 스위트가 섞였는지 (경고만: 돌긴 하지만 비시뮬 러너 3조각 안에서 느리게 돈다)
"""
from __future__ import annotations

import argparse
import difflib
import json
import re
import subprocess
import sys

NAME_RE = re.compile(r"test_[A-Za-z0-9_]+")


def git(args: list[str]) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True,
                          text=True, encoding="utf-8").stdout


def resolve(ref: str) -> str:
    for cand in ("origin/" + ref, ref):  # lane은 원격을 본다: 같은 이름이면 origin 쪽 먼저
        try:
            return git(["rev-parse", "--verify", "--quiet", cand + "^{commit}"]).strip()
        except subprocess.CalledProcessError:
            continue
    raise SystemExit(f"가지·SHA를 못 찾음: {ref} (git fetch 먼저?)")


def tree_files(sha: str) -> set[str]:
    out = git(["ls-tree", "--name-only", sha, "tests/"])
    return {p[len("tests/"):] for p in out.splitlines() if p.endswith(".gd")}


def sim_tier(sha: str) -> set[str]:
    try:
        return set(json.loads(git(["show", f"{sha}:tools/test/tiers.json"])).get("sim", []))
    except (subprocess.CalledProcessError, ValueError):
        return set()


def split(s: str) -> list[str]:
    """쉼표·공백으로 나눔 (gdunit.yml 이름 검사도 공백을 쉼표로 바꿔 나눈다)."""
    return [x.strip() for x in s.replace(" ", ",").split(",") if x.strip()]


def strip_name(x: str) -> str:
    """tests/·res://tests/·.gd 를 뗀 이름."""
    y = x.replace("\\", "/")
    for pre in ("res://tests/", "tests/"):
        if y.startswith(pre):
            y = y[len(pre):]
    return y[:-3] if y.endswith(".gd") else y


def check_names(names: list[str], field: str, files: set[str], sims: set[str]
                ) -> tuple[list[str], list[str], list[str]]:
    """(고친 이름 목록, 문제 줄, 경고 줄)"""
    suites = sorted(f[:-3] for f in files if f.startswith("test_"))
    fixed: list[str] = []
    problems: list[str] = []
    warns: list[str] = []
    for raw in names:
        name = strip_name(raw)
        if name != raw:
            problems.append(f"{field}: '{raw}' → '{name}' (앞뒤 tests/·.gd 없이 이름만)")
        if not NAME_RE.fullmatch(name):
            if name + ".gd" in files:
                problems.append(f"{field}: '{name}'는 시험이 아닌 도우미 파일 (tests/{name}.gd) — 빼거나 그것을 쓰는 test_* 스위트를 적을 것")
            else:
                problems.append(f"{field}: '{name}' 이름 거절 (test_[A-Za-z0-9_]+ 만)")
            continue
        if name + ".gd" not in files:
            near = difflib.get_close_matches(name, suites, n=3, cutoff=0.6)
            hint = f" — 혹시: {', '.join(near)}" if near else ""
            problems.append(f"{field}: '{name}'가 이 SHA에 없음 (tests/{name}.gd){hint}")
            continue
        if field == "only" and name in sims:
            warns.append(f"only: '{name}'는 sim 층 — only에선 비시뮬 러너 안에서 느리게 돈다, sims로 옮기면 자기 러너를 쓴다")
        if name not in fixed:
            fixed.append(name)
    return fixed, problems, warns


def check(only: str, sims_in: str, files: set[str], sim_set: set[str]
          ) -> tuple[list[str], list[str], str, str]:
    """(문제, 경고, 고친 only, 고친 sims)"""
    problems: list[str] = []
    warns: list[str] = []
    only_ok, p, w = check_names(split(only), "only", files, sim_set)
    problems += p
    warns += w
    sims_raw = sims_in.strip()
    if sims_raw == "none":
        sims_ok_s = "none"
        sims_ok: list[str] = []
    elif not split(sims_raw):
        sims_ok_s = ""
        sims_ok = sorted(sim_set)
        warns.append(f"sims 비움 → tiers.json sim 전부 {len(sims_ok)}개가 돈다 (sim 없이는 -f sims=none)")
    else:
        sims_ok, p, _ = check_names(split(sims_raw), "sims", files, sim_set)
        problems += p
        sims_ok_s = ",".join(sims_ok)
    if not only_ok and not sims_ok:
        problems.append("돌 시험이 0개 — only에 비시뮬 스위트 이름을 적을 것 (only를 비우면 비시뮬은 안 돈다)")
    elif not only_ok:
        warns.append("only 비움 → 비시뮬 시험 0개 (통과해도 비시뮬 통과가 아니다)")
    return problems, warns, ",".join(only_ok), sims_ok_s


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--ref", required=True, help="시험할 가지나 SHA (lane의 -f ref=)")
    ap.add_argument("--only", default="", help="비시뮬 스위트, 쉼표로")
    ap.add_argument("--sims", default="none", help="sim 스위트, 쉼표로 / none(기본) / 빈 글자=전부")
    a = ap.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")  # cp949 콘솔에서 — 글자로 죽지 않게
    sha = resolve(a.ref)
    problems, warns, only_ok, sims_ok = check(a.only, a.sims, tree_files(sha), sim_tier(sha))
    print(f"ref {a.ref} = {sha}")
    for w in warns:
        print("경고: " + w)
    if problems:
        print(f"고칠 것 {len(problems)}개:")
        for p in problems:
            print("  - " + p)
        print(f"고친 목록: -f only={only_ok} -f sims={sims_ok}")
        return 1
    print("통과. 보낼 명령:")
    wf = "<워크플로 가지>" if re.fullmatch(r"[0-9a-fA-F]{7,40}", a.ref) else a.ref
    print(f'gh workflow run gdunit.yml --ref {wf} -f ref={sha} -f only="{only_ok}" -f sims="{sims_ok}"')
    return 0


if __name__ == "__main__":
    sys.exit(main())
