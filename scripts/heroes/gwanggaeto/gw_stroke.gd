class_name GwStroke
extends RefCounted
## 벽력돌파의 벼락 한 획 [자리, 벌]의 셈 (GwStorm이 그린다): 벌 고르기 · 폭에 맞춰 펴기 · 굵기.
## 벌 0~2 = 장마다의 획 (넓은 벼락 패부터 크게 꺾인 것), FULL + 0~2 = 완성: 같은 줄기에 폭을 채우는 가지 (31의 밀도, 메인 12-27).

const FILL_FROM := 105.0  ## 이 폭부터 (넓은 벼락 한 장) 크게 꺾인 벼락. 진한 가운데는 폭의 5분의 1쯤, 나머지는 가지
const FULL := GwStormMesh.RUNS * 2
const EDGE := 6.0  ## 완성: 가지 끝이 맞는 폭의 끝에서 이만큼 안쪽 (먹 테와 번짐까지 폭 안)


static func is_full(stroke: Array) -> bool:
	return not stroke.is_empty() and stroke[1] >= FULL


## 그 벌의 그림 (그물 run의 벌).
static func look(n: int, width: float) -> int:
	return n if n >= FULL else n + (GwStormMesh.RUNS if width >= FILL_FROM else 0)


## 가지 끝이 맞는 끝(길 반 폭 + 적 몸)에 닿게 옆으로 벌리는 배율. 완성은 폭 안에서 끝난다.
static func fit(n: int, length: float, width: float) -> float:
	var far := maxf(GwStormMesh.half(&"run", look(n, width)) * length, 1.0)
	if n >= FULL:
		return clampf((width * 0.5 - EDGE) / far, 0.1, 2.5)
	return clampf((width * 0.5 + remap(clampf(width, 110.0, 160.0), 110.0, 160.0, 8.0, 20.0)) / far, 0.3, 2.5)


## 거듭 칠 때의 i번째 획: 같은 길, 다른 모양 (벌 셋을 돌려쓰고 뒤집는다). 같은 획이 거듭 나오면 밋밋했다 (메인 12-26).
static func again(stroke: Array, i: int, width: float) -> Array:
	var xf: Transform2D = stroke[0]
	var n := (int(stroke[1]) + i) % GwStormMesh.RUNS + (FULL if is_full(stroke) else 0)
	var side := (1.0 if xf.y.dot(xf.x.orthogonal()) > 0.0 else -1.0) * (1.0 if i % 2 == 0 else -1.0)
	return [Transform2D(xf.x, xf.x.orthogonal() * side * (fit(n, xf.x.length(), width) if width >= FILL_FROM else 1.0), xf.origin), n]


## 그 획을 넓어진 길의 폭에 맞춰 옆으로 편다 (남은 벼락: 그림 끝 = 맞는 끝).
static func widen(stroke: Array, length: float, from: float, to: float) -> Array:
	if stroke.is_empty() or from < FILL_FROM or to <= from:
		return stroke
	var xf: Transform2D = stroke[0]
	xf.y *= fit(stroke[1], length, to) / fit(stroke[1], length, from)
	return [xf, stroke[1]]


## 길을 달리는 벼락의 굵기 (4 = 29의 0장, 1 = 10.5px). 넓은 벼락 패부터 진한 줄기는 맞는 폭의 19% (12-26, 4분의 1씩),
## 맞는 끝까지는 꺾임과 가지가 채운다: 줄기로 채우면 벼락이 아니라 노란 판으로 읽혔다. 완성은 26%.
static func run_w(width: float, n: int = 0) -> float:
	if width < FILL_FROM:
		return clampf(roundf(width / 110.0 * 4.0), 3.0, 4.0)
	return maxf(roundf(width * (0.2625 if n >= FULL else 0.19) / 10.5 * 4.0) / 4.0, 1.5)


## 쾅에 앞서 거듭 치는 타의 굵기.
static func beat_w(width: float, n: int = 0) -> float:
	if width < FILL_FROM:
		return maxf(roundf(run_w(width) * 0.5), 2.0)
	return maxf(run_w(width, n) * (0.75 if n >= FULL else 0.65), 1.0)


## 셰이더에 주는 굵기: 넓은 벼락 패의 벌은 4분의 1 단위의 정수.
static func thick(w: float, width: float) -> float:
	return (roundf(w * 4.0) if width >= FILL_FROM else w) + VfxRng.f() * 0.99


## 그 벼락의 그림이 길에서 옆으로 닿는 데 (px, 시험): 가장 먼 가지 끝 (0장은 + 줄기의 반 굵기).
static func reach(n: int, length: float, width: float) -> float:
	var far := GwStormMesh.half(&"run", look(n, width)) * length
	return far * fit(n, length, width) if width >= FILL_FROM else far + 21.0 * run_w(width) * 0.25
