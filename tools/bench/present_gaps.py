#!/usr/bin/env python3
"""그림이 화면에 실제로 나간 간격 재기 (40 성능 계획 4번, PC에서 adb). 게임을 켜 둔 채 돌린다. 폰에 아무것도 쓰지 않는다.

  python tools/bench/present_gaps.py --package com.haneol.heroes.bench --seconds 60

안드로이드 화면 합치기(SurfaceFlinger)가 적어 둔 최근 그림들의 '나간 시각'을 1초마다 읽어 이어 붙인다.
고른 그림 = 화면 두 번(120Hz)·한 번(60Hz)씩 보인 그림. 전과 후를 같은 전장에서 번갈아 재 견준다.
"""
import argparse
import collections
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

PENDING = (1 << 63) - 1  # 아직 안 나간 그림


def pick_layer(listing: str, package: str) -> str:
    """게임 그림이 그려지는 층 이름 (SurfaceView, BLAST가 있으면 그것)."""
    rows = [x.strip() for x in listing.splitlines() if package + "/" in x and "SurfaceView" in x and "Background" not in x]
    rows = [x[len("RequestedLayerState{"):].split(" parentId=")[0].rstrip("}") if x.startswith("RequestedLayerState{") else x for x in rows]
    blast = [x for x in rows if "BLAST" in x]
    if not (blast or rows):
        raise SystemExit(f"{package}의 화면 층을 못 찾음 (게임이 앞에 떠 있어야 한다)")
    return (blast or rows)[-1]


def parse_latency(text: str):
    """(화면 한 번 ns, [(나간 시각, 다 그린 시각)]) — 나가지 않은 줄은 뺀다."""
    lines = text.split("\n")
    period = int(lines[0].strip() or 0)
    out = []
    for ln in lines[1:]:
        p = ln.split()
        if len(p) == 3:
            _, shown, ready = map(int, p)
            if 0 < shown < PENDING and 0 < ready < PENDING:
                out.append((shown, ready))
    return period, out


def summarize(period: int, frames, per: int = 0) -> dict:
    """나간 간격을 화면 횟수로. per = 바라는 횟수 (0이면 60에 맞는 값). 1초 넘게 빈 곳은 세지 않는다."""
    frames = sorted(set(frames))
    per = per or max(1, round(1e9 / 60 / period))
    gaps = [round((b[0] - a[0]) / period) for a, b in zip(frames, frames[1:]) if b[0] - a[0] < 1_000_000_000]
    wait = sorted((s - r) / 1e6 for s, r in frames)
    hist = collections.Counter(gaps)
    return {"frames": len(frames), "hz": 1e9 / period, "per": per, "hist": dict(sorted(hist.items())),
            "odd": 1 - hist[per] / len(gaps) if gaps else 0.0,
            "ready_to_screen_ms": wait[len(wait) // 2] if wait else 0.0}


def main(argv=None) -> int:
    from bench_phone import Adb, find_adb
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--package", default="com.haneol.heroes.bench")
    a.add_argument("--seconds", type=int, default=60)
    a.add_argument("--adb")
    a.add_argument("--serial")
    o = a.parse_args(argv)
    adb = Adb(find_adb(o.adb), o.serial)
    layer = pick_layer(adb.run("shell", "dumpsys", "SurfaceFlinger", "--list"), o.package)
    print(f"층: {layer}")
    by_period = collections.defaultdict(set)  # 재는 동안 주사율이 바뀌면 나눠 센다 (폴드)
    end = time.time() + o.seconds
    while time.time() < end:
        period, rows = parse_latency(adb.run("shell", f"dumpsys SurfaceFlinger --latency '{layer}'"))
        if period > 0:
            by_period[period].update(rows)
        time.sleep(1.0)  # 127장씩 남는다 (60장/초면 2초치)
    for period, rows in sorted(by_period.items()):
        r = summarize(period, rows)
        print(f"{r['hz']:.1f}Hz 그림 {r['frames']}장 | 고르지 않음 {r['odd'] * 100:.1f}% (바라는 횟수 {r['per']}) | "
              f"화면 횟수별 {r['hist']} | 다 그린 뒤 보일 때까지 {r['ready_to_screen_ms']:.1f}ms")
    return 0


if __name__ == "__main__":
    sys.exit(main())
