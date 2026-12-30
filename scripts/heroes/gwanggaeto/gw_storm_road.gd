class_name GwStormRoad
extends GwStormLayers
## 광개토 벽력돌파의 길 그림 (39, GwStorm에서 나눔): 갈라지는 길·달리는 벼락·거듭 치는 벼락·감전 지대·남은 벼락·꽂히는 벼락. 판정·피해·박자는 ThunderTrailSkill과 그 지대들.

const FILL_FROM := GwStroke.FILL_FROM  ## 벽력돌파: 이 폭부터 (넓은 벼락 한 장)
const LIMBS: Array[Vector2] = [Vector2(0.28, 105.0), Vector2(0.55, 72.0), Vector2(0.78, 48.0)]  ## 박힌 몸에서 터지는 벼락의 곁가지 [줄기의 몫, 길이 px]
const LANCE_MIN := 260.0  ## 꽂히는 창의 가장 짧은 길이 (px)
const BEAT_LEAD := 0.03
const HOLD := 32.0  ## 굵기에 더하면 (셰이더): 번쩍인 뒤 줄기만 가는 줄로 남는다
const THICKEST := 7.75  ## 셰이더의 굵기 칸(4분의 1 단위로 32까지)을 넘지 않게
const BIG := 64.0  ## 굵기에 더하면 (셰이더): 거듭 친 끝의 쾅은 0.1초 동안 한 뼘 더 굵다
const RISE: Array[float] = [0.45, 0.8, 1.15]
const LEADS: Array[float] = [0.0, 0.02, 0.04]  ## 작은 것은 번쩍 하고, 클수록 길을 달려오는 것이 보인다

var _last_run := []  # 마지막으로 길을 달린 굵은 벼락 [자리, 벌]


## 벽력돌파 1: 내닫는 순간 지나온 길 a→b가 가늘게 쩍 갈라진다. width = 판정 폭.
func path_open(a: Vector2, b: Vector2, width: float, soot: bool = true, crack: float = 1.3) -> void:
	if soot:
		_scorch(a, b, width, 0.8, 0.9)
	var set_no := _pick(&"trail")
	_trails.put(_along(a, b), _now, 0.0, set_no, 0.0, crack, crack)


## 길을 달리는 벼락 한 획 (한 번 쓸 때 하나): 타마다 이 획이 같은 길에서 번쩍인다. 반환 [자리, 벌].
## full = 완성: 굵은 가지가 폭 끝까지 뻗은 벼락 (GwStroke.FULL). width를 주면 가지 끝이 맞는 끝(길 반 폭 + 적 몸)에 닿게 옆으로 벌리거나 모은다 (줄기 굵기는 그대로).
func path_stroke(a: Vector2, b: Vector2, width: float = 0.0, full: bool = false) -> Array:
	var n := VfxRng.range_i(0, GwStormMesh.RUNS - 1) + (GwStroke.FULL if full else 0)
	var xf := _along(a, b)
	if width >= FILL_FROM:
		xf.y *= GwStroke.fit(n, a.distance_to(b), width)
	return [xf, n]


## 길의 벼락 하나를 놓는다: 가운데 굵은 줄기, 넓은 벼락 패는 장마다 거기서 갈라진 곁벼락 하나씩 (같은 겹이라 그리기 수는 그대로).
func _road(stroke: Array, width: float, early: float, w: float, extra: float, life: float) -> void:
	var look_no := GwStroke.look(stroke[1], width)
	_runs.put(stroke[0], _now, early, look_no, 4.0, GwStroke.thick(w, width) + extra, life)
	for k in GwStroke.forks(width, stroke[1]):
		_runs.put(GwStroke.fork(stroke, width, k), _now, early, look_no, 4.0 + 0.1 * (k + 1), GwStroke.thick(w, width) + extra, life)


## 벽력돌파 2: 굵은 벼락이 길을 따라 뒤쫓아 달린다 (FALL초에 끝까지, 쾅보다 그만큼 앞서 부른다).
func path_run(a: Vector2, b: Vector2, width: float = 97.0, stroke: Array = [], big: bool = false, k: float = 1.0) -> void:
	_last_run = stroke if stroke else path_stroke(a, b, width)
	_road(_last_run, width, 0.0, minf(GwStroke.run_w(width, _last_run[1]) * k, THICKEST), BIG if big and width >= FILL_FROM else 0.0, 0.5)


## 거듭 치는 벼락 (한 번 더): 쾅에 앞서 타마다 같은 획이 가늘게 번쩍인다. 맞기 BEAT_LEAD초 앞서 부른다.
## hold = 다음 타까지 (초): 가지는 걷히고 가운데 줄기만 옅고 가늘게 남는다 (통째로 꺼지면 끊겨 보였다, 메인 12-27). 0이면 다음 타 전에 꺼진다.
## k = 그 타의 굵기 배율, lead = 맞기 이만큼(초) 앞서 달리기 시작한다 (남은 벼락: 칠 때마다 굵고 묵직해진다).
func path_beat(stroke: Array, width: float, hold: float = 0.0, k: float = 1.0, lead: float = BEAT_LEAD) -> void:
	_last_run = stroke
	_road(stroke, width, FALL - lead, GwStroke.beat_w(width, stroke[1]) * k, HOLD if hold > 0.0 else 0.0, FALL + maxf(hold, 0.02))


