# 구운 적 시트의 칸 자리만 땅에 맞추기 (그림은 다시 굽지 않는다). 다른 뼈대에서 빌린 동작이 땅에서 뜬 몸 (39 말 탄 북잡이).
# 굽기 작업(tools/bake/jobs/<이름>.json)의 동작마다 있는 "lift_by"([[원본 초, m], …])를 칸 시각에서 읽어 packed_regions 여백과 tips를 옮긴다.
# 같은 시트에 두 번 돌리지 않는다 (두 번째는 시트를 git에서 되돌린 뒤). 다시 구우면 굽기 도구가 같은 표를 쓰니 필요 없다.
#   python tools/art/ground_sheet.py <저장소> <이름>
import json, math, re, sys

root, name = sys.argv[1], sys.argv[2]
job = json.load(open(f"{root}/tools/bake/jobs/{name}.json", encoding="utf8"))
path = f"{root}/assets/sprites/{name}/{name}.tres"
text = open(path, encoding="utf8").read()
cam, aim = job.get("cam_pos", [0, 6.0, 7.0]), job.get("cam_target", [0, 0.9, 0])
pitch = math.atan2(cam[1] - aim[1], cam[2] - aim[2])
PX = job["frame"] / job["ortho_size"] * math.cos(pitch)  # 몸 높이 1m = 칸 안 몇 px


def at(curve, t):
    for (a, x), (b, y) in zip(curve, curve[1:]):
        if t < b:
            return x + (y - x) * min(max((t - a) / (b - a), 0.0), 1.0)
    return curve[-1][1]


def frame_time(a, f):  # BakeTip.sample_time
    n = a["frames"]
    if len(a.get("times", [])) == n:
        return a["times"][f]
    s, e = a.get("start", a["lift_by"][0][0]), a.get("end", a["lift_by"][-1][0])
    return s + (e - s) * f / (n if a["loop"] else max(n - 1, 1))


def rows(key):
    body = re.search(rf"^{key} = Array\[\w+\]\(\[(.*)\]\)$", text, re.M).group(1)
    return [re.split(r",\s*", b) if b else [] for b in re.findall(r"Packed\w+Array\(([^)]*)\)", body)]


regions, tips = rows("packed_regions"), rows("tips")
for i, a in enumerate(job["anims"]):
    for d in range(8):
        for f in range(a["frames"]):
            k = d * a["frames"] + f
            dy = round(-at(a["lift_by"], frame_time(a, f)) * PX)
            r = regions[i]
            y = int(r[k * 6 + 5]) + dy
            y2 = min(max(y, 0), job["frame"] - int(r[k * 6 + 3]))
            if y2 != y:
                print("clamp", a["key"], d, f, y, y2)
            r[k * 6 + 5] = str(y2)
            if tips[i]:
                tips[i][k * 2 + 1] = f"{float(tips[i][k * 2 + 1]) + dy:.1f}"
for key, kind, v in (("packed_regions", "PackedInt32Array", regions), ("tips", "PackedVector2Array", tips)):
    line = ", ".join(f"{kind}({', '.join(r)})" for r in v)
    text = re.sub(rf"^{key} = .*$", lambda m: f"{key} = Array[{kind}]([{line}])", text, count=1, flags=re.M)
open(path, "w", encoding="utf8", newline="\n").write(text)
print("px per m %.1f" % PX)
