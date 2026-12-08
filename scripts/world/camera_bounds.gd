class_name CameraBounds
extends RefCounted
## 카메라 한계 (순수 계산, 메인 12-08): 지도 그림 사각형이 기본, 걸을 수 있는 곳(무대 + 모든 구역) 끝에 선 영웅이
## HUD(위 우두머리 막대·아래 기술 단추)에 가리지 않도록 필요한 만큼만 위·아래로 넓힌다. 전장 크기·판정은 그대로.
## 지도 밖은 Arena가 바닥색으로 칠해 둔다 (OUTSIDE).


## map = 지도 사각형, zoom = 카메라 확대, 끝 여백은 CombatFeelData.hud_top_px·hud_bottom_px (화면 px).
static func limits(map: Rect2, t: StageTheme, zoom: float, f: CombatFeelData) -> Rect2:
	var span := walk_span(t)
	if span.y < span.x or zoom <= 0.0 or f == null:
		return map
	var top := minf(map.position.y, span.x - f.hud_top_px / zoom)
	var bottom := maxf(map.end.y, span.y + f.hud_bottom_px / zoom)
	return Rect2(map.position.x, top, map.size.x, bottom - top)


## 걸을 수 있는 곳의 위·아래 끝 (x = 가장 위 y, y = 가장 아래 y). 없으면 (1, -1).
static func walk_span(t: StageTheme) -> Vector2:
	var lo := INF
	var hi := -INF
	if t == null:
		return Vector2(1, -1)
	var polys: Array[PackedVector2Array] = [t.walk_area]
	for z in t.zones:
		if z:
			polys.append(z.walk_area)
	for poly in polys:
		for p in poly:
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
	return Vector2(lo, hi) if lo <= hi else Vector2(1, -1)
