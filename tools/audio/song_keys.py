"""판 곡 조성을 재서 StageSong.gugak_semis·gugak_boss_semis를 쓴다 (소리 묶음 '새로', 12-17 국악 음 부딪힘).

  python tools/audio/song_keys.py          -> data/songs/*.tres (gugak_semis, gugak_boss_semis 줄)
국악 합성(징 G3, 편경 G·A·B·D, 가야금 D·G)은 G장조 오음 바탕이라, 곡 으뜸음(단조는 나란한조 장조 으뜸음)이나 그 딸림음 자리
(G 오음이 곡 음계 안에 드는 두 자리) 가운데 덜 옮기는 쪽으로 반음 수를 정한다. 조성은 크로마 + Krumhansl 윤곽 (첫 60초).
"""
import glob
import os
import re

import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
MAJ = np.array([6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88])
MIN = np.array([6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17])
BASE = 7  # G


def key_of(path: str) -> tuple:
    info = sf.info(path)
    x, sr = sf.read(path, frames=int(info.samplerate * 60), always_2d=True)
    m = x.mean(axis=1)
    n = 8192
    fr = np.fft.rfftfreq(n, 1 / sr)
    band = (fr > 60) & (fr < 2000)
    pc = (np.round(12 * np.log2(fr[band] / 440)).astype(int) + 9) % 12
    ch = np.zeros(12)
    for i in range(0, len(m) - n, n * 2):
        s = np.abs(np.fft.rfft(m[i:i + n] * np.hanning(n)))
        np.add.at(ch, pc, s[band] ** 2)
    best = max([(np.corrcoef(np.roll(MAJ, k), ch)[0, 1], k, False) for k in range(12)]
               + [(np.corrcoef(np.roll(MIN, k), ch)[0, 1], k, True) for k in range(12)])
    return best[1], best[2]


def semis(tonic: int, minor: bool) -> int:
    major = (tonic + 3) % 12 if minor else tonic
    cands = [((t - BASE + 6) % 12) - 6 for t in (major, (major + 7) % 12)]
    return min(cands, key=abs)


def first_take(text: str, field: str) -> str:
    m = re.search(rf'^{field} = Array\[AudioStream\]\(\[ExtResource\("([^"]+)"\)', text, re.M)
    if not m:
        return ""
    p = re.search(rf'path="res://([^"]+)" id="{re.escape(m.group(1))}"', text)
    return os.path.join(ROOT, p.group(1)) if p else ""


def put(text: str, field: str, value: int) -> str:
    line = f"{field} = {value}"
    if re.search(rf"^{field} = ", text, re.M):
        return re.sub(rf"^{field} = .*$", line, text, flags=re.M)
    return text.rstrip("\n") + "\n" + line + "\n"


def main() -> None:
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "songs", "*.tres"))):
        text = open(path, encoding="utf-8").read()
        row = []
        for field, take in (("gugak_semis", "stage_takes"), ("gugak_boss_semis", "boss_takes")):
            src = first_take(text, take)
            if not src:
                continue
            t, mn = key_of(src)
            v = semis(t, mn)
            text = put(text, field, v)
            row.append(f"{take} {NAMES[t]}{'m' if mn else ''} -> {v:+d}")
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print(os.path.basename(path), " | ".join(row))


if __name__ == "__main__":
    main()
