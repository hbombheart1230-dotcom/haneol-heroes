"""0.5 노래 준비: Suno 곡을 구간(전주·1절·후렴·후주·우두머리 반복)으로 잘라 지금 노래와 같은 크기로 맞춰 ogg로 쓴다.
게임에는 연결하지 않는다 (자산·표만). 쓰는 법:

  python tools/audio/prepare_v05.py [--src build/music_src]  -> assets/audio/music/v05/<id>/*.ogg + docs/music_v05_table.json

- 박(beat)을 찾아 첫 박부터 4박 = 한 마디. 구간은 마디 단위로 자동 고른다 (표에 마디 번호가 남는다).
  전주 = 첫 2마디, 후주 = 끝 8마디, 후렴 = 에너지가 가장 센 16마디, 1절 = 후렴 바로 앞 (최대 32마디),
  우두머리 반복 = 8마디 단위 48마디 중 가장 센 곳 (곡 뒤쪽 70%).
- 크기: pyloudnorm 통합 소리크기(LUFS)를 지금 노래 평균에 맞춘다 (구간별 목표는 TARGET). 올리다 꼭대기가 0.98을 넘으면 그만큼만.
- 자르는 법·ogg 쓰기는 cut_song.py와 같다 (끝 딸깍 없애기, 조금씩 쓰기).
"""
import argparse
import json
import os
import sys

import librosa
import numpy as np
import pyloudnorm as pyln
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
from cut_song import cut, write_ogg  # noqa: E402

## 지금 쓰는 노래의 구간별 평균 LUFS (analyze_v05.py로 잰 값)
TARGET = {"intro": -19.6, "verse": -15.0, "chorus": -13.2, "outro": -14.5, "boss": -15.1}
PEAK_MAX = 0.98

## (id, 몸통 곡, 우두머리 곡, 메모). 3전장 = 새 Suno 곡, 2전장 = 영웅 첫 판의 안 쓴 아리랑 + boss/*_v2.
SONGS = [
    ("noryang_1598", "v05/noryang_stage_B.mp3", "v05/noryang_boss_A.mp3",
     "전장 곡 스타일에 하프시코드(harpsichord)가 잘못 들어감 — 귀로 듣고 거슬리는지 사람이 확인해야 함 (사용자가 그대로 받기로 함)"),
    ("silla_rescue", "v05/silla_stage_D.mp3", "v05/silla_boss_A.mp3", ""),
    ("sagun6jin", "v05/sagun_stage_A.mp3", "v05/sagun_boss_B.mp3", ""),
    ("mukpodo", "v05/mukpodo_stage_B.mp3", "v05/mukpodo_boss_B.mp3", "자동 박자 69.8 — 반박(실제 약 140)일 수 있음. 마디 수는 박 격자 기준이라 구간 길이엔 영향 없음"),
    ("alt_hansan", "hansan_jindo_v1.mp3", "boss/hansan_1592_v2.mp3", "2전장용: 한산 첫 판에서 안 쓴 아리랑 판"),
    ("alt_manchuria", "manchuria_miryang_v2.mp3", "boss/manchuria_395_v2.mp3", "2전장용: 만주 첫 판에서 안 쓴 아리랑 판"),
    ("alt_gyeongbok", "gyeongbok_arirang_v2.mp3", "boss/gyeongbokgung_1433_v2.mp3", "2전장용: 경복궁 첫 판에서 안 쓴 아리랑 판"),
    ("alt_chochungdo", "chochungdo_jeongseon_v2.mp3", "boss/chochungdo_v2.mp3", "2전장용: 초충도 첫 판에서 안 쓴 정선아리랑 판"),
]


