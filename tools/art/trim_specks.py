"""그림에서 큰 덩이만 남기고 떨어진 군더더기(벌·돌 부스러기)를 지움 (12-23 대장 효과 다듬기). 크기·자리 그대로.
python tools/art/trim_specks.py <그림.png> <남길 큰 덩이 수> [가까운 조각 거리 px=8]"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

p, keep, near = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 8
a = np.asarray(Image.open(p).convert("RGBA")).copy()
lab, n = nd.label(a[..., 3] > 24, np.ones((3, 3)))
size = nd.sum(np.ones(lab.shape), lab, range(1, n + 1))
big = np.isin(lab, np.argsort(size)[::-1][:keep] + 1)
zone = nd.distance_transform_edt(~big) <= near
on = np.unique(lab[zone & (lab > 0)])
mask = nd.binary_dilation(np.isin(lab, on), iterations=2)
a[~mask] = 0
Image.fromarray(a, "RGBA").save(p)
print(p, n, "->", len(on))
