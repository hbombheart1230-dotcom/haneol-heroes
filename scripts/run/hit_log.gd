class_name HitLog
extends RefCounted
## 한 판에서 영웅이 무엇에 몇 번 맞았는지 센다 (쓰러짐 화면 "가장 많이 맞은 것" 한 줄용, 순수 기록).
## 원인 이름: contact(적이 붙어서) · arrow(날아온 화살) · attack(예고된 공격) · mark(우두머리가 깐 예고) · lane(함포 띠) · fire(불길).

var counts: Dictionary = {}
var total := 0
var last: StringName = &""
## 마지막으로 체력을 깎은 원인 (세지 않는 불길 틱 포함, 쓰러짐 화면 '마지막 한 방' 줄용).
var final_cause: StringName = &""
## 마지막에 친 적 (맞은 기록 HitRecordLog용, 없으면 null — 장판·불길·우두머리 표시 등). 맞을 때 cur를 옮겨 둔다.
var src: Object = null
## 지금 치고 있는 적: 적 공격·화살·몸통 닿기가 맞히기 바로 앞에 넣고 바로 뒤에 비운다 (동작에는 안 쓰임).
static var cur: Object = null:
	set(v):
		cur = v
		_cur_frame = Engine.get_physics_frames()
static var _cur_frame := -1


## 바로 이번 타에 넣은 적만 (같은 물리 틱): 비우지 못하고 남은 옛 적이면 null (막기 획의 쪽, PlayerGuard).
static func fresh() -> Object:
	return MetaRef.valid(cur) if _cur_frame == Engine.get_physics_frames() else null


## 제 틱에서 치는 표시·화약통을 피했다: 회피 신호를 듣는 쪽이 누구 공격인지 알게 그동안만 주인을 넣는다 (ParryFx 막아 낸 적).
static func evade_from(owner: Variant, p: Player, big: bool) -> void:
	var prev := cur
	cur = MetaRef.valid(owner)
	p.register_evade(big)
	cur = prev


func note(cause: StringName) -> void:
	counts[cause] = int(counts.get(cause, 0)) + 1
	total += 1
	last = cause
	final_cause = cause
	src = cur


## 늦은 회피 봐주기 (LateDodge): 맞기 전 셈을 적어 두고 되돌린다.
func snap() -> Array:
	return [counts.duplicate(), total, last, final_cause, weakref(src) if is_instance_valid(src) else null]


func restore(s: Array) -> void:
	counts = s[0]
	total = s[1]
	last = s[2]
	final_cause = s[3]
	src = (s[4] as WeakRef).get_ref() if s[4] else null


## 세지는 않고 마지막 원인만 (불길은 0.5초마다 데지만 1초에 한 번만 센다).
func mark(cause: StringName) -> void:
	final_cause = cause
	src = cur


## 가장 많이 맞은 원인 (같으면 마지막에 맞은 원인이 앞선다). 한 번도 안 맞았으면 빈 이름.
func top() -> StringName:
	var best: StringName = &""
	var best_n := 0
	for k: StringName in counts:
		var n: int = counts[k]
		if n > best_n or (n == best_n and k == last):
			best = k
			best_n = n
	return best