def bars_of(x: np.ndarray, sr: int) -> tuple:
    """(박자, 마디 시작 시각들 + 곡 끝, 마디별 에너지)"""
    mono = x.mean(axis=1) if x.ndim > 1 else x
    y = librosa.resample(mono.astype(np.float32), orig_sr=sr, target_sr=22050)
    tempo, beats = librosa.beat.beat_track(y=y, sr=22050, units="time")
    starts = list(beats[::4])
    end = len(mono) / sr
    starts.append(end)
    rms = []
    for a, b in zip(starts[:-1], starts[1:]):
        seg = mono[int(a * sr):int(b * sr)]
        rms.append(float(np.sqrt(np.mean(seg ** 2))) if len(seg) else 0.0)
    return float(np.atleast_1d(tempo)[0]), starts, rms


def best_window(rms: list, length: int, lo: int, hi: int, step: int = 8) -> int:
    best, best_v = lo, -1.0
    for s in range(lo, hi - length + 1, step):
        v = float(np.mean(rms[s:s + length]))
        if v > best_v:
            best, best_v = s, v
    return best


def plan_sections(n: int, rms: list) -> dict:
    """마디 번호 구간 {이름: (시작, 끝)}"""
    out = {"intro": (0, 2), "outro": (n - 8, n)}
    c = best_window(rms, 16, 2 + 8, n - 8, 8)
    out["chorus"] = (c, c + 16)
    v0 = max(2, c - 32)
    out["verse"] = (v0, c)
    return out


def plan_boss(n: int, rms: list) -> tuple:
    lo = int(n * 0.3) // 8 * 8
    s = best_window(rms, 48, lo, n - 4, 8)
    return (s, s + 48)


def lufs_fit(seg: np.ndarray, sr: int, target: float) -> tuple:
    """(크기를 맞춘 소리, 맞추기 전 LUFS, 맞춘 뒤 LUFS, 꼭대기 때문에 덜 올렸는지)"""
    meter = pyln.Meter(sr)
    before = float(meter.integrated_loudness(seg))
    gain = 10 ** ((target - before) / 20.0)
    limited = False
    peak = float(np.max(np.abs(seg))) * gain
    if peak > PEAK_MAX:
        gain *= PEAK_MAX / peak
        limited = True
    out = (seg * gain).astype(np.float32)
    return out, before, float(meter.integrated_loudness(out)), limited


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(ROOT, "..", "..", "..", "build", "music_src"))
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    src = os.path.abspath(a.src)
    table = []
    for sid, body, boss, note in SONGS:
        if a.only and sid not in a.only.split(","):
            continue
        row = {"id": sid, "note": note, "sections": {}}
        for kind, rel in (("body", body), ("boss", boss)):
            x, sr = sf.read(os.path.join(src, rel), always_2d=True)
            tempo, starts, rms = bars_of(x, sr)
            n = len(starts) - 1
            plan = plan_sections(n, rms) if kind == "body" else {"boss": plan_boss(n, rms)}
            row[kind] = {"source": rel, "tempo": round(tempo, 1), "bars": n, "seconds": round(len(x) / sr, 1)}
            for name, (b0, b1) in plan.items():
                t0, t1 = starts[b0], starts[min(b1, n)]
                seg = cut(x, sr, t0, t1)
                seg, before, after, limited = lufs_fit(seg, sr, TARGET[name])
                out_path = os.path.join(ROOT, f"assets/audio/music/v05/{sid}/{name}.ogg")
                os.makedirs(os.path.dirname(out_path), exist_ok=True)
                write_ogg(out_path, seg, sr)
                row["sections"][name] = {"bars": [b0, b1], "seconds": [round(t0, 2), round(t1, 2)], "length": round(t1 - t0, 1),
                                         "lufs_before": round(before, 1), "lufs_after": round(after, 1), "peak_limited": limited}
                print(f"{sid} {name}: bars {b0}-{b1} ({t1 - t0:.1f}s) {before:.1f} -> {after:.1f} LUFS{' (peak limited)' if limited else ''}")
        table.append(row)
    with open(os.path.join(ROOT, "docs/music_v05_table.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(table, f, ensure_ascii=False, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
