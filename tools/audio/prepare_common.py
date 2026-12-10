"""수노 공통곡 4판(전장 2·우두머리 2)을 prepare_v05.py와 같은 방식으로 구간·크기·ogg로 준비한다.
게임에는 연결하지 않는다 (자산·표만). 어디에 쓸지는 정해지지 않았다.

  python tools/audio/prepare_common.py [--src build/music_src/common] -> assets/audio/music/common/<id>/*.ogg + docs/music_common_table.json

전장 곡은 intro/verse/chorus/outro, 우두머리 곡은 boss(48마디 반복) 하나를 만든다.
"""
import argparse
import json
import os
import sys

import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
from prepare_v05 import ROOT, TARGET, bars_of, lufs_fit, plan_boss, plan_sections  # noqa: E402
from cut_song import cut, write_ogg  # noqa: E402

## (id, 원본 파일, 종류)
SONGS = [
    ("common_field_v1", "common_field_v1.mp3", "body"),
    ("common_field_v2", "common_field_v2.mp3", "body"),
    ("common_boss_v1", "common_boss_v1.mp3", "boss"),
    ("common_boss_v2", "common_boss_v2.mp3", "boss"),
]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(ROOT, "..", "..", "..", "build", "music_src", "common"))
    a = ap.parse_args()
    src = os.path.abspath(a.src)
    table = []
    for sid, rel, kind in SONGS:
        x, sr = sf.read(os.path.join(src, rel), always_2d=True)
        tempo, starts, rms = bars_of(x, sr)
        n = len(starts) - 1
        plan = plan_sections(n, rms) if kind == "body" else {"boss": plan_boss(n, rms)}
        row = {"id": sid, "kind": kind, "source": rel, "tempo": round(tempo, 1), "bars": n,
               "seconds": round(len(x) / sr, 1), "sections": {}}
        for name, (b0, b1) in plan.items():
            t0, t1 = starts[b0], starts[min(b1, n)]
            seg, before, after, limited = lufs_fit(cut(x, sr, t0, t1), sr, TARGET[name])
            out_path = os.path.join(ROOT, f"assets/audio/music/common/{sid}/{name}.ogg")
            os.makedirs(os.path.dirname(out_path), exist_ok=True)
            write_ogg(out_path, seg, sr)
            row["sections"][name] = {"bars": [b0, b1], "seconds": [round(t0, 2), round(t1, 2)], "length": round(t1 - t0, 1),
                                     "lufs_before": round(before, 1), "lufs_after": round(after, 1), "peak_limited": limited}
            print(f"{sid} {name}: bars {b0}-{b1} ({t1 - t0:.1f}s) {before:.1f} -> {after:.1f} LUFS{' (peak limited)' if limited else ''}")
        table.append(row)
    with open(os.path.join(ROOT, "docs/music_common_table.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(table, f, ensure_ascii=False, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
