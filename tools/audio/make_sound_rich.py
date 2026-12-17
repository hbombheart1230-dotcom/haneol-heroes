"""소리 묶음 '새로' (12-17, 사용자 "소리도 좀 풍부하게 … 타격음 등등"): 받은 CC0 묶음에서 변형을 잘라 만들고,
서브 '쿵'·바람 오르는 소리(riser)·국악 변형을 합성해 data/audio/sfx_rich.tres(SoundBank, 지금 묶음 위에 얹음)를 쓴다.

  python tools/audio/make_sound_rich.py [--src C:/Haneol-Heroes/build/sfx_src_1217/x]
결과: assets/audio/sfx_rich/<종류>_<n>.wav (모노 32 kHz 16비트, 지금 효과음과 같은 형식 — ogg는 재생마다 머리말 풀기로 끊김),
      data/audio/sfx_rich.tres. 수치는 tools/audio/sound_rich.json. 원본 묶음은 README 외부 자산 표 (모두 CC0, OpenGameArt).
크기: 변형마다 그 종류의 지금 소리 평균 RMS에 맞춘다 (같은 소리인데 하나만 크거나 작게 튀지 않게), 봉우리는 −1 dBFS 밑.
"""
import argparse
import glob
import json
import os
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
from make_gugak_synth import RATE, buk, env, jing, lowpass, pyeon, t_axis, bang  # noqa: E402
from prepare_audio import ROOT, load_mono, slow  # noqa: E402

OUT = os.path.join(ROOT, "assets", "audio", "sfx_rich")
NOW = os.path.join(ROOT, "assets", "audio", "sfx")
BANK = os.path.join(ROOT, "data", "audio", "sfx_rich.tres")
RNG = np.random.default_rng(1217)
PEAK = 10 ** (-1.0 / 20.0)


def rms_db(x: np.ndarray) -> float:
    return 20.0 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def now_rms(kind: str) -> float:
    """지금 묶음 kind_<n>.wav 평균 RMS (dBFS). 없으면 None."""
    vals = [rms_db(load_mono(p, RATE)) for p in sorted(glob.glob(os.path.join(NOW, f"{kind}_[0-9]*.wav")))]
    return float(np.mean(vals)) if vals else None


def onset(m: np.ndarray, n: int, skip: float = 0.0) -> int:
    """n번째 소리 시작 (10 ms 에너지가 최고의 5%를 넘는 곳, 0.25초 안에 다시 넘는 것은 같은 소리)."""
    w = int(0.01 * RATE)
    e = np.convolve(m ** 2, np.ones(w) / w, "same")
    th = e.max() * 0.05
    starts = []
    for i in np.flatnonzero((e[1:] > th) & (e[:-1] <= th)):
        if i / RATE >= skip and (not starts or i - starts[-1] > 0.25 * RATE):
            starts.append(int(i))
    if not starts:
        return 0
    return max(starts[min(n, len(starts) - 1)] - int(0.004 * RATE), 0)


def find(src: str, rel: str) -> str:
    """<팩 번호>/<파일 이름>: 팩 폴더 안 어디에 있든 (묶음마다 속 폴더가 다르다)."""
    pack, name = rel.split("/", 1)
    hits = [h for h in glob.glob(os.path.join(src, pack, "**", "*"), recursive=True) if os.path.basename(h) == name]
    if not hits:
        raise SystemExit(f"원본을 찾지 못했습니다: {rel}")
    return hits[0]


def cut(src: str, rel: str, n: int, length: float, speed: float, skip: float) -> np.ndarray:
    m = slow(load_mono(find(src, rel), RATE), speed)
    a = onset(m, n, skip)
    m = m[a: a + int(length * RATE)].copy()
    fade = min(len(m), int(0.03 * RATE))
    m[-fade:] *= np.linspace(1.0, 0.0, fade)
    m[: int(0.002 * RATE)] *= np.linspace(0.0, 1.0, int(0.002 * RATE))
    return m


def level(m: np.ndarray, target_db: float) -> np.ndarray:
    m = m * 10 ** ((target_db - rms_db(m)) / 20.0)
    pk = np.abs(m).max()
    return m * (PEAK / pk) if pk > PEAK else m


def boom_sub(f0: float) -> np.ndarray:
    """서브 저음 '쿵' 0.6초: 아래로 미끄러지는 사인 + 짧은 몸통 잡음 (필살 못 깸·대장 처치·국면, 감사 새 소리 ①)."""
    t = t_axis(0.65)
    f = f0 * (1.0 + 1.2 * np.exp(-t / 0.04))
    body = np.sin(2 * np.pi * np.cumsum(f) / RATE) * env(t, 0.003, 0.22)
    knock = lowpass(RNG.standard_normal(len(t)), 0.05) * env(t, 0.001, 0.03) * 2.0
    return body + knock


