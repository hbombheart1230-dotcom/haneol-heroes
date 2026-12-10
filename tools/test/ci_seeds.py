#!/usr/bin/env python3
"""클라우드 측정 하나를 씨앗 구간별 여러 작업으로 나누고(plan), 결과 줄을 한 곳에 모은다(merge). gdunit.yml이 부른다.

  python ci_seeds.py plan --shards 4 --env "HH_AP_SEED_BASE=2000 HH_AP_SEED_N=36 HH_AP_MISS=0.3"
    -> 작업마다 덧씌울 환경(JSON 목록). 씨앗 환경은 셋 중 하나를 읽는다 (hh_env 값엔 쉼표를 못 써서 목록은 _ 로 잇는다):
       HH_AP_SEED_BASE (+ HH_AP_SEED_N, 기본 12; 씨앗 = base + 7k) · HH_AP_SEEDS=11_23_37 · HH_SEEDS=11_23_37
  python ci_seeds.py merge --in <받은 산출물 폴더> --out <폴더> --shards <N> --shard-env '<plan 출력>'
    -> <폴더>/<묶음>.txt (측정 줄 정렬). 씨앗이 빠졌거나 같은 판이 두 작업에서 나오면(측정이 씨앗 환경을 안 읽음) 실패.
"""
import argparse, json, os, re, sys

STEP = 7          # tools/sim/game_autopilot.gd · tests/test_game_vs_sim_sim.gd와 같은 base + 7k
DEFAULT_N = 12    # 거르기 기본 씨앗 수
MAX_SHARDS = 16   # 공개 저장소 동시 작업 20 안
ANSI = re.compile(r"\x1b\[[0-9;]*m")
SEED = re.compile(r"\bseed (\d+)\b")


def parse_env(text):
    return dict(kv.split("=", 1) for kv in text.split())


def seeds_of(env):
    """(어느 환경인지, 씨앗 목록). 없으면 (None, [])."""
    if env.get("HH_AP_SEED_BASE"):
        base, n = int(env["HH_AP_SEED_BASE"]), int(env.get("HH_AP_SEED_N") or DEFAULT_N)
        return "HH_AP_SEED_BASE", [base + STEP * k for k in range(n)]
    for name in ("HH_AP_SEEDS", "HH_SEEDS"):
        v = env.get(name, "")
        # HH_SEEDS=6·12는 시험 안의 정해진 씨앗 '개수'라 목록이 아니다
        if v and not (name == "HH_SEEDS" and v in ("6", "12")):
            return name, [int(x) for x in re.split(r"[_,]", v) if x]
    return None, []


def chunks(items, n):
    """순서를 지켜 n개로 고르게. 앞쪽 조각이 하나씩 더."""
    q, r = divmod(len(items), n)
    out, i = [], 0
    for k in range(n):
        size = q + (1 if k < r else 0)
        out.append(items[i:i + size])
        i += size
    return out


def override(name, part):
    if name == "HH_AP_SEED_BASE":
        return "HH_AP_SEED_BASE=%d HH_AP_SEED_N=%d" % (part[0], len(part))
    # test_hansan_full_run은 HH_SEEDS를 쉼표로 자른다
    return "%s=%s" % (name, ("," if name == "HH_SEEDS" else "_").join(map(str, part)))


def plan(env_text, shards):
    """작업마다 덧씌울 환경 문자열 목록. 씨앗이 작업 수보다 적으면 작업을 줄인다."""
    if not 1 <= shards <= MAX_SHARDS:
        raise ValueError("seed_shards는 1~%d" % MAX_SHARDS)
    if shards == 1:
        return [""]  # 전과 똑같이: 씨앗 환경을 읽지도 고치지도 않는다
    name, seeds = seeds_of(parse_env(env_text))
    if not seeds:
        raise ValueError("나눌 씨앗이 없다: hh_env에 HH_AP_SEED_BASE(+HH_AP_SEED_N) 또는 HH_AP_SEEDS=a_b_c / HH_SEEDS=a_b_c")
    if len(set(seeds)) != len(seeds):
        raise ValueError("씨앗이 겹친다")
    return [override(name, part) for part in chunks(seeds, min(shards, len(seeds)))]


def natural(line):
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", line)]


def read_lines(folder):
    found = []
    for root, _, files in os.walk(folder):
        if "tag_lines.txt" in files:
            p = os.path.join(root, "tag_lines.txt")
            found += [ANSI.sub("", x).rstrip() for x in open(p, encoding="utf-8", errors="replace")]
    return [x for x in found if x]


def merge_group(per_shard, wanted):
    """per_shard: 작업 번호 -> 줄 목록. (정렬한 모든 줄, 문제 목록)."""
    problems, owner, seen = [], {}, set()
    for k, lines in sorted(per_shard.items()):
        for line in lines:
            m = SEED.search(line)
            if not m:
                continue
            seen.add(int(m.group(1)))
            key = line.split(": ", 1)[0]  # "[vs-game] 전장 miss 30% seed 2000"
            if owner.setdefault(key, k) != k:
                problems.append("같은 판이 두 작업에서 나옴 (측정이 씨앗 환경을 안 읽는 듯): " + key)
    missing = sorted(set(wanted) - seen)
    if missing:
        problems.append("줄이 없는 씨앗: %s" % " ".join(map(str, missing)))
    return sorted((x for v in per_shard.values() for x in v), key=natural), problems[:20]


def merge(src, out, shard_env, expect=()):
    """src 아래 산출물 폴더 '<묶음>-s<k>'를 묶음마다 모은다. 문제 목록과 요약 줄을 돌려준다."""
    groups = {}
    for d in sorted(os.listdir(src)):
        m = re.fullmatch(r"(.+)-s(\d+)", d)
        if m:
            groups.setdefault(m.group(1), {})[int(m.group(2))] = read_lines(os.path.join(src, d))
    wanted = [s for env in shard_env for s in seeds_of(parse_env(env))[1]]
    os.makedirs(out, exist_ok=True)
    problems, summary = [], []
    if not groups:
        problems.append("모을 산출물이 없다")
    problems += ["%s — 산출물이 하나도 없다" % g for g in expect if g not in groups]
    for name, per_shard in groups.items():
        lines, bad = merge_group(per_shard, wanted)
        lost = [str(k) for k in range(len(shard_env)) if k not in per_shard]
        if lost:
            bad.insert(0, "산출물이 없는 작업: " + " ".join(lost))
        open(os.path.join(out, name + ".txt"), "w", encoding="utf-8").write("".join(x + "\n" for x in lines))
        summary.append("%s: 작업 %d/%d, 씨앗 %d, 줄 %d" % (name, len(per_shard), len(shard_env), len(wanted), len(lines)))
        problems += ["%s — %s" % (name, p) for p in bad]
    return problems, summary


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("plan")
    p.add_argument("--shards", type=int, required=True)
    p.add_argument("--env", default="")
    m = sub.add_parser("merge")
    m.add_argument("--in", dest="src", required=True)
    m.add_argument("--out", required=True)
    m.add_argument("--shard-env", required=True)
    m.add_argument("--expect", nargs="*", default=[], help="있어야 하는 묶음 이름 (작업이 통째로 빠진 것 잡기)")
    a = ap.parse_args()
    if a.cmd == "plan":
        try:
            print(json.dumps(plan(a.env, a.shards)))
        except ValueError as e:
            sys.exit(str(e))
        return
    problems, summary = merge(a.src, a.out, json.loads(a.shard_env), a.expect)
    print("\n".join(summary + ["문제: " + x for x in problems]))
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