## 벽력돌파 3 (쾅): 길이 통째로 갈라져 달아올랐다 그을린 채 식는다. 끝에서 벼락이 땅을 기며 흩어진다.
## crack = 그을린 금이 남는 초: 꽂히는 벼락은 불씨가 걷힐 때 금도 함께 걷혀 길이 빈다 (남은 벼락과 갈리게, 33).
func path_burn(a: Vector2, b: Vector2, width: float, soot: bool = true, crack: float = 1.5) -> void:
	if soot:
		_scorch(a, b, width, 1.15, 1.0)
	var set_no := _pick(&"trail")
	_trails.put(_along(a, b), _now, 0.0, set_no, 1.0, crack, crack)
	for k: float in [0.3, 0.65, 1.0]:
		_sparks.put(_at(a.lerp(b, k)), _now, 0.0, _pick(&"spark"), 0.8 + 0.7 * k, 0.36, 0.36)
	_light(b, width * 1.1, 0.35)
	for i in 3:
		_crawl.put(Transform2D(0.0, Vector2(width, width * SQUASH) * VfxRng.range_f(0.9, 1.2), 0.0, b), _now, 0.0, i * 2, 2.0, VfxRng.f(), 0.7)


## 감전 지대 (벽력돌파 큰 변형): 한 번 칠 때마다 길을 따라 낮은 전기가 한 번 달리고 세 곳에서 땅을 기며 튄다. 하늘 벼락은 없다
## (그것은 '벼락 길'). at = 길 가운데, r = 지대 반경, dir = 길 방향. 모두 몸 아래 땅에, 길 방향으로만 흐른다 (가로지르면 적을 덮었다).
## 맞는 곳은 둥그니 넓은 벼락부터는 원 안을 흩은 갈라짐 셋으로 채운다.
## stroke = 그 길을 달려간 완성의 획: 칠 때마다 몸 아래에서 폭을 채워 번쩍였다가, 조금 가늘어진 채 다음에 칠 때(hold초)까지 이어진다. 비면 쾅이 아직 서 있어 안 그린다.
func field_tick(at: Vector2, r: float, dir: Vector2 = Vector2.RIGHT, width: float = 97.0, hold: float = 0.0, stroke: Array = []) -> void:
	var fill := width >= FILL_FROM
	var turn := _count * 2.4  # 황금각: 몇 번 치면 원이 고르게 찬다
	_count += 1
	if not fill:
		_low.put(_along(at - dir * r, at + dir * r), _now, 0.0, VfxRng.range_i(0, GwStormMesh.RUNS - 1), 4.0, 3.0 + VfxRng.f() * 0.99, 0.4)
	elif stroke:
		_low.put(stroke[0], _now, 0.0, GwStroke.look(stroke[1], width), 4.0,
			GwStroke.thick(GwStroke.beat_w(width, stroke[1]), width) + (HOLD if hold > 0.0 else 0.0), hold + FALL if hold > 0.0 else 0.42)
	for i in 3:
		var spot := at + dir * r * (float(i - 1) * 0.6 + VfxRng.range_f(-0.12, 0.12)) + dir.orthogonal() * width * VfxRng.range_f(-0.24, 0.24)
		if fill:
			spot = at + field_spot(turn, i, VfxRng.f()) * r
		_cracks.put(Transform2D(0.0, Vector2(70.0, 70.0 * SQUASH), 0.0, spot), _now, 0.0, _pick(&"crack"), 0.0, 0.8, 0.45)
		_light(spot, 110.0, 0.3)
		_crawl.put(Transform2D(dir * r * 0.5, dir.orthogonal() * r * 0.16, spot), _now, 0.0, _pick(&"crawl"), 2.0, VfxRng.f(), 0.6)


## 남은 벼락 (벽력돌파 변형): 길을 달려간 그 획이 몸 아래에 가는 줄로 남아 beats번 다시 환해진다 (마지막 뒤에는 남지 않는다, 8 = 굵기 1).
func path_live(stroke: Array, beats: int) -> void:
	_live.put(stroke[0], _now, FALL, stroke[1] % GwStormMesh.RUNS, 5.0, beats + 8.0 + VfxRng.f() * 0.99, FALL + beats * LIVE_BEAT)


