class_name BossMotion
extends RefCounted
## 우두머리급 몸 움직임 계산 (순수 계산, 그림만 · BossMotionData). EnemySprite가 칸 고르기와 자세에 쓴다.
## 예고: 진행을 휘어 빨리 치켜들고 꼭대기에서 버팀(웅크림·물러섬). 침: 내딛고 늘어남. 회복: 친 자세를 버티다 천천히.


## 이 적에 쓸 세기 (0 = 안 씀): 우두머리 1, 중간 우두머리 mid_mult, 정예 elite_mult, 졸병 grunt_mult (12-09: 적장 먼저, 졸병은 최소).
const REST := [Vector2.ONE, Vector2.ZERO, 0.0]  ## 아무 자세 없음 (읽기 전용, 매 걸음 새 배열을 만들지 않게)


static func weight(e: Enemy) -> float:
	if e == null or e.data == null:
		return 0.0
	if e.data.is_boss:
		return 1.0
	var d := BossMotionData.get_default()
	if e.data.boss_feel != null:
		return d.mid_mult
	return d.elite_mult if e.data.is_elite else d.grunt_mult


## 예고 진행 r(0~1) → 그림 진행: apex까지 빠르게(감속) hold_at에 닿고, 그 뒤 1까지 천천히.
static func wind(r: float, d: BossMotionData) -> float:
	r = clampf(r, 0.0, 1.0)
	if r < d.apex:
		var t := r / maxf(d.apex, 0.001)
		return d.hold_at * (1.0 - (1.0 - t) * (1.0 - t))
	return lerpf(d.hold_at, 1.0, (r - d.apex) / maxf(1.0 - d.apex, 0.001))


## 회복 진행 r(0~1) → 그림 진행: follow_hold까지 친 자세 그대로, 그 뒤 부드럽게 끝 칸까지.
static func recover(r: float, d: BossMotionData) -> float:
	r = clampf(r, 0.0, 1.0)
	if r <= d.follow_hold:
		return 0.0
	var t := (r - d.follow_hold) / maxf(1.0 - d.follow_hold, 0.001)
	return t * t * (3.0 - 2.0 * t)


## 공격 동작 칸 고르기에 쓸 (예고, 회복) 진행: 우두머리급이면 휘고 아니면 그대로 (구운 그림·3D 같은 박자).
static func ratios(e: Enemy) -> Vector2:
	var a := e.attack
	var w := a.windup_ratio()
	var r := a.recover_ratio()
	if weight(e) <= 0.0:
		return Vector2(w, r)
	var d := BossMotionData.get_default()
	return Vector2(wind(w, d), recover(r, d))


## 꼭대기에서 버티는 정도 0~1 (apex 직전부터 차오름).
static func brace(r: float, d: BossMotionData) -> float:
	return smoothstep(d.apex * 0.75, d.apex, clampf(r, 0.0, 1.0))


## 칠 때 내딛기 0~1: lunge_out초에 나가 follow_hold 동안 버티고 회복 끝에 0. since = 친 뒤 초, r = 회복 진행.
static func lunge(since: float, r: float, d: BossMotionData) -> float:
	var out := clampf(since / maxf(d.lunge_out, 0.001), 0.0, 1.0)
	out = 1.0 - (1.0 - out) * (1.0 - out)
	return out * (1.0 - recover(r, d))


## 자세 [눌림 배율 Vector2, 그림 옮김 Vector2, 기울기 라디안]. 공격이 없거나 세기 0이면 그대로.
static func pose(e: Enemy) -> Array:
	var k := weight(e)
	var a := e.attack if e else null
	if k <= 0.0 or a == null or a.data == null:
		return REST
	var d := BossMotionData.get_default()
	var dir := a.aim_dir.normalized() if a.aim_dir.length_squared() > 0.0001 else Vector2.DOWN
	var size := e.size_mult
	var kind_k := d.kind_lunge[a.data.kind] if a.data.kind < d.kind_lunge.size() else 1.0
	if a.data.leap:
		kind_k = 0.0  # 뛰기는 몸이 이미 움직인다
	if a.state == EnemyAttack.State.WINDUP:
		var b := brace(a.windup_ratio(), d) * k
		var sq := Vector2(1.0 + d.crouch * 0.5 * b, 1.0 - d.crouch * b)
		var side := -signf(dir.x) if absf(dir.x) > 0.2 else 0.0
		var back := 0.0 if a.data.kind == EnemyAttackData.Kind.SHOOT else 1.0  # 사수는 웅크림만 (쏠 때 뒤로 밀림)
		return [sq, -dir * d.lean_px * size * b * back, deg_to_rad(d.lean_deg) * side * b * back]
	if a.state == EnemyAttack.State.RECOVER:
		var since := a.recover_ratio() * maxf(a._recover_total, 0.001)
		var l := lunge(since, a.recover_ratio(), d) * k
		var s := d.stretch * k * clampf(1.0 - since / maxf(d.stretch_time, 0.001), 0.0, 1.0)
		var sq := Vector2(1.0 - s * 0.5, 1.0 + s)
		return [sq, dir * d.lunge_px * size * kind_k * l, 0.0]
	return REST
