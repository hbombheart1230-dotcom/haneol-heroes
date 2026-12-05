"""0.5 노래 준비: Suno 곡을 구간(전주·1절·후렴·후주·우두머리 반복)으로 잘라 지금 노래와 같은 크기로 맞춰 ogg로 쓴다.
게임에는 연결하지 않는다 (자산·표만). 쓰는 법:

  python tools/audio/prepare_v05.py [--src build/music_src]  -> assets/audio/music/v05/<id>/*.ogg + docs/music_v05_table.json

- 박(beat)을 찾아 첫 박부터 4박 = 한 마디. 구간은 마디 단위로 자동 고른다 (표에 마디 번호가 남는다).
  후주 = 끝 8마디, 후렴 = 에너지가 세고 반복 이음새 크기 차가 작은 16마디(4마디 단위), 전주 = 곡 앞의 조용한 쌓아 올림까지(최소 2마디),
  1절 = 후렴 바로 앞 16·24·32마디 중 이음새가 가장 좋은 것, 우두머리 반복 = 48마디 (곡 뒤쪽 70%, 첫 마디가 조용하지 않은 곳).
  박자 75 미만은 반박으로 읽은 것으로 보고 박 격자를 두 배로 한다.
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

## 1절 마디를 사람이 정한 곡 (자동 고르기 대신). 1전장이 두 판을 이어 재생할 때 다른 판 1절이 너무 짧지 않게 (60초 이상, 메인 12-07).
VERSE_BARS = {"alt_hansan": (4, 40), "alt_gyeongbok": (31, 67), "alt_chochungdo": (40, 80)}


def bars_of(x: np.ndarray, sr: int) -> tuple:
    """(박자, 마디 시작 시각들 + 곡 끝, 마디별 에너지). 박자가 75 미만이면 반박으로 읽은 것으로 보고 박 격자를 두 배로 촘촘히 (한 마디 = 실제 4박)."""
    mono = x.mean(axis=1) if x.ndim > 1 else x
    y = librosa.resample(mono.astype(np.float32), orig_sr=sr, target_sr=22050)
    tempo, beats = librosa.beat.beat_track(y=y, sr=22050, units="time")
    tempo = float(np.atleast_1d(tempo)[0])
    if tempo < 75.0:  # 반박 의심: 박 사이 가운데에 박을 하나씩 더 넣는다
        mids = (beats[:-1] + beats[1:]) / 2.0
        beats = np.sort(np.concatenate([beats, mids]))
        tempo *= 2.0
    starts = list(beats[::4])
    end = len(mono) / sr
    starts.append(end)
    rms = []
    for a, b in zip(starts[:-1], starts[1:]):
        seg = mono[int(a * sr):int(b * sr)]
        rms.append(float(np.sqrt(np.mean(seg ** 2))) if len(seg) else 0.0)
    return tempo, starts, rms


def seam_db(rms: list, s: int, e: int) -> float:
    """반복 끝 마디와 첫 마디의 크기 차 (dB, 절댓값). 작을수록 이어 붙이기 좋다."""
    return abs(20.0 * np.log10((rms[e - 1] + 1e-9) / (rms[s] + 1e-9)))


def best_loop(rms: list, length: int, lo: int, hi: int, step: int = 4, floor: float = 0.0) -> int:
    """[lo, hi) 안에서 길이 length 마디 구간 중 점수(평균 에너지 − 이음새 차 벌점)가 가장 높은 시작. 첫 마디가 floor보다 작으면 뺀다."""
    best, best_v = -1, -1e9
    scale = float(np.mean(rms)) + 1e-9
    for s in range(lo, hi - length + 1, step):
        if rms[s] < floor:
            continue
        v = float(np.mean(rms[s:s + length])) / scale - 0.08 * seam_db(rms, s, s + length)
        if v > best_v:
            best, best_v = s, v
    if best < 0:
        raise ValueError(f"구간을 못 찾음: 길이 {length} 범위 {lo}-{hi}")
    return best


def plan_sections(n: int, rms: list) -> dict:
    """마디 번호 구간 {이름: (시작, 끝)}. 후렴 = 가장 센 16마디(이음새 고려, 4마디 단위), 1절 = 후렴 앞 16~32마디 중 이음새가 가장 좋은 것."""
    outro = (n - 8, n)
    c = best_loop(rms, 16, 8, n - 8)
    median = float(np.median(rms))
    first_solid = next((i for i, v in enumerate(rms) if v >= 0.8 * median), 2)  # 쌓아 올리는 조용한 앞부분은 1절이 아니다
    intro_end = max(2, first_solid)
    best_v, best_len = None, 0
    for length in (16, 24, 32):
        v0 = c - length
        if v0 < intro_end:
            continue
        d = seam_db(rms, v0, c)
        if best_v is None or d < best_v:
            best_v, best_len = d, length
    if best_len == 0:  # 앞이 짧다: 가능한 만큼
        best_len = c - intro_end
    return {"intro": (0, intro_end), "verse": (c - best_len, c), "chorus": (c, c + 16), "outro": outro}


def plan_boss(n: int, rms: list) -> tuple:
    lo = int(n * 0.3)
    s = best_loop(rms, 48, lo, n - 4, 4, floor=0.7 * float(np.median(rms)))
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
    table_path = os.path.join(ROOT, "docs/music_v05_table.json")
    old_rows = []
    if a.only and os.path.exists(table_path):  # --only: 고르지 않은 곡의 줄은 그대로 둔다
        with open(table_path, encoding="utf-8") as f:
            old_rows = json.load(f)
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
            if kind == "body" and sid in VERSE_BARS:
                plan["verse"] = VERSE_BARS[sid]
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
    if old_rows:
        done = {r["id"]: r for r in table}
        table = [done.pop(r["id"], r) for r in old_rows] + list(done.values())
    with open(table_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(table, f, ensure_ascii=False, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
