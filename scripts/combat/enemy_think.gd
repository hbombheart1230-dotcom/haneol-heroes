class_name EnemyThink
extends RefCounted
## 늦은 틀(한 틀에 물리 걸음이 2~3번)에서 '생각'은 틀의 첫 걸음에서만 돌리고 뒤 걸음은 앞 결과를 쓴다 (대장전 S20 걸음 비용, 12-29).
## 생각 = 방향 셈(compute_velocity)·근접 상황·성질/적장 두뇌(EnemyTraits.adjust). 움직임·판정·예고 시계·피해는 걸음마다 그대로.
## 제때 도는 폰(틀당 1걸음)과 시뮬·시험(물리 틀 번호가 안 바뀌는 손 걸음)에서는 늘 새로 셈 → 결과가 예전과 같다.
## 공격·뛰기·경직 중(busy)은 늘 새로 셈. 생각하는 길 안에서 걸음 길이(dt)로 재거나 간 거리로 멎는 적(own_clock)도 늘 새로 셈 (12-30).

static var on := true  ## 끄면 예전처럼 걸음마다 (비교·시험용)


## 이 걸음에 생각을 새로 돌려야 하나. 같은 그리기 틀의 둘째 걸음 이후(물리 틀 번호가 다름)이고 앞 걸음이 한가한 때였으면 false.
static func fresh(e: Enemy, busy: bool) -> bool:
	busy = busy or own_clock(e)
	var pf := Engine.get_process_frames()
	var ph := Engine.get_physics_frames()
	var reuse := on and not busy and e.think_ok and e.think_pf == pf and e.think_ph != ph
	e.think_ok = not busy
	e.think_pf = pf
	e.think_ph = ph
	return not reuse


## 생각을 건너뛰면 느려지거나 더 가는 적인가. 기마(중장·졸병)의 걸음은 돌기·붙는 빠르기·노려보기·기다림을 dt로 재고 (RiderStance.go),
## 비켜서기·따라붙는 내닫기·물러남은 남은 거리만큼만 가야 한다 (하는 동안만). 싸움 시계(now_sec)로 재는 것은 그리기 틀마다만 흘러 여기 들지 않는다.
static func own_clock(e: Enemy) -> bool:
	return RiderStance.data_of(e) != null or e.has_meta(BossFrameStep.STEP) or e.has_meta(BossFallBack.META) or BossChaseDash.velocity_of(e) != Vector2.INF


## 중간 우두머리 무리 예약 칸(WindupReserve)도 같은 틀의 첫 걸음에서만.
static func stage_fresh(s: Object) -> bool:
	var pf := Engine.get_process_frames()
	var ph := Engine.get_physics_frames()
	var last: Array = s.get_meta(&"think_at", [-1, -1])
	var reuse: bool = on and int(last[0]) == pf and int(last[1]) != ph
	if not reuse:
		s.set_meta(&"think_at", [pf, ph])
	return not reuse
