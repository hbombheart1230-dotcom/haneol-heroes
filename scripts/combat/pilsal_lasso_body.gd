class_name PilsalLassoBody
extends RefCounted
## 올가미에 감기는 갈로한의 몸 (12-23): 1/3 감길 때마다 밧줄 쪽으로 휘청하고 다리가 모인다 → 다 감기면 발을 축으로 넘어져 기꺾 내내 누워 있다 → 일어난다.
## 그림만 (EnemySprite.pose가 읽음, 판정·자리 그대로). 난수 없음.

const META := &"pilsal_lasso_body"
const FALL := 0.42
const RISE := 0.38
const DOWN_TURN := 1.38  ## 누운 각 (라디안)
const PULL := 0.24  ## 휘청 각

var tugs := 0  # 지금 감긴 겹 (0~3)
var side := 1.0  # 넘어지는·당겨지는 쪽 (화면 오른쪽 +)
var tug_at := -INF
var fell_at := -1.0
var rose_at := -1.0


static func of(e: Enemy) -> PilsalLassoBody:
	return e.get_meta(META) as PilsalLassoBody if e != null and is_instance_valid(e) and e.has_meta(META) else null


static func start(e: Enemy) -> PilsalLassoBody:
	var b := PilsalLassoBody.new()
	e.set_meta(META, b)
	return b


## 한 겹 더 감겼다 (줄면 겹만 푼다). pull = 밧줄이 당기는 쪽.
func wrap(n: int, pull: float) -> bool:
	var more := n > tugs
	tugs = n
	if more:
		side = 1.0 if pull >= 0.0 else -1.0
		tug_at = EnemyAttack.now_sec()
	return more


func fall() -> void:
	fell_at = EnemyAttack.now_sec()


## 기꺾이 끝났는지 보고 일으킨다. 다 일어났으면 meta를 지운다 (EnemySprite.pose가 매번 부름).
static func pose(e: Enemy) -> Vector2:
	var b := of(e)
	if b == null:
		return Vector2(0, 1)
	var now := EnemyAttack.now_sec()
	if b.fell_at >= 0.0 and b.rose_at < 0.0 and now - b.fell_at > FALL + 0.1 and not BossBreak.broken(e):
		b.rose_at = now
	if b.rose_at >= 0.0 and now - b.rose_at >= RISE:
		e.remove_meta(META)
		return Vector2(0, 1)
	return Vector2(turn_at(now - b.tug_at, b.side, now - b.fell_at if b.fell_at >= 0.0 else -1.0, now - b.rose_at if b.rose_at >= 0.0 else -1.0),
		1.0 - 0.045 * b.tugs * b.standing(now))


## 순수: 몸 기울기 — 휘청은 잦아드는 흔들림, 넘어짐은 점점 빨라져 땅에서 한 번 튄다.
static func turn_at(since_tug: float, way: float, since_fall: float, since_rise: float) -> float:
	var sway := PULL * exp(-3.2 * since_tug) * sin(minf(since_tug, 9.0) * 9.0) * way if since_tug < 9.0 else 0.0
	if since_fall < 0.0:
		return sway
	if since_rise >= 0.0:
		return DOWN_TURN * way * (1.0 - smoothstep(0.0, 1.0, since_rise / RISE))
	var k := clampf(since_fall / FALL, 0.0, 1.0)
	var after := maxf(since_fall - FALL, 0.0)
	return way * (DOWN_TURN * k * k - 0.16 * absf(sin(after * 13.0)) * exp(-7.0 * after)) + sway * (1.0 - k)


## 서 있는 몫 (1 = 섬, 0 = 누움).
func standing(now: float) -> float:
	if fell_at < 0.0:
		return 1.0
	if rose_at >= 0.0:
		return smoothstep(0.0, 1.0, (now - rose_at) / RISE)
	return 1.0 - pow(clampf((now - fell_at) / FALL, 0.0, 1.0), 2.0)


## 누운 몸이 판정 자리 위에 오게 발을 옆으로 뺀 거리 (tall = 발 → 몸 가운데 px).
static func foot_shift(e: Enemy, tall: float) -> Vector2:
	var b := of(e)
	return Vector2(-b.side * tall * 0.75 * (1.0 - b.standing(EnemyAttack.now_sec())), 0.0) if b else Vector2.ZERO
