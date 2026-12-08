class_name ArtEmerge
extends RefCounted
## 칼선에서 태어나는 물결 (사용자 12-08 S20 18.6 "칼에서 나가는 것처럼 해 준다며"): 탄 그림 중 칼선보다 뒤(몸 쪽)는 그리지 않는다.
## 칼선은 탄이 나온 자리에서 emerge_px 앞의 줄 (HaeilCutData.slash_ahead_px = 붓 초승달 가운데). 탄이 나아갈수록 줄이 탄 좌표로는 뒤로 물러나
## 그림이 칼선에서 솟아 나온다. 그림만 — 판정(hit_body 캡슐)은 그대로. 경계는 FEATHER 몫만큼 SLICES 조각으로 흐리게.
## 뒤따르는 겹(잔상·날)은 자르지 않고 칼선을 넘은 만큼 옅게 (fade) — 여러 겹 경계가 겹쳐 네모 자국이 되던 것 (12-08 찍은 그림).

const FEATHER := 0.35
const SLICES := 6


## 칼선의 탄 좌표 x (size_scale 전). emerge_px ≤ 0이면 -INF (자르지 않음). travelled = 나온 뒤 나아간 거리(px, 세상).
static func line_x(emerge_px: float, travelled: float, size_scale: float) -> float:
	if emerge_px <= 0.0:
		return -INF
	return (emerge_px - travelled) / maxf(size_scale, 0.01)


## 그림 rect를 (ox, 0) 옮기고 x로 sx배 해 그릴 때, 칼선 line보다 뒤라 안 그릴 왼쪽(뒤쪽) 몫 0~1.
static func hidden(rect: Rect2, ox: float, sx: float, line: float) -> float:
	if line == -INF or rect.size.x <= 0.0:
		return 0.0
	var x0 := (line - ox) / maxf(sx, 0.001)
	return clampf((x0 - rect.position.x) / rect.size.x, 0.0, 1.0)


## ci에 tex를 rect로 그리되 칼선 뒤 몫(f)은 빼고, 경계 FEATHER는 조각마다 옅게 (f = 0이면 한 장 그대로).
static func draw(ci: CanvasItem, tex: Texture2D, rect: Rect2, c: Color, f: float) -> void:
	if f >= 1.0:
		return
	if f <= 0.0:
		ci.draw_texture_rect(tex, rect, false, c)
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var fw := minf(FEATHER, 1.0 - f)
	var u := f
	for i in SLICES:  # 칼선 바로 앞: 거의 투명 → 진하게 (제곱으로 부드럽게)
		var step := fw / SLICES
		var k := (float(i) + 0.5) / SLICES
		_part(ci, tex, rect, tw, th, u, step, Color(c, c.a * k * k))
		u += step
	if u < 1.0:
		_part(ci, tex, rect, tw, th, u, 1.0 - u, c)


## 뒤따르는 겹의 진하기 배율: 칼선 뒤 몫 f가 클수록 옅게 (자르지 않으니 경계 자국 없음).
static func fade(f: float) -> float:
	var v := 1.0 - clampf(f, 0.0, 1.0)
	return v * v * v


static func _part(ci: CanvasItem, tex: Texture2D, rect: Rect2, tw: float, th: float, u: float, w: float, c: Color) -> void:
	ci.draw_texture_rect_region(tex, Rect2(rect.position.x + rect.size.x * u, rect.position.y, rect.size.x * w, rect.size.y),
		Rect2(tw * u, 0.0, tw * w, th), c)
