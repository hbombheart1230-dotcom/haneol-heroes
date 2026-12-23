"""새 그림 자리에 원래 겉면의 색을 옮긴다 (rebake_prep.gd 다음 걸음, 12-23).
python tools/live3d/rebake_albedo.py <모델.bin> <원래 albedo.png> <새 albedo.png> [크기=2048] [outer]
outer: 밖에서 보이는 겉면의 색만 쓴다 (털처럼 겹겹인 몸: 안쪽 어두운 겹이 묻어 얼룩지지 않게).
새 그림의 점마다 새 그물 위 자리·법선을 구하고, 원래 겉면을 촘촘히 뿌린 점 가운데 자리와 법선이 가장 가까운 것의 색을 읽는다."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree


def load(path):
    b, o, out = open(path, "rb").read(), 0, []
    for _ in range(2):
        nv, ni = np.frombuffer(b, "<i4", 2, o); o += 8
        got = []
        for n, w, t in ((nv, 3, "<f4"), (nv, 3, "<f4"), (nv, 2, "<f4"), (ni // 3, 3, "<i4")):
            got.append(np.frombuffer(b, t, n * w, o).reshape(n, w)); o += int(n) * w * 4
        out.append(got)
    return out


def unit(n):
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


def sample(mesh, count, rng):
    """겉면에 넓이만큼 고르게 뿌린 점: 자리, 면 법선, 그림 자리."""
    p, n, uv, t = mesh
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
    fn = np.cross(b - a, c - a)
    area = np.linalg.norm(fn, axis=1)
    k = np.concatenate([rng.choice(len(t), count, p=area / area.sum()), np.arange(len(t))])  # 작은 세모도 하나씩은
    u, v = rng.random(len(k)), rng.random(len(k))
    s = u + v > 1
    u[s], v[s] = 1 - u[s], 1 - v[s]
    w = np.stack([1 - u - v, u, v], 1)[:, :, None]
    mix = lambda x: (x[t[k]] * w).sum(1)
    return mix(p), unit(mix(n)), mix(uv)


def seen(p, big, grid=700):
    """둘레 여러 쪽에서 봤을 때 맨 앞에 있는 점."""
    out = np.zeros(len(p), bool)
    c = p - (p.min(0) + p.max(0)) / 2
    g = (1 + 5 ** 0.5) / 2
    for i in range(48):  # 고르게 퍼진 48쪽
        y = 1 - 2 * (i + 0.5) / 48
        a = 2 * np.pi * i / g
        d = np.array([np.cos(a) * (1 - y * y) ** 0.5, y, np.sin(a) * (1 - y * y) ** 0.5])
        e = unit(np.cross(d, [0, 1, 0] if abs(y) < 0.9 else [1, 0, 0]))
        f = np.cross(d, e)
        ij = np.floor((np.stack([c @ e, c @ f], 1) / big + 1) * grid / 2).astype(int).clip(0, grid - 1)
        cell, depth = ij[:, 0] * grid + ij[:, 1], c @ d
        top = np.full(grid * grid, -np.inf)
        np.maximum.at(top, cell, depth)
        out |= depth > top[cell] - big * 0.002
    return out


def raster(mesh, size):
    """새 그림의 점 → 새 그물 위 자리·법선."""
    p, n, uv, t = mesh
    pos = np.zeros((size, size, 3), "f4"); nor = np.zeros((size, size, 3), "f4"); on = np.zeros((size, size), bool)
    q = uv * size - 0.5
    for tri in t:
        a, b, c = q[tri]
        d = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(d) < 1e-9:
            continue
        x0, y0 = np.maximum(np.floor(np.min(q[tri], 0)) - 1, 0).astype(int)
        x1, y1 = np.minimum(np.ceil(np.max(q[tri], 0)) + 1, size - 1).astype(int)
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        v = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / d
        w = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / d
        u = 1 - v - w
        inside = (u >= -1e-4) & (v >= -1e-4) & (w >= -1e-4)
        if not inside.any():
            continue
        B = np.stack([u[inside], v[inside], w[inside]], 1)
        pos[Y[inside], X[inside]] = B @ p[tri]
        nor[Y[inside], X[inside]] = B @ n[tri]
        on[Y[inside], X[inside]] = True
    return pos, unit(nor), on


def main():
    path, src, dst = sys.argv[1:4]
    size = int(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4].isdigit() else 2048
    old, new = load(path)
    img = np.asarray(Image.open(src).convert("RGB"), "f4")
    h, w = img.shape[:2]
    rng = np.random.default_rng(7)
    p, n, uv = sample(old, 6_000_000, rng)
    pos, nor, on = raster(new, size)
    big = np.ptp(old[0], axis=0).max()
    if "outer" in sys.argv:
        s = seen(p, big)
        print(f"  밖에서 보이는 점 {s.mean():.0%}")
        p, n, uv = p[s], n[s], uv[s]
    k = big * 0.02  # 법선이 90도 다르면 몸 크기의 3%쯤 먼 것으로 친다: 얇은 천의 앞뒤를 섞지 않게
    tree = cKDTree(np.hstack([p, n * k]).astype("f4"))
    dist, at = tree.query(np.hstack([pos[on], nor[on] * k]), k=4, workers=4)
    q = uv[at]
    xy = [np.clip(np.mod(q[..., 1], 1) * h - 0.5, 0, h - 1), np.clip(np.mod(q[..., 0], 1) * w - 0.5, 0, w - 1)]
    col = np.stack([ndimage.map_coordinates(img[..., c], xy, order=1) for c in range(3)], -1)
    wt = 1.0 / (dist + big * 1e-5) ** (4 if "outer" in sys.argv else 1)  # outer: 가장 가까운 것 위주로 (털 무늬가 번지지 않게)
    col = (col * wt[..., None]).sum(1) / wt.sum(1)[:, None]
    out = np.zeros((size, size, 3), "f4")
    out[on] = col
    near = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)  # 빈 곳은 가까운 색으로 (작게 볼 때 검은 테 없게)
    out = out[near[0], near[1]]
    Image.fromarray(np.clip(out + 0.5, 0, 255).astype("u1")).save(dst)
    print(f"REBAKE {dst} 채운 점 {on.mean():.0%} · 자리 어긋남 가운데 {np.median(dist[:, 0]) / big:.5f} 99% {np.percentile(dist[:, 0], 99) / big:.4f}")


if __name__ == "__main__":
    main()
