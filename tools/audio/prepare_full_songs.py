"""전장 노래를 곡 전체로: Suno 곡 하나를 통째로 (앞뒤 무음만 잘라) 지금 노래와 같은 크기의 ogg로 쓴다.

  python tools/audio/prepare_full_songs.py [--src build/music_src]  -> assets/audio/music/full/<id>.ogg

사용자 규칙 (2026-12-07): "OST는 그냥 다 전체 노래 틀어서 이어 끝까지, 자연스럽게 이어 붙이고".
구간을 잘라 반복하지 않고, 전장마다 곡 전체를 끝까지 틀고 다음 곡으로 짧게 겹쳐 넘긴다 (StageSong.stage_takes·boss_takes).
- 크기: 평소 곡은 지금 1절 목표, 우두머리 곡은 지금 우두머리 목표 (prepare_v05.TARGET, LUFS). 원본 품질 그대로 ogg.
- 앞뒤 무음: -50 dBFS 아래인 머리·꼬리만 자른다 (곡 안은 건드리지 않음). 끝은 cut()의 짧은 딸깍 방지 램프.
"""
import argparse
import os
import sys

import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
from cut_song import cut, write_ogg  # noqa: E402
from prepare_v05 import TARGET, lufs_fit  # noqa: E402

SILENCE_DB = -50.0

## (id, 원곡, 종류). 1·2장은 무대마다 두 판 (1장 첫 판 = docs/song_prompts.md "실제 쓰는 판"), 3장은 한 판씩.
SONGS = [
    ("hansan_a", "hansan_jindo_v2.mp3", "verse"),
    ("hansan_b", "hansan_jindo_v1.mp3", "verse"),
    ("hansan_boss_a", "boss/hansan_1592.mp3", "boss"),
    ("hansan_boss_b", "boss/hansan_1592_v2.mp3", "boss"),
    ("manchuria_a", "manchuria_miryang_v1.mp3", "verse"),
    ("manchuria_b", "manchuria_miryang_v2.mp3", "verse"),
    ("manchuria_boss_a", "boss/manchuria_395.mp3", "boss"),
    ("manchuria_boss_b", "boss/manchuria_395_v2.mp3", "boss"),
    ("gyeongbok_a", "gyeongbok_arirang_v1.mp3", "verse"),
    ("gyeongbok_b", "gyeongbok_arirang_v2.mp3", "verse"),
    ("gyeongbok_boss_a", "boss/gyeongbokgung_1433.mp3", "boss"),
    ("gyeongbok_boss_b", "boss/gyeongbokgung_1433_v2.mp3", "boss"),
    ("chochungdo_a", "chochungdo_jeongseon_v1.mp3", "verse"),
    ("chochungdo_b", "chochungdo_jeongseon_v2.mp3", "verse"),
    ("chochungdo_boss_a", "boss/chochungdo.mp3", "boss"),
    ("chochungdo_boss_b", "boss/chochungdo_v2.mp3", "boss"),
    ("noryang", "v05/noryang_stage_B.mp3", "verse"),
    ("noryang_boss", "v05/noryang_boss_A.mp3", "boss"),
    ("silla", "v05/silla_stage_D.mp3", "verse"),
    ("silla_boss", "v05/silla_boss_A.mp3", "boss"),
    ("sagun", "v05/sagun_stage_A.mp3", "verse"),
    ("sagun_boss", "v05/sagun_boss_B.mp3", "boss"),
    ("mukpodo", "v05/mukpodo_stage_B.mp3", "verse"),
    ("mukpodo_boss", "v05/mukpodo_boss_B.mp3", "boss"),
    # 2장 새 곡 (docs/song_prompts_ch2.md, 2026-12-07). 사용자가 고르기 전까지 첫 판 A, 다음 판 B.
    ("myeongnyang_a", "v05/myeongnyang_stage_A.mp3", "verse"),
    ("myeongnyang_b", "v05/myeongnyang_stage_B.mp3", "verse"),
    ("myeongnyang_boss_a", "v05/myeongnyang_boss_A.mp3", "boss"),
    ("myeongnyang_boss_b", "v05/myeongnyang_boss_B.mp3", "boss"),
    ("yodong_a", "v05/yodong_stage_A.mp3", "verse"),
    ("yodong_b", "v05/yodong_stage_B.mp3", "verse"),
    ("yodong_boss_a", "v05/yodong_boss_A.mp3", "boss"),
    ("yodong_boss_b", "v05/yodong_boss_B.mp3", "boss"),
    ("tsushima_a", "v05/tsushima_stage_A.mp3", "verse"),
    ("tsushima_b", "v05/tsushima_stage_B.mp3", "verse"),
    ("tsushima_boss_a", "v05/tsushima_boss_A.mp3", "boss"),
    ("tsushima_boss_b", "v05/tsushima_boss_B.mp3", "boss"),
    ("chochungdo2_a", "v05/chochungdo2_stage_A.mp3", "verse"),
    ("chochungdo2_b", "v05/chochungdo2_stage_B.mp3", "verse"),
    ("chochungdo2_boss_a", "v05/chochungdo2_boss_A.mp3", "boss"),
    ("chochungdo2_boss_b", "v05/chochungdo2_boss_B.mp3", "boss"),
]


def sound_span(x: np.ndarray, sr: int) -> tuple:
    """(첫 소리, 마지막 소리) 초. 20ms 창의 꼭대기가 SILENCE_DB를 넘는 처음·끝."""
    mono = np.abs(x).max(axis=1)
    win = max(1, int(0.02 * sr))
    n = len(mono) // win
    peaks = mono[:n * win].reshape(n, win).max(axis=1)
    loud = np.nonzero(peaks > 10 ** (SILENCE_DB / 20.0))[0]
    if len(loud) == 0:
        return 0.0, len(x) / sr
    return loud[0] * win / sr, min(len(x), (loud[-1] + 1) * win) / sr


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(ROOT, "..", "..", "..", "build", "music_src"))
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    src = os.path.abspath(a.src)
    out_dir = os.path.join(ROOT, "assets/audio/music/full")
    os.makedirs(out_dir, exist_ok=True)
    for sid, rel, kind in SONGS:
        if a.only and sid not in a.only.split(","):
            continue
        x, sr = sf.read(os.path.join(src, rel), always_2d=True)
        t0, t1 = sound_span(x, sr)
        seg, before, after, limited = lufs_fit(cut(x, sr, t0, t1), sr, TARGET[kind])
        write_ogg(os.path.join(out_dir, f"{sid}.ogg"), seg, sr)
        print(f"{sid}: {rel} {t0:.2f}-{t1:.2f}s ({t1 - t0:.1f}s) {before:.1f} -> {after:.1f} LUFS{' (peak limited)' if limited else ''}")


if __name__ == "__main__":
    main()
