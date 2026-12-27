"""FXVOL 줄(godot.log)을 표로 (docs/fx_volume.md).

  python tools/fx_volume/fxvol_table.py hero <godot.log ...> [--write tools/fx_volume/hero_fx_volume.tres] [--note "..."]
      영웅 기술 단계별 줄 → 영웅·기술·단계 표 (markdown) + 단계 가운데 값. --write면 기준표 .tres를 다시 쓴다.
  python tools/fx_volume/fxvol_table.py enemy <godot.log ...> [--label 이름=로그 ...]
      적 기술 줄 → 기술마다 값과 영웅 단계 대비 % 표.
"""
import re
import sys

NUM = r"([\d.]+)"
KEYS = ["peak", "mean", "vis", "hold", "inten", "ink", "color", "light", "parts", "volume"]
VALS = " ".join(f"{k} {NUM}" for k in KEYS)
HERO = re.compile(r"FXVOL hero (\S+) (\S+) t(\w+) " + VALS + r" draws_avg " + NUM + r" draws_max (\d+)")
ENEMY = re.compile(r"FXVOL enemy (\S+) mode (\d) t(\d) " + VALS + r" \| (.*)")
TABLE_KEYS = ["peak", "mean", "vis", "hold", "inten", "volume"]


def read(paths):
    for p in paths:
        with open(p, encoding="utf-8", errors="ignore") as f:
            yield p, f.read()


def hero(paths, write=None, note=""):
    rows = []
    for _, text in read(paths):
        for m in HERO.finditer(text):
            v = dict(zip(KEYS, map(float, m.groups()[3:13])))
            rows.append(dict(hero=m.group(1), slot=m.group(2), tier=m.group(3), draws=(float(m.group(14)), int(m.group(15))), **v))
    rows.sort(key=lambda r: (r["hero"], r["slot"], r["tier"]))
    print("| 영웅 | 기술 | 단계 | 넓이 최고 | 넓이 평균 | 보인 초 | 본 그림 초 | 진하기 | 먹/색/빛 | 묶음 | 볼륨 | 그리기 평균/최대 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for r in rows:
        print(f"| {r['hero']} | {r['slot']} | {r['tier']} | {r['peak']*100:.1f}% | {r['mean']*100:.1f}% | {r['vis']:.2f} | {r['hold']:.2f} | {r['inten']:.3f} | "
              f"{r['ink']:.2f}/{r['color']:.2f}/{r['light']:.2f} | {int(r['parts'])} | {r['volume']:.4f} | {r['draws'][0]:.1f}/{r['draws'][1]} |")
    avg = {k: [0.0] * 5 for k in TABLE_KEYS}
    print("\n| 단계 | 기술 수 | " + " | ".join(TABLE_KEYS) + " |")
    print("|---|---|" + "---|" * len(TABLE_KEYS))
    for t in range(5):
        rs = [r for r in rows if r["tier"] == str(t)]
        if not rs:
            continue
        for k in TABLE_KEYS:  # 가운데 값 (한 기술 — 사임당 4번처럼 화면 절반 — 이 평균을 끌지 않게)
            xs = sorted(r[k] for r in rs)
            avg[k][t] = (xs[len(xs) // 2] + xs[(len(xs) - 1) // 2]) / 2
        print(f"| {t} | {len(rs)} | " + " | ".join(f"{avg[k][t]:.4f}" for k in TABLE_KEYS) + " |")
    if write:
        arr = lambda xs: "PackedFloat32Array(" + ", ".join(f"{x:.5f}" for x in xs) + ")"
        with open(write, "w", encoding="utf-8", newline="\n") as f:
            f.write('[gd_resource type="Resource" script_class="FxVolumeTable" format=3]\n\n')
            f.write("; 영웅 기술 효과 볼륨 기준표 (칸 = 단계 0~4, 영웅 4명 × 기술 4개 가운데 값). 다시 재는 법: docs/fx_volume.md.\n")
            f.write('[ext_resource type="Script" path="res://tools/fx_volume/fx_volume_table.gd" id="1_t"]\n\n[resource]\nscript = ExtResource("1_t")\n')
            for k in TABLE_KEYS:
                f.write(f"{k} = {arr(avg[k])}\n")
            f.write(f'measured_at = "{note}"\n')
    return rows


def enemy(paths, labels):
    print("| 대장 | 기술 | 난이도 | 비교 단계 | 넓이 최고 | 넓이 평균 | 보인 초 | 본 그림 초 | 진하기 | 먹/색/빛 | 묶음 | 볼륨 | 영웅 단계 대비 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    out = []
    for p, text in read(paths):
        who = labels.get(p, p)
        for m in ENEMY.finditer(text):
            v = dict(zip(KEYS, map(float, m.groups()[3:13])))
            mode = ["보통", "어려움", "지옥"][int(m.group(2))]
            cmp = m.group(14).strip()
            out.append(dict(who=who, move=m.group(1), mode=mode, tier=int(m.group(3)), cmp=cmp, **v))
            print(f"| {who} | {m.group(1)} | {mode} | {m.group(3)} | {v['peak']*100:.1f}% | {v['mean']*100:.1f}% | {v['vis']:.2f} | {v['hold']:.2f} | {v['inten']:.3f} | "
                  f"{v['ink']:.2f}/{v['color']:.2f}/{v['light']:.2f} | {int(v['parts'])} | {v['volume']:.4f} | {cmp} |")
    return out


if __name__ == "__main__":
    a = sys.argv[1:]
    write = note = None
    labels = {}
    paths = []
    i = 1
    while i < len(a):
        if a[i] == "--write":
            write = a[i + 1]; i += 2
        elif a[i] == "--note":
            note = a[i + 1]; i += 2
        elif a[i] == "--label":
            k, v = a[i + 1].split("=", 1); labels[v] = k; i += 2
        else:
            paths.append(a[i]); i += 1
    if a[0] == "hero":
        hero(paths, write, note or "")
    else:
        enemy(paths, labels)
