class_name EnemyLaunch
extends RefCounted
## 큰 기술의 "크게 날리기" (사용자: 3타에서 크게 날리면 넷째 탭 기술이 허공을 친다 → 큰 밀림은 마무리·큰 기술에만).
## 정해진 거리를 정해진 곡선으로: 맞고 hold초는 거의 제자리(멈춤 느낌), 그 뒤 빠르게 튀어 time초에 걸쳐 감속해 선다
## (하데스 3타 실측: 약 3칸 멈춤 → 칸마다 35~45px → 약 8칸에 걸쳐 줄어 0.4초쯤 멈춤). 벽·다른 적은 move_and_slide가 막는다.
## 순수 계산 (속도만 돌려준다), Enemy가 매 물리 프레임 tick을 더한다.

var _dir: Vector2 = Vector2.ZERO
var _dist: float = 0.0
var _hold: float = 0.0
var _time: float = 0.3
var _t: float = -1.0
var _hold_share: float = 0.04
## 날아가는 동안 떠오르는 높이(px, 그림만: 0이면 바닥을 미끄러짐). 광개토 끌어모으기 "끌리는 적이 잠깐 뜸" (사용자 2026-11-30).
var _lift: float = 0.0
## 떨어지는 남은 높이 (px): 뜬 채로 새로 날리거나(높이 없는 기술) 기절해 높이를 버리면 그 높이에서 중력으로 떨어진다
## (전에는 그 자리에서 바닥으로 뚝 — 띄워서 패기 분석 12-16). 날아가기와 상관없이 tick마다 떨어진다.
var _carry: float = 0.0
var _carry_t: float = 0.0
const CARRY_GRAVITY := 1800.0


## dir 쪽으로 dist px (hold_share = 멈춤 동안 갈 비율). 이미 날아가는 중이면 새 것으로 처음부터 다시.
func start(dir: Vector2, dist: float, hold: float = 0.05, time: float = 0.3, hold_share: float = 0.04, lift_px: float = 0.0) -> void:
	if dist <= 0.0 or dir.length_squared() < 0.0001:
		return
	_hand_off()
	_lift = maxf(lift_px, 0.0)
	_dir = dir.normalized()
	_dist = dist
	_hold = maxf(hold, 0.0)
	_time = maxf(time, 0.02)
	_hold_share = clampf(hold_share, 0.0, 1.0)
	_t = 0.0


func active() -> bool:
	return _t >= 0.0


## 0~1 날아간 진행 (날아가지 않으면 0), 날아가는 방향.
func progress() -> float:
	return clampf(_t / maxf(_hold + _time, 0.001), 0.0, 1.0) if _t >= 0.0 else 0.0


func dir() -> Vector2:
	return _dir


## 이번 걸음에 막 시작했나 (아직 한 프레임도 안 감).
func fresh() -> bool:
	return _t == 0.0


## 날아가는 쪽만 튼다 (거리·시간·높이 그대로).
func turn(dir: Vector2) -> void:
	if _t >= 0.0 and dir.length_squared() > 0.0001:
		_dir = dir.normalized()


## 뜸을 그만둔다 (기절하면 내려앉는다, Codex b61bcce3): 지금 높이에서 떨어진다. instant면 바로 바닥 (죽은 몸 — 물리가 멈춘다).
## 미끄러짐은 그대로.
func drop_lift(instant: bool = false) -> void:
	if instant:
		_carry = 0.0
	else:
		_hand_off()
	_lift = 0.0


## 지금 떠오른 높이(px): 날아가는 동안 포물선 (가운데서 lift_px)과 떨어지는 남은 높이 중 큰 것.
func lift() -> float:
	var fall := _fall()
	if _t < 0.0 or _lift <= 0.0:
		return fall
	var k := progress()
	return maxf(4.0 * _lift * k * (1.0 - k), fall)


## 지금 높이를 떨어지는 높이로 넘긴다 (새 포물선은 0부터라 그 사이를 이 높이가 메운다).
## 포물선이 떨어지는 높이보다 높을 때만 — 이미 떨어지는 중이면 그대로 둔다 (기절 동안 그림이 프레임마다 drop_lift를
## 불러 떨어지는 시계가 늘 0으로 돌아가 공중에 걸려 있던 것, 12-16 lane).
func _hand_off() -> void:
	var fall := _fall()
	var now := lift()
	if now <= fall + 0.001:
		return
	_carry = now
	_carry_t = 0.0


func _fall() -> float:
	return maxf(_carry - 0.5 * CARRY_GRAVITY * _carry_t * _carry_t, 0.0) if _carry > 0.0 else 0.0


## 이번 프레임 속도 (px/s). 곡선: 남은 거리가 (1-u)^3 로 줄어든다 (처음 빠르고 끝에서 부드럽게 선다).
func tick(delta: float) -> Vector2:
	if _carry > 0.0:
		_carry_t += delta
		if _carry - 0.5 * CARRY_GRAVITY * _carry_t * _carry_t <= 0.0:
			_carry = 0.0
	if _t < 0.0:
		return Vector2.ZERO
	var before := _covered(_t)
	_t += delta
	var after := _covered(_t)
	if _t >= _hold + _time:
		_t = -1.0
	return _dir * ((after - before) / maxf(delta, 0.0001))


## 지금까지 간 거리(px, 날아가지 않으면 0) — 바깥에서 '가려던 만큼 갔나'를 볼 때 (EnemyFling 벽).
func covered() -> float:
	return _covered(_t) if _t >= 0.0 else 0.0


## 그만 날아간다 (벽에 박힘 등).
func stop() -> void:
	_hand_off()
	_t = -1.0
	_lift = 0.0


## 지금까지 간 거리 (멈춤 구간엔 전체의 _hold_share만).
func _covered(t: float) -> float:
	if t <= _hold:
		return _dist * _hold_share * (t / maxf(_hold, 0.001))
	var u := clampf((t - _hold) / _time, 0.0, 1.0)
	return _dist * (_hold_share + (1.0 - _hold_share) * (1.0 - pow(1.0 - u, 3.0)))
