import numpy as np
from scipy import ndimage as ndi
from common import *
def rgb2lab(rgb):
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ M.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)
def features(img, scale=0.5):
    w, h = int(img.width * scale), int(img.height * scale)
    a = np.asarray(img.resize((w, h), Image.LANCZOS)).astype(np.float32)
    lab = rgb2lab(a)
    F = []
    for s in (1.5, 6):
        F += [ndi.gaussian_filter(lab[..., k], s) for k in range(3)]
    L = lab[..., 0]
    for s in (3, 8):
        m = ndi.gaussian_filter(L, s); v = ndi.gaussian_filter(L * L, s) - m * m
        F.append(np.sqrt(np.maximum(v, 0)))
    gx = ndi.sobel(ndi.gaussian_filter(L, 1), 1); gy = ndi.sobel(ndi.gaussian_filter(L, 1), 0)
    F.append(ndi.gaussian_filter(np.hypot(gx, gy), 4))
    # chroma std
    for k in (1, 2):
        m = ndi.gaussian_filter(lab[..., k], 5); v = ndi.gaussian_filter(lab[..., k]**2, 5) - m*m
        F.append(np.sqrt(np.maximum(v, 0)))
    return np.stack(F, -1), lab
