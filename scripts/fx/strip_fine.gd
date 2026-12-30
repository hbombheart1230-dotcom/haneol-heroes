class_name StripFine
extends RefCounted
## 칼질 띠를 잘게 이어 그리기 (38, SwingStripData.fine): 예전 토막은 토막마다 굵기와 남음이 달라 52px마다 네모로 뚝 잘렸다 (미는 물살의 흰 물거품).
## 토막 가운데의 굵기·남음은 예전 값 그대로 두고 그 사이만 잇는다. 네모 그림 조각이라 다른 띠와 한 묶음으로 그려진다 (BossBrush.ribbon의 그물은 띠마다 한 번).


static func draw(ci: RID, tex: Texture2D, length: float, k: float, w: float, sw: SwingStripData, t: float, seed: int, col: Color) -> void:
	var shown := length * k
	if shown <= 0.0:
		return
	var n := maxi(sw.slices, 1)
	var size := tex.get_size()
	var parts := n * sw.fine
	var kept := PackedFloat32Array()  # 토막의 남음은 틀마다 한 번만 센다
	for i in n:
		kept.append(sw.slice_alpha(t, float(i + 1) / n, seed + i))
	for i in parts:
		var u := (i + 0.5) / parts
		var alpha := left(kept, u)
		if StripTip.px > 0.0:
			alpha *= clampf((length - shown * u) / StripTip.px, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		var ww := w * sw.profile(u * k) * lerpf(0.45, 1.0, alpha) * sw.head_cap(u)
		tex.draw_rect_region(ci, Rect2(shown * i / parts, -ww * 0.5, shown / parts, ww),
			Rect2(size.x * (1.0 - k + k * i / parts), 0.0, size.x * k / parts, size.y), Color(col, col.a * alpha))


## 띠의 u 자리(0 꼬리 → 1 머리)에 남은 정도: 예전 토막 가운데의 값을 이웃끼리 잇는다 (순수).
static func left(kept: PackedFloat32Array, u: float) -> float:
	var n := kept.size()
	var at := clampf(u * n - 0.5, 0.0, n - 1.0)
	var i := int(at)
	var j := mini(i + 1, n - 1)
	return lerpf(kept[i], kept[j], smoothstep(0.0, 1.0, at - i))
