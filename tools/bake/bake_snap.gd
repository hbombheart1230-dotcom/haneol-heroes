class_name BakeSnap
extends RefCounted
## 구운 칸을 위아래로 옮겨 발(가장 낮은 화소)을 땅 줄에 맞춘다 (12-28 '떠 보이는 거': 뼈대가 비뚤게 심긴 벌레는 방향마다 발 높이가 다르다).
## 동작의 "snap": {"row": 칸 가운데에서 아래로 px (그림자 자리), "band": 방향 안에서 칸마다 이만큼까지는 그대로 둔다 (없으면 방향마다 한 번만)}

const ALPHA := 0.38


## 가장 낮은 불투명 줄 (칸 가운데에서 아래로 px), 빈 칸이면 0. 둘레 번짐·먼지 한두 화소는 세지 않는다.
static func low(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		var n := 0
		for x in img.get_width():
			if img.get_pixel(x, y).a > ALPHA:
				n += 1
		if n >= 2:
			return y - img.get_height() / 2
	return 0


## 한 방향 칸들의 가장 낮은 줄 → 칸마다 아래로 옮길 px.
static func shifts(lows: PackedInt32Array, cfg: Dictionary) -> PackedInt32Array:
	var sorted := lows.duplicate()
	sorted.sort()
	var base := int(cfg["row"]) - sorted[sorted.size() / 2]
	var out := PackedInt32Array()
	for v in lows:
		var s := base
		if cfg.has("band"):
			s += clampi(v + base, int(cfg["row"]) - int(cfg["band"]), int(cfg["row"]) + int(cfg["band"])) - (v + base)
		out.append(s)
	return out


static func moved(img: Image, dy: int) -> Image:
	var out := Image.create_empty(img.get_width(), img.get_height(), false, img.get_format())
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(0, dy))
	return out
