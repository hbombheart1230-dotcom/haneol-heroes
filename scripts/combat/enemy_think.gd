class_name EnemyThink
extends RefCounted
## 늦은 틀(한 틀에 물리 걸음이 2~3번)에서 '생각'은 틀의 첫 걸음에서만 돌리고 뒤 걸음은 앞 결과를 쓴다 (대장전 S20 걸음 비용, 12-29).
## 생각 = 방향 셈(compute_velocity)·근접 상황·성질/적장 두뇌(EnemyTraits.adjust). 움직임·판정·예고 시계·피해는 걸음마다 그대로.
## 제때 도는 폰(틀당 1걸음)과 시뮬·시험(물리 틀 번호가 안 바뀌는 손 걸음)에서는 늘 새로 셈 → 결과가 예전과 같다.
## 공격·뛰기·경직 중(busy)은 늘 새로 셈.

static var on := true  ## 끄면 예전처럼 걸음마다 (비교·시험용)


## 이 걸음에 생각을 새로 돌려야 하나. 같은 그리기 틀의 둘째 걸음 이후(물리 틀 번호가 다름)이고 앞 걸음이 한가한 때였으면 false.
static func fresh(e: Enemy, busy: bool) -> bool:
	var pf := Engine.get_process_frames()
	var ph := Engine.get_physics_frames()
	var reuse := on and not busy and e.think_ok and e.think_pf == pf and e.think_ph != ph
	e.think_ok = not busy
	e.think_pf = pf
	e.think_ph = ph
	return not reuse


## 중간 우두머리 무리 예약 칸(WindupReserve)도 같은 틀의 첫 걸음에서만.
static func stage_fresh(s: Object) -> bool:
	var pf := Engine.get_process_frames()
	var ph := Engine.get_physics_frames()
	var last: Array = s.get_meta(&"think_at", [-1, -1])
	var reuse: bool = on and int(last[0]) == pf and int(last[1]) != ph
	if not reuse:
		s.set_meta(&"think_at", [pf, ph])
	return not reuse
