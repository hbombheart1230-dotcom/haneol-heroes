class_name BotWalkOut
extends RefCounted
## 걸어서 빠지기 (손 봇 HH_BOT_WALK=1, 12-22): 맞을 예고를 알아챈 뒤, 걸어서 영역 밖으로 나갈 시간이 되면 걷고 아니면 내닫는다.
## 영역은 게임 판정 그대로 (EnemyAttack.contains = EnemyAttackHit.contains, 영웅 중심 한 점 — 맞음 판정과 같은 점).
## 쏘기(화살)는 걷기 판단을 미룬다 (astra 2.9: 띠 50px는 실제 탄 판정이 아님) → 늘 내닫기 쪽.
## 걷기 시간 = (나갈 거리 + MARGIN) / 걷는 속도 + 가속 시간 (영웅 move_accel_time). 남은 예고 − SAFETY 안이면 걷는다.
## 함께 터지는 표시(BossMark, 구루시마 화포 등)도 영역으로 본다 (12-22 시범: 안 보면 표시에 그대로 맞음 — 옛 SimDodge LEARNED는 봄).
## 탄 길 막힘(벽·가장자리)은 보지 않는다 → 걷다 못 나가면 FALLBACK_T에 내닫기로 바꾸고 실패로 센다.

const DIRS := 24
const STEP := 6.0
const MAX_DIST := 480.0
## 경계에서 더 걸어 나가는 여유 (px) [짐작].
const MARGIN := 10.0
## 걷기 판단 여유 (초) [짐작].
const SAFETY := 0.05
## 걷는 중 이만큼 남았는데 아직 안이면 내닫기로 바꾼다 (초) [짐작].
const FALLBACK_T := 0.15


## 가장 가까운 나갈 곳: {"ok", "dist", "dir"}. others = 함께 피할 다른 예고들 (나간 자리가 그 안이면 안 됨).
static func find(a: EnemyAttack, p: Vector2, others: Array = [], marks: Array = []) -> Dictionary:
	var best := {"ok": false, "dist": INF, "dir": Vector2.ZERO}
	if a == null or a.is_shoot():
		return best
	for i in DIRS:
		var u := Vector2.RIGHT.rotated(TAU * i / DIRS)
		var k := STEP
		while k <= MAX_DIST and k < float(best["dist"]):
			var q := p + u * k
			var q2 := p + u * (k + MARGIN)
			if not a.contains(q) and not a.contains(q2) and not _in_any(others, q2) and not SimDodge._in_marks(marks, q) and not SimDodge._in_marks(marks, q2):
				best = {"ok": true, "dist": k, "dir": u}
				break
			k += STEP
	return best


static func _in_any(others: Array, q: Vector2) -> bool:
	for o: EnemyAttack in others:
		if o != null and o.state == EnemyAttack.State.WINDUP and o.contains(q):
			return true
	return false


## 걸어 나가는 데 드는 시간 (초). 게임 걷기 규칙 그대로 (PlayerMove.walk·slow_factor): 남은 휘두름 느려짐(손 평타 Player.slow_for,
## auto_attack.gd 188 — 자동 평타는 느려짐 없음) 동안은 그 배율, 그 뒤 제 속도 + 가속. 시범의 0.55 상수(걸음 부풀림 맞춤)를 이것으로 바꿈.
static func need_time(dist: float, speed: float, accel: float, slow_left: float = 0.0, slow_mult: float = 1.0) -> float:
	var d := dist + MARGIN
	var v := maxf(speed, 1.0)
	var d_slow := v * slow_mult * slow_left
	if slow_left > 0.0 and d <= d_slow:
		return d / maxf(v * slow_mult, 1.0) + accel
	return maxf(slow_left, 0.0) + (d - maxf(d_slow, 0.0)) / v + accel


## 순수 판단 (시험·결정 둘 다): {"plan": "walk"|"dash", "dir", "dist", "slack"}. slack = 남은 예고 − 걷기 시간.
static func choose(a: EnemyAttack, p: Vector2, left: float, speed: float, accel: float, walk_on: bool, others: Array = [], marks: Array = [], slow_left: float = 0.0, slow_mult: float = 1.0) -> Dictionary:
	var out := {"plan": "dash", "dir": Vector2.ZERO, "dist": INF, "slack": -INF}
	if not walk_on or a == null or a.is_shoot():
		return out
	var w := find(a, p, others, marks)
	if not bool(w["ok"]):
		return out
	var slack := left - need_time(float(w["dist"]), speed, accel, slow_left, slow_mult)
	out["dir"] = w["dir"]
	out["dist"] = w["dist"]
	out["slack"] = slack
	if slack >= SAFETY:
		out["plan"] = "walk"
	return out
