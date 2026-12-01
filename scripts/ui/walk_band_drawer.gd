class_name WalkBandDrawer
extends RefCounted
## 걸음 기운 게이지 띠 (사용자 2026-12-01 "대쉬 원에 채우는 건 어때? 좌 하단에 이중 띠로"): 왼쪽 아래 내닫기 고리 줄 바로 아래 둘째 띠.
## 읽기 전용 (누르는 곳 아님). 걸으면 한지색으로 차고, 가득 차면 금빛 + 번쩍, 긴 내닫기를 쓰면 비워진다. 값은 WalkChargeData.


## c: HUD, first: 첫 고리 중심, n: 고리 수, step: 고리 간격, r: 고리 반지름, w: 걸음 기운 (없으면 안 그림).
static func draw(c: CanvasItem, first: Vector2, n: int, step: float, r: float, w: WalkCharge) -> void:
	if w == null or not w.data.enabled or n <= 0:
		return
	var d := w.data
	var y := first.y + r + d.band_gap
	var x0 := first.x - r
	var x1 := first.x + step * (n - 1) + r
	c.draw_line(Vector2(x0, y), Vector2(x1, y), d.band_track, d.band_width)
	if w.k > 0.0:
		c.draw_line(Vector2(x0, y), Vector2(lerpf(x0, x1, w.k), y), d.band_full if w.full() else d.band_fill, d.band_width * 0.65)
	if w.full() and w.since_full < d.band_flash:  # 가득 찬 순간 번쩍
		var t := w.since_full / maxf(d.band_flash, 0.01)
		c.draw_line(Vector2(x0 - 6.0, y), Vector2(x1 + 6.0, y), Color(1.0, 0.95, 0.7, 0.9 * (1.0 - t)), d.band_width * (1.0 + 2.0 * t))