def riser(sec: float) -> np.ndarray:
    """바람 오르는 소리: 걸러진 잡음이 점점 밝고 커지다 끝에서 끊김 (필살 예고, 감사 새 소리 ③)."""
    t = t_axis(sec)
    k = (t / sec) ** 2
    noise = RNG.standard_normal(len(t))
    y = np.zeros_like(noise)
    acc = 0.0
    for i, v in enumerate(noise):  # 열리는 저역 거르개 (점점 밝아짐)
        acc += (0.02 + 0.5 * k[i]) * (v - acc)
        y[i] = acc
    tone = np.sin(2 * np.pi * np.cumsum(110.0 * (1.0 + 1.5 * k)) / RATE) * 0.25
    out = (y + tone) * (0.1 + 0.9 * k)
    out[-int(0.02 * RATE):] *= np.linspace(1.0, 0.0, int(0.02 * RATE))
    return out


def synth(kind: str, arg: float) -> np.ndarray:
    if kind == "boom_sub":
        return boom_sub(arg)
    if kind == "riser":
        return riser(arg)
    if kind == "gugak_jing":
        return jing(arg)
    if kind == "gugak_buk":
        return buk(arg)
    if kind == "gugak_pyeon":
        return pyeon(arg)
    if kind == "gugak_bang":
        return bang(arg, 3)
    raise SystemExit(f"모르는 합성 종류: {kind}")


SYNTH_DB = {"boom_sub": -15.0, "riser": -20.0}


def write_bank(made: dict) -> None:
    """data/audio/sfx_rich.tres: 종류 → 새 변형 목록 (SoundBank). 지금 묶음 위에 얹는 값은 sfx_bank.tres rich_* 칸."""
    ext, ids, n = [], {}, 2
    for kind, paths in made.items():
        ids[kind] = []
        for p in paths:
            rid = f"r{n}"
            ext.append(f'[ext_resource type="AudioStream" path="res://{os.path.relpath(p, ROOT).replace(os.sep, "/")}" id="{rid}"]')
            ids[kind].append(rid)
            n += 1
    sounds = ", ".join(f'&"{k}": [{", ".join(f"ExtResource(\"{r}\")" for r in v)}]' for k, v in ids.items())
    with open(BANK, "w", encoding="utf-8", newline="\n") as f:
        f.write(f'[gd_resource type="Resource" script_class="SoundBank" load_steps={n} format=3]\n\n')
        f.write('[ext_resource type="Script" path="res://scripts/fx/sound_bank.gd" id="1_sb"]\n')
        f.write("\n".join(ext) + "\n\n[resource]\nscript = ExtResource(\"1_sb\")\n")
        f.write(f"sounds = {{{sounds}}}\n")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default="C:/Haneol-Heroes/build/sfx_src_1217/x")
    a = ap.parse_args()
    with open(os.path.join(os.path.dirname(__file__), "sound_rich.json"), encoding="utf-8") as f:
        cfg = json.load(f)
    os.makedirs(OUT, exist_ok=True)
    for old in glob.glob(os.path.join(OUT, "*.wav")):
        os.remove(old)
    made, total = {}, 0
    for kind, k in cfg["kinds"].items():
        target = k.get("rms_db") if "rms_db" in k else now_rms(k.get("rms_of", kind))
        made[kind] = []
        for i, (rel, n, length, speed) in enumerate(k["items"], 1):
            m = level(cut(a.src, rel, n, length, speed, float(k.get("skip", 0.0))), target)
            p = os.path.join(OUT, f"{kind}_{i}.wav")
            sf.write(p, m.astype(np.float32), RATE, subtype="PCM_16")
            made[kind].append(p)
            total += os.path.getsize(p)
    for kind, args in cfg["synth"].items():
        target = SYNTH_DB.get(kind) or now_rms(kind)
        made.setdefault(kind, [])
        for i, arg in enumerate(args, 1):
            m = synth(kind, arg)
            fade = min(len(m), int(0.04 * RATE))
            m[-fade:] *= np.linspace(1.0, 0.0, fade)
            p = os.path.join(OUT, f"{kind}_{i}.wav")
            sf.write(p, level(m, target).astype(np.float32), RATE, subtype="PCM_16")
            made[kind].append(p)
            total += os.path.getsize(p)
    write_bank(made)
    print(f"{sum(len(v) for v in made.values())} files, {total // 1024} KiB -> {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
    main()
