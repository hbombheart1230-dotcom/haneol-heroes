class_name GwStroke
extends RefCounted
## 벽력돌파의 벼락 한 획 [자리, 벌]의 셈 (GwStorm이 그린다): 벌 고르기 · 폭에 맞춰 펴기 · 굵기.
## 벌 0~2 = 0장의 벼락 (29). 패는 그 벼락이 폭과 함께 굵어지고, 장마다 곁벼락이 하나씩 갈라져 폭의 끝까지 벌어진다 (fork, 37). FULL + 0~2 = 완성: 넷째 장의 그 벼락에 굵은 가지 넷이 폭 끝까지. (메인 12-27)

const FILL_FROM := 105.0  ## 이 폭부터 넓은 벼락 패의 획
const FULL := GwStormMesh.RUNS * 2
const BASE := 97.0  ## 0장의 폭
const EDGE := 6.0  ## 완성: 가지 끝이 맞는 폭의 끝에서 이만큼 안쪽 (먹 테와 번짐까지 폭 안)


static func is_full(stroke: Array) -> bool:
	return not stroke.is_empty() and stroke[1] >= FULL


## 셰이더에 주는 벌: 나머지 = 그물 run의 벌, 몫 = 0장 · 넓은 벼락 패 · 완성.
static func look(n: int, width: float) -> int:
	return n if n >= FULL else n + (GwStormMesh.RUNS if width >= FILL_FROM else 0)


## 옆으로 벌리는 배율: 패는 0장의 벼락이 폭만큼 넓어진다 (맞는 끝 = 길 반 폭 + 적 몸에서 멈추되 0장보다 좁아지지 않는다). 완성은 폭 안에서 끝난다.
static func fit(n: int, length: float, width: float) -> float:
	var far := maxf(GwStormMesh.half(&"run", look(n, width)) * length, 1.0)
	if n >= FULL:
		return clampf((width * 0.5 - EDGE) / far, 0.1, 5.0)
	return maxf(minf(width / BASE, (width * 0.5 + 8.0) / far), 1.0 + (width - BASE) * 0.002)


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


## 길을 달리는 벼락의 굵기 (4 = 29의 0장 = 42px). 패 한 장마다 반씩: 넷째 장(폭 160)은 0장의 1.5배로 한 방이 커진다 (37). 완성은 앞 장보다 가늘지 않다.
static func run_w(width: float, n: int = 0) -> float:
	if width < FILL_FROM:
		return clampf(roundf(width / 110.0 * 4.0), 3.0, 4.0)
	var grown := minf(roundf(8.0 + (width - BASE) / 15.75) * 0.5, 6.0)
	return roundf((maxf(grown, width / 32.0) if n >= FULL else grown) * 4.0) / 4.0


## 쾅에 앞서 거듭 치는 타의 굵기.
static func beat_w(width: float, n: int = 0) -> float:
	if width < FILL_FROM:
		return maxf(roundf(run_w(width) * 0.5), 2.0)
	return run_w(width, n) * (0.75 if n >= FULL else 0.55)


## 완성의 i번째 타(모두 beats번)의 굵기 배율: 앞 타들은 차츰 굵어지고 마지막 쾅이 뚜렷이 가장 굵다 (여섯 번이 다 같아 끝이 안 읽혔다, 33). 완성 전은 1.
## 첫 타도 앞 장(넷째 장)의 타보다 가늘지 않다 (0.75 × SWELL.x ≥ 0.55).
const SWELL := Vector3(0.75, 1.0, 1.25)
static func swell(stroke: Array, i: int, beats: int) -> float:
	if not is_full(stroke):
		return 1.0
	return SWELL.z if i >= beats - 1 else lerpf(SWELL.x, SWELL.y, float(i) / maxf(beats - 2, 1.0))


## 곁벼락의 수 = 넓은 벼락 장 수 (0장 0, 완성은 제 가지가 있어 0).
static func forks(width: float, n: int) -> int:
	return 0 if width < FILL_FROM or n >= FULL else clampi(roundi((run_w(width) - 4.0) * 2.0), 0, 4)


## k번째 곁벼락의 자리: 줄기의 한 점에서 갈라져, 가장 먼 데가 맞는 폭의 끝(길 반 폭)쯤이다 (굵기까지). 좌우 번갈아, 셋째·넷째는 조금 안쪽.
## 벽에 막혀 짧게 달린 길에서는 길이만큼만 벌어진다 (폭만 남으면 영웅을 두르는 네모로 보였다).
const FORK_OUT: Array[float] = [0.86, -0.86, 0.68, -0.66]
static func fork(stroke: Array, width: float, k: int) -> Transform2D:
	var xf: Transform2D = stroke[0]
	var side := xf.y.normalized()
	var root := GwStormMesh.fork_root(stroke[1], k).y * xf.y.length()
	return Transform2D(xf.x, side * (FORK_OUT[k] * minf(width * 0.5, xf.x.length() * 0.6) - root) / GwStormMesh.FORK, xf.origin + side * root)


## 완성과 두 변형의 길을 끝내는 큰 타: 완성의 벼락에서 곁벼락 넷이 함께 갈라져 폭의 끝까지 터진다 (29의 여섯 장보다 약했다, 37). k = 그 타의 굵기 배율.
static func split(storm: GwStorm, stroke: Array, width: float, k: float) -> void:
	if not is_full(stroke) or storm._runs == null:
		return
	var n := look(int(stroke[1]) - FULL, width)
	for i in 4:
		storm._runs.put(fork(stroke, width, i), storm._now, 0.0, n, 4.0 + 0.1 * (i + 1), thick(run_w(width) * clampf(k, 0.85, 1.1), width), 0.5)


## 셰이더에 주는 굵기: 넓은 벼락 패의 벌은 4분의 1 단위의 정수.
static func thick(w: float, width: float) -> float:
	return (roundf(w * 4.0) if width >= FILL_FROM else w) + VfxRng.f() * 0.99


## 그 벼락의 그림이 길에서 옆으로 닿는 데 (px, 시험): 가장 먼 가지 끝 (완성 전은 + 줄기의 반 굵기).
static func reach(n: int, length: float, width: float) -> float:
	var far := GwStormMesh.half(&"run", look(n, width)) * length * (fit(n, length, width) if width >= FILL_FROM else 1.0)
	return far if n >= FULL else far + 21.0 * run_w(width) * 0.25
