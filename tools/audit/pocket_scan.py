"""벽 옆 주머니 찾기 (2026-12-04, 난이도 탐침 ㉮·㉯): 무대·구역마다 막는 원과 걷는 영역 테두리 사이, 원과 원 사이 틈이
0보다 크고 영웅 지름(44px)보다 좁은 곳 — 영웅·적이 끼어 머무는 자리. 쐐기: 벽을 넘는 원의 가운데가 영웅이 벽 따라 걷는 줄보다
충분히 밖에 있지 않은 것 — 벽 따라 걸어오면 벽 쪽으로 밀리거나 15도 안 정면 충돌이라 미끄러지지 않고 선다 (영웅 몸 wall_min_slide_angle). 인자: 저장소 경로. 찾으면 줄마다 찍고 1로 끝난다.
걷는 영역이 없는 무대는 Arena 기본 사각(-900,-1400,1800,2800)을 테두리로 본다. 시험: tests/test_edge_props.gd(초충도)."""
import glob, itertools, math, pathlib, re, sys

D = 44.0
HERO_R = 22.0
SLIDE = math.sin(math.radians(16.0))  # 15도 문턱에 1도 여유 (22도는 원이 커져 시뮬 띠가 흔들림)
R = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
DEFAULT = [(-900, -1400), (900, -1400), (900, 1400), (-900, 1400)]


def nums(s):
    return [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", s)]


def seg_dist(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / ((dx * dx + dy * dy) or 1.0)))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def inside(p, poly):
    c = False
    for i in range(len(poly)):
        (x1, y1), (x2, y2) = poly[i], poly[i - 1]
        if (y1 > p[1]) != (y2 > p[1]) and p[0] < (x2 - x1) * (p[1] - y1) / (y2 - y1) + x1:
            c = not c
    return c


def signed_wall(c, poly):  # 가운데에서 테두리까지 (안 +, 밖 -)
    d = min(seg_dist(c[:2], poly[i], poly[i - 1]) for i in range(len(poly)))
    return d if inside(c[:2], poly) else -d


def pockets(poly, circles):
    out = []
    for c in circles:
        d = signed_wall(c, poly)
        g = d - c[2]
        if 0 < g < D:
            out.append(f"벽 주머니 {c} 틈 {g:.0f}")
        elif g <= 0 and -d < (c[2] + HERO_R) * SLIDE:
            # 영웅 가운데는 테두리 위까지 온다 (WalkArea.clamp_point) — 벽 따라 오다 부딪히는 각이 SLIDE보다 비스듬해야 미끄러진다
            out.append(f"벽 쐐기 {c} 가운데 벽 {'안' if d > 0 else '밖'} {abs(d):.0f} (밖 {(c[2] + HERO_R) * SLIDE:.0f} 넘게)")
    for a, b in itertools.combinations(circles, 2):
        g = math.dist(a[:2], b[:2]) - a[2] - b[2]
        if 0 <= g < D:
            out.append(f"원 {a} ~ {b} 틈 {g:.0f}")
    return out


def field(block, name, kind):
    m = re.search(rf"^{name} = {kind}\(([^)]*)\)", block, re.M)
    return nums(m.group(1)) if m else None


found = 0
for f in sorted(glob.glob(str(R / "data/stages/*.tres"))):
    text = pathlib.Path(f).read_text(encoding="utf-8")
    blocks = re.split(r"\n\[", text)
    main = next((b for b in blocks if b.startswith("resource]")), "")
    walk = field(main, "walk_area", "PackedVector2Array")
    st_poly = [(walk[i], walk[i + 1]) for i in range(0, len(walk), 2)] if walk else DEFAULT
    jobs = []
    mb = field(main, "map_blockers", "PackedVector3Array")
    if mb:
        jobs.append(("무대 지도", st_poly, mb))
    for b in blocks:
        if 'script = ExtResource("z_script")' not in b and "zone_data.gd" not in b:
            continue
        title = re.search(r'^title = "([^"]*)"', b, re.M)
        if not re.search(r'^background_path = "', b, re.M):
            continue  # 무대 지도를 쓰는 구역 = 위에서 본 것
        zw = field(b, "walk_area", "PackedVector2Array")
        zb = field(b, "blockers", "PackedVector3Array")
        if zb:
            jobs.append(("구역 " + (title.group(1) if title else "?"), [(zw[i], zw[i + 1]) for i in range(0, len(zw), 2)] if zw else st_poly, zb))
    for label, poly, flat in jobs:
        out = pockets(poly, [tuple(flat[i:i + 3]) for i in range(0, len(flat), 3)])
        for o in out:
            print(f"{pathlib.Path(f).stem} {label}: {o}")
        found += len(out)
print("주머니", found)
sys.exit(1 if found else 0)
# 시험(관문): tests/test_map_pockets.gd — 같은 규칙, 그림 때문에 남긴 쐐기 목록(ALLOWED_WEDGES)은 거기에.
