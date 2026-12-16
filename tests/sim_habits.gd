class_name SimHabits
extends RefCounted
## 사람 봇 버릇 두 개 (메인 12-17, 한산 바닥 진단 뒤 "봇 탓 몫 재기"). 둘 다 HH_ 스위치로만 켜짐 (기본 끔 = 예전 봇 그대로).
## 1. 물러서기 (HH_HUMAN_BACKOFF=1): 우두머리 곁에서 STREAK초 넘게 이어 치면 BACK초 동안 뒤로 걷고 안 친다 (사람은 긴 연타 뒤 숨 고름).
## 2. 필요할 때만 내닫기 (HH_HUMAN_DASH_NEED=1): 피할 예고가 걸어서 빠져나갈 수 있으면 걷고, 못 빠져나갈 때만 내닫는다.
## 판 시각은 EnemyAttack.now_sec() (시뮬 판 시각과 같게).

static var BACKOFF: bool = OS.get_environment("HH_HUMAN_BACKOFF") == "1"
static var DASH_NEED: bool = OS.get_environment("HH_HUMAN_DASH_NEED") == "1"
const STREAK := 2.4
const BACK := 0.7
const WALK_MARGIN := 0.85  # 남은 예고 동안 걸을 수 있는 거리의 이만큼만 믿음

static var _streak := 0.0
static var _last := -INF
static var _back_until := -INF
static var _walk_until := -INF
static var _walk_dir := Vector2.ZERO


static func reset() -> void:
	_streak = 0.0
	_last = -INF
	_back_until = -INF
	_walk_until = -INF


## 지금 물러서는 중 (그동안 안 친다).
static func backing(now: float) -> bool:
	return BACKOFF and now < _back_until


## 2번: 걷던 피하기를 이어 가는 중이면 그 방향으로 걷고 true.
static func walking(sim: BossSim) -> bool:
	if not DASH_NEED or EnemyAttack.now_sec() >= _walk_until:
		return false
	sim.player.set_move_input(_walk_dir)
	return true


## 2번: 걸어서 예고 밖으로 나갈 수 있으면 걷기 시작하고 true (내닫지 않음).
static func walk_out(sim: BossSim, a: EnemyAttack, p: Vector2, dir: Vector2) -> bool:
	if not DASH_NEED or a.is_shoot():
		return false
	var t := a.windup_left()
	if a.contains(p + dir * sim.player.move_speed * t * WALK_MARGIN):
		return false
	_walk_dir = dir
	_walk_until = EnemyAttack.now_sec() + t + 0.1
	sim.player.set_move_input(dir)
	return true


## 1번: 이어 친 시간을 세고, 넘으면 물러서기. 물러서는 중이면 뒤로 걷고 true.
static func back_off(sim: BossSim) -> bool:
	if not BACKOFF or sim.boss == null or not is_instance_valid(sim.boss):
		return false
	var now := EnemyAttack.now_sec()
	var to := sim.boss.global_position - sim.player.global_position
	if now < _back_until:
		sim.player.set_move_input(-to.normalized())
		return true
	var dt := clampf(now - _last, 0.0, 0.1) if _last > -INF else 0.0
	_last = now
	if to.length() <= sim.tap_range:
		_streak += dt
	else:
		_streak = maxf(_streak - dt * 2.0, 0.0)
	if _streak >= STREAK:
		_streak = 0.0
		_back_until = now + BACK
		sim.player.set_move_input(-to.normalized())
		return true
	return false
