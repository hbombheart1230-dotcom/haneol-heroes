class_name ArtEmerge
extends RefCounted
## 칼선에서 태어나는 물결 (사용자 12-08 S20 18.6 "칼에서 나가는 것처럼 해 준다며"): 탄 그림이 칼선보다 뒤(몸 쪽)로 나가지 않는다.
## 칼선은 탄이 나온 자리에서 emerge_px 앞의 줄 (HaeilCutData.slash_ahead_px = 붓 초승달 가운데). 탄이 나아갈수록 줄이 탄 좌표로는 뒤로 물러나
## 그림이 칼선에서 솟아 나온다. 그림만 — 판정(hit_body 캡슐)은 그대로.
## 자르면(12-08 첫 시험) 물결 한가운데 빽빽한 물이 반듯한 네모 자국이 됐다: 자르지 않고 뒤 끝을 칼선에 붙여 눌러 그린다.


## 칼선의 탄 좌표 x (size_scale 전). emerge_px ≤ 0이면 -INF (자르지 않음). travelled = 나온 뒤 나아간 거리(px, 세상).
static func line_x(emerge_px: float, travelled: float, size_scale: float) -> float:
	if emerge_px <= 0.0:
		return -INF
	return (emerge_px - travelled) / maxf(size_scale, 0.01)


## 그림 rect를 (ox, 0) 옮기고 x로 sx배 해 그릴 때, 칼선 line보다 뒤라 안 그릴 왼쪽(뒤쪽) 몫 (-1~1).
## 0 아래 = 칼선이 그림 뒤 끝보다 뒤 (다 그림).
static func hidden(rect: Rect2, ox: float, sx: float, line: float) -> float:
	if line == -INF or rect.size.x <= 0.0:
		return -1.0
	var x0 := (line - ox) / maxf(sx, 0.001)
	return clampf((x0 - rect.position.x) / rect.size.x, -1.0, 1.0)


## ci에 tex를 rect로 그리되 칼선 뒤 몫(f)만큼 뒤 끝을 칼선으로 당겨 눌러 그린다 (그림을 자르지 않아 붓 테두리가 그대로,
## 물이 칼선에서 늘어나며 솟는다). f ≤ 0이면 그대로, f ≥ 1이면 안 그림.
static func draw(ci: CanvasItem, tex: Texture2D, rect: Rect2, c: Color, f: float) -> void:
	if f >= 1.0:
		return
	if f <= 0.0:
		ci.draw_texture_rect(tex, rect, false, c)
		return
	var cut := rect.size.x * f
	ci.draw_texture_rect(tex, Rect2(rect.position.x + cut, rect.position.y, rect.size.x - cut, rect.size.y), false, c)
