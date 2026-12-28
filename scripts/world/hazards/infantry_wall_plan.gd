class_name InfantryWallPlan
extends RefCounted
## 신라 보병 벽의 나아감·자리·물 (33·35, 순수 계산 — 시험이 직접 읽는다).


const PART_WIDE := 2.4  ## 영웅 둘레의 이만큼 배까지가 함께 갈라진다


## 영웅에게서 비킬 쪽으로 off px 떨어진 군사가 더 비킬 px: 비킨 뒤 자리는 clear ~ clear × PART_WIDE에 차례 그대로 퍼진다.
static func part_push(off: float, clear: float) -> float:
	if off < 0.0:  # 영웅이 달려 반대쪽이 됐다
		return clear - off
	return maxf(clear * (1.0 - off / (clear * PART_WIDE)), 0.0)


## 이 군사가 간 몫 (0 = 획의 처음 자리, 1 = 끝 자리): march_u 동안 고른 빠르기로 쉬지 않고 달린다. late = 늦게 떼는 몫. 끝점을 지나서도 그대로 나간다.
static func gone(d: InfantryWallSceneData, u: float, late: float = 0.0) -> float:
	return maxf((u - d.march_u.x) / (d.march_u.y - d.march_u.x) - late, 0.0)


## 군사마다 줄 안 자리 (x = 화면 폭 몫, y = 앞줄 뒤 화면 높이 몫). 줄마다 수가 달라 칸이 엇갈린다.
## 뒤쪽 번호(줄마다 spare명)는 처음에 화면 옆 밖에 선 군사: 화면이 옆으로 움직이면 들어온다 (lane).
static func slots(d: InfantryWallSceneData) -> PackedVector2Array:
	var out := PackedVector2Array()
	for spare in 2:
		for r in d.line_counts.size():
			var n := d.line_counts[r]
			for c in d.spare if spare else n:
				out.append(Vector2(-d.margin + (c + spare * n + 0.5 + d.stagger * 0.5 * (1.0 if r % 2 else -1.0) * (0.5 if r else 0.0)) / n * (1.0 + d.margin * 2.0), r * d.row_gap))
	return out


## 군사마다 제 줄이 한 바퀴 도는 폭 (화면 폭 몫, slots와 같은 차례).
static func rounds(d: InfantryWallSceneData) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for spare in 2:
		for n in d.line_counts:
			for c in d.spare if spare else n:
				out.append((1.0 + d.margin * 2.0) * (n + d.spare) / n)
	return out


## 땅에 붙은 옆자리 x: 화면(가운데 mid)이 움직여도 그대로고, 화면 옆 밖으로 다 나간 군사만 반대쪽 밖에서 이어 들어온다 (줄에 빈 데가 없게).
static func lane(x: float, mid: float, around: float) -> float:
	return mid + wrapf(x - mid, -around * 0.5, around * 0.5)


## 군사마다 발을 늦게 떼는 몫 (0~lag): 이웃끼리 고르게 어긋남.
static func late(d: InfantryWallSceneData, i: int) -> float:
	return fposmod(i * 0.618034, 1.0) * d.lag


## 북에 맞춰 디딜 군사(찌르는 창)마다 제 북 번호 (1~, 없으면 0): 그 북에 판정 머리와 가장 가까이 있는 북. 화면 밖이면 안 센다.
static func drum_of(d: InfantryWallSceneData, s: SetPieceStroke, i: int, slot: Vector2) -> int:
	if d.poses[i % d.poses.size()] != 1:
		return 0
	var best := 0
	var near := INF
	for k in range(1, d.steps + 1):
		var p := float(k) / d.steps
		var head := lerpf(s.points[0].y, s.points[-1].y, p)
		var y := lerpf(s.points[0].y, s.points[-1].y, gone(d, lerpf(s.from_u, s.to_u, p), late(d, i))) + slot.y
		if y > 0.0 and y < 1.0 and absf(y - head) < near:
			near = absf(y - head)
			best = k
	return best


## 북 때(beat_u)에 걸음이 바퀴 안 자리 middle에 오게 하는 어긋남 (바퀴). way = 획의 길이 / 제 한 바퀴 거리.
static func stamp(d: InfantryWallSceneData, beat_u: float, late_by: float, way: float, middle: float) -> float:
	return middle - fposmod(gone(d, beat_u, late_by) * way, 1.0)


## 이 바닥 그림(경로)에서 at이 물 위인가.
static func wet(d: InfantryWallSceneData, floor_path: String, at: Vector2) -> bool:
	var i := d.water_floors.find(floor_path)
	if i < 0 or i >= d.water_areas.size() or not Geometry2D.is_point_in_polygon(at, d.water_areas[i]):
		return false
	for s in d.stones:  # 바위를 디디면 땅
		if Geometry2D.is_point_in_polygon(at, s):
			return false
	return true
