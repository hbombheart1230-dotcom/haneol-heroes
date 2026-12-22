"""디딘 발 방식 보폭 (12-14 사용자 '기마병들 말발굽이랑 이동이 안맞아' = 발이 미끄러진다).
구운 run 동작의 땅 줄(모든 칸 가운데 가장 낮은 발 높이) 근처 발 덩어리를 칸마다 찾아, 다음 칸의 가장 가까운 덩어리로 이어
'디딘 발이 한 칸에 몸 뒤로 밀리는 거리'의 가운데 값 × 칸 수 = 몸이 1배 재생에서 한 바퀴에 가야 발이 붙는 거리(칸 px).
예전 합 방식(measure_stride.py)은 한 바퀴에 디딘 한 쌍만 세어 달리기·질주(발이 뜨는 동작)를 절반 아래로 쟀다.
오른쪽(방향 0)·왼쪽(반대 방향) 두 값이 15% 안으로 맞을 때만 믿는다 (아니면 표에 넣지 않고 줄에 '못 믿음').
python tools/art/measure_contact_stride.py [--write]  → 표 + --write면 data/feel/stride_table.tres의 contact_stride·air_frame 줄만 바꾼다.
절차 질주 다리(굽기 작업 "gallop")는 한쪽 잰 값이 식 값과 15% 안이면 식 값을 쓴다.
대상 = 모든 적의 시트 (data/enemies, 실시간 3D 세션 담당 정예만 쓰는 시트 빼고; --mounts면 기마만). 12-14 '중장·정예도 전반적으로'.
"""
import os
import re
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import measure_stride as ms  # noqa: E402

AGREE = 0.15


def lowest(c, thr=96):
    a = c.getchannel("A").load()
    w, h = c.size
    for y in range(h - 1, -1, -1):
        if any(a[x, y] > thr for x in range(w)):
            return y
    return -1


def feet_at(c, g, band=4, thr=96):
    """땅 줄 g에서 band px 안에 닿은 발 덩어리의 가운데 x 목록."""
    a = c.getchannel("A").load()
    w, h = c.size
    cols = [x for x in range(w) if any(a[x, y] > thr for y in range(max(g - band, 0), min(g + 1, h)))]
    out, run = [], []
    for x in cols:
        if run and x - run[-1] > 2:
            out.append(sum(run) / len(run))
            run = []
        run.append(x)
    if run:
        out.append(sum(run) / len(run))
    return out