## 남은 벼락의 n번째 타 (모두 beats번): 갈수록 굵고, 칠 때마다 길바닥이 한 군데씩 뒤에서 앞으로 갈라져 남는다. 마지막은 길이 통째로 달아오른다.
func path_rise(a: Vector2, b: Vector2, stroke: Array, width: float, n: int, beats: int) -> void:
	if n == 0:
		path_live(stroke, beats)
	if n < beats - 1:
		path_beat(stroke, width, 0.12, RISE[mini(n, RISE.size() - 1)], LEADS[mini(n, LEADS.size() - 1)])
		var at := a.lerp(b, (n + 0.6) / (beats - 1))
		var left := (beats - 1 - n) * LIVE_BEAT + 0.35  # 마지막 타까지 남아 있다
		_cracks.put(Transform2D(0.0, Vector2(1.0, SQUASH) * minf(width * (0.45 + 0.2 * n), width * 0.5 + 20.0), 0.0, at), _now, 0.0, _pick(&"crack"), 0.0, left, left)
		_light(at, width * (0.8 + 0.3 * n), 0.14)
		return
	path_run(a, b, width, stroke, true, 1.3)
	path_burn(a, b, width, false, 1.1)


## 꽂히는 벼락 (벽력돌파 변형) 1: 달려간 획이 한 번 희미하게 번쩍이고 가는 불씨로 남는다.
func path_ember(a: Vector2, b: Vector2, time: float) -> void:
	_live.put(_last_run[0] if _last_run else _along(a, b), _now, FALL, _last_run[1] % GwStormMesh.RUNS if _last_run else 0, 5.0, 2.0, FALL + time)


## 2: 그 획이 뒤에서 앞으로 달려와 (GATHER초, 갈수록 빠르고 굵게) to의 몸을 꿰고 박힌다. 박힌 채 0.22초 희게, 그 뒤 앞으로 빨려 들며 꺼진다.
func path_lance(a: Vector2, to: Vector2) -> void:
	var way := (to - a).normalized() if a.distance_to(to) > 1.0 else Vector2.RIGHT
	var from := to - way * maxf(a.distance_to(to), LANCE_MIN)
	_live_top.put(_along(from, to + way * 80.0), _now, 0.0, _last_run[1] % GwStormMesh.RUNS if _last_run else 0, 7.0, 0.0, GATHER + 0.33)


## 3: 박히는 순간 그 발밑이 크게 갈라지며 전기가 땅을 기며 흩어진다. over = 벼락이 몸을 꿰고 머리 위로 터져 나간다 (꽂히는 벼락만: 짝 '벼락 길'은 그대로).
func path_plant(to: Vector2, r: float = 80.0, over: bool = false) -> void:
	_light(to, 260.0, 0.3)
	if over:
		_overhead(to + Vector2(0, -40))
	_big_cracks.put(Transform2D(0.0, Vector2(r, r * SQUASH) * GROUND_K, 0.0, to), _now, 0.0, _pick(&"big_crack"), 1.0, 1.1, 1.1)
	_sparks.put(_at(to), _now, 0.0, _pick(&"spark"), 0.8, 0.26, 0.26)  # 작게: 크면 노란 덩이가 적의 다리와 배를 덮는다
	for i in 3:
		_crawl.put(Transform2D(0.0, Vector2(130, 130 * SQUASH) * VfxRng.range_f(0.9, 1.2), 0.0, to), _now, 0.0, i * 2, 2.0, VfxRng.f(), 0.6)


## 박힌 몸에서 머리 위로 터지는 벼락 하나 (몸 앞으로). 기운 줄기에서 가는 가지가 어긋나게 갈라진다: 한 점에서 고르게 뻗으면 삼지창으로 읽혔다 (12-28).
func _overhead(from: Vector2) -> void:
	var side := 1.0 if VfxRng.f() < 0.5 else -1.0
	var up := Vector2.UP.rotated(side * VfxRng.range_f(0.12, 0.34)) * VfxRng.range_f(165.0, 190.0)
	_live_top.put(_along(from, from + up), _now, 0.0, VfxRng.range_i(GwStormMesh.LINKS.x, GwStormMesh.LINKS.y), 6.0, 6.0, 0.36)
	for limb in LIMBS:
		side = -side
		var at := from + up * limb.x
		_arcs.put(_along(at, at + up.normalized().rotated(side * VfxRng.range_f(0.55, 1.1)) * limb.y * VfxRng.range_f(0.8, 1.2)), _now, -0.03, _pick(&"arc"), 3.0, VfxRng.f(), 0.18)  # 줄기가 뻗은 뒤에 갈라지고 함께 꺼진다


## 감전 지대에서 i번째로 튀는 자리 (반경 1 원 안, 시험).
static func field_spot(turn: float, i: int, roll: float) -> Vector2:
	return Vector2.from_angle(turn + TAU * i / 3.0) * lerpf(0.5, 0.85, roll)


## 길 a→b를 따라 길쭉한 그을음 (반 폭 = 폭 × k): 넓은 벼락 패는 폭만큼 (37). 3.4 = 길을 따라 마른 붓결로 갈라지는 그을음 (39): 한 덩이로 두면 끝난 뒤 검은 구름으로 남았다.
func _scorch(a: Vector2, b: Vector2, width: float, k: float, life: float) -> void:
	var half := width * k
	var d := b - a
	_glow.put(Transform2D(d * 0.5 + d.normalized() * half, d.normalized().orthogonal() * half, (a + b) * 0.5), _now, 0.0, 0, 3.4, life, life)
