class_name StatMod
extends Resource
## 성장 선택 하나가 바꾸는 수치 하나. 코드가 아니라 데이터로 성장을 정의한다.
##   target: hero | attack | kit | tap | dash | charge | counter
##   property: 대상 리소스의 @export 이름 (예: radius, damage, cooldown)

enum Op { ADD, MUL }

@export var target: StringName = &"tap"
@export var property: StringName = &""
@export var op: Op = Op.MUL
@export var value: float = 1.0
## 타수 같은 "나눠 치는 수"를 올릴 때 짝 피해 속성 (예: beats ↔ damage). 비어 있지 않으면 property가 old → new로
## 바뀐 만큼 이 속성을 new/old배 한다 → 한 타 피해는 그대로, 한 번 더 친다 (판 안 패: 숨은 % 대신 보이는 +1타).
@export var scale_with: StringName = &""


## 현재 값에 적용한 결과. 정수 속성은 반올림하되 늘리는 변화면 최소 1은 오르게 한다.
func apply_to(current: Variant) -> Variant:
	var f := float(current)
	var result := f + value if op == Op.ADD else f * value
	if typeof(current) == TYPE_INT:
		var r := roundi(result)
		if r == int(current) and result != f:
			r += 1 if result > f else -1
		return r
	return result


## apply_to를 되돌린 값 (완성 모습을 다른 변형으로 바꿀 때, 32).
func revert_to(current: Variant) -> Variant:
	var f := float(current)
	var result := f - value if op == Op.ADD else f / (value if absf(value) > 0.0001 else 1.0)
	return roundi(result) if typeof(current) == TYPE_INT else result


## scale_with 속성의 새 값 (old_count → new_count만큼 늘림). 셀 수 없으면 그대로.
static func scaled(current: Variant, old_count: float, new_count: float) -> Variant:
	if old_count <= 0.0 or is_equal_approx(old_count, new_count):
		return current
	var r := float(current) * new_count / old_count
	return roundi(r) if typeof(current) == TYPE_INT else r