def contact(s):
    """[오른쪽, 왼쪽] 디딘 발 보폭(칸 px), 디딘 쌍이 없으면 0."""
    i = s["names"].index("run")
    img = Image.open(ms.res(s["textures"][i])).convert("RGBA")
    n = s["counts"][i]
    cell = ms.cell_size(s, i, img)
    out = []
    for d, sign in ((0, -1.0), (s["dirs"] // 2, 1.0)):  # 오른쪽으로 가면 디딘 발은 왼쪽(−)으로 밀린다
        cells = [ms.cell_image(s, i, d, f, img)[0] for f in range(n)]
        g = max(lowest(c) for c in cells)
        fs = [feet_at(c, g) for c in cells]
        dx = []
        for f in range(n):
            nxt = fs[(f + 1) % n]
            for x in fs[f]:
                if nxt:
                    v = (min(nxt, key=lambda y: abs(y - x)) - x) * sign
                    if 0.0 < v < cell * 0.3:
                        dx.append(v)
        dx.sort()
        out.append(dx[len(dx) // 2] * n if dx else 0.0)
    return out


def air_frame(s):
    """발이 가장 높이 뜬 칸 (좌우 방향의 '가장 낮은 발' 높이 합이 가장 작은 칸): 너무 빠른 돌진 동안 이 칸으로 뛰어 나간다."""
    i = s["names"].index("run")
    img = Image.open(ms.res(s["textures"][i])).convert("RGBA")
    n = s["counts"][i]
    tot = [0] * n
    for d in (0, s["dirs"] // 2):
        for f in range(n):
            tot[f] += lowest(ms.cell_image(s, i, d, f, img)[0])
    return min(range(n), key=lambda f: tot[f])


def gallop_stride(name):
    """굽기 작업에 "gallop"(ProcGallop 절차 질주 다리)이 있으면 식으로 낸 보폭(칸 px): 뒷다리 디딤 동안 발굽이 뒤로 가는 거리
    2·L·sin(swing) (L = 피벗 높이 = 발굽까지)을 디딤 몫(stance)으로 나눈 한 바퀴 몸 거리 × 칸 px/m (frame / ortho_size).
    한쪽만 땅에 닿는 각도(굳은 말 모델 왼쪽 줄)에서 픽셀 방식이 못 믿을 때 쓴다. 없으면 0."""
    p = os.path.join(ms.res("res://tools/bake/jobs"), name + ".json")
    if not os.path.exists(p):
        return 0.0
    import json
    import math
    j = json.load(open(p, encoding="utf-8"))
    g = j.get("gallop")
    if not g:
        return 0.0
    hind = [L for L in g["legs"] if L["name"].startswith("H")] or g["legs"]
    sweep = max(2.0 * float(L["pivot"][1]) * math.sin(math.radians(float(L.get("swing", 24.0)))) for L in hind)
    return sweep / float(g.get("stance", 0.4)) * float(j["frame"]) / float(j["ortho_size"])


def known_stride(name):
    """굽기 작업에 "stride_m"(한 run 바퀴에 몸이 가는 m, 3D 질주의 디딘 발굽 빠르기 × 바퀴 길이)이 있으면 칸 px로. 없으면 0."""
    p = os.path.join(ms.res("res://tools/bake/jobs"), name + ".json")
    if not os.path.exists(p):
        return 0.0
    import json
    j = json.load(open(p, encoding="utf-8"))
    return float(j.get("stride_m", 0.0)) * float(j["frame"]) / float(j["ortho_size"])


## 실시간 3D로 옮기는 그냥 정예 30종 (elite-3d 세션 12-14, 미끄러짐도 그쪽 담당): 이 적들만 쓰는 시트는 재지 않는다.
THREE_D = set("""waegun_captain gu_khitan_centurion gu_jurchen_bow my_gun_leader my_raid_warrior my_ronin_elite gu_khitan_shaman
ny_drum_signal ny_fire_warrior ny_ironclad_elite ny_twin_blade fg_horn_driver gu_yan_wall_archer elite_warrior_captain gu_jurchen_horn
yodong_elite_captain silla_elite_captain gu_khitan_bow jurchen_elite_captain fg_driver_elite fg_forest_brave fg_hunt_bowman
tsushima_elite_captain cc_mantis_captain mk_beetle_drummer cc2_bamboo_mantis cc2_frog_elite cc2_hopper_leader gu_ink_beast mk_ink_mantis
mk_squirrel_elite""".split())


def enemy_ids():
    return sorted(os.path.basename(f)[:-5] for f in os.listdir(ms.res("res://data/enemies")) if f.endswith(".tres"))


def mount_sheets(all_enemies=True):
    """시트 → 쓰는 적 id 목록. all_enemies면 모든 적(3D 세션 담당만 쓰는 시트 빼고), 아니면 기마(mount_ids)만."""
    t = open(ms.res("res://scripts/data/enemy_motion_data.gd"), encoding="utf-8").read()
    ids = enemy_ids() if all_enemies else re.findall(r'"([a-z0-9_]+)"', re.search(r"var mount_ids.*", t).group(0))
    sheets = {}
    for i in ids:
        e = open(ms.res("res://data/enemies/%s.tres" % i), encoding="utf-8").read()
        m = re.search(r'path="(res://assets/sprites/[^"]+\.tres)" id="([^"]+)"', e)
        if m and ('sprite_sheet = ExtResource("%s")' % m.group(2)) in e:
            sheets.setdefault(m.group(1), []).append(i)
    return {k: v for k, v in sheets.items() if not set(v) <= THREE_D}


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    good = {}
    air = {}
    print("시트\t적\t오른쪽\t왼쪽\t보폭(칸px)\t예전 합 방식\t뜬 칸")
    for sheet, ids in sorted(mount_sheets("--mounts" not in sys.argv).items()):
        s = ms.parse_sheet(ms.res(sheet))
        if s is None or "run" not in s["names"]:
            print("%s\t%s\trun 없음" % (sheet.split("/")[-1], ",".join(ids)))
            continue
        r, l = contact(s)
        ok = r > 0 and l > 0 and abs(r - l) <= AGREE * max(r, l)
        val = (r + l) / 2 if ok else 0.0
        gs = gallop_stride(sheet.split("/")[-2])
        if not ok and gs > 0 and max(r, l) > 0 and abs(max(r, l) - gs) <= AGREE * max(r, l, gs):
            ok, val = True, gs  # 절차 질주: 식 값 (잰 한쪽과 15% 안이면)
        sm = known_stride(sheet.split("/")[-2])
        if sm > 0:
            ok, val = True, sm  # 3D 질주를 구운 시트: 3D에서 잰 디딘 발굽 거리 (칸이 적어 픽셀 잇기가 못 믿음, 12-22 고리 기마)
        if ok:
            good[sheet] = val
            air[sheet] = air_frame(s)
        print("%s\t%s\t%.1f\t%.1f\t%s\t%.1f\t%s" % (sheet.split("/")[-1], ",".join(ids), r, l, "%.1f" % val if ok else "못 믿음", ms.stride(s)[0], air.get(sheet, "-")))
    if "--write" in sys.argv:
        p = ms.res("res://data/feel/stride_table.tres")
        lines = [x for x in open(p, encoding="utf-8").read().splitlines() if not x.startswith(("contact_stride = ", "air_frame = "))]
        lines.append("contact_stride = {%s}" % ", ".join('"%s": %.1f' % (k, v) for k, v in sorted(good.items())))
        lines.append("air_frame = {%s}" % ", ".join('"%s": %d' % (k, v) for k, v in sorted(air.items())))
        open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
        print("wrote contact_stride", len(good), "sheets", file=sys.stderr)


if __name__ == "__main__":
    main()
