"""cut_edge_sweep.gd의 그림을 바탕과의 차이만 남겨 작게 (러너에서, PIL). 가운데 128 = 바탕 그대로, 두 배 차이는 잘라 담는다."""
import glob, os, sys
from PIL import Image, ImageChops
n = 0
for b in glob.glob(sys.argv[1] + "/*_base.jpg"):
    base = Image.open(b).convert("RGB")
    for f in glob.glob(b[:-8] + "[0-9][0-9].jpg"):
        d = ImageChops.subtract(Image.open(f).convert("RGB"), base, 2.0, 128)
        os.remove(f)
        if max(hi - lo for lo, hi in d.getextrema()) > 14:
            d.save(f, quality=80)
            n += 1
    os.remove(b)
    open(b[:-8] + "done.txt", "w").close()
print("CUTDIFF", n)
